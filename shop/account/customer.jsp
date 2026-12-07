<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/auth.jspf" %>
<%
int customerId = sessionCustomerId(session);

String[][] labels = { {"firstName", "First Name"}, {"lastName", "Last Name"}, {"email", "Email"}, {"phonenum", "Phone"},
    {"address", "Address"}, {"city", "City"}, {"state", "State/Province"}, {"postalCode", "Postal Code"},
    {"country", "Country"}, {"userid", "User ID"} };
Map<String, String> info = new HashMap<>();
int orderCount = 0;
BigDecimal spent = BigDecimal.ZERO;
String error = null;
try (Connection con = getConnection())
{
    try (PreparedStatement ps = con.prepareStatement("SELECT * FROM customer WHERE customerId = ?"))
    {
        ps.setInt(1, customerId);
        try (ResultSet rs = ps.executeQuery())
        {
            if (rs.next())
                for (String[] l : labels)
                    info.put(l[0], rs.getString(l[0]));
        }
    }
    try (PreparedStatement ps = con.prepareStatement(
             "SELECT COUNT(*), COALESCE(SUM(totalAmount), 0) FROM ordersummary WHERE customerId = ?"))
    {
        ps.setInt(1, customerId);
        try (ResultSet rs = ps.executeQuery()) { rs.next(); orderCount = rs.getInt(1); spent = rs.getBigDecimal(2); }
    }
}
catch (SQLException ex)
{
    log("Unable to retrieve customer information", ex);
    error = "Unable to retrieve your customer information. Please try again later.";
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | My Account</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<h1>Customer Information</h1>
<% if (error != null) { %><div class="flash flash-error"><%= escapeHtml(error) %></div><% } else { %>
<div class="kpis">
  <div class="kpi"><div class="kpi-label">Orders placed</div><div class="kpi-value"><%= orderCount %></div></div>
  <div class="kpi"><div class="kpi-label">Total spent</div><div class="kpi-value"><%= money(spent) %></div></div>
  <div class="kpi"><div class="kpi-label">Items in cart</div><div class="kpi-value"><%= cartCount(session) %></div></div>
</div>
<div class="panel">
  <h2 style="margin-top:0">Your details</h2>
  <table class="data" style="box-shadow:none">
    <% for (String[] l : labels) { %><tr><th><%= l[1] %></th><td><%= escapeHtml(info.get(l[0])) %></td></tr><% } %>
  </table>
  <p><a class="btn" href="account/editaccount.jsp">Edit details or password</a>
     <a class="btn btn-outline" href="account/profile.jsp">Order history</a></p>
</div>
<% } %>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
