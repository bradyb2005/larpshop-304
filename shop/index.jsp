<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | Look Rich. Spend Less.</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>

<section class="hero">
  <div>
    <h1>Look rich. Spend <span>less</span>.<br>Larp like a pro today.</h1>
    <p>Fake phones, fake watches, fake degrees. Everything here looks like the real thing until someone picks it up.</p>
    <p><a class="btn btn-gold" href="products/listprod.jsp">Begin Shopping</a>
       <% if (session.getAttribute("authenticatedUser") == null) { %>
       <a class="btn btn-outline" style="color:#fff;border-color:#666" href="account/register.jsp">Create an account</a>
       <% } %></p>
  </div>
  <img src="img/logos/larpshop-logo-dark.svg" alt="LarpShop: Luxury Decoys &amp; Flex Props">
</section>

<%
Integer homeCustomerId = sessionCustomerId(session);
String recommended = "";
boolean personalized = false;
StringBuilder categoryTiles = new StringBuilder();
try (Connection con = getConnection())
{
    try (PreparedStatement ps = con.prepareStatement(
             "SELECT c.categoryId, c.categoryName, COUNT(p.productId) AS n FROM category c "
           + "LEFT JOIN product p ON p.categoryId = c.categoryId GROUP BY c.categoryId, c.categoryName ORDER BY c.categoryName");
         ResultSet rs = ps.executeQuery())
    {
        while (rs.next())
            categoryTiles.append("<a class=\"cat-tile\" href=\"products/listprod.jsp?category=").append(rs.getInt("categoryId"))
                .append("\"><span class=\"cat-name\">").append(categoryTitle(rs.getString("categoryName")))
                .append(categoryIcon(rs.getString("categoryName"))).append("</span>")
                .append("<small>").append(rs.getInt("n")).append(" products</small></a>");
    }
    if (homeCustomerId != null)
    {
        // Only call it personalized if the customer has any history to base it on.
        try (PreparedStatement ps = con.prepareStatement(
                 "SELECT (SELECT COUNT(*) FROM ordersummary WHERE customerId = ?) + "
               + "(SELECT COUNT(*) FROM cartitem WHERE customerId = ?) + (SELECT COUNT(*) FROM review WHERE customerId = ?)"))
        {
            ps.setInt(1, homeCustomerId); ps.setInt(2, homeCustomerId); ps.setInt(3, homeCustomerId);
            try (ResultSet rs = ps.executeQuery()) { personalized = rs.next() && rs.getInt(1) > 0; }
        }
    }
    recommended = recommendationsFor(con, personalized ? homeCustomerId : null, 8, sessionIsAdmin(session));
}
catch (SQLException ex)
{
    log("Unable to load home page data", ex);
    out.println("<div class=\"flash flash-error\">The store database is unavailable right now.</div>");
}
%>

<h2>Shop by category</h2>
<div class="cat-tiles"><%= categoryTiles %></div>

<div class="section-head">
  <h2><%= personalized ? "Recommended for you" : "Best sellers" %></h2>
  <a href="products/listprod.jsp?sort=popular">See all &rarr;</a>
</div>
<% if (personalized) { %>
<p class="muted">Picked from the categories you buy, save to your cart and rate highly, leaving out things you already own.</p>
<% } %>
<div class="grid"><%= recommended %></div>

<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
