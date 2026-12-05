<%@ page import="java.sql.*,java.math.BigDecimal,java.text.NumberFormat,java.util.Locale" %>
<%@ page import="java.io.InputStream,java.net.URLEncoder,java.nio.charset.StandardCharsets" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ include file="jdbc.jsp" %>
<%@ include file="escape.jspf" %>
<!DOCTYPE html>
<html lang="en">
<head><meta charset="UTF-8"><title>LarpShop | Product Details</title></head>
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
    // Column order matches read order below; productImage (a stream) must be read last.
    String sql = "SELECT p.productName, p.productPrice, p.productDesc, p.productImageURL, "
        + "c.categoryName, p.believability, p.productImage "
        + "FROM product p LEFT JOIN category c ON c.categoryId = p.categoryId WHERE p.productId = ?";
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
                String categoryName = rs.getString("categoryName");
                int believability = rs.getInt("believability");
                boolean hasBelievability = !rs.wasNull();
                String displayName = productName == null ? "" : productName;
                boolean hasDatabaseImage;
                try (InputStream image = rs.getBinaryStream("productImage"))
                {
                    hasDatabaseImage = image != null;
                }

                out.println("<h3>" + escapeHtml(displayName) + "</h3>");
                if (categoryName != null)
                    out.println("<p>Category: " + escapeHtml(categoryName) + "</p>");
                if (hasBelievability)
                    out.println("<p>Believability: <strong>" + believability + "%</strong></p>");
                if (productPrice != null)
                    out.println("<p>Price: " + NumberFormat.getCurrencyInstance(Locale.CANADA)
                        .format(productPrice) + "</p>");
                else
                    out.println("<p>Price unavailable.</p>");
                if (productDesc != null && !productDesc.isBlank())
                    out.println("<p>" + escapeHtml(productDesc) + "</p>");
                // Only show the image if the file exists in shop/img/; otherwise show a placeholder.
                String imagePath = (imageUrl == null || imageUrl.isBlank()) ? null : application.getRealPath("/" + imageUrl);
                boolean imageExists = imagePath != null && new java.io.File(imagePath).isFile();
                if (!imageExists && !hasDatabaseImage)
                    out.println("<p><em>Product photo coming soon.</em></p>");
                if (imageExists)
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
