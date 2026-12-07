<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/auth.jspf" %>
<%!
/** Luhn checksum used by all major card numbers. */
private boolean luhnValid(String digits)
{
    int sum = 0;
    boolean doubleIt = false;
    for (int i = digits.length() - 1; i >= 0; i--)
    {
        int d = digits.charAt(i) - '0';
        if (doubleIt) { d *= 2; if (d > 9) d -= 9; }
        sum += d;
        doubleIt = !doubleIt;
    }
    return sum % 10 == 0;
}
%>
<%
// Places the order for the logged-in customer from the session cart, in one transaction.
request.setCharacterEncoding("UTF-8");
if (!"POST".equalsIgnoreCase(request.getMethod()))
{
    redirect(request, response, "cart/checkout.jsp");
    return;
}
HashMap<String, ArrayList<Object>> cart = getCart(session);
if (cart.isEmpty())
{
    flash(session, "info", "Your cart is empty.");
    redirect(request, response, "cart/showcart.jsp");
    return;
}
int customerId = sessionCustomerId(session);

// ----- validate the form -----
Map<String, String> form = new HashMap<>();
for (String f : new String[] {"shipAddress", "shipCity", "shipState", "shipPostal", "shipCountry",
                              "payment", "cardType", "expMonth", "expYear", "saveCard"})
    form.put(f, param(request, f));
List<String> errors = new ArrayList<>();
String[][] shipFields = { {"shipAddress", "Street address", "50"}, {"shipCity", "City", "40"},
    {"shipState", "Province/State", "20"}, {"shipPostal", "Postal/ZIP code", "20"}, {"shipCountry", "Country", "40"} };
for (String[] f : shipFields)
{
    String v = form.get(f[0]);
    if (v.isEmpty()) errors.add(f[1] + " is required.");
    else if (v.length() > Integer.parseInt(f[2])) errors.add(f[1] + " must be at most " + f[2] + " characters.");
}

String payment = form.get("payment");
Integer savedPaymentId = null;
String cardDigits = param(request, "cardNumber").replaceAll("[\\s-]", "");
String cardType = form.get("cardType");
java.time.LocalDate expiry = null;
if (payment.startsWith("saved:"))
{
    savedPaymentId = parseIntOrNull(payment.substring(6));
    if (savedPaymentId == null) errors.add("Choose a payment method.");
}
else if ("new".equals(payment))
{
    String cvv = param(request, "cvv");
    if (!Arrays.asList("Visa", "MasterCard", "Amex").contains(cardType))
        errors.add("Choose a card type.");
    else if (!cardDigits.matches("\\d{13,19}") || !luhnValid(cardDigits))
        errors.add("Enter a valid card number.");
    else if (("Visa".equals(cardType) && !cardDigits.startsWith("4"))
          || ("MasterCard".equals(cardType) && !cardDigits.matches("^(5[1-5]|2[2-7]).*"))
          || ("Amex".equals(cardType) && !cardDigits.matches("^3[47]\\d{13}$")))
        errors.add("That card number is not a " + cardType + " number.");
    Integer m = parseIntOrNull(form.get("expMonth")), y = parseIntOrNull(form.get("expYear"));
    if (m == null || y == null || m < 1 || m > 12)
        errors.add("Choose the card expiry date.");
    else
    {
        expiry = java.time.YearMonth.of(y, m).atEndOfMonth();
        if (expiry.isBefore(java.time.LocalDate.now()))
            errors.add("That card has expired.");
    }
    if (!cvv.matches("Amex".equals(cardType) ? "\\d{4}" : "\\d{3}"))
        errors.add("Enter the " + ("Amex".equals(cardType) ? "4" : "3") + "-digit security code.");
}
else
{
    errors.add("Choose a payment method.");
}

if (!errors.isEmpty())
{
    session.setAttribute("checkoutForm", form);
    session.setAttribute("checkoutErrors", errors);
    redirect(request, response, "cart/checkout.jsp");
    return;
}

// ----- place the order -----
int orderId = 0;
BigDecimal total = BigDecimal.ZERO;
String paymentLabel = null;
List<Object[]> lines = new ArrayList<>();   // name, qty, price, subtotal
String failure = null;

