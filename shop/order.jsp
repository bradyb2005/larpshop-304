<%@ page import="java.sql.*" %>
<%@ page import="java.text.NumberFormat" %>
<%@ page import="java.util.HashMap" %>
<%@ page import="java.util.Iterator" %>
<%@ page import="java.util.ArrayList" %>
<%@ page import="java.util.Map" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ include file="jdbc.jsp" %>
<%!
private String escapeHtml(Object value)
{
    if (value == null)
        return "";
    return value.toString()
        .replace("&", "&amp;")
        .replace("<", "&lt;")
        .replace(">", "&gt;")
        .replace("\"", "&quot;")
        .replace("'", "&#39;");
}
%>
<!DOCTYPE html>
<html>
<head>
<title>Brady and Harrison's Grocery Order Processing</title>
</head>
<body>

<%
String custId = request.getParameter("customerId");
@SuppressWarnings({"unchecked"})
HashMap<String, ArrayList<Object>> productList = (HashMap<String, ArrayList<Object>>) session.getAttribute("productList");

if (productList == null || productList.isEmpty())
{
    out.println("<h1>Your shopping cart is empty!</h1>");
}
else
{
    int customerId;
    try
    {
        customerId = Integer.parseInt(custId == null ? "" : custId.trim());
    }
    catch (NumberFormatException ex)
    {
        out.println("<h1>Invalid customer ID.</h1>");
        return;
    }

    NumberFormat currFormat = NumberFormat.getCurrencyInstance();
    Connection con = null;
    boolean completed = false;

    try
    {
        con = getConnection();
        con.setAutoCommit(false);

        try (PreparedStatement customerStmt =
                 con.prepareStatement("SELECT customerId FROM customer WHERE customerId = ?"))
        {
            customerStmt.setInt(1, customerId);
            try (ResultSet customerResult = customerStmt.executeQuery())
            {
                if (!customerResult.next())
                {
                    out.println("<h1>Invalid customer ID.</h1>");
                    con.rollback();
                    return;
                }
            }
        }

        int orderId;
        try (PreparedStatement orderStmt = con.prepareStatement(
                 "INSERT INTO ordersummary (orderDate, totalAmount, customerId) "
               + "VALUES (GETDATE(), 0, ?)",
                 Statement.RETURN_GENERATED_KEYS))
        {
            orderStmt.setInt(1, customerId);
            orderStmt.executeUpdate();

            try (ResultSet keys = orderStmt.getGeneratedKeys())
            {
                if (!keys.next())
                    throw new SQLException("Unable to obtain generated order ID.");
                orderId = keys.getInt(1);
            }
        }

        java.math.BigDecimal total = java.math.BigDecimal.ZERO;
        try (PreparedStatement itemStmt = con.prepareStatement(
                 "INSERT INTO orderproduct (orderId, productId, quantity, price) "
               + "VALUES (?, ?, ?, ?)"))
        {
            Iterator<Map.Entry<String, ArrayList<Object>>> iterator =
                productList.entrySet().iterator();

            while (iterator.hasNext())
            {
                ArrayList<Object> product = iterator.next().getValue();
                int productId = Integer.parseInt(product.get(0).toString());
                String name = product.get(1).toString();
                java.math.BigDecimal price =
                    new java.math.BigDecimal(product.get(2).toString()).setScale(2,
                        java.math.RoundingMode.HALF_UP);
                int quantity = ((Integer) product.get(3)).intValue();

                if (quantity <= 0)
                    throw new SQLException("Invalid quantity for product " + name);

                itemStmt.setInt(1, orderId);
                itemStmt.setInt(2, productId);
                itemStmt.setInt(3, quantity);
                itemStmt.setBigDecimal(4, price);
                itemStmt.executeUpdate();

                total = total.add(price.multiply(new java.math.BigDecimal(quantity)));
            }
        }

        try (PreparedStatement totalStmt = con.prepareStatement(
                 "UPDATE ordersummary SET totalAmount = ? WHERE orderId = ?"))
        {
            totalStmt.setBigDecimal(1, total);
            totalStmt.setInt(2, orderId);
            totalStmt.executeUpdate();
        }

        con.commit();
        completed = true;

        out.println("<h1>Order #" + orderId + " completed.</h1>");
        out.println("<table border=\"1\">");
        out.println("<tr><th>Product</th><th>Quantity</th><th>Price</th><th>Subtotal</th></tr>");

        for (ArrayList<Object> product : productList.values())
        {
            String name = product.get(1).toString();
            java.math.BigDecimal price =
                new java.math.BigDecimal(product.get(2).toString());
            int quantity = ((Integer) product.get(3)).intValue();
            java.math.BigDecimal subtotal =
                price.multiply(new java.math.BigDecimal(quantity));

            out.println("<tr>");
            out.println("<td>" + escapeHtml(name) + "</td>");
            out.println("<td>" + quantity + "</td>");
            out.println("<td>" + currFormat.format(price) + "</td>");
            out.println("<td>" + currFormat.format(subtotal) + "</td>");
            out.println("</tr>");
        }
        out.println("<tr><td colspan=\"3\"><strong>Order Total</strong></td>");
        out.println("<td>" + currFormat.format(total) + "</td></tr>");
        out.println("</table>");

        session.removeAttribute("productList");
    }
    catch (SQLException ex)
    {
        if (con != null)
        {
            try
            {
                con.rollback();
            }
            catch (SQLException rollbackEx)
            {
                log("Unable to roll back order", rollbackEx);
            }
        }
        out.println("<h1>Unable to place order.</h1>");
        log("Unable to place order", ex);
    }
    catch (NumberFormatException ex)
    {
        if (con != null)
        {
            try
            {
                con.rollback();
            }
            catch (SQLException rollbackEx)
            {
                log("Unable to roll back order", rollbackEx);
            }
        }
        out.println("<h1>Invalid cart data.</h1>");
    }
    finally
    {
        if (con != null)
        {
            try
            {
                con.close();
            }
            catch (SQLException ex)
            {
                log("Unable to close order connection", ex);
            }
        }
    }
}
%>
</BODY>
</HTML>

