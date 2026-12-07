<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/adminauth.jspf" %>
<%
// View and update warehouse inventory: edit quantity/price per product per
// warehouse, stock a product in a warehouse, remove a stock record, add a warehouse.
String adminPage = "inventory";
request.setCharacterEncoding("UTF-8");

if ("POST".equalsIgnoreCase(request.getMethod()))
{
    String action = param(request, "action");
    Integer productId = parseIntOrNull(param(request, "productId"));
    Integer warehouseId = parseIntOrNull(param(request, "warehouseId"));
    Integer quantity = parseIntOrNull(param(request, "quantity"));
    BigDecimal price = parseMoneyOrNull(param(request, "price"));
    String problem = null, done = null;

    try (Connection con = getConnection())
    {
        if ("addWarehouse".equals(action))
        {
            String name = param(request, "warehouseName");
            if (name.isEmpty() || name.length() > 30)
                problem = "Warehouse name must be 1 to 30 characters.";
            else
            {
                try (PreparedStatement ps = con.prepareStatement("INSERT INTO warehouse (warehouseName) VALUES (?)"))
                {
                    ps.setString(1, name);
                    ps.executeUpdate();
                }
                done = "Added warehouse " + name + ".";
            }
        }
        else if ("remove".equals(action))
        {
            try (PreparedStatement ps = con.prepareStatement("DELETE FROM productinventory WHERE productId = ? AND warehouseId = ?"))
            {
                ps.setInt(1, productId == null ? -1 : productId);
                ps.setInt(2, warehouseId == null ? -1 : warehouseId);
                done = ps.executeUpdate() == 1 ? "Stock record removed." : null;
                if (done == null) problem = "That stock record no longer exists.";
            }
        }
        else if ("update".equals(action) || "add".equals(action))
        {
            if (productId == null || warehouseId == null)
                problem = "Choose a product and a warehouse.";
            else if (quantity == null || quantity < 0 || quantity > 100000)
                problem = "Quantity must be a whole number from 0 to 100000.";
            else if (price == null || price.signum() < 0 || price.compareTo(new BigDecimal("99999999.99")) > 0)
                problem = "Price must be a positive amount.";
            else
            {
                // Insert or update in one statement.
                try (PreparedStatement ps = con.prepareStatement(
                         "MERGE productinventory AS t USING (SELECT ? AS productId, ? AS warehouseId) AS s "
                       + "ON t.productId = s.productId AND t.warehouseId = s.warehouseId "
                       + "WHEN MATCHED THEN UPDATE SET quantity = ?, price = ? "
                       + "WHEN NOT MATCHED THEN INSERT (productId, warehouseId, quantity, price) VALUES (?, ?, ?, ?);"))
                {
                    ps.setInt(1, productId); ps.setInt(2, warehouseId);
                    ps.setInt(3, quantity); ps.setBigDecimal(4, price);
                    ps.setInt(5, productId); ps.setInt(6, warehouseId); ps.setInt(7, quantity); ps.setBigDecimal(8, price);
                    ps.executeUpdate();
                }
                done = "Inventory saved.";
            }
        }
    }
    catch (SQLException ex)
    {
        log("Inventory update failed", ex);
        problem = "Unable to save that change. Check that the product and warehouse exist.";
    }
    flash(session, problem == null ? "success" : "error", problem == null ? done : problem);
    String back = param(request, "back");
    redirect(request, response, "admin/inventory.jsp" + (back.matches("[A-Za-z0-9=&]*") && !back.isEmpty() ? "?" + back : ""));
    return;
}

// ----- filters -----
Integer whFilter = parseIntOrNull(param(request, "warehouseId"));
Integer productFilter = parseIntOrNull(param(request, "productId"));
boolean lowOnly = "1".equals(param(request, "low"));
String back = (whFilter == null ? "" : "warehouseId=" + whFilter + "&") + (productFilter == null ? "" : "productId=" + productFilter + "&") + (lowOnly ? "low=1" : "");

