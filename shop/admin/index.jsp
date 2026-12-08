<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/adminauth.jspf" %>
<%
// Administrator dashboard: KPIs, sales by day (chart or the Lab 8 report table), low stock, and two sales charts.
String adminPage = "index";
BigDecimal revenue = BigDecimal.ZERO;
int orderCount = 0, customerCount = 0, pendingCount = 0;
List<String[]> daily = new ArrayList<>();          // date, total, orders
List<String[]> byCategory = new ArrayList<>();     // name, revenue, categoryId ("" if none)
List<String[]> topProducts = new ArrayList<>();    // name, units, productId
List<String[]> lowStock = new ArrayList<>();       // id, name, stock, category
String error = null;

try (Connection con = getConnection(); Statement st = con.createStatement())
{
    try (ResultSet rs = st.executeQuery(
             "SELECT COALESCE(SUM(totalAmount), 0), COUNT(*), "
           + "(SELECT COUNT(*) FROM customer WHERE isAdmin = 0), "
           + "(SELECT COUNT(*) FROM ordersummary os WHERE NOT EXISTS (SELECT 1 FROM shipment s WHERE s.orderId = os.orderId)) "
           + "FROM ordersummary"))
    {
        rs.next();
        revenue = rs.getBigDecimal(1);
        orderCount = rs.getInt(2);
        customerCount = rs.getInt(3);
        pendingCount = rs.getInt(4);
    }
    try (ResultSet rs = st.executeQuery(
             "SELECT CAST(orderDate AS DATE) AS salesDate, SUM(totalAmount) AS dailySales, COUNT(*) AS orders "
           + "FROM ordersummary GROUP BY CAST(orderDate AS DATE) ORDER BY CAST(orderDate AS DATE)"))
    {
        while (rs.next())
            daily.add(new String[] { rs.getDate(1).toString(), rs.getBigDecimal(2).toPlainString(), String.valueOf(rs.getInt(3)) });
    }
    try (ResultSet rs = st.executeQuery(
             "SELECT COALESCE(c.categoryName, 'Uncategorized'), SUM(op.quantity * op.price) AS revenue, c.categoryId "
           + "FROM orderproduct op JOIN product p ON p.productId = op.productId LEFT JOIN category c ON c.categoryId = p.categoryId "
           + "GROUP BY c.categoryId, c.categoryName ORDER BY revenue DESC"))
    {
        while (rs.next())
            byCategory.add(new String[] { rs.getString(1), rs.getBigDecimal(2).toPlainString(), rs.getString(3) == null ? "" : rs.getString(3) });
    }
    try (ResultSet rs = st.executeQuery(
             "SELECT TOP 8 p.productName, SUM(op.quantity) AS units, p.productId FROM orderproduct op "
           + "JOIN product p ON p.productId = op.productId GROUP BY p.productId, p.productName ORDER BY units DESC, p.productName"))
    {
        while (rs.next())
            topProducts.add(new String[] { rs.getString(1), String.valueOf(rs.getInt(2)), String.valueOf(rs.getInt(3)) });
    }
    try (ResultSet rs = st.executeQuery(
             "SELECT p.productId, p.productName, COALESCE(SUM(pi.quantity), 0) AS stock, c.categoryName FROM product p "
           + "LEFT JOIN category c ON c.categoryId = p.categoryId "
           + "LEFT JOIN productinventory pi ON pi.productId = p.productId GROUP BY p.productId, p.productName, c.categoryName "
           + "HAVING COALESCE(SUM(pi.quantity), 0) <= 3 ORDER BY stock, p.productName"))
    {
        while (rs.next())
            lowStock.add(new String[] { String.valueOf(rs.getInt(1)), rs.getString(2), String.valueOf(rs.getInt(3)), rs.getString(4) });
    }
}
catch (SQLException ex)
{
    log("Unable to build admin dashboard", ex);
    error = "Unable to retrieve the sales report. Please try again later.";
}

// Chart data as JSON arrays.
StringBuilder dayLabels = new StringBuilder("["), dayValues = new StringBuilder("[");
for (int i = 0; i < daily.size(); i++)
{
    if (i > 0) { dayLabels.append(','); dayValues.append(','); }
    dayLabels.append(jsonString(daily.get(i)[0]));
    dayValues.append(daily.get(i)[1]);
}
dayLabels.append(']'); dayValues.append(']');
StringBuilder catLabels = new StringBuilder("["), catValues = new StringBuilder("[");
for (int i = 0; i < byCategory.size(); i++)
{
    if (i > 0) { catLabels.append(','); catValues.append(','); }
    catLabels.append(jsonString(byCategory.get(i)[0]));
    catValues.append(byCategory.get(i)[1]);
}
catLabels.append(']'); catValues.append(']');
// Where each bar (and its label) links to: the category's shop page, the product's page.
StringBuilder catLinks = new StringBuilder("[");
for (int i = 0; i < byCategory.size(); i++)
    catLinks.append(i > 0 ? "," : "").append(jsonString(byCategory.get(i)[2].isEmpty() ? "" : "products/listprod.jsp?category=" + byCategory.get(i)[2]));
