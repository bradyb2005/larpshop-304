<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%
// ----- read and validate the search/filter/sort options -----
String q = param(request, "q");
if (q.isEmpty())
    q = param(request, "productName");   // Lab 7 parameter name still works
Integer categoryId = parseIntOrNull(param(request, "category"));
BigDecimal minPrice = parseMoneyOrNull(param(request, "minPrice"));
BigDecimal maxPrice = parseMoneyOrNull(param(request, "maxPrice"));
Integer minBelieve = parseIntOrNull(param(request, "minBelieve"));
boolean inStockOnly = "1".equals(param(request, "inStock"));
String sort = param(request, "sort");
boolean partial = "1".equals(param(request, "partial"));

if (minPrice != null && minPrice.signum() < 0) minPrice = null;
if (maxPrice != null && maxPrice.signum() < 0) maxPrice = null;
if (minBelieve != null && (minBelieve <= 0 || minBelieve > 100)) minBelieve = null;

Map<String, String> sorts = new LinkedHashMap<>();
sorts.put("name", "Name (A-Z)");
sorts.put("price_asc", "Price: low to high");
sorts.put("price_desc", "Price: high to low");
sorts.put("believe", "Most believable");
sorts.put("rating", "Top rated");
sorts.put("popular", "Best selling");
if (!sorts.containsKey(sort))
    sort = "name";
String orderBy;
switch (sort)
{
    case "price_asc": orderBy = "p.productPrice ASC, p.productName"; break;
    case "price_desc": orderBy = "p.productPrice DESC, p.productName"; break;
    case "believe": orderBy = "p.believability DESC, p.productName"; break;
    case "rating": orderBy = "COALESCE(r.avgRating, 0) DESC, reviewCount DESC, p.productName"; break;
    case "popular": orderBy = "sold DESC, p.productName"; break;
    default: orderBy = "p.productName";
}

// ----- build the query with only bound parameters -----
StringBuilder where = new StringBuilder(" WHERE 1 = 1");
List<Object> args = new ArrayList<>();
if (!q.isEmpty())
{
    where.append(" AND (p.productName LIKE ? OR p.productDesc LIKE ? OR c.categoryName LIKE ?)");
    String like = "%" + q.replace("[", "[[]").replace("%", "[%]").replace("_", "[_]") + "%";
    args.add(like); args.add(like); args.add(like);
}
if (categoryId != null) { where.append(" AND p.categoryId = ?"); args.add(categoryId); }
if (minPrice != null) { where.append(" AND p.productPrice >= ?"); args.add(minPrice); }
if (maxPrice != null) { where.append(" AND p.productPrice <= ?"); args.add(maxPrice); }
if (minBelieve != null) { where.append(" AND p.believability >= ?"); args.add(minBelieve); }
if (inStockOnly) where.append(" AND COALESCE(inv.stock, 0) > 0");

String sql = "SELECT " + PRODUCT_COLUMNS + PRODUCT_JOINS + where + " ORDER BY " + orderBy;

StringBuilder cards = new StringBuilder();
int count = 0;
String error = null;
List<String[]> categories = new ArrayList<>();
int totalProducts = 0, avgBelieve = 0;   // for the page banner
String bannerCategory = null, bannerDesc = null;   // set when a valid category is selected
try (Connection con = getConnection())
{
    try (PreparedStatement ps = con.prepareStatement(sql))
    {
        for (int i = 0; i < args.size(); i++)
            ps.setObject(i + 1, args.get(i));
        try (ResultSet rs = ps.executeQuery())
        {
            while (rs.next())
            {
                cards.append(renderProductCard(rs, sessionIsAdmin(session)));
                count++;
            }
        }
    }
    // Banner: the selected category (name, description, its own stats) or the whole collection.
    if (categoryId != null)
    {
        try (PreparedStatement ps = con.prepareStatement(
                 "SELECT c.categoryName, c.categoryDesc, COUNT(p.productId), COALESCE(AVG(p.believability), 0) "
               + "FROM category c LEFT JOIN product p ON p.categoryId = c.categoryId "
               + "WHERE c.categoryId = ? GROUP BY c.categoryName, c.categoryDesc"))
        {
            ps.setInt(1, categoryId);
            try (ResultSet rs = ps.executeQuery())
            {
                if (rs.next())
                {
                    bannerCategory = rs.getString(1);
                    bannerDesc = rs.getString(2);
                    totalProducts = rs.getInt(3);
                    avgBelieve = rs.getInt(4);
                }
            }
        }
    }
    if (bannerCategory == null)
    {
        try (Statement st = con.createStatement();
             ResultSet rs = st.executeQuery("SELECT COUNT(*), COALESCE(AVG(believability), 0) FROM product"))
        {
            if (rs.next()) { totalProducts = rs.getInt(1); avgBelieve = rs.getInt(2); }
        }
    }
    try (Statement st = con.createStatement();
         ResultSet rs = st.executeQuery("SELECT categoryId, categoryName FROM category ORDER BY categoryName"))
    {
        while (rs.next())
            categories.add(new String[] { String.valueOf(rs.getInt(1)), rs.getString(2) });
    }
}
catch (SQLException ex)
{
    log("Unable to retrieve products", ex);
    error = "Unable to retrieve products right now.";
}

