<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/auth.jspf" %>
<%
// Authenticated checkout: shipping address (prefilled from the account) and a
// saved or new payment method. order.jsp validates and places the order.
HashMap<String, ArrayList<Object>> cart = getCart(session);
if (cart.isEmpty())
{
    flash(session, "info", "Your cart is empty.");
    redirect(request, response, "cart/showcart.jsp");
    return;
}
Integer customerId = sessionCustomerId(session);

@SuppressWarnings("unchecked")
Map<String, String> form = (Map<String, String>) session.getAttribute("checkoutForm");
@SuppressWarnings("unchecked")
List<String> errors = (List<String>) session.getAttribute("checkoutErrors");
session.removeAttribute("checkoutForm");
session.removeAttribute("checkoutErrors");

List<String[]> savedCards = new ArrayList<>();   // id, label
try (Connection con = getConnection())
{
    if (form == null)
    {
        form = new HashMap<>();
        try (PreparedStatement ps = con.prepareStatement(
                 "SELECT address, city, state, postalCode, country FROM customer WHERE customerId = ?"))
        {
            ps.setInt(1, customerId);
            try (ResultSet rs = ps.executeQuery())
            {
                if (rs.next())
                {
                    form.put("shipAddress", rs.getString("address"));
                    form.put("shipCity", rs.getString("city"));
                    form.put("shipState", rs.getString("state"));
                    form.put("shipPostal", rs.getString("postalCode"));
                    form.put("shipCountry", rs.getString("country"));
                }
            }
        }
    }
    try (PreparedStatement ps = con.prepareStatement(
             "SELECT paymentMethodId, paymentType, paymentNumber, paymentExpiryDate FROM paymentmethod "
           + "WHERE customerId = ? AND paymentExpiryDate >= CAST(GETDATE() AS DATE) ORDER BY paymentMethodId DESC"))
    {
        ps.setInt(1, customerId);
        try (ResultSet rs = ps.executeQuery())
        {
            java.text.SimpleDateFormat df = new java.text.SimpleDateFormat("MM/yy");
            while (rs.next())
                savedCards.add(new String[] { String.valueOf(rs.getInt(1)),
                    rs.getString(2) + " " + rs.getString(3) + " (exp " + df.format(rs.getDate(4)) + ")" });
        }
    }
}
catch (SQLException ex)
{
    log("Unable to load checkout data", ex);
    if (form == null) form = new HashMap<>();
}
String payment = form.getOrDefault("payment", savedCards.isEmpty() ? "new" : "saved:" + savedCards.get(0)[0]);
int thisYear = java.time.Year.now().getValue();
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | Checkout</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<h1>Checkout</h1>
<%= errorList(errors) %>
<form method="post" action="cart/order.jsp" class="checkout-layout" autocomplete="on">
  <div>
    <div class="panel">
      <h2 style="margin-top:0">Shipping address</h2>
      <div class="form-grid">
        <div class="field full"><label for="shipAddress">Street address</label>
          <input type="text" id="shipAddress" name="shipAddress" maxlength="50" required autocomplete="street-address" value="<%= escapeHtml(form.get("shipAddress")) %>"></div>
        <div class="field"><label for="shipCity">City</label>
          <input type="text" id="shipCity" name="shipCity" maxlength="40" required value="<%= escapeHtml(form.get("shipCity")) %>"></div>
        <div class="field"><label for="shipState">Province/State</label>
          <input type="text" id="shipState" name="shipState" maxlength="20" required value="<%= escapeHtml(form.get("shipState")) %>"></div>
        <div class="field"><label for="shipPostal">Postal/ZIP code</label>
          <input type="text" id="shipPostal" name="shipPostal" maxlength="20" required value="<%= escapeHtml(form.get("shipPostal")) %>"></div>
        <div class="field"><label for="shipCountry">Country</label>
          <input type="text" id="shipCountry" name="shipCountry" maxlength="40" required value="<%= escapeHtml(form.get("shipCountry")) %>"></div>
      </div>
    </div>

    <div class="panel">
      <h2 style="margin-top:0">Payment</h2>
      <% for (String[] card : savedCards) { String v = "saved:" + card[0]; %>
        <label class="radio-card"><input type="radio" name="payment" value="<%= v %>" <%= v.equals(payment) ? "checked" : "" %>> <%= escapeHtml(card[1]) %></label>
      <% } %>
      <label class="radio-card"><input type="radio" name="payment" value="new" id="pay-new" <%= "new".equals(payment) ? "checked" : "" %>> Use a new card</label>
      <div id="new-card" class="form-grid" style="margin-top:12px">
        <div class="field"><label for="cardType">Card type</label>
          <select id="cardType" name="cardType">
            <% for (String t : new String[] {"Visa", "MasterCard", "Amex"}) { %>
            <option <%= t.equals(form.get("cardType")) ? "selected" : "" %>><%= t %></option>
            <% } %>
          </select></div>
        <div class="field"><label for="cardNumber">Card number</label>
          <input type="text" id="cardNumber" name="cardNumber" inputmode="numeric" maxlength="23" autocomplete="cc-number" placeholder="4111 1111 1111 1111"></div>
        <div class="field"><label>Expiry</label>
          <div style="display:flex;gap:8px">
            <select name="expMonth" aria-label="Expiry month">
              <% for (int m = 1; m <= 12; m++) { String mv = String.valueOf(m); %>
              <option value="<%= m %>" <%= mv.equals(form.get("expMonth")) ? "selected" : "" %>><%= String.format("%02d", m) %></option>
              <% } %>
            </select>
            <select name="expYear" aria-label="Expiry year">
              <% for (int y = thisYear; y <= thisYear + 10; y++) { String yv = String.valueOf(y); %>
              <option value="<%= y %>" <%= yv.equals(form.get("expYear")) ? "selected" : "" %>><%= y %></option>
              <% } %>
            </select>
          </div></div>
        <div class="field"><label for="cvv">Security code</label>
          <input type="password" id="cvv" name="cvv" inputmode="numeric" maxlength="4" autocomplete="cc-csc" class="small-input"></div>
        <div class="field full"><label style="font-weight:normal"><input type="checkbox" name="saveCard" value="1" <%= "1".equals(form.get("saveCard")) ? "checked" : "" %>> Save this card to my account (only the last 4 digits are stored)</label></div>
      </div>
      <p class="muted"><small>Test card: 4111 1111 1111 1111, any future expiry, any 3-digit code. No real payment is taken.</small></p>
    </div>
  </div>

  <div class="panel">
    <h2 style="margin-top:0">Order summary</h2>
    <table class="data" style="box-shadow:none">
      <% for (ArrayList<Object> item : cart.values()) {
           BigDecimal price = new BigDecimal(item.get(2).toString());
           int qty = (Integer) item.get(3); %>
      <tr><td><%= escapeHtml(item.get(1)) %> &times; <%= qty %></td><td class="num"><%= money(price.multiply(BigDecimal.valueOf(qty))) %></td></tr>
      <% } %>
      <tfoot><tr><td>Total</td><td class="num"><%= money(cartTotal(session)) %></td></tr></tfoot>
    </table>
    <p><button type="submit" class="btn btn-gold btn-block">Place Order</button></p>
    <p class="center"><a href="cart/showcart.jsp">Return to Shopping Cart</a></p>
  </div>
</form>
<script>
  // Show the new-card fields only when "Use a new card" is selected.
  (function () {
    var box = document.getElementById('new-card');
    function sync() { box.style.display = document.getElementById('pay-new').checked ? '' : 'none'; }
    document.querySelectorAll('input[name=payment]').forEach(function (r) { r.addEventListener('change', sync); });
    sync();
  })();
</script>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