try (Connection con = getConnection())
{
    con.setAutoCommit(false);
    try
    {
        // Payment method
        if (savedPaymentId != null)
        {
            try (PreparedStatement ps = con.prepareStatement(
                     "SELECT paymentType, paymentNumber FROM paymentmethod WHERE paymentMethodId = ? AND customerId = ? "
                   + "AND paymentExpiryDate >= CAST(GETDATE() AS DATE)"))
            {
                ps.setInt(1, savedPaymentId);
                ps.setInt(2, customerId);
                try (ResultSet rs = ps.executeQuery())
                {
                    if (!rs.next())
                        throw new IllegalStateException("That saved card is not available. Choose another payment method.");
                    paymentLabel = rs.getString(1) + " " + rs.getString(2);
                }
            }
        }
        else
        {
            String masked = "**** " + cardDigits.substring(cardDigits.length() - 4);
            paymentLabel = cardType + " " + masked;
            if ("1".equals(form.get("saveCard")))
            {
                try (PreparedStatement ps = con.prepareStatement(
                         "INSERT INTO paymentmethod (paymentType, paymentNumber, paymentExpiryDate, customerId) VALUES (?, ?, ?, ?)"))
                {
                    ps.setString(1, cardType);
                    ps.setString(2, masked);
                    ps.setDate(3, java.sql.Date.valueOf(expiry));
                    ps.setInt(4, customerId);
                    ps.executeUpdate();
                }
            }
        }

        // Order header
        try (PreparedStatement ps = con.prepareStatement(
                 "INSERT INTO ordersummary (orderDate, totalAmount, shiptoAddress, shiptoCity, shiptoState, "
               + "shiptoPostalCode, shiptoCountry, customerId) VALUES (GETDATE(), 0, ?, ?, ?, ?, ?, ?)",
                 Statement.RETURN_GENERATED_KEYS))
        {
            ps.setString(1, form.get("shipAddress"));
            ps.setString(2, form.get("shipCity"));
            ps.setString(3, form.get("shipState"));
            ps.setString(4, form.get("shipPostal"));
            ps.setString(5, form.get("shipCountry"));
            ps.setInt(6, customerId);
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys())
            {
                if (!keys.next())
                    throw new SQLException("No order ID generated.");
                orderId = keys.getInt(1);
            }
        }

        // Order lines, priced from the database at the moment of purchase
        try (PreparedStatement priceStmt = con.prepareStatement("SELECT productName, productPrice FROM product WHERE productId = ?");
             PreparedStatement lineStmt = con.prepareStatement(
                 "INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (?, ?, ?, ?)"))
        {
            for (ArrayList<Object> item : cart.values())
            {
                int productId = Integer.parseInt(item.get(0).toString());
                int qty = (Integer) item.get(3);
                if (qty < 1 || qty > 99)
                    throw new IllegalStateException("Invalid quantity for " + item.get(1) + ".");
                priceStmt.setInt(1, productId);
                String name;
                BigDecimal price;
                try (ResultSet rs = priceStmt.executeQuery())
                {
                    if (!rs.next() || rs.getBigDecimal(2) == null)
                        throw new IllegalStateException(item.get(1) + " is no longer available. Remove it from your cart.");
                    name = rs.getString(1);
                    price = rs.getBigDecimal(2);
                }
                lineStmt.setInt(1, orderId);
                lineStmt.setInt(2, productId);
                lineStmt.setInt(3, qty);
                lineStmt.setBigDecimal(4, price);
                lineStmt.executeUpdate();
                BigDecimal subtotal = price.multiply(BigDecimal.valueOf(qty));
                total = total.add(subtotal);
                lines.add(new Object[] { name, qty, price, subtotal });
            }
        }

        try (PreparedStatement ps = con.prepareStatement("UPDATE ordersummary SET totalAmount = ? WHERE orderId = ?"))
        {
            ps.setBigDecimal(1, total);
            ps.setInt(2, orderId);
            ps.executeUpdate();
        }
        try (PreparedStatement ps = con.prepareStatement("DELETE FROM cartitem WHERE customerId = ?"))
        {
            ps.setInt(1, customerId);
            ps.executeUpdate();
        }
        con.commit();
    }
    catch (SQLException | RuntimeException ex)
    {
        con.rollback();
        throw ex;
    }
}
catch (IllegalStateException ex)
{
    failure = ex.getMessage();
}
catch (SQLException | RuntimeException ex)
{
    log("Unable to place order", ex);
    failure = "Unable to place your order. Nothing was charged; please try again.";
}

if (failure != null)
{
    session.setAttribute("checkoutForm", form);
    session.setAttribute("checkoutErrors", Collections.singletonList(failure));
    redirect(request, response, "cart/checkout.jsp");
    return;
}
cart.clear();
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | Order Confirmed</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<div class="panel narrow" style="max-width:720px">
  <h1>Order #<%= orderId %> completed.</h1>
  <p>Thanks for shopping at LarpShop. Your flex props are on their way.</p>
  <table class="data" style="box-shadow:none">
    <thead><tr><th>Product</th><th class="num">Quantity</th><th class="num">Price</th><th class="num">Subtotal</th></tr></thead>
    <tbody>
    <% for (Object[] l : lines) { %>
      <tr><td><%= escapeHtml(l[0]) %></td><td class="num"><%= l[1] %></td><td class="num"><%= money((BigDecimal) l[2]) %></td><td class="num"><%= money((BigDecimal) l[3]) %></td></tr>
    <% } %>
    </tbody>
    <tfoot><tr><td colspan="3" class="right">Order Total</td><td class="num"><%= money(total) %></td></tr></tfoot>
  </table>
  <h3>Shipping to</h3>
  <p><%= escapeHtml(form.get("shipAddress")) %><br><%= escapeHtml(form.get("shipCity")) %>, <%= escapeHtml(form.get("shipState")) %> <%= escapeHtml(form.get("shipPostal")) %><br><%= escapeHtml(form.get("shipCountry")) %></p>
  <h3>Paid with</h3>
  <p><%= escapeHtml(paymentLabel) %></p>
  <p><a class="btn" href="account/profile.jsp">View my orders</a> <a class="btn btn-outline" href="products/listprod.jsp">Keep shopping</a></p>
</div>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
