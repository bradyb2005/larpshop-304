<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/auth.jspf" %>
<%
int customerId = sessionCustomerId(session);
if ("POST".equalsIgnoreCase(request.getMethod()) && "deleteCard".equals(param(request, "action")))
{
    Integer cardId = parseIntOrNull(param(request, "paymentMethodId"));
    try (Connection con = getConnection();
         PreparedStatement ps = con.prepareStatement("DELETE FROM paymentmethod WHERE paymentMethodId = ? AND customerId = ?"))
    {
        ps.setInt(1, cardId == null ? -1 : cardId);
        ps.setInt(2, customerId);
        boolean removed = ps.executeUpdate() == 1;
        flash(session, removed ? "success" : "error", removed ? "Card removed." : "That card could not be found.");
    }
    catch (SQLException ex)
    {
        log("Unable to delete card", ex);
        flash(session, "error", "Unable to remove that card.");
    }
    redirect(request, response, "account/customer.jsp");
    return;
}

String[][] labels = { {"firstName", "First Name"}, {"lastName", "Last Name"}, {"email", "Email"}, {"phonenum", "Phone"},
    {"address", "Address"}, {"city", "City"}, {"state", "State/Province"}, {"postalCode", "Postal Code"},
    {"country", "Country"}, {"userid", "User ID"} };
Map<String, String> info = new HashMap<>();
List<String[]> cards = new ArrayList<>();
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
    try (PreparedStatement ps = con.prepareStatement(
             "SELECT paymentMethodId, paymentType, paymentNumber, paymentExpiryDate FROM paymentmethod WHERE customerId = ? ORDER BY paymentMethodId"))
    {
        ps.setInt(1, customerId);
        try (ResultSet rs = ps.executeQuery())
        {
            java.text.SimpleDateFormat df = new java.text.SimpleDateFormat("MM/yyyy");
            while (rs.next())
                cards.add(new String[] { String.valueOf(rs.getInt(1)), rs.getString(2) + " " + rs.getString(3),
                    rs.getDate(4) == null ? "" : df.format(rs.getDate(4)) });
        }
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
<div class="product-layout">
  <div class="panel">
    <h2 style="margin-top:0">Your details</h2>
    <table class="data" style="box-shadow:none">
      <% for (String[] l : labels) { %><tr><th><%= l[1] %></th><td><%= escapeHtml(info.get(l[0])) %></td></tr><% } %>
    </table>
    <p><a class="btn" href="account/editaccount.jsp">Edit details or password</a>
       <a class="btn btn-outline" href="account/profile.jsp">Order history</a></p>
  </div>
  <div class="panel">
    <h2 style="margin-top:0">Saved cards</h2>
    <% if (cards.isEmpty()) { %><p class="muted">No saved cards. You can save one at checkout.</p><% } %>
    <% for (String[] c : cards) { %>
      <div class="radio-card" style="justify-content:space-between;cursor:default">
        <span><%= escapeHtml(c[1]) %> <small class="muted">exp <%= c[2] %></small></span>
        <form method="post" action="account/customer.jsp" class="inline-form" data-confirm="Remove this card?">
          <input type="hidden" name="action" value="deleteCard">
          <input type="hidden" name="paymentMethodId" value="<%= c[0] %>">
          <button class="link-btn" type="submit">Remove</button>
        </form>
      </div>
    <% } %>
  </div>
</div>
<% } %>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
