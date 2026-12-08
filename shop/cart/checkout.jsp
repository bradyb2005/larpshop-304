<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/auth.jspf" %>
<%
// Authenticated checkout: shipping address, prefilled from the account.
// order.jsp validates it and places the order.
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

Map<Integer, String> categories = new HashMap<>();   // for the category icons in the order summary
try (Connection con = getConnection())
{
    categories = productCategories(con);
}
catch (SQLException ex)
{
    log("Unable to load product categories", ex);
}

if (form == null)
{
    form = new HashMap<>();
    try (Connection con = getConnection();
         PreparedStatement ps = con.prepareStatement(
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
    catch (SQLException ex)
    {
        log("Unable to load checkout address", ex);
    }
}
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
  <div class="panel">
    <h2 style="margin-top:0">Shipping Address</h2>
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
    <h2 style="margin-top:0">Order Summary</h2>
    <table class="data" style="box-shadow:none">
      <% for (ArrayList<Object> item : cart.values()) {
           BigDecimal price = new BigDecimal(item.get(2).toString());
           int qty = (Integer) item.get(3); %>
      <tr><td><span class="with-icon"><%= rowIcon(categories.get(Integer.parseInt(item.get(0).toString()))) %><%= escapeHtml(item.get(1)) %> &times; <%= qty %></span></td><td class="num"><%= money(price.multiply(BigDecimal.valueOf(qty))) %></td></tr>
      <% } %>
      <tfoot><tr><td>Total</td><td class="num"><%= money(cartTotal(session)) %></td></tr></tfoot>
    </table>
    <p><button type="submit" class="btn btn-gold btn-block">Place Order</button></p>
    <p class="center"><a href="cart/showcart.jsp">Return to Shopping Cart</a></p>
  </div>
</form>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
