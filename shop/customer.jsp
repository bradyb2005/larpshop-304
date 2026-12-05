<%@ page import="java.sql.*" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="auth.jsp" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="escape.jspf" %>
<!DOCTYPE html>
<html lang="en">
<head><meta charset="UTF-8"><title>Customer Information</title></head>
<body>
<h1>Customer Information</h1>
<%
String userName = (String) session.getAttribute("authenticatedUser");
String sql = "SELECT firstName, lastName, email, phonenum, address, city, "
    + "state, postalCode, country, userid FROM customer WHERE userid = ?";
boolean foundCustomer = false;
boolean lookupCompleted = false;
try (Connection con = getConnection();
     PreparedStatement ps = con.prepareStatement(sql))
{
    ps.setString(1, userName);
    try (ResultSet rs = ps.executeQuery())
    {
        if (rs.next())
        {
            foundCustomer = true;
            out.println("<table border=\"1\">");
            out.println("<tr><th>First Name</th><td>" + escapeHtml(rs.getString("firstName")) + "</td></tr>");
            out.println("<tr><th>Last Name</th><td>" + escapeHtml(rs.getString("lastName")) + "</td></tr>");
            out.println("<tr><th>Email</th><td>" + escapeHtml(rs.getString("email")) + "</td></tr>");
            out.println("<tr><th>Phone</th><td>" + escapeHtml(rs.getString("phonenum")) + "</td></tr>");
            out.println("<tr><th>Address</th><td>" + escapeHtml(rs.getString("address")) + "</td></tr>");
            out.println("<tr><th>City</th><td>" + escapeHtml(rs.getString("city")) + "</td></tr>");
            out.println("<tr><th>State/Province</th><td>" + escapeHtml(rs.getString("state")) + "</td></tr>");
            out.println("<tr><th>Postal Code</th><td>" + escapeHtml(rs.getString("postalCode")) + "</td></tr>");
            out.println("<tr><th>Country</th><td>" + escapeHtml(rs.getString("country")) + "</td></tr>");
            out.println("<tr><th>User ID</th><td>" + escapeHtml(rs.getString("userid")) + "</td></tr>");
            out.println("</table>");
        }
        lookupCompleted = true;
    }
}
catch (SQLException ex)
{
    log("Unable to retrieve customer information", ex);
    out.println("<p>Unable to retrieve your customer information. Please try again later.</p>");
}
if (lookupCompleted && !foundCustomer)
    out.println("<p>No customer information was found for this account.</p>");
%>
<p><a href="index.jsp">Main Page</a></p>
</body>
</html>