catLinks.append(']');
StringBuilder prodLabels = new StringBuilder("["), prodValues = new StringBuilder("[");
for (int i = 0; i < topProducts.size(); i++)
{
    if (i > 0) { prodLabels.append(','); prodValues.append(','); }
    prodLabels.append(jsonString(topProducts.get(i)[0]));
    prodValues.append(topProducts.get(i)[1]);
}
prodLabels.append(']'); prodValues.append(']');
StringBuilder prodLinks = new StringBuilder("[");
for (int i = 0; i < topProducts.size(); i++)
    prodLinks.append(i > 0 ? "," : "").append(jsonString("products/product.jsp?id=" + topProducts.get(i)[2]));
prodLinks.append(']');
BigDecimal avgOrder = orderCount == 0 ? BigDecimal.ZERO : revenue.divide(BigDecimal.valueOf(orderCount), 2, RoundingMode.HALF_UP);
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | Administrator Dashboard</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<h1>Administrator Dashboard</h1>
<%@ include file="/WEB-INF/includes/adminnav.jspf" %>
<% if (error != null) { %><div class="flash flash-error"><%= escapeHtml(error) %></div><% } else { %>

<div class="kpis">
  <div class="kpi"><div class="kpi-label">Total revenue</div><div class="kpi-value"><%= money(revenue) %></div></div>
  <div class="kpi"><div class="kpi-label">Orders</div><div class="kpi-value"><%= orderCount %></div></div>
  <div class="kpi"><div class="kpi-label">Average order</div><div class="kpi-value"><%= money(avgOrder) %></div></div>
  <div class="kpi"><div class="kpi-label">Customers</div><div class="kpi-value"><%= customerCount %></div></div>
  <a class="kpi kpi-link<%= pendingCount > 0 ? " kpi-alert" : "" %>" href="admin/listorder.jsp">
    <div class="kpi-label">Awaiting shipment</div>
    <div class="kpi-value"><%= pendingCount %><small class="kpi-unit"><%= pendingCount == 1 ? "order" : "orders" %> &rarr;</small></div></a>
</div>

<div class="dash">
  <section class="panel dash-panel">
    <div class="dash-head">
      <h2>Sales by day</h2>
      <div class="seg" role="group" aria-label="Show sales as">
        <button type="button" class="seg-btn" data-show="sales-chart" aria-pressed="true">Chart</button>
        <button type="button" class="seg-btn" data-show="sales-table" aria-pressed="false">Table</button>
      </div>
    </div>
    <div id="sales-chart" class="chart-box"><canvas id="dailyChart" aria-label="Bar chart of total sales per day" role="img"></canvas></div>
    <%-- Lab 8 "Administrator Sales Report By Day": the same numbers as the chart, as a table. --%>
    <div id="sales-table" class="dash-table">
      <table class="data" data-sortable>
        <thead><tr><th data-default-sort>Date</th><th class="num">Orders</th><th class="num">Total sales</th></tr></thead>
        <tbody>
        <% for (String[] d : daily) { %>
          <tr><td><%= d[0] %></td><td class="num"><%= d[2] %></td><td class="num"><%= money(new BigDecimal(d[1])) %></td></tr>
        <% } %>
        <% if (daily.isEmpty()) { %><tr><td colspan="3">No sales have been recorded.</td></tr><% } %>
        </tbody>
      </table>
    </div>
  </section>

  <section class="panel dash-panel">
    <div class="dash-head">
      <h2>Low stock</h2>
      <a class="dash-more" href="admin/inventory.jsp?low=1">Inventory &rarr;</a>
    </div>
    <% if (lowStock.isEmpty()) { %>
      <p class="muted">Everything has more than 3 units in stock.</p>
    <% } else { %>
    <ul class="dash-list">
      <% for (String[] l : lowStock) { int units = Integer.parseInt(l[2]); %>
      <li><span class="with-icon"><%= rowIcon(l[3]) %><a class="row-link" href="admin/inventory.jsp?productId=<%= l[0] %>" title="<%= escapeHtml(l[1]) %>"><%= escapeHtml(l[1]) %></a></span>
        <span class="stock-count<%= units == 0 ? " is-out" : "" %>"><%= units == 0 ? "Out of stock" : units + " left" %></span></li>
      <% } %>
    </ul>
    <% } %>
  </section>

  <section class="panel dash-panel">
    <h2>Revenue by category</h2>
    <div class="chart-box short"><canvas id="categoryChart" aria-label="Bar chart of revenue per product category" role="img"></canvas></div>
  </section>

  <section class="panel dash-panel">
    <h2>Top products by units sold</h2>
    <div class="chart-box short"><canvas id="productChart" aria-label="Bar chart of units sold for the top products" role="img"></canvas></div>
  </section>
</div>

<script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.1/dist/chart.umd.min.js"></script>
<script>
(function () {
  // Chart / Table switch for sales by day (both are in the page; without JS both show).
  var segs = document.querySelectorAll('.seg-btn');
  var showPart = function (id) {
    segs.forEach(function (b) { var on = b.getAttribute('data-show') === id; b.setAttribute('aria-pressed', on); document.getElementById(b.getAttribute('data-show')).hidden = !on; });
  };
  segs.forEach(function (b) { b.addEventListener('click', function () { showPart(b.getAttribute('data-show')); }); });
  showPart('sales-chart');

  if (!window.Chart) return;
  var gold = '#9a7432';
  var money = new Intl.NumberFormat('en-CA', { style: 'currency', currency: 'CAD' });
  var wholeMoney = new Intl.NumberFormat('en-CA', { style: 'currency', currency: 'CAD', maximumFractionDigits: 0 });   // axis ticks
  var shortDate = function (iso) { var d = new Date(iso + 'T00:00:00'); return d.toLocaleDateString('en-CA', { month: 'short', day: 'numeric' }); };
  Chart.defaults.font.family = getComputedStyle(document.body).fontFamily;
  Chart.defaults.color = '#4a4a4a';
  Chart.defaults.plugins.legend.display = false;   // one series per chart: the title names it
  var grid = { color: '#ece6da' };
  // Horizontal bar charts: clicking a bar or its label opens links[row]; the pointer shows over clickable rows.
  var rowAt = function (chart, e) {
    var y = chart.scales.y, a = chart.chartArea;
    if (e.y < a.top || e.y > a.bottom || e.x > a.right) return -1;
    var i = Math.round(y.getValueForPixel(e.y));
    return i >= 0 && i < chart.data.labels.length ? i : -1;
  };
  // Listens on the whole canvas: Chart.js's own onClick only fires over the bars, not the names on the left.
  var linkRows = function (chart, links) {
    var at = function (e) { var i = rowAt(chart, Chart.helpers.getRelativePosition(e, chart)); return i >= 0 && links[i] ? i : -1; };
    chart.canvas.addEventListener('click', function (e) { var i = at(e); if (i >= 0) window.location.href = links[i]; });
    chart.canvas.addEventListener('mousemove', function (e) { chart.canvas.style.cursor = at(e) >= 0 ? 'pointer' : ''; });
  };
  var bar = { backgroundColor: gold, hoverBackgroundColor: '#8c6828', borderRadius: 4, borderSkipped: 'start', maxBarThickness: 28 };

  new Chart(document.getElementById('dailyChart'), {
    type: 'bar',
    data: { labels: <%= dayLabels %>, datasets: [Object.assign({ label: 'Sales', data: <%= dayValues %> }, bar)] },
    options: { maintainAspectRatio: false,
      scales: { y: { beginAtZero: true, grid: grid, border: { display: false }, ticks: { maxTicksLimit: 5, callback: function (v) { return wholeMoney.format(v); } } },
                x: { grid: { display: false }, ticks: { callback: function (v) { return shortDate(this.getLabelForValue(v)); } } } },
      plugins: { tooltip: { callbacks: { title: function (items) { return shortDate(items[0].label) + ', ' + items[0].label.slice(0, 4); },
                                         label: function (c) { return ' ' + money.format(c.parsed.y); } } } } }
  });
  linkRows(new Chart(document.getElementById('categoryChart'), {
    type: 'bar',
    data: { labels: <%= catLabels %>, datasets: [Object.assign({ label: 'Revenue', data: <%= catValues %> }, bar)] },
    options: { indexAxis: 'y', maintainAspectRatio: false,
      scales: { x: { beginAtZero: true, grid: grid, border: { display: false }, ticks: { maxTicksLimit: 5, callback: function (v) { return wholeMoney.format(v); } } }, y: { grid: { display: false } } },
      plugins: { tooltip: { callbacks: { label: function (c) { return ' ' + money.format(c.parsed.x); } } } } }
  }), <%= catLinks %>);
  linkRows(new Chart(document.getElementById('productChart'), {
    type: 'bar',
    data: { labels: <%= prodLabels %>, datasets: [Object.assign({ label: 'Units sold', data: <%= prodValues %> }, bar)] },
    options: { indexAxis: 'y', maintainAspectRatio: false,
      scales: { x: { beginAtZero: true, grid: grid, border: { display: false }, ticks: { precision: 0, maxTicksLimit: 6 } },
                y: { grid: { display: false }, ticks: { callback: function (v) { var l = this.getLabelForValue(v); return l.length > 26 ? l.slice(0, 25) + '…' : l; } } } },
      plugins: { tooltip: { callbacks: { label: function (c) { return ' ' + c.parsed.x + ' units'; } } } } }
  }), <%= prodLinks %>);
})();
</script>
<% } %>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
