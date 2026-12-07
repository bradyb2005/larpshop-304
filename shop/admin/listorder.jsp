<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/adminauth.jspf" %>
<%
// All orders (Lab 7 listorder), with shipping status and a ship button for each.
String adminPage = "orders";
StringBuilder rows = new StringBuilder();
List<String[]> warehouses = new ArrayList<>();
try (Connection con = getConnection())
{
    try (Statement st = con.createStatement(); ResultSet rs = st.executeQuery("SELECT warehouseId, warehouseName FROM warehouse ORDER BY warehouseId"))
    {
        while (rs.next())
            warehouses.add(new String[] { String.valueOf(rs.getInt(1)), rs.getString(2) });
    }
    StringBuilder whOptions = new StringBuilder();
    for (String[] w : warehouses)
        whOptions.append("<option value=\"").append(w[0]).append("\">").append(escapeHtml(w[1])).append("</option>");

    String orderSql = "SELECT os.orderId, os.orderDate, os.totalAmount, os.customerId, c.firstName, c.lastName, "
        + "(SELECT MAX(s.shipmentDate) FROM shipment s WHERE s.orderId = os.orderId) AS shippedOn "
        + "FROM ordersummary os LEFT JOIN customer c ON c.customerId = os.customerId ORDER BY os.orderId";
    String productSql = "SELECT p.productName, op.quantity, op.price FROM orderproduct op "
        + "JOIN product p ON p.productId = op.productId WHERE op.orderId = ? ORDER BY p.productName";
    java.text.SimpleDateFormat df = new java.text.SimpleDateFormat("yyyy-MM-dd HH:mm");
    try (PreparedStatement orderStmt = con.prepareStatement(orderSql);
         PreparedStatement productStmt = con.prepareStatement(productSql);
         ResultSet orders = orderStmt.executeQuery())
    {
        while (orders.next())
        {
            int orderId = orders.getInt("orderId");
            String customer = orders.getString("firstName") == null ? "Guest"
                : orders.getString("firstName") + " " + orders.getString("lastName");
            Timestamp shipped = orders.getTimestamp("shippedOn");
            StringBuilder items = new StringBuilder();
            productStmt.setInt(1, orderId);
            try (ResultSet p = productStmt.executeQuery())
            {
                while (p.next())
                    items.append(escapeHtml(p.getString(1))).append(" &times; ").append(p.getInt(2))
                         .append(" @ ").append(money(p.getBigDecimal(3))).append("<br>");
            }
            rows.append("<tr><td>#").append(orderId).append("</td><td>").append(df.format(orders.getTimestamp("orderDate")))
                .append("</td><td>").append(escapeHtml(customer)).append(" <small class=\"muted\">(ID ")
                .append(escapeHtml(orders.getObject("customerId"))).append(")</small></td>")
                .append("<td><details><summary>View items</summary>").append(items).append("</details></td>")
                .append("<td class=\"num\">").append(money(orders.getBigDecimal("totalAmount"))).append("</td><td>");
            if (shipped != null)
                rows.append("<span class=\"status status-shipped\">Shipped ").append(df.format(shipped)).append("</span>");
            else
                rows.append("<form method=\"post\" action=\"admin/ship.jsp\" style=\"display:flex;gap:6px\">")
                    .append("<input type=\"hidden\" name=\"orderId\" value=\"").append(orderId).append("\">")
                    .append("<select name=\"warehouseId\" aria-label=\"Ship from warehouse\" style=\"width:auto\">").append(whOptions).append("</select>")
                    .append("<button class=\"btn btn-sm\" type=\"submit\">Ship</button></form>");
            rows.append("</td></tr>");
        }
    }
}
catch (SQLException ex)
{
    log("Unable to retrieve orders", ex);
    rows.append("<tr><td colspan=\"6\">Unable to retrieve orders.</td></tr>");
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | Order List</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<h1>Order List</h1>
<%@ include file="/WEB-INF/includes/adminnav.jspf" %>
<p class="muted">Shipping an order removes its items from the chosen warehouse's inventory in a single transaction. If any item is short, nothing changes.</p>
<div class="table-scroll">
<table class="data">
  <thead><tr><th>Order</th><th>Date</th><th>Customer</th><th>Items</th><th class="num">Total</th><th>Status</th></tr></thead>
  <tbody><%= rows %></tbody>
</table>
</div>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
