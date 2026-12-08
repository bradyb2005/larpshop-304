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
List<String[]> shippedLines = new ArrayList<>();   // product, qty, before ("" if not stocked), after, category
int shortCount = 0;                                // items the warehouse can't cover (all are listed when shipping fails)
String warehouseName = "warehouse " + warehouseId;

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
                    else warehouseName = rs.getString(3);
                }
            }
            if (failureDetail != null)
                throw new SQLException(failureDetail);

            List<Object[]> items = new ArrayList<>();   // productId, name, qty, category
            try (PreparedStatement ps = con.prepareStatement(
                     "SELECT op.productId, p.productName, op.quantity, c.categoryName FROM orderproduct op "
                   + "JOIN product p ON p.productId = op.productId LEFT JOIN category c ON c.categoryId = p.categoryId "
                   + "WHERE op.orderId = ?"))
            {
                ps.setInt(1, orderId);
                try (ResultSet rs = ps.executeQuery())
                {
                    while (rs.next())
                        items.add(new Object[] { rs.getInt(1), rs.getString(2), rs.getInt(3), rs.getString(4) });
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
                    // keep checking after a shortfall so every problem item can be listed at once
                    boolean ok = available != null && available >= qty && shortCount == 0 && update.executeUpdate() == 1;
                    if (!ok && (available == null || available < qty))
                        shortCount++;
                    shippedLines.add(new String[] { (String) item[1], String.valueOf(qty), available == null ? "" : String.valueOf(available),
                                                    available == null ? "" : String.valueOf(available - qty), (String) item[3] });
                }
                if (shortCount > 0)
                {
                    failureDetail = "Order #" + orderId + " can't ship from " + warehouseName;
                    throw new SQLException(failureDetail);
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
        ? "Order #" + orderId + " was shipped successfully from " + warehouseName + "."
        : (failureDetail != null ? failureDetail : "Unable to process this shipment.");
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
<div class="flash <%= shipped ? "flash-success" : "flash-error" %>">
  <strong class="flash-title"><%= escapeHtml(resultMessage) %></strong>
  <% if (!shipped && shortCount > 0) { %>
  <span class="flash-sub"><%= shortCount == 1 ? "1 item is" : shortCount + " items are" %> short there. Nothing was changed: pick another warehouse or restock first.</span>
  <% } else if (!shipped) { %>
  <span class="flash-sub">Nothing was changed.</span>
  <% } %>
</div>
<% if (!shipped && shortCount > 0) { %>
<table class="data" data-sortable>
  <thead><tr><th>Product</th><th class="num">Needed</th><th class="num">In stock there</th><th>Problem</th></tr></thead>
  <tbody>
  <% for (String[] l : shippedLines) {
       boolean missing = l[2].isEmpty();
       int need = Integer.parseInt(l[1]);
       int have = missing ? 0 : Integer.parseInt(l[2]); %>
    <tr><td data-sort="<%= escapeHtml(l[0]) %>"><span class="with-icon"><%= rowIcon(l[4]) %><%= escapeHtml(l[0]) %></span></td>
      <td class="num"><%= need %></td><td class="num"><%= missing ? "0" : l[2] %></td>
      <td data-sort="<%= missing ? 2 : have < need ? 1 : 0 %>"><% if (missing) { %><span class="pill-out">Not stocked</span><% } else if (have < need) { %><span class="pill-low">Short <%= need - have %></span><% } else { %><span class="muted">OK</span><% } %></td></tr>
  <% } %>
  </tbody>
</table>
<% } %>
<% if (shipped) { %>
<table class="data" data-sortable>
  <thead><tr><th>Product</th><th class="num">Quantity shipped</th><th class="num">Previous inventory</th><th class="num">New inventory</th></tr></thead>
  <tbody>
  <% for (String[] l : shippedLines) { %>
    <tr><td data-sort="<%= escapeHtml(l[0]) %>"><span class="with-icon"><%= rowIcon(l[4]) %><%= escapeHtml(l[0]) %></span></td><td class="num"><%= l[1] %></td><td class="num"><%= l[2] %></td><td class="num"><%= l[3] %></td></tr>
  <% } %>
  </tbody>
</table>
<% } %>
<p style="margin-top:18px"><a class="btn" href="admin/listorder.jsp">Back to orders</a><% if (!shipped && shortCount > 0) { %><a style="margin-left:8px" class="btn btn-outline" href="admin/inventory.jsp">Go to inventory</a><% } %></p>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
