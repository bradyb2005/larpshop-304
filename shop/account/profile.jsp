<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/auth.jspf" %>
<%
// Order history for the logged-in customer.
int customerId = sessionCustomerId(session);
StringBuilder html = new StringBuilder();
int orders = 0;
try (Connection con = getConnection();
     PreparedStatement orderStmt = con.prepareStatement(
         "SELECT os.orderId, os.orderDate, os.totalAmount, os.shiptoAddress, os.shiptoCity, os.shiptoState, os.shiptoCountry, "
       + "(SELECT MAX(shipmentDate) FROM shipment s WHERE s.orderId = os.orderId) AS shippedOn "
       + "FROM ordersummary os WHERE os.customerId = ? ORDER BY os.orderDate DESC");
     PreparedStatement itemStmt = con.prepareStatement(
         "SELECT p.productId, p.productName, op.quantity, op.price, c.categoryName FROM orderproduct op "
       + "JOIN product p ON p.productId = op.productId LEFT JOIN category c ON c.categoryId = p.categoryId "
       + "WHERE op.orderId = ? ORDER BY p.productName"))
{
    orderStmt.setInt(1, customerId);
    java.text.SimpleDateFormat df = new java.text.SimpleDateFormat("MMM d, yyyy h:mm a");
    try (ResultSet rs = orderStmt.executeQuery())
    {
        while (rs.next())
        {
            orders++;
            int orderId = rs.getInt("orderId");
            Timestamp shipped = rs.getTimestamp("shippedOn");
            html.append("<div class=\"panel\"><div class=\"section-head\"><h3 style=\"margin:0\">Order #").append(orderId)
                .append("</h3>").append(shipped != null
                    ? "<span class=\"status status-shipped\">Shipped " + df.format(shipped) + "</span>"
                    : "<span class=\"status status-pending\">Processing</span>")
                .append("</div><p class=\"muted\">Placed ").append(df.format(rs.getTimestamp("orderDate")));
            if (rs.getString("shiptoAddress") != null)
                html.append(" &middot; Ship to ").append(escapeHtml(rs.getString("shiptoAddress"))).append(", ")
                    .append(escapeHtml(rs.getString("shiptoCity"))).append(", ").append(escapeHtml(rs.getString("shiptoState")));
            html.append("</p><table class=\"data\" style=\"box-shadow:none\"><thead><tr><th>Product</th><th class=\"num\">Qty</th>"
                + "<th class=\"num\">Price</th><th class=\"num\">Subtotal</th></tr></thead><tbody>");
            itemStmt.setInt(1, orderId);
            try (ResultSet items = itemStmt.executeQuery())
            {
                while (items.next())
                {
                    BigDecimal price = items.getBigDecimal("price");
                    int qty = items.getInt("quantity");
                    html.append("<tr><td><span class=\"with-icon\">").append(rowIcon(items.getString("categoryName")))
                        .append("<a href=\"products/product.jsp?id=").append(items.getInt("productId")).append("\">")
                        .append(escapeHtml(items.getString("productName"))).append("</a></span></td><td class=\"num\">").append(qty)
                        .append("</td><td class=\"num\">").append(money(price)).append("</td><td class=\"num\">")
                        .append(money(price.multiply(BigDecimal.valueOf(qty)))).append("</td></tr>");
                }
            }
            html.append("</tbody><tfoot><tr><td colspan=\"3\" class=\"right\">Order Total</td><td class=\"num\">")
                .append(money(rs.getBigDecimal("totalAmount"))).append("</td></tr></tfoot></table></div>");
        }
    }
}
catch (SQLException ex)
{
    log("Unable to load order history", ex);
    html.append("<div class=\"flash flash-error\">Unable to load your orders right now.</div>");
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | My Orders</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<h1>My Orders</h1>
<% if (orders == 0 && html.length() == 0) { %>
<div class="panel center"><p>You have not placed any orders yet.</p><p><a class="btn btn-gold" href="products/listprod.jsp">Make a New Order</a></p></div>
<% } else { %><%= html %><% } %>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
