<%@ page import="java.sql.*,java.net.URLEncoder" %>
<%@ page import="java.text.NumberFormat" %>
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
<title>LarpShop | Products</title>
</head>
<body>
<%@ include file="header.jsp" %>

<h1>Search for the products you want to buy:</h1>

<form method="get" action="listprod.jsp">
<input type="text" name="productName" size="50">
<input type="submit" value="Submit"><input type="reset" value="Reset"> (Leave blank for all products)
</form>

<% // Get product name to search for
String name = request.getParameter("productName");
if (name == null)
    name = "";

NumberFormat currFormat = NumberFormat.getCurrencyInstance();
String sql = "SELECT p.productId, p.productName, p.productPrice, p.believability, c.categoryName "
    + "FROM product p LEFT JOIN category c ON c.categoryId = p.categoryId "
    + (name.trim().isEmpty() ? "" : "WHERE p.productName LIKE ? ")
    + "ORDER BY p.productName";

try (Connection con = getConnection();
     PreparedStatement pstmt = con.prepareStatement(sql))
{
    if (!name.trim().isEmpty())
        pstmt.setString(1, "%" + name.trim() + "%");

    try (ResultSet rs = pstmt.executeQuery())
    {
        out.println("<table border=\"1\">");
        out.println("<tr><th>Product</th><th>Category</th><th>Believability</th><th>Price</th><th></th></tr>");

        while (rs.next())
        {
            int productId = rs.getInt("productId");
            String productName = rs.getString("productName");
            java.math.BigDecimal productPrice = rs.getBigDecimal("productPrice");

            String cartUrl = "addcart.jsp?id=" + productId
                + "&name=" + URLEncoder.encode(productName, "UTF-8")
                + "&price=" + URLEncoder.encode(productPrice.toPlainString(), "UTF-8");
            String productUrl = "product.jsp?id=" + productId;

            out.println("<tr>");
            out.println("<td><a href=\"" + escapeHtml(productUrl) + "\">"
                + escapeHtml(productName) + "</a></td>");
            out.println("<td>" + escapeHtml(rs.getString("categoryName")) + "</td>");
            int believability = rs.getInt("believability");
            out.println("<td>" + (rs.wasNull() ? "" : believability + "%") + "</td>");
            out.println("<td>" + currFormat.format(productPrice) + "</td>");
            out.println("<td><a href=\"" + escapeHtml(cartUrl) + "\">Add to Cart</a></td>");
            out.println("</tr>");
        }
        out.println("</table>");
    }
}
catch (SQLException ex)
{
    out.println("<p>Unable to retrieve products.</p>");
    log("Unable to retrieve products", ex);
}
%>

<p><a href="index.jsp">Main Page</a></p>
</body>
</html>