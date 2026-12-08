<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/adminauth.jspf" %>
<%
// Warehouse inventory. Without ?warehouseId: one row per product with a quantity box per warehouse.
// With ?warehouseId: only that warehouse's stock records (quantity and price), plus a form to stock a product there.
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
        else if ("saveRow".equals(action))
        {
            // One product, every warehouse: a number saves that quantity, a blank box means "not stocked there".
            List<Integer> whIds = new ArrayList<>();
            try (Statement st = con.createStatement(); ResultSet rs = st.executeQuery("SELECT warehouseId FROM warehouse"))
            {
                while (rs.next()) whIds.add(rs.getInt(1));
            }
            Map<Integer, Integer> wanted = new HashMap<>();   // warehouseId -> quantity (null = not stocked)
            for (Integer w : whIds)
            {
                String v = param(request, "qty_" + w);
                if (v.isEmpty()) { wanted.put(w, null); continue; }
                Integer q = parseIntOrNull(v);
                if (q == null || q < 0 || q > 100000) { problem = "Quantities must be whole numbers from 0 to 100000."; break; }
                wanted.put(w, q);
            }
            if (productId == null)
                problem = "Choose a product.";
            if (problem == null)
            {
                con.setAutoCommit(false);
                try (PreparedStatement del = con.prepareStatement("DELETE FROM productinventory WHERE productId = ? AND warehouseId = ?");
                     PreparedStatement upd = con.prepareStatement("UPDATE productinventory SET quantity = ? WHERE productId = ? AND warehouseId = ?");
                     PreparedStatement ins = con.prepareStatement(
                         "INSERT INTO productinventory (productId, warehouseId, quantity, price) SELECT productId, ?, ?, productPrice FROM product WHERE productId = ?"))
                {
                    for (Map.Entry<Integer, Integer> e : wanted.entrySet())
                    {
                        if (e.getValue() == null)
                        {
                            del.setInt(1, productId); del.setInt(2, e.getKey()); del.executeUpdate();
                            continue;
                        }
                        upd.setInt(1, e.getValue()); upd.setInt(2, productId); upd.setInt(3, e.getKey());
                        if (upd.executeUpdate() == 0)   // not stocked there yet: add it at the product's list price
                        {
                            ins.setInt(1, e.getKey()); ins.setInt(2, e.getValue()); ins.setInt(3, productId);
                            ins.executeUpdate();
                        }
                    }
                    con.commit();
                }
                catch (SQLException ex)
                {
                    con.rollback();
                    throw ex;
                }
                done = "Stock saved.";
            }
        }
        else if ("update".equals(action) || "add".equals(action))
        {
            if (productId == null || warehouseId == null)
                problem = "Choose a product and a warehouse.";
            else if (quantity == null || quantity < 0 || quantity > 100000)
                problem = "Quantity must be a whole number from 0 to 100000.";
            else if ("add".equals(action) && param(request, "price").isEmpty() && (price = productPrice(con, productId)) == null)
                problem = "That product has no price; enter one.";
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
Integer whFilter = parseIntOrNull(param(request, "warehouseId"));   // set: show only this warehouse
Integer productFilter = parseIntOrNull(param(request, "productId"));
boolean lowOnly = "1".equals(param(request, "low"));
String back = (whFilter == null ? "" : "warehouseId=" + whFilter + "&") + (productFilter == null ? "" : "productId=" + productFilter + "&") + (lowOnly ? "low=1" : "");

List<String[]> warehouses = new ArrayList<>();   // id, name, units
List<String[]> products = new ArrayList<>();     // id, name, price, category (for the dropdowns)
String whName = null;                            // name of the warehouse being viewed
List<Object[]> rows = new ArrayList<>();         // warehouse view: productId, productName, qty, price, categoryName
List<Object[]> productRows = new ArrayList<>();  // all-warehouses view: productId, productName, categoryName, Map<warehouseId, qty>, total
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
            {
                warehouses.add(new String[] { String.valueOf(rs.getInt(1)), rs.getString(2), String.valueOf(rs.getInt(3)) });
                if (whFilter != null && whFilter == rs.getInt(1)) whName = rs.getString(2);
            }
        }
        // Grouped by category for the product dropdowns (uncategorised products last).
        try (ResultSet rs = st.executeQuery(
                 "SELECT p.productId, p.productName, p.productPrice, COALESCE(c.categoryName, 'Other') FROM product p "
               + "LEFT JOIN category c ON c.categoryId = p.categoryId "
               + "ORDER BY CASE WHEN c.categoryName IS NULL THEN 1 ELSE 0 END, c.categoryName, p.productName"))
        {
            while (rs.next())
                products.add(new String[] { String.valueOf(rs.getInt(1)), rs.getString(2),
                    rs.getBigDecimal(3) == null ? "" : rs.getBigDecimal(3).toPlainString(), rs.getString(4) });
        }
    }
    if (whFilter != null && whName == null)
    {
        flash(session, "error", "That warehouse does not exist.");
        redirect(request, response, "admin/inventory.jsp");
        return;
    }

    if (whFilter != null)
    {
        StringBuilder sql = new StringBuilder(
            "SELECT p.productId, p.productName, pi.quantity, pi.price, c.categoryName FROM productinventory pi "
          + "JOIN product p ON p.productId = pi.productId LEFT JOIN category c ON c.categoryId = p.categoryId WHERE pi.warehouseId = ?");
        if (productFilter != null) sql.append(" AND pi.productId = ?");
        if (lowOnly) sql.append(" AND pi.quantity <= 3");
        sql.append(" ORDER BY p.productId");
        try (PreparedStatement ps = con.prepareStatement(sql.toString()))
        {
            ps.setInt(1, whFilter);
            if (productFilter != null) ps.setInt(2, productFilter);
            try (ResultSet rs = ps.executeQuery())
            {
                while (rs.next())
                {
                    int qty = rs.getInt(3);
                    BigDecimal price = rs.getBigDecimal(4) == null ? BigDecimal.ZERO : rs.getBigDecimal(4);
                    rows.add(new Object[] { rs.getInt(1), rs.getString(2), qty, price, rs.getString(5) });
                    totalUnits += qty;
                    totalValue = totalValue.add(price.multiply(BigDecimal.valueOf(qty)));
                }
            }
        }
    }
    else
    {
        // Every product (even ones stocked nowhere), with its quantity in each warehouse.
        StringBuilder sql = new StringBuilder(
            "SELECT p.productId, p.productName, c.categoryName, pi.warehouseId, pi.quantity, pi.price FROM product p "
          + "LEFT JOIN category c ON c.categoryId = p.categoryId LEFT JOIN productinventory pi ON pi.productId = p.productId WHERE 1 = 1");
        if (productFilter != null) sql.append(" AND p.productId = ?");
        sql.append(" ORDER BY p.productId");
        try (PreparedStatement ps = con.prepareStatement(sql.toString()))
        {
            if (productFilter != null) ps.setInt(1, productFilter);
            try (ResultSet rs = ps.executeQuery())
            {
                Object[] cur = null;
                while (rs.next())
                {
                    int pid = rs.getInt(1);
                    if (cur == null || (Integer) cur[0] != pid)
                    {
                        cur = new Object[] { pid, rs.getString(2), rs.getString(3), new HashMap<Integer, Integer>(), 0 };
                        productRows.add(cur);
                    }
                    int wid = rs.getInt(4);
                    if (rs.wasNull()) continue;
                    int qty = rs.getInt(5);
                    @SuppressWarnings("unchecked") Map<Integer, Integer> byWh = (Map<Integer, Integer>) cur[3];
                    byWh.put(wid, qty);
                    cur[4] = (Integer) cur[4] + qty;
                    BigDecimal price = rs.getBigDecimal(6) == null ? BigDecimal.ZERO : rs.getBigDecimal(6);
                    totalValue = totalValue.add(price.multiply(BigDecimal.valueOf(qty)));
                }
            }
        }
        if (lowOnly)
            productRows.removeIf(r -> (Integer) r[4] > 3);
        totalUnits = 0;
        for (Object[] r : productRows) totalUnits += (Integer) r[4];
    }
}
catch (SQLException ex)
{
    log("Unable to load inventory", ex);
    error = "Unable to load inventory right now.";
}
%>
<%!
/** A product's list price, used when stocking it somewhere without giving a price. null if it has none. */
private BigDecimal productPrice(Connection con, int productId) throws SQLException
{
    try (PreparedStatement ps = con.prepareStatement("SELECT productPrice FROM product WHERE productId = ?"))
    {
        ps.setInt(1, productId);
        try (ResultSet rs = ps.executeQuery()) { return rs.next() ? rs.getBigDecimal(1) : null; }
    }
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | <%= whName == null ? "Warehouse Inventory" : escapeHtml(whName) %></title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<h1><%= whName == null ? "Warehouse Inventory" : escapeHtml(whName) %></h1>
<%@ include file="/WEB-INF/includes/adminnav.jspf" %>
<% if (error != null) { %><div class="flash flash-error"><%= escapeHtml(error) %></div><% } %>

<div class="kpis-row">
  <div class="kpis">
    <a class="kpi kpi-link <%= whFilter == null ? "active" : "" %>" href="admin/inventory.jsp">
      <div class="kpi-label">All warehouses</div>
      <div class="kpi-value"><% int allUnits = 0; for (String[] w : warehouses) allUnits += Integer.parseInt(w[2]); %><%= allUnits %><small class="kpi-unit">units</small></div></a>
    <% for (String[] w : warehouses) { %>
    <a class="kpi kpi-link <%= w[0].equals(String.valueOf(whFilter)) ? "active" : "" %>" href="admin/inventory.jsp?warehouseId=<%= w[0] %>">
      <div class="kpi-label"><%= escapeHtml(w[1]) %></div><div class="kpi-value"><%= w[2] %><small class="kpi-unit">units</small></div></a>
    <% } %>
  </div>
  <div class="kpi kpi-add">
    <button type="button" class="kpi-add-btn" id="wh-open">+ Add warehouse</button>
    <form method="post" action="admin/inventory.jsp" class="wh-form" id="wh-form" hidden>
      <input type="hidden" name="action" value="addWarehouse">
      <label for="wn" class="kpi-label">New warehouse</label>
      <input id="wn" type="text" name="warehouseName" maxlength="30" required placeholder="Warehouse name">
      <div class="wh-actions"><button class="btn btn-sm btn-gold" type="submit">Add</button><button class="btn btn-sm btn-outline" type="button" id="wh-cancel">Cancel</button></div>
    </form>
  </div>
</div>
<script>
  (function () {
    var open = document.getElementById('wh-open'), form = document.getElementById('wh-form'), name = document.getElementById('wn');
    var show = function (on) { form.hidden = !on; open.hidden = on; if (on) name.focus(); else { name.value = ''; open.focus(); } };
    open.addEventListener('click', function () { show(true); });
    document.getElementById('wh-cancel').addEventListener('click', function () { show(false); });
    name.addEventListener('keydown', function (e) { if (e.key === 'Escape') show(false); });
  })();
</script>

<form method="get" action="admin/inventory.jsp" class="panel" style="display:flex;gap:12px;align-items:end;flex-wrap:wrap">
  <% if (whFilter != null) { %><input type="hidden" name="warehouseId" value="<%= whFilter %>"><% } %>
  <div><label for="fp">Product</label>
    <select id="fp" name="productId" data-searchable="All products (type to search)" style="width:auto;max-width:320px">
      <option value="">All products</option>
      <% String fGroup = null;
         for (String[] p : products) {
           if (!p[3].equals(fGroup)) { if (fGroup != null) { %></optgroup><% } fGroup = p[3]; %><optgroup label="<%= escapeHtml(fGroup) %>"><% } %>
        <option value="<%= p[0] %>" <%= p[0].equals(String.valueOf(productFilter)) ? "selected" : "" %>><%= escapeHtml(p[1]) %></option>
      <% } if (fGroup != null) { %></optgroup><% } %>
    </select></div>
  <label style="font-weight:normal"><input type="checkbox" name="low" value="1" <%= lowOnly ? "checked" : "" %>> Low stock only (3 or fewer<%= whFilter == null ? " in total" : "" %>)</label>
  <button class="btn" type="submit">Filter</button>
  <a href="admin/inventory.jsp<%= whFilter == null ? "" : "?warehouseId=" + whFilter %>">Reset</a>
</form>

<div class="sticky-scroll">
<% if (whFilter == null) { int cols = 5; %>
<table class="data sticky-table inv-table" data-sortable>
  <%-- The totals line and column headings stay pinned under the site header while scrolling. --%>
  <thead>
    <tr class="table-summary"><th colspan="<%= cols %>"><strong><%= productRows.size() %></strong> product<%= productRows.size() == 1 ? "" : "s" %>
      &middot; <strong><%= totalUnits %></strong> units &middot; <strong><%= money(totalValue) %></strong> total value
      <span class="summary-note">Leave a box empty if the product isn't stocked in that warehouse.</span></th></tr>
    <tr><th class="num" data-default-sort>ID</th><th>Product</th>
      <th data-nosort class="wh-col">Quantity per warehouse</th>
      <th class="num">Total</th><th></th></tr>
  </thead>
  <tbody>
  <% for (Object[] r : productRows) {
       @SuppressWarnings("unchecked") Map<Integer, Integer> byWh = (Map<Integer, Integer>) r[3];
       int total = (Integer) r[4]; String formId = "inv-" + r[0]; %>
    <tr class="<%= total <= 3 ? "low-row" : "" %>">
      <td class="num prod-idcol"><%= r[0] %></td>
      <td data-sort="<%= escapeHtml(r[1]) %>"><span class="with-icon"><%= rowIcon((String) r[2]) %><a class="row-link" href="products/product.jsp?id=<%= r[0] %>"><%= escapeHtml(r[1]) %></a></span></td>
      <%-- One name + box per warehouse; they wrap onto more lines as warehouses are added, so the table never gets wider. --%>
      <td><div class="wh-grid">
      <% for (String[] w : warehouses) { Integer q = byWh.get(Integer.valueOf(w[0])); String inputId = "q-" + r[0] + "-" + w[0]; %>
        <div class="wh-cell<%= q == null ? " is-empty" : "" %>">
          <a class="wh-name" href="admin/inventory.jsp?warehouseId=<%= w[0] %>" title="Show only <%= escapeHtml(w[1]) %>"><%= escapeHtml(w[1]) %></a>
          <input form="<%= formId %>" id="<%= inputId %>" class="wh-qty" type="number" name="qty_<%= w[0] %>" min="0" max="100000"
                 value="<%= q == null ? "" : q %>" placeholder="&mdash;" aria-label="<%= escapeHtml(w[1]) %> quantity">
        </div>
      <% } %>
      </div></td>
      <td class="num" data-sort="<%= total %>"><div class="inv-total"><% if (total == 0) { %><span class="pill-out">Out</span><% } else if (total <= 3) { %><span class="pill-low">Low</span><% } %><strong><%= total %></strong></div></td>
      <td class="row-actions">
        <form id="<%= formId %>" method="post" action="admin/inventory.jsp">
          <input type="hidden" name="action" value="saveRow">
          <input type="hidden" name="productId" value="<%= r[0] %>">
          <input type="hidden" name="back" value="<%= escapeHtml(back) %>">
          <button class="btn btn-sm btn-outline" type="submit">Save</button>
        </form>
      </td>
    </tr>
  <% } %>
  <% if (productRows.isEmpty()) { %><tr><td colspan="<%= cols %>">No products match.</td></tr><% } %>
  </tbody>
</table>
<% } else { %>
<table class="data sticky-table inv-table" data-sortable>
  <thead>
    <tr class="table-summary"><th colspan="5"><strong><%= rows.size() %></strong> product<%= rows.size() == 1 ? "" : "s" %> stocked here
      &middot; <strong><%= totalUnits %></strong> units &middot; <strong><%= money(totalValue) %></strong> total value</th></tr>
    <tr><th class="num" data-default-sort>ID</th><th>Product</th><th>Quantity</th><th>Price</th><th></th></tr>
  </thead>
  <tbody>
  <% for (Object[] r : rows) { int qty = (Integer) r[2]; String formId = "inv-" + r[0]; %>
    <tr class="<%= qty <= 3 ? "low-row" : "" %>">
      <td class="num prod-idcol"><%= r[0] %></td>
      <td data-sort="<%= escapeHtml(r[1]) %>"><span class="with-icon"><%= rowIcon((String) r[4]) %><a class="row-link" href="products/product.jsp?id=<%= r[0] %>"><%= escapeHtml(r[1]) %></a></span></td>
      <td><div class="inv-qty"><input form="<%= formId %>" type="number" name="quantity" min="0" max="100000" value="<%= qty %>" required aria-label="Quantity">
        <% if (qty <= 3) { %><span class="pill-low">Low</span><% } %></div></td>
      <td><div class="money-input"><span>$</span><input form="<%= formId %>" type="number" name="price" min="0" step="0.01" value="<%= ((BigDecimal) r[3]).toPlainString() %>" required aria-label="Price"></div></td>
      <td class="row-actions">
        <form id="<%= formId %>" method="post" action="admin/inventory.jsp">
          <input type="hidden" name="action" value="update">
          <input type="hidden" name="productId" value="<%= r[0] %>">
          <input type="hidden" name="warehouseId" value="<%= whFilter %>">
          <input type="hidden" name="back" value="<%= escapeHtml(back) %>">
          <button class="btn btn-sm btn-outline" type="submit">Save</button>
        </form>
        <form method="post" action="admin/inventory.jsp" data-confirm="Remove this product from <%= escapeHtml(whName) %>?">
          <input type="hidden" name="action" value="remove">
          <input type="hidden" name="productId" value="<%= r[0] %>">
          <input type="hidden" name="warehouseId" value="<%= whFilter %>">
          <input type="hidden" name="back" value="<%= escapeHtml(back) %>">
          <button class="quiet-danger" type="submit">Remove</button>
        </form>
      </td>
    </tr>
  <% } %>
  <% if (rows.isEmpty()) { %><tr><td colspan="5">No stock records match.</td></tr><% } %>
  </tbody>
</table>
<% } %>
</div>

<% if (whFilter != null) { %>
<form method="post" action="admin/inventory.jsp" class="panel" style="margin-top:24px;max-width:820px">
    <h3 style="margin-top:0">Stock a product in <%= escapeHtml(whName) %></h3>
    <input type="hidden" name="action" value="add">
    <input type="hidden" name="warehouseId" value="<%= whFilter %>">
    <input type="hidden" name="back" value="<%= escapeHtml(back) %>">
    <div class="field"><label for="ap">Product</label>
      <select id="ap" name="productId" required data-searchable="Start typing a product or category">
        <% String aGroup = null;
           for (String[] p : products) {
             if (!p[3].equals(aGroup)) { if (aGroup != null) { %></optgroup><% } aGroup = p[3]; %><optgroup label="<%= escapeHtml(aGroup) %>"><% } %>
          <option value="<%= p[0] %>"><%= escapeHtml(p[1]) %> (<%= p[2].isEmpty() ? "no price" : money(new BigDecimal(p[2])) %>)</option>
        <% } if (aGroup != null) { %></optgroup><% } %>
      </select></div>
    <div class="form-grid">
      <div class="field"><label for="aq">Quantity</label><input id="aq" type="number" name="quantity" min="0" max="100000" value="10" required></div>
      <div class="field"><label for="apr">Price <small>(blank = product's price)</small></label><input id="apr" type="number" name="price" min="0" step="0.01"></div>
    </div>
    <p class="muted"><small>If the product is already stocked here, its quantity and price are replaced.</small></p>
    <button class="btn btn-gold" type="submit">Save stock</button>
</form>
<% } %>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