// The results block is also returned on its own (partial=1) for AJAX filtering.
StringBuilder results = new StringBuilder();
if (error != null)
    results.append("<div class=\"flash flash-error\">").append(escapeHtml(error)).append("</div>");
else
{
    results.append("<p class=\"muted\">").append(count).append(count == 1 ? " product" : " products");
    if (!q.isEmpty())
        results.append(" matching &ldquo;").append(escapeHtml(q)).append("&rdquo;");
    results.append("</p>");
    if (count == 0)
        results.append("<div class=\"panel center\"><p>No flex props match those filters.</p>"
            + "<p><a class=\"btn btn-outline\" href=\"products/listprod.jsp\">Clear filters</a></p></div>");
    else
        results.append("<div class=\"grid\">").append(cards).append("</div>");
}

// Banner HTML; AJAX filtering (partial=1) gets it too so a category change updates it.
StringBuilder banner = new StringBuilder("<section class=\"page-banner\">");
if (bannerCategory != null)
{
    banner.append("<h1>").append(categoryTitle(bannerCategory)).append(categoryIcon(bannerCategory)).append("</h1>");
    if (bannerDesc != null && !bannerDesc.isEmpty())
        banner.append("<p>").append(escapeHtml(bannerDesc)).append("</p>");
}
else
{
    banner.append("<div class=\"eyebrow\">The Collection</div>");
}
banner.append("<div class=\"banner-stats\">")
      .append("<div><strong>").append(totalProducts).append("</strong><small>Props</small></div>");
if (bannerCategory == null)
    banner.append("<div><strong>").append(categories.size()).append("</strong><small>Categories</small></div>");
banner.append("<div><strong>").append(avgBelieve).append("%</strong><small>Avg. believability</small></div>")
      .append("<div><strong>0%</strong><small>Actually real</small></div>")
      .append("</div></section>");

if (partial)
{
    out.print(banner);
    out.print(results);
    return;
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | <%= bannerCategory == null ? "Shop" : escapeHtml(bannerCategory) %></title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<%= banner %>
<div class="shop-layout">
  <aside class="filters panel">
    <form id="filter-form" method="get" action="products/listprod.jsp">
      <h3>Filter</h3>
      <div class="field">
        <label for="q">Search</label>
        <input type="search" id="q" name="q" value="<%= escapeHtml(q) %>" placeholder="Name, description, category">
      </div>
      <div class="field">
        <label for="category">Category</label>
        <%-- Same icon dropdown as the admin product form (select[data-icon-select] in shop.js). --%>
        <select id="category" name="category" data-icon-select>
          <option value="" data-icon="<%= escapeHtml("<svg class=\"cat-icon\" viewBox=\"0 0 24 24\" aria-hidden=\"true\" fill=\"none\" stroke=\"currentColor\"><rect x=\"3\" y=\"3\" width=\"7\" height=\"7\" rx=\"1\"/><rect x=\"14\" y=\"3\" width=\"7\" height=\"7\" rx=\"1\"/><rect x=\"3\" y=\"14\" width=\"7\" height=\"7\" rx=\"1\"/><rect x=\"14\" y=\"14\" width=\"7\" height=\"7\" rx=\"1\"/></svg>") %>">All categories</option>
          <% for (String[] c : categories) { %>
          <option value="<%= c[0] %>" data-icon="<%= escapeHtml(categoryIconFlat(c[1])) %>" <%= c[0].equals(String.valueOf(categoryId)) ? "selected" : "" %>><%= escapeHtml(c[1]) %></option>
          <% } %>
        </select>
      </div>
      <div class="field">
        <label>Price (CAD)</label>
        <div class="row">
          <input type="number" name="minPrice" min="0" step="0.01" placeholder="Min" aria-label="Minimum price" value="<%= minPrice == null ? "" : minPrice.toPlainString() %>">
          <input type="number" name="maxPrice" min="0" step="0.01" placeholder="Max" aria-label="Maximum price" value="<%= maxPrice == null ? "" : maxPrice.toPlainString() %>">
        </div>
      </div>
      <div class="field">
        <label for="minBelieve">Minimum believability: <span id="minBelieveOut"><%= minBelieve == null ? 0 : minBelieve %>%</span></label>
        <input type="range" id="minBelieve" name="minBelieve" min="0" max="100" step="5" value="<%= minBelieve == null ? 0 : minBelieve %>" style="width:100%">
      </div>
      <div class="field">
        <label style="font-weight:normal"><input type="checkbox" name="inStock" value="1" <%= inStockOnly ? "checked" : "" %>> In stock only</label>
      </div>
      <button type="submit" class="btn btn-block apply-btn">Apply filters</button>
      <p><a href="products/listprod.jsp">Clear all</a></p>
    </form>
  </aside>
  <section>
    <div class="results-bar">
      <span></span>
      <label style="font-weight:normal">Sort by
        <select id="sort" name="sort" form="filter-form">
          <% for (Map.Entry<String, String> s : sorts.entrySet()) { %>
          <option value="<%= s.getKey() %>" <%= s.getKey().equals(sort) ? "selected" : "" %>><%= s.getValue() %></option>
          <% } %>
        </select>
      </label>
    </div>
    <div id="results"><%= results %></div>
  </section>
</div>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
