<%@ page import="java.sql.*,java.math.BigDecimal,java.text.NumberFormat,java.util.Locale" %>
<%@ page import="java.io.InputStream,java.net.URLEncoder,java.nio.charset.StandardCharsets" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="escape.jspf" %>
<!DOCTYPE html>
<html lang="en">
<head><meta charset="UTF-8"><title>Product Details</title></head>
<body>
<%@ include file="header.jsp" %>
<h2>Product Details</h2>
<%
String productIdText = request.getParameter("id");
int productId = 0;
try
{
    productId = Integer.parseInt(productIdText == null ? "" : productIdText.trim());
    if (productId <= 0)
        throw new NumberFormatException();
}
catch (NumberFormatException ex)
{
    out.println("<p>Invalid product ID.</p>");
}

if (productId > 0)
{
    String sql = "SELECT productName, productPrice, productDesc, productImageURL, productImage "
        + "FROM product WHERE productId = ?";
    try (Connection con = getConnection();
         PreparedStatement ps = con.prepareStatement(sql))
    {
        ps.setInt(1, productId);
        try (ResultSet rs = ps.executeQuery())
        {
            if (!rs.next())
            {
                out.println("<p>Product not found.</p>");
            }
            else
            {
                String productName = rs.getString("productName");
                BigDecimal productPrice = rs.getBigDecimal("productPrice");
                String productDesc = rs.getString("productDesc");
                String imageUrl = rs.getString("productImageURL");
                String displayName = productName == null ? "" : productName;
                boolean hasDatabaseImage;
                try (InputStream image = rs.getBinaryStream("productImage"))
                {
                    hasDatabaseImage = image != null;
                }

                out.println("<h3>" + escapeHtml(displayName) + "</h3>");
                if (productPrice != null)
                    out.println("<p>Price: " + NumberFormat.getCurrencyInstance(Locale.CANADA)
                        .format(productPrice) + "</p>");
                else
                    out.println("<p>Price unavailable.</p>");
                if (productDesc != null && !productDesc.isBlank())
                    out.println("<p>" + escapeHtml(productDesc) + "</p>");
                if (imageUrl != null && !imageUrl.isBlank())
                    out.println("<p><img src=\"" + escapeHtml(imageUrl)
                        + "\" alt=\"" + escapeHtml(displayName) + "\" style=\"max-width:400px\"></p>");
                if (hasDatabaseImage)
                    out.println("<p><img src=\"displayImage.jsp?id=" + productId
                        + "\" alt=\"" + escapeHtml(displayName)
                        + " (database image)\" style=\"max-width:400px\"></p>");

                if (productPrice != null)
                {
                    String addCartUrl = "addcart.jsp?id=" + productId
                        + "&name=" + URLEncoder.encode(displayName, StandardCharsets.UTF_8)
                        + "&price=" + URLEncoder.encode(productPrice.toPlainString(), StandardCharsets.UTF_8);
                    out.println("<p><a href=\"" + escapeHtml(addCartUrl) + "\">Add to Cart</a></p>");
                }
            }
        }
    }
    catch (SQLException ex)
    {
        log("Unable to retrieve product details", ex);
        out.println("<p>Unable to retrieve this product. Please try again later.</p>");
    }
}
%>
<p><a href="listprod.jsp">Continue Shopping</a> |
   <a href="index.jsp">Main Page</a></p>
</body>
</html>