List<String[]> warehouses = new ArrayList<>();
List<String[]> products = new ArrayList<>();
List<Object[]> rows = new ArrayList<>();   // productId, productName, warehouseId, warehouseName, qty, price
int totalUnits = 0;
BigDecimal totalValue = BigDecimal.ZERO;
String error = null;
try (Connection con = getConnection())
{
    try (Statement st = con.createStatement())
    {
        try (ResultSet rs = st.executeQuery(
                 "SELECT w.warehouseId, w.warehouseName, COALESCE(SUM(pi.quantity), 0) FROM warehouse w "
               + "LEFT JOIN productinventory pi ON pi.warehouseId = w.warehouseId GROUP BY w.warehouseId, w.warehouseName ORDER BY w.warehouseId"))
        {
            while (rs.next())
                warehouses.add(new String[] { String.valueOf(rs.getInt(1)), rs.getString(2), String.valueOf(rs.getInt(3)) });
        }
        try (ResultSet rs = st.executeQuery("SELECT productId, productName, productPrice FROM product ORDER BY productName"))
        {
            while (rs.next())
                products.add(new String[] { String.valueOf(rs.getInt(1)), rs.getString(2), rs.getBigDecimal(3) == null ? "" : rs.getBigDecimal(3).toPlainString() });
        }
    }
    StringBuilder sql = new StringBuilder(
        "SELECT p.productId, p.productName, w.warehouseId, w.warehouseName, pi.quantity, pi.price FROM productinventory pi "
      + "JOIN product p ON p.productId = pi.productId JOIN warehouse w ON w.warehouseId = pi.warehouseId WHERE 1 = 1");
    if (whFilter != null) sql.append(" AND pi.warehouseId = ?");
    if (productFilter != null) sql.append(" AND pi.productId = ?");
    if (lowOnly) sql.append(" AND pi.quantity <= 3");
    sql.append(" ORDER BY p.productName, w.warehouseId");
    try (PreparedStatement ps = con.prepareStatement(sql.toString()))
    {
        int i = 1;
        if (whFilter != null) ps.setInt(i++, whFilter);
        if (productFilter != null) ps.setInt(i, productFilter);
        try (ResultSet rs = ps.executeQuery())
        {
            while (rs.next())
            {
                int qty = rs.getInt(5);
                BigDecimal price = rs.getBigDecimal(6) == null ? BigDecimal.ZERO : rs.getBigDecimal(6);
                rows.add(new Object[] { rs.getInt(1), rs.getString(2), rs.getInt(3), rs.getString(4), qty, price });
                totalUnits += qty;
                totalValue = totalValue.add(price.multiply(BigDecimal.valueOf(qty)));
            }
        }
    }
}
catch (SQLException ex)
{
    log("Unable to load inventory", ex);
    error = "Unable to load inventory right now.";
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | Warehouse Inventory</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<h1>Warehouse Inventory</h1>
<%@ include file="/WEB-INF/includes/adminnav.jspf" %>
<% if (error != null) { %><div class="flash flash-error"><%= escapeHtml(error) %></div><% } %>

<div class="kpis">
  <% for (String[] w : warehouses) { %>
  <div class="kpi"><div class="kpi-label"><%= escapeHtml(w[1]) %></div><div class="kpi-value"><%= w[2] %> <small class="muted" style="font-size:.9rem">units</small></div></div>
  <% } %>
</div>

<form method="get" action="admin/inventory.jsp" class="panel" style="display:flex;gap:12px;align-items:end;flex-wrap:wrap">
  <div><label for="fw">Warehouse</label>
    <select id="fw" name="warehouseId" style="width:auto">
      <option value="">All warehouses</option>
      <% for (String[] w : warehouses) { %><option value="<%= w[0] %>" <%= w[0].equals(String.valueOf(whFilter)) ? "selected" : "" %>><%= escapeHtml(w[1]) %></option><% } %>
    </select></div>
  <div><label for="fp">Product</label>
    <select id="fp" name="productId" style="width:auto;max-width:320px">
      <option value="">All products</option>
      <% for (String[] p : products) { %><option value="<%= p[0] %>" <%= p[0].equals(String.valueOf(productFilter)) ? "selected" : "" %>><%= escapeHtml(p[1]) %></option><% } %>
    </select></div>
  <label style="font-weight:normal"><input type="checkbox" name="low" value="1" <%= lowOnly ? "checked" : "" %>> Low stock only (3 or fewer)</label>
  <button class="btn" type="submit">Filter</button>
  <a href="admin/inventory.jsp">Reset</a>
</form>

<h2><%= rows.size() %> stock record<%= rows.size() == 1 ? "" : "s" %> &middot; <%= totalUnits %> units &middot; <%= money(totalValue) %> value</h2>
<div class="table-scroll">
<table class="data">
  <thead><tr><th>Product</th><th>Warehouse</th><th>Quantity</th><th>Price</th><th></th><th></th></tr></thead>
  <tbody>
  <% for (Object[] r : rows) { int qty = (Integer) r[4]; String formId = "inv-" + r[0] + "-" + r[2]; %>
    <tr class="<%= qty <= 3 ? "low-row" : "" %>">
      <td><a href="products/product.jsp?id=<%= r[0] %>"><%= escapeHtml(r[1]) %></a></td>
      <td><%= escapeHtml(r[3]) %></td>
      <td><input form="<%= formId %>" class="small-input" type="number" name="quantity" min="0" max="100000" value="<%= qty %>" required aria-label="Quantity"></td>
      <td><input form="<%= formId %>" class="small-input" type="number" name="price" min="0" step="0.01" value="<%= ((BigDecimal) r[5]).toPlainString() %>" required aria-label="Price"></td>
      <td>
        <form id="<%= formId %>" method="post" action="admin/inventory.jsp">
          <input type="hidden" name="action" value="update">
          <input type="hidden" name="productId" value="<%= r[0] %>">
          <input type="hidden" name="warehouseId" value="<%= r[2] %>">
          <input type="hidden" name="back" value="<%= escapeHtml(back) %>">
          <button class="btn btn-sm" type="submit">Save</button>
        </form>
      </td>
      <td>
        <form method="post" action="admin/inventory.jsp" data-confirm="Remove this product from this warehouse?">
          <input type="hidden" name="action" value="remove">
          <input type="hidden" name="productId" value="<%= r[0] %>">
          <input type="hidden" name="warehouseId" value="<%= r[2] %>">
          <input type="hidden" name="back" value="<%= escapeHtml(back) %>">
          <button class="link-btn" type="submit">Remove</button>
        </form>
      </td>
    </tr>
  <% } %>
  <% if (rows.isEmpty()) { %><tr><td colspan="6">No stock records match.</td></tr><% } %>
  </tbody>
</table>
</div>

<div class="product-layout" style="margin-top:24px">
  <form method="post" action="admin/inventory.jsp" class="panel">
    <h3 style="margin-top:0">Stock a product in a warehouse</h3>
    <input type="hidden" name="action" value="add">
    <div class="field"><label for="ap">Product</label>
      <select id="ap" name="productId" required>
        <% for (String[] p : products) { %><option value="<%= p[0] %>"><%= escapeHtml(p[1]) %> (<%= p[2].isEmpty() ? "no price" : money(new BigDecimal(p[2])) %>)</option><% } %>
      </select></div>
    <div class="form-grid">
      <div class="field"><label for="aw">Warehouse</label>
        <select id="aw" name="warehouseId" required>
          <% for (String[] w : warehouses) { %><option value="<%= w[0] %>"><%= escapeHtml(w[1]) %></option><% } %>
        </select></div>
      <div class="field"><label for="aq">Quantity</label><input id="aq" type="number" name="quantity" min="0" max="100000" value="10" required></div>
      <div class="field"><label for="apr">Price</label><input id="apr" type="number" name="price" min="0" step="0.01" required></div>
    </div>
    <p class="muted"><small>If the product is already stocked there, its quantity and price are replaced.</small></p>
    <button class="btn btn-gold" type="submit">Save stock</button>
  </form>
  <form method="post" action="admin/inventory.jsp" class="panel">
    <h3 style="margin-top:0">Add a warehouse</h3>
    <input type="hidden" name="action" value="addWarehouse">
    <div class="field"><label for="wn">Warehouse name</label><input id="wn" type="text" name="warehouseName" maxlength="30" required></div>
    <button class="btn" type="submit">Add warehouse</button>
  </form>
</div>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
