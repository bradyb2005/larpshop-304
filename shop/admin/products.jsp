<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/adminauth.jspf" %>
<%
// Product management list: search, edit and delete products.
String adminPage = "products";
if ("POST".equalsIgnoreCase(request.getMethod()) && "delete".equals(param(request, "action")))
{
    Integer productId = parseIntOrNull(param(request, "productId"));
    String problem = null, name = null;
    try (Connection con = getConnection())
    {
        con.setAutoCommit(false);
        try
        {
            try (PreparedStatement ps = con.prepareStatement(
                     "SELECT productName, (SELECT COUNT(*) FROM orderproduct WHERE productId = p.productId) FROM product p WHERE productId = ?"))
            {
                ps.setInt(1, productId == null ? -1 : productId);
                try (ResultSet rs = ps.executeQuery())
                {
                    if (!rs.next()) problem = "That product no longer exists.";
                    else
                    {
                        name = rs.getString(1);
                        if (rs.getInt(2) > 0)
                            problem = name + " appears in " + rs.getInt(2) + " past order(s), so it cannot be deleted "
                                + "without losing order history. Edit it instead, or set its stock to 0.";
                    }
                }
            }
            if (problem == null)
            {
                // Reviews and saved carts cascade; inventory and old incart rows must go first.
                for (String sql : new String[] { "DELETE FROM productinventory WHERE productId = ?",
                                                 "DELETE FROM incart WHERE productId = ?",
                                                 "DELETE FROM product WHERE productId = ?" })
                {
                    try (PreparedStatement ps = con.prepareStatement(sql))
                    {
                        ps.setInt(1, productId);
                        ps.executeUpdate();
                    }
                }
                con.commit();
                getCart(session).remove(String.valueOf(productId));
            }
            else
                con.rollback();
        }
        catch (SQLException ex)
        {
            con.rollback();
            throw ex;
        }
    }
    catch (SQLException ex)
    {
        log("Unable to delete product", ex);
        problem = "Unable to delete that product.";
    }
    flash(session, problem == null ? "success" : "error", problem == null ? "Deleted " + name + "." : problem);
    redirect(request, response, "admin/products.jsp");
    return;
}

String q = param(request, "q");
List<Object[]> rows = new ArrayList<>();
String error = null;
String sql = "SELECT p.productId, p.productName, c.categoryName, p.productPrice, p.believability, p.productImageURL, "
    + "COALESCE((SELECT SUM(quantity) FROM productinventory WHERE productId = p.productId), 0) AS stock, "
    + "(SELECT COUNT(*) FROM orderproduct WHERE productId = p.productId) AS orderLines "
    + "FROM product p LEFT JOIN category c ON c.categoryId = p.categoryId "
    + (q.isEmpty() ? "" : "WHERE p.productName LIKE ? ") + "ORDER BY p.productId";
try (Connection con = getConnection(); PreparedStatement ps = con.prepareStatement(sql))
{
    if (!q.isEmpty())
        ps.setString(1, "%" + q.replace("[", "[[]").replace("%", "[%]").replace("_", "[_]") + "%");
    try (ResultSet rs = ps.executeQuery())
    {
        while (rs.next())
        {
            int b = rs.getInt("believability");
            rows.add(new Object[] { rs.getInt("productId"), rs.getString("productName"), rs.getString("categoryName"),
                rs.getBigDecimal("productPrice"), rs.wasNull() ? null : b, thumbnailImage(rs.getString("productImageURL")),
                rs.getInt("stock"), rs.getInt("orderLines") });
        }
    }
}
catch (SQLException ex)
{
    log("Unable to list products", ex);
    error = "Unable to load products.";
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | Manage Products</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<h1>Manage Products</h1>
<%@ include file="/WEB-INF/includes/adminnav.jspf" %>
<% if (error != null) { %><div class="flash flash-error"><%= escapeHtml(error) %></div><% } %>
<div class="section-head" style="margin-bottom:14px">
  <form method="get" action="admin/products.jsp" style="display:flex;gap:8px">
    <input type="search" name="q" value="<%= escapeHtml(q) %>" placeholder="Search products" aria-label="Search products">
    <button class="btn btn-outline" type="submit">Search</button>
  </form>
  <a class="btn btn-gold" href="admin/productform.jsp">+ Add product</a>
</div>
<div class="table-scroll">
<table class="data">
  <thead><tr><th></th><th>ID</th><th>Name</th><th>Category</th><th class="num">Price</th><th class="num">Believability</th><th class="num">Stock</th><th></th></tr></thead>
  <tbody>
  <% for (Object[] r : rows) { %>
    <tr>
      <td style="width:68px"><% if (r[5] != null) { %><img class="cart-thumb" src="<%= escapeHtml(r[5]) %>" alt=""><% } %></td>
      <td><%= r[0] %></td>
      <td><a href="products/product.jsp?id=<%= r[0] %>"><%= escapeHtml(r[1]) %></a></td>
      <td><%= escapeHtml(r[2]) %></td>
      <td class="num"><%= money((BigDecimal) r[3]) %></td>
      <td class="num"><%= r[4] == null ? "" : r[4] + "%" %></td>
      <td class="num"><a href="admin/inventory.jsp?productId=<%= r[0] %>"><%= r[6] %></a></td>
      <td style="white-space:nowrap">
        <a class="btn btn-sm btn-outline" href="admin/productform.jsp?id=<%= r[0] %>">Edit</a>
        <form method="post" action="admin/products.jsp" class="inline-form" data-confirm="Delete <%= escapeHtml(r[1]) %>? This cannot be undone.">
          <input type="hidden" name="action" value="delete">
          <input type="hidden" name="productId" value="<%= r[0] %>">
          <button class="btn btn-sm btn-danger" type="submit" <%= (Integer) r[7] > 0 ? "title=\"Has past orders: cannot be deleted\"" : "" %>>Delete</button>
        </form>
      </td>
    </tr>
  <% } %>
  <% if (rows.isEmpty() && error == null) { %><tr><td colspan="8">No products found.</td></tr><% } %>
  </tbody>
</table>
</div>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
