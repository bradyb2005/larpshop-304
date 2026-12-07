<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/adminauth.jspf" %>
<%
// Ships an order from one warehouse in a single transaction (Lab 8):
// records the shipment and decreases inventory for every item, or rolls back
// everything if any item is short. ship.jsp?orderId=1 ships from warehouse 1.
String adminPage = "orders";
Integer orderId = parseIntOrNull(param(request, "orderId"));
Integer warehouseId = parseIntOrNull(param(request, "warehouseId"));
if (warehouseId == null)
    warehouseId = 1;

boolean shipped = false;
String resultMessage;
List<String[]> shippedLines = new ArrayList<>();   // product, qty, before, after

if (orderId == null || orderId <= 0)
{
    resultMessage = "Invalid order ID.";
}
else
{
    String failureDetail = null;
    try (Connection con = getConnection())
    {
        con.setAutoCommit(false);
        con.setTransactionIsolation(Connection.TRANSACTION_SERIALIZABLE);
        try
        {
            try (PreparedStatement ps = con.prepareStatement(
                     "SELECT (SELECT COUNT(*) FROM ordersummary WHERE orderId = ?), "
                   + "(SELECT COUNT(*) FROM shipment WHERE orderId = ?), "
                   + "(SELECT warehouseName FROM warehouse WHERE warehouseId = ?)"))
            {
                ps.setInt(1, orderId);
                ps.setInt(2, orderId);
                ps.setInt(3, warehouseId);
                try (ResultSet rs = ps.executeQuery())
                {
                    rs.next();
                    if (rs.getInt(1) == 0) failureDetail = "Order #" + orderId + " does not exist.";
                    else if (rs.getInt(2) > 0) failureDetail = "Order #" + orderId + " has already been shipped.";
                    else if (rs.getString(3) == null) failureDetail = "Warehouse " + warehouseId + " does not exist.";
                }
            }
            if (failureDetail != null)
                throw new SQLException(failureDetail);

            List<Object[]> items = new ArrayList<>();   // productId, name, qty
            try (PreparedStatement ps = con.prepareStatement(
                     "SELECT op.productId, p.productName, op.quantity FROM orderproduct op "
                   + "JOIN product p ON p.productId = op.productId WHERE op.orderId = ?"))
            {
                ps.setInt(1, orderId);
                try (ResultSet rs = ps.executeQuery())
                {
                    while (rs.next())
                        items.add(new Object[] { rs.getInt(1), rs.getString(2), rs.getInt(3) });
                }
            }
            if (items.isEmpty())
            {
                failureDetail = "This order has no products to ship.";
                throw new SQLException(failureDetail);
            }

            try (PreparedStatement ps = con.prepareStatement(
                     "INSERT INTO shipment (shipmentDate, shipmentDesc, warehouseId, orderId) VALUES (GETDATE(), ?, ?, ?)"))
            {
                ps.setString(1, "Shipment for order #" + orderId);
                ps.setInt(2, warehouseId);
                ps.setInt(3, orderId);
                ps.executeUpdate();
            }

            try (PreparedStatement check = con.prepareStatement(
                     "SELECT quantity FROM productinventory WHERE productId = ? AND warehouseId = ?");
                 PreparedStatement update = con.prepareStatement(
                     "UPDATE productinventory SET quantity = quantity - ? WHERE productId = ? AND warehouseId = ? AND quantity >= ?"))
            {
                for (Object[] item : items)
                {
                    int productId = (Integer) item[0];
                    int qty = (Integer) item[2];
                    check.setInt(1, productId);
                    check.setInt(2, warehouseId);
                    Integer available = null;
                    try (ResultSet rs = check.executeQuery()) { if (rs.next()) available = rs.getInt(1); }
                    update.setInt(1, qty);
                    update.setInt(2, productId);
                    update.setInt(3, warehouseId);
                    update.setInt(4, qty);
                    if (available == null || update.executeUpdate() != 1)
                    {
                        failureDetail = available == null
                            ? item[1] + " (product #" + productId + ") has no inventory record in warehouse " + warehouseId + "."
                            : "Insufficient inventory for " + item[1] + " (product #" + productId + "): order needs "
                              + qty + ", warehouse " + warehouseId + " has " + available + ".";
                        throw new SQLException(failureDetail);
                    }
                    shippedLines.add(new String[] { (String) item[1], String.valueOf(qty), String.valueOf(available), String.valueOf(available - qty) });
                }
            }
            con.commit();
            shipped = true;
        }
        catch (SQLException ex)
        {
            con.rollback();
            throw ex;
        }
    }
    catch (SQLException ex)
    {
        if (failureDetail == null)
            log("Unable to ship order #" + orderId, ex);
    }
    resultMessage = shipped
        ? "Order #" + orderId + " was shipped successfully from warehouse " + warehouseId + "."
        : (failureDetail != null ? failureDetail : "Unable to process this shipment.") + " No inventory changes were committed.";
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | Shipment Processing</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<h1>Process Shipment</h1>
<%@ include file="/WEB-INF/includes/adminnav.jspf" %>
<div class="flash <%= shipped ? "flash-success" : "flash-error" %>"><%= escapeHtml(resultMessage) %></div>
<% if (shipped) { %>
<table class="data">
  <thead><tr><th>Product</th><th class="num">Quantity shipped</th><th class="num">Previous inventory</th><th class="num">New inventory</th></tr></thead>
  <tbody>
  <% for (String[] l : shippedLines) { %>
    <tr><td><%= escapeHtml(l[0]) %></td><td class="num"><%= l[1] %></td><td class="num"><%= l[2] %></td><td class="num"><%= l[3] %></td></tr>
  <% } %>
  </tbody>
</table>
<% } %>
<p style="margin-top:18px"><a class="btn" href="admin/listorder.jsp">Back to orders</a></p>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
