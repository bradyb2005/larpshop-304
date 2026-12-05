<%@ page import="java.sql.*,java.math.BigDecimal,java.text.NumberFormat,java.util.Locale" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="escape.jspf" %>
<%@ include file="auth.jsp" %>
<!DOCTYPE html>
<html lang="en">
<head><meta charset="UTF-8"><title>Administrator Sales Report By Day</title></head>
<body>
<h1>Administrator Sales Report By Day</h1>
<%
NumberFormat currency = NumberFormat.getCurrencyInstance(Locale.CANADA);
String sql = "SELECT CAST(orderDate AS DATE) AS salesDate, SUM(totalAmount) AS dailySales "
    + "FROM ordersummary GROUP BY CAST(orderDate AS DATE) "
    + "ORDER BY CAST(orderDate AS DATE)";
boolean foundSales = false;
try (Connection con = getConnection();
     PreparedStatement ps = con.prepareStatement(sql);
     ResultSet rs = ps.executeQuery())
{
    out.println("<table border=\"1\"><tr><th>Date</th><th>Total Sales</th></tr>");
    while (rs.next())
    {
        foundSales = true;
        out.println("<tr><td>" + escapeHtml(rs.getDate("salesDate"))
            + "</td><td>" + currency.format(rs.getBigDecimal("dailySales"))
            + "</td></tr>");
    }
    out.println("</table>");
    if (!foundSales)
        out.println("<p>No sales have been recorded.</p>");
}
catch (SQLException ex)
{
    log("Unable to retrieve daily sales report", ex);
    out.println("<p>Unable to retrieve the sales report. Please try again later.</p>");
}
%>
<p><a href="index.jsp">Main Page</a></p>
</body>
</html>
