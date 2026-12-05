<%@ page import="java.sql.*,java.util.ArrayList,java.util.List" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="escape.jspf" %>
<!DOCTYPE html>
<html lang="en">
<head><meta charset="UTF-8"><title>Shipment Processing</title></head>
<body>
<%@ include file="header.jsp" %>
<h2>Process Shipment</h2>
<%
String orderIdText = request.getParameter("orderId");
int orderId = 0;
try
{
    orderId = Integer.parseInt(orderIdText == null ? "" : orderIdText.trim());
    if (orderId <= 0)
        throw new NumberFormatException();
}
catch (NumberFormatException ex)
{
    out.println("<p>Invalid order ID.</p>");
}

if (orderId > 0)
{
    class OrderedProduct
    {
        final int productId;
        final int quantity;

        OrderedProduct(int productId, int quantity)
        {
            this.productId = productId;
            this.quantity = quantity;
        }
    }

    String resultMessage = null;
    boolean shipped = false;
    boolean transactionStarted = false;
    boolean rollbackConfirmed = false;
    String failureDetail = null;
    try (Connection con = getConnection())
    {
        con.setAutoCommit(false);
        transactionStarted = true;
        try
        {
            try (PreparedStatement orderStmt =
                     con.prepareStatement("SELECT 1 FROM ordersummary WHERE orderId = ?"))
            {
                orderStmt.setInt(1, orderId);
                try (ResultSet order = orderStmt.executeQuery())
                {
                    if (!order.next())
                    {
                        failureDetail = "Order #" + orderId + " does not exist.";
                        throw new SQLException(failureDetail);
                    }
                }
            }

            List<OrderedProduct> products = new ArrayList<>();
            try (PreparedStatement itemsStmt =
                     con.prepareStatement("SELECT productId, quantity FROM orderproduct WHERE orderId = ?"))
            {
                itemsStmt.setInt(1, orderId);
                try (ResultSet items = itemsStmt.executeQuery())
                {
                    while (items.next())
                    {
                        int quantity = items.getInt("quantity");
                        if (quantity <= 0)
                        {
                            failureDetail = "Order contains an invalid product quantity.";
                            throw new SQLException(failureDetail);
                        }
                        products.add(new OrderedProduct(items.getInt("productId"), quantity));
                    }
                }
            }
            if (products.isEmpty())
            {
                failureDetail = "This order has no products to ship.";
                throw new SQLException(failureDetail);
            }

            try (PreparedStatement shipmentStmt = con.prepareStatement(
                     "INSERT INTO shipment (shipmentDate, shipmentDesc, warehouseId) "
                     + "VALUES (GETDATE(), ?, 1)"))
            {
                shipmentStmt.setString(1, "Shipment for order #" + orderId);
                shipmentStmt.executeUpdate();
            }

            String inventoryUpdate = "UPDATE productinventory "
                + "SET quantity = quantity - ? "
                + "WHERE productId = ? AND warehouseId = 1 AND quantity >= ?";
            try (PreparedStatement updateInventory = con.prepareStatement(inventoryUpdate))
            {
                for (OrderedProduct product : products)
                {
                    updateInventory.setInt(1, product.quantity);
                    updateInventory.setInt(2, product.productId);
                    updateInventory.setInt(3, product.quantity);
                    if (updateInventory.executeUpdate() != 1)
                    {
                        int available = 0;
                        boolean inventoryRowExists = false;
                        try (PreparedStatement inventoryStmt = con.prepareStatement(
                                 "SELECT quantity FROM productinventory "
                                 + "WHERE productId = ? AND warehouseId = 1"))
                        {
                            inventoryStmt.setInt(1, product.productId);
                            try (ResultSet inventory = inventoryStmt.executeQuery())
                            {
                                if (inventory.next())
                                {
                                    inventoryRowExists = true;
                                    available = inventory.getInt("quantity");
                                }
                            }
                        }
                        String detail = inventoryRowExists
                            ? "Insufficient inventory for product #" + product.productId
                                + ": order needs " + product.quantity + ", warehouse 1 has " + available + "."
                            : "Product #" + product.productId + " has no inventory record in warehouse 1.";
                        failureDetail = detail;
                        throw new SQLException(detail);
                    }
                }
            }

            con.commit();
            shipped = true;
            resultMessage = "Order #" + orderId + " was shipped successfully from warehouse 1.";
        }
        catch (SQLException ex)
        {
            try
            {
                con.rollback();
                rollbackConfirmed = true;
            }
            catch (SQLException rollbackError)
            {
                ex.addSuppressed(rollbackError);
            }
            throw ex;
        }
    }
    catch (SQLException ex)
    {
        log("Unable to ship order #" + orderId, ex);
        if (transactionStarted && !rollbackConfirmed)
            resultMessage = "Shipment failed and rollback could not be confirmed. Verify inventory before retrying.";
        else if (failureDetail != null)
            resultMessage = failureDetail + " No inventory changes were committed.";
        else
            resultMessage = "Unable to process this shipment. No inventory changes were committed.";
    }

    out.println("<p class=\"" + (shipped ? "success" : "error") + "\">"
        + escapeHtml(resultMessage) + "</p>");
}
%>
<p><a href="index.jsp">Main Page</a></p>
</body>
</html>
