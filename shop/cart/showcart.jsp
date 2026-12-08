<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%
HashMap<String, ArrayList<Object>> cart = getCart(session);

// Thumbnails for the cart lines.
Map<String, String> images = new HashMap<>();
Map<String, String> categories = new HashMap<>();   // productId -> category, for the row icons
if (!cart.isEmpty())
{
    StringBuilder in = new StringBuilder();
    for (int i = 0; i < cart.size(); i++)
        in.append(i == 0 ? "?" : ",?");
    try (Connection con = getConnection();
         PreparedStatement ps = con.prepareStatement("SELECT p.productId, p.productImageURL, c.categoryName FROM product p LEFT JOIN category c ON c.categoryId = p.categoryId WHERE p.productId IN (" + in + ")"))
    {
        int i = 1;
        for (String id : cart.keySet())
            ps.setInt(i++, Integer.parseInt(id));
        try (ResultSet rs = ps.executeQuery())
        {
            while (rs.next())
            {
                images.put(String.valueOf(rs.getInt(1)), thumbnailImage(rs.getString(2)));
                categories.put(String.valueOf(rs.getInt(1)), rs.getString(3));
            }
        }
    }
    catch (SQLException | NumberFormatException ex)
    {
        log("Unable to load cart images", ex);
    }
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | Your Cart</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<% if (cart.isEmpty()) { %>
  <div class="panel center narrow">
    <h1>Your Shopping Cart Is Empty!</h1>
    <p class="muted">Nothing here yet. Time to look rich.</p>
    <p><a class="btn btn-gold" href="products/listprod.jsp">Continue Shopping</a></p>
  </div>
<% } else { %>
<h1>Your Shopping Cart</h1>
<% if (session.getAttribute("authenticatedUser") != null) { %>
<p class="muted">Your cart is saved to your account, so it will still be here next time you log in.</p>
<% } else { %>
<p class="muted"><a href="account/login.jsp">Log in</a> to save your cart between visits.</p>
<% } %>
<div class="table-scroll">
<table class="data" id="cart-table">
  <thead><tr><th colspan="2">Product</th><th class="num">Price</th><th>Quantity</th><th class="num">Subtotal</th><th></th></tr></thead>
  <tbody>
  <% for (ArrayList<Object> item : cart.values()) {
       String id = item.get(0).toString();
       BigDecimal price = new BigDecimal(item.get(2).toString());
       int qty = (Integer) item.get(3);
       String img = images.get(id); %>
    <tr data-id="<%= escapeHtml(id) %>">
      <td style="width:68px"><% if (img != null) { %><img class="cart-thumb" src="<%= escapeHtml(img) %>" alt=""><% } %></td>
      <td><span class="with-icon"><%= rowIcon(categories.get(id)) %><a href="products/product.jsp?id=<%= escapeHtml(id) %>"><%= escapeHtml(item.get(1)) %></a></span></td>
      <td class="num"><%= money(price) %></td>
      <td>
        <form class="qty-form" method="post" action="cart/updatecart.jsp">
          <input type="hidden" name="id" value="<%= escapeHtml(id) %>">
          <input class="qty-input" type="number" name="qty" min="0" max="99" value="<%= qty %>" aria-label="Quantity">
          <button class="btn btn-sm btn-outline qty-submit" type="submit">Update</button>
        </form>
      </td>
      <td class="num" data-line-total><%= money(price.multiply(BigDecimal.valueOf(qty))) %></td>
      <td>
        <form class="remove-form" method="post" action="cart/updatecart.jsp">
          <input type="hidden" name="id" value="<%= escapeHtml(id) %>">
          <input type="hidden" name="qty" value="0">
          <button class="link-btn" type="submit">Remove</button>
        </form>
      </td>
    </tr>
  <% } %>
  </tbody>
  <tfoot><tr><td colspan="4" class="right">Order Total</td><td class="num" data-cart-total><%= money(cartTotal(session)) %></td><td></td></tr></tfoot>
</table>
</div>
<div class="cart-summary">
  <form method="post" action="cart/updatecart.jsp" data-confirm="Remove everything from your cart?">
    <input type="hidden" name="action" value="clear">
    <button class="btn btn-outline" type="submit">Empty cart</button>
  </form>
  <a class="btn btn-outline" href="products/listprod.jsp">Continue Shopping</a>
  <a class="btn btn-gold" href="cart/checkout.jsp">Check Out</a>
</div>
<% } %>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
