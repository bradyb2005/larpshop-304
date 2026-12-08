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
    + (q.isEmpty() ? "" : "WHERE p.productName LIKE ? OR c.categoryName LIKE ? ")
    + "ORDER BY p.productId";
try (Connection con = getConnection(); PreparedStatement ps = con.prepareStatement(sql))
{
    if (!q.isEmpty())
    {
        String like = "%" + q.replace("[", "[[]").replace("%", "[%]").replace("_", "[_]") + "%";
        ps.setString(1, like);
        ps.setString(2, like);
    }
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
<div class="toolbar">
  <form method="get" action="admin/products.jsp" class="toolbar-search">
    <input type="search" name="q" value="<%= escapeHtml(q) %>" placeholder="Search by product or category" aria-label="Search products">
    <button class="btn btn-outline" type="submit">Search</button>
    <% if (!q.isEmpty()) { %><a href="admin/products.jsp">Clear</a><% } %>
  </form>
  <a class="btn btn-gold" href="admin/productform.jsp">+ Add product</a>
</div>
<% int totalStock = 0; java.util.Set<String> cats = new java.util.HashSet<>();
   for (Object[] r : rows) { totalStock += (Integer) r[6]; cats.add(r[2] == null ? "Other" : (String) r[2]); } %>
<div class="sticky-scroll">
<table class="data sticky-table prod-table" data-sortable>
  <thead>
    <tr class="table-summary"><th colspan="6"><strong><%= rows.size() %></strong> product<%= rows.size() == 1 ? "" : "s" %>
      &middot; <strong><%= cats.size() %></strong> categor<%= cats.size() == 1 ? "y" : "ies" %> &middot; <strong><%= totalStock %></strong> units in stock
      <% if (!q.isEmpty()) { %>&middot; matching &ldquo;<%= escapeHtml(q) %>&rdquo;<% } %></th></tr>
    <tr><th class="num" data-default-sort>ID</th><th>Product</th><th class="num">Price</th><th>Believability</th><th class="num">Stock</th><th></th></tr>
  </thead>
  <tbody>
  <% for (Object[] r : rows) {
       String cat = (String) r[2];
       int stock = (Integer) r[6]; boolean inOrders = (Integer) r[7] > 0; %>
    <tr>
      <td class="num prod-idcol"><%= r[0] %></td>
      <td data-sort="<%= escapeHtml(r[1]) %>">
        <div class="prod-cell">
          <%= rowIcon(cat) %>
          <span class="prod-thumb"><% if (r[5] != null) { %><img src="<%= escapeHtml(r[5]) %>" alt=""><% } %></span>
          <a class="row-link" href="products/product.jsp?id=<%= r[0] %>"><%= escapeHtml(r[1]) %></a>
        </div>
      </td>
      <td class="num"><%= money((BigDecimal) r[3]) %></td>
      <td><% if (r[4] != null) { %><span class="mini-bar"><span style="width:<%= r[4] %>%"></span></span> <span class="mini-pct"><%= r[4] %>%</span><% } %></td>
      <td class="num" data-sort="<%= stock %>">
        <% if (stock == 0) { %><span class="pill-out">Out</span><% } else if (stock <= 3) { %><span class="pill-low">Low</span><% } %>
        <a class="stock-link" href="admin/inventory.jsp?productId=<%= r[0] %>" title="View stock by warehouse"><%= stock %></a>
      </td>
      <td class="row-actions">
        <a class="btn btn-sm btn-outline" href="admin/productform.jsp?id=<%= r[0] %>">Edit</a>
        <% if (inOrders) { %>
        <span class="quiet-danger is-disabled" title="In past orders, so it can't be deleted. Set its stock to 0 instead.">Delete</span>
        <% } else { %>
        <form method="post" action="admin/products.jsp" data-confirm="Delete <%= escapeHtml(r[1]) %>? This cannot be undone.">
          <input type="hidden" name="action" value="delete">
          <input type="hidden" name="productId" value="<%= r[0] %>">
          <button class="quiet-danger" type="submit">Delete</button>
        </form>
        <% } %>
      </td>
    </tr>
  <% } %>
  <% if (rows.isEmpty() && error == null) { %><tr><td colspan="6">No products found.</td></tr><% } %>
  </tbody>
</table>
</div>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
