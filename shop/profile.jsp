<%@ page import="java.sql.*, java.text.NumberFormat" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="escape.jspf" %>
<!DOCTYPE html>
<html>
<head>
    <title>My Profile - Brady and Harrison's Grocery</title>
</head>
<body>
    <h1>My Profile</h1>
    <p>Welcome back, <strong><%= userName %></strong>!</p>

    <p>
        <a href="listprod.jsp">Make a New Order</a> |
        <a href="logout.jsp">Log Out</a> |
        <a href="index.jsp">Home</a>
    </p>

<%
    try (Connection con = DriverManager.getConnection(url, dbUser, dbPass)) {
        // 2. Fetch customer info & points
        String custSql = "SELECT customerId, firstName, lastName, email, points FROM customer WHERE userid = ?";
        int customerId = -1;
        int points = 0;
        String fullName = userName;

        try (PreparedStatement ps = con.prepareStatement(custSql)) {
            ps.setString(1, userName);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    customerId = rs.getInt("customerId");
                    fullName = rs.getString("firstName") + " " + rs.getString("lastName");
                    points = rs.getInt("points");
                }
            }
        }
%>
    <h2>Account Summary</h2>
    <p><strong>Name:</strong> <%= fullName %></p>
    <p><strong>Points Earned:</strong> <%= points %> pts</p>

    <h2>Purchase History</h2>
    <table border="1" cellpadding="6" cellspacing="0">
        <tr>
            <th>Order ID</th>
            <th>Date</th>
            <th>Items</th>
            <th>Total</th>
        </tr>
<%
        // 3. Fetch orders for this customer
        String orderSql =
            "SELECT orderId, orderDate, totalAmount " +
            "FROM ordersummary WHERE customerId = ? ORDER BY orderDate DESC";

        try (PreparedStatement orderPs = con.prepareStatement(orderSql)) {
            orderPs.setInt(1, customerId);
            try (ResultSet orderRs = orderPs.executeQuery()) {
                boolean hasOrders = false;
                while (orderRs.next()) {
                    hasOrders = true;
                    int orderId = orderRs.getInt("orderId");
                    Timestamp orderDate = orderRs.getTimestamp("orderDate");
                    double total = orderRs.getDouble("totalAmount");
%>
        <tr>
            <td><%= orderId %></td>
            <td><%= orderDate %></td>
            <td>
<%
                    // 4. Fetch products in each order
                    String itemSql =
                        "SELECT p.productName, op.quantity, op.price " +
                        "FROM orderproduct op JOIN product p ON op.productId = p.productId " +
                        "WHERE op.orderId = ?";
                    try (PreparedStatement itemPs = con.prepareStatement(itemSql)) {
                        itemPs.setInt(1, orderId);
                        try (ResultSet itemRs = itemPs.executeQuery()) {
                            while (itemRs.next()) {
%>
                <%= itemRs.getString("productName") %> (x<%= itemRs.getInt("quantity") %> - <%= currFormat.format(itemRs.getDouble("price")) %>)<br>
<%
                            }
                        }
                    }
%>
            </td>
            <td><%= currFormat.format(total) %></td>
        </tr>
<%
                }
                if (!hasOrders) {
%>
        <tr><td colspan="4">You have not placed any orders yet.</td></tr>
<%
                }
            }
        }
    } catch (SQLException e) {
        out.println("<p>Database error: " + e.getMessage() + "</p>");
    }
%>
    </table>
</body>
</html>

<!--<h2 align="center"><a href="profile.jsp">View Profile</a></h2>-->