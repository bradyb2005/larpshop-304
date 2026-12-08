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
        + "FROM ordersummary os LEFT JOIN customer c ON c.customerId = os.customerId "
        + "ORDER BY (SELECT MAX(s.shipmentDate) FROM shipment s WHERE s.orderId = os.orderId), os.orderId";   // awaiting (NULL) first, matching the Status default sort
    String productSql = "SELECT p.productName, op.quantity, op.price, c.categoryName FROM orderproduct op "
        + "JOIN product p ON p.productId = op.productId LEFT JOIN category c ON c.categoryId = p.categoryId "
        + "WHERE op.orderId = ? ORDER BY p.productName";
    java.text.SimpleDateFormat df = new java.text.SimpleDateFormat("yyyy-MM-dd HH:mm");
    java.text.SimpleDateFormat shortDate = new java.text.SimpleDateFormat("MMM d", java.util.Locale.CANADA);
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
            int itemCount = 0;
            productStmt.setInt(1, orderId);
            try (ResultSet p = productStmt.executeQuery())
            {
                while (p.next())
                {
                    BigDecimal price = p.getBigDecimal(3);
                    int qty = p.getInt(2);
                    items.append("<tr><td><span class=\"with-icon\">").append(rowIcon(p.getString(4))).append(escapeHtml(p.getString(1))).append("</span>").append("</td><td class=\"num\">").append(qty)
                         .append("</td><td class=\"num\">").append(money(price)).append("</td><td class=\"num\">")
                         .append(money(price.multiply(BigDecimal.valueOf(qty)))).append("</td></tr>");
                    itemCount += qty;
                }
            }
            String itemsRowId = "order-items-" + orderId;
            rows.append("<tr><td>#").append(orderId).append("</td><td>").append(df.format(orders.getTimestamp("orderDate")))
                .append("</td><td>").append(escapeHtml(customer)).append(" <small class=\"muted\">(ID ")
                .append(escapeHtml(orders.getObject("customerId"))).append(")</small></td>")
                .append("<td data-sort=\"").append(itemCount).append("\"><button type=\"button\" class=\"items-toggle\" data-toggle-row=\"").append(itemsRowId)
                .append("\" aria-expanded=\"false\" aria-controls=\"").append(itemsRowId).append("\">")
                .append(itemCount).append(itemCount == 1 ? " item" : " items").append("<span class=\"chev\" aria-hidden=\"true\"></span></button></td>")
                .append("<td class=\"num\">").append(money(orders.getBigDecimal("totalAmount"))).append("</td>");
            // Status: a tag. Sort key puts awaiting orders first, then shipped ones by ship date.
            if (shipped != null)
                rows.append("<td data-sort=\"1 ").append(df.format(shipped)).append("\"><span class=\"status status-shipped\" title=\"")
                    .append(df.format(shipped)).append("\">Shipped ").append(shortDate.format(shipped)).append("</span></td><td></td>");
            else
                rows.append("<td data-sort=\"0\"><span class=\"status status-pending\">Awaiting</span></td>")
                    .append("<td><form method=\"post\" action=\"admin/ship.jsp\" class=\"ship-form\">")
                    .append("<input type=\"hidden\" name=\"orderId\" value=\"").append(orderId).append("\">")
                    .append("<select name=\"warehouseId\" aria-label=\"Ship from warehouse\">").append(whOptions).append("</select>")
                    .append("<button class=\"btn btn-sm\" type=\"submit\">Ship</button></form></td>");
            rows.append("</tr>");
            // Item details: a full-width row under the order, opened by the "N items" button.
            rows.append("<tr class=\"order-items attached\" id=\"").append(itemsRowId).append("\" hidden><td colspan=\"7\">")
                .append("<table class=\"items-table\"><thead><tr><th>Product</th><th class=\"num\">Qty</th><th class=\"num\">Price</th><th class=\"num\">Subtotal</th></tr></thead><tbody>")
                .append(items).append("</tbody></table></td></tr>");
        }
    }
}
catch (SQLException ex)
{
    log("Unable to retrieve orders", ex);
    rows.append("<tr><td colspan=\"7\">Unable to retrieve orders.</td></tr>");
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
<table class="data" data-sortable>
  <thead><tr><th>Order</th><th>Date</th><th>Customer</th><th>Items</th><th class="num">Total</th><th data-default-sort>Status</th><th data-nosort>Ship from</th></tr></thead>
  <tbody><%= rows %></tbody>
</table>
</div>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
