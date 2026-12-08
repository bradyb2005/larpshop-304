<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/adminauth.jspf" %>
<%
// Administrator dashboard: KPIs, charts and the Lab 8 sales-by-day report.
String adminPage = "index";
BigDecimal revenue = BigDecimal.ZERO;
int orderCount = 0, customerCount = 0, pendingCount = 0;
List<String[]> daily = new ArrayList<>();          // date, total, orders
List<String[]> byCategory = new ArrayList<>();     // name, revenue
List<String[]> topProducts = new ArrayList<>();    // name, units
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
             "SELECT COALESCE(c.categoryName, 'Uncategorized'), SUM(op.quantity * op.price) AS revenue "
           + "FROM orderproduct op JOIN product p ON p.productId = op.productId LEFT JOIN category c ON c.categoryId = p.categoryId "
           + "GROUP BY c.categoryName ORDER BY revenue DESC"))
    {
        while (rs.next())
            byCategory.add(new String[] { rs.getString(1), rs.getBigDecimal(2).toPlainString() });
    }
    try (ResultSet rs = st.executeQuery(
             "SELECT TOP 8 p.productName, SUM(op.quantity) AS units FROM orderproduct op "
           + "JOIN product p ON p.productId = op.productId GROUP BY p.productName ORDER BY units DESC, p.productName"))
    {
        while (rs.next())
            topProducts.add(new String[] { rs.getString(1), String.valueOf(rs.getInt(2)) });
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
StringBuilder prodLabels = new StringBuilder("["), prodValues = new StringBuilder("[");
for (int i = 0; i < topProducts.size(); i++)
{
    if (i > 0) { prodLabels.append(','); prodValues.append(','); }
    prodLabels.append(jsonString(topProducts.get(i)[0]));
    prodValues.append(topProducts.get(i)[1]);
}
prodLabels.append(']'); prodValues.append(']');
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
  <div class="kpi"><div class="kpi-label">Awaiting shipment</div><div class="kpi-value"><a href="admin/listorder.jsp"><%= pendingCount %></a></div></div>
</div>

<div class="charts">
  <div class="panel wide">
    <h2 style="margin-top:0">Sales by day</h2>
    <div class="chart-box"><canvas id="dailyChart" aria-label="Bar chart of total sales per day" role="img"></canvas></div>
  </div>
  <div class="panel">
    <h2 style="margin-top:0">Revenue by category</h2>
    <div class="chart-box"><canvas id="categoryChart" aria-label="Bar chart of revenue per product category" role="img"></canvas></div>
  </div>
  <div class="panel">
    <h2 style="margin-top:0">Top products by units sold</h2>
    <div class="chart-box"><canvas id="productChart" aria-label="Bar chart of units sold for the top products" role="img"></canvas></div>
  </div>
</div>

<div class="product-layout" style="margin-top:20px">
  <div>
    <h2>Administrator Sales Report By Day</h2>
    <table class="data" data-sortable>
      <thead><tr><th>Date</th><th class="num">Orders</th><th class="num">Total Sales</th></tr></thead>
      <tbody>
      <% for (String[] d : daily) { %>
        <tr><td><%= d[0] %></td><td class="num"><%= d[2] %></td><td class="num"><%= money(new BigDecimal(d[1])) %></td></tr>
      <% } %>
      <% if (daily.isEmpty()) { %><tr><td colspan="3">No sales have been recorded.</td></tr><% } %>
      </tbody>
    </table>
  </div>
  <div>
    <h2>Low stock (3 or fewer)</h2>
    <table class="data" data-sortable>
      <thead><tr><th>Product</th><th class="num">Units on hand</th></tr></thead>
      <tbody>
      <% for (String[] l : lowStock) { %>
        <tr class="low-row"><td data-sort="<%= escapeHtml(l[1]) %>"><span class="with-icon"><%= rowIcon(l[3]) %><a href="admin/inventory.jsp?productId=<%= l[0] %>"><%= escapeHtml(l[1]) %></a></span></td><td class="num"><%= l[2] %></td></tr>
      <% } %>
      <% if (lowStock.isEmpty()) { %><tr><td colspan="2">Everything is well stocked.</td></tr><% } %>
      </tbody>
    </table>
  </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.1/dist/chart.umd.min.js"></script>
<script>
(function () {
  if (!window.Chart) return;
  var gold = '#9a7432';
  var money = new Intl.NumberFormat('en-CA', { style: 'currency', currency: 'CAD' });
  Chart.defaults.font.family = getComputedStyle(document.body).fontFamily;
  Chart.defaults.color = '#4a4a4a';
  Chart.defaults.plugins.legend.display = false;   // one series per chart: the title names it
  var grid = { color: '#ece6da' };
  var bar = { backgroundColor: gold, hoverBackgroundColor: '#8c6828', borderRadius: 4, borderSkipped: 'start', maxBarThickness: 36 };

  new Chart(document.getElementById('dailyChart'), {
    type: 'bar',
    data: { labels: <%= dayLabels %>, datasets: [Object.assign({ label: 'Sales', data: <%= dayValues %> }, bar)] },
    options: { maintainAspectRatio: false,
      scales: { y: { beginAtZero: true, grid: grid, ticks: { callback: function (v) { return money.format(v); } } }, x: { grid: { display: false } } },
      plugins: { tooltip: { callbacks: { label: function (c) { return ' ' + money.format(c.parsed.y); } } } } }
  });
  new Chart(document.getElementById('categoryChart'), {
    type: 'bar',
    data: { labels: <%= catLabels %>, datasets: [Object.assign({ label: 'Revenue', data: <%= catValues %> }, bar)] },
    options: { indexAxis: 'y', maintainAspectRatio: false,
      scales: { x: { beginAtZero: true, grid: grid, ticks: { callback: function (v) { return money.format(v); } } }, y: { grid: { display: false } } },
      plugins: { tooltip: { callbacks: { label: function (c) { return ' ' + money.format(c.parsed.x); } } } } }
  });
  new Chart(document.getElementById('productChart'), {
    type: 'bar',
    data: { labels: <%= prodLabels %>, datasets: [Object.assign({ label: 'Units sold', data: <%= prodValues %> }, bar)] },
    options: { indexAxis: 'y', maintainAspectRatio: false,
      scales: { x: { beginAtZero: true, grid: grid, ticks: { precision: 0 } },
                y: { grid: { display: false }, ticks: { callback: function (v) { var l = this.getLabelForValue(v); return l.length > 26 ? l.slice(0, 25) + '…' : l; } } } },
      plugins: { tooltip: { callbacks: { label: function (c) { return ' ' + c.parsed.x + ' units'; } } } } }
  });
})();
</script>
<% } %>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
