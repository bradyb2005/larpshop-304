<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ page import="java.io.InputStream" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%
Integer productId = parseIntOrNull(param(request, "id"));
if (productId == null || productId <= 0)
{
    flash(session, "error", "Invalid product ID.");
    redirect(request, response, "products/listprod.jsp");
    return;
}
Integer customerId = sessionCustomerId(session);

String name = null, desc = null, imageUrl = null, category = null;
int categoryId = 0;
BigDecimal price = null;
int believability = 0, stock = 0, reviewCount = 0;
boolean hasBelievability = false, hasDatabaseImage = false;
double avgRating = 0;
boolean hasPurchased = false, hasReviewed = false;
StringBuilder reviewsHtml = new StringBuilder();
String related = "";
String dbError = null;

try (Connection con = getConnection())
{
    String sql = "SELECT p.productName, p.productPrice, p.productDesc, p.productImageURL, p.categoryId, c.categoryName, p.believability, "
        + "(SELECT COALESCE(SUM(quantity), 0) FROM productinventory WHERE productId = p.productId) AS stock, "
        + "CASE WHEN p.productImage IS NULL THEN 0 ELSE 1 END AS hasDbImage "
        + "FROM product p LEFT JOIN category c ON c.categoryId = p.categoryId WHERE p.productId = ?";
    try (PreparedStatement ps = con.prepareStatement(sql))
    {
        ps.setInt(1, productId);
        try (ResultSet rs = ps.executeQuery())
        {
            if (rs.next())
            {
                name = rs.getString("productName");
                price = rs.getBigDecimal("productPrice");
                desc = rs.getString("productDesc");
                imageUrl = existingImage(rs.getString("productImageURL"));
                category = rs.getString("categoryName");
                categoryId = rs.getInt("categoryId");
                believability = rs.getInt("believability");
                hasBelievability = !rs.wasNull();
                stock = rs.getInt("stock");
                hasDatabaseImage = rs.getInt("hasDbImage") == 1;
            }
        }
    }

    if (name != null)
    {
        try (PreparedStatement ps = con.prepareStatement(
                 "SELECT r.reviewRating, r.reviewDate, r.reviewComment, r.customerId, c.firstName, c.lastName "
               + "FROM review r JOIN customer c ON c.customerId = r.customerId WHERE r.productId = ? ORDER BY r.reviewDate DESC"))
        {
            ps.setInt(1, productId);
            try (ResultSet rs = ps.executeQuery())
            {
                int sum = 0;
                java.text.SimpleDateFormat df = new java.text.SimpleDateFormat("MMMM d, yyyy");
                while (rs.next())
                {
                    int rating = rs.getInt("reviewRating");
                    sum += rating;
                    reviewCount++;
                    if (customerId != null && customerId == rs.getInt("customerId"))
                        hasReviewed = true;
                    String last = rs.getString("lastName");
                    String reviewer = rs.getString("firstName") + (last == null || last.isEmpty() ? "" : " " + last.charAt(0) + ".");
                    reviewsHtml.append("<div class=\"review\">").append(stars(rating))
                        .append(" <strong>").append(escapeHtml(reviewer)).append("</strong>")
                        .append("<div class=\"review-meta\">Verified purchase &middot; ")
                        .append(rs.getTimestamp("reviewDate") == null ? "" : df.format(rs.getTimestamp("reviewDate")))
                        .append("</div><p>").append(escapeHtml(rs.getString("reviewComment"))).append("</p></div>");
                }
                if (reviewCount > 0)
                    avgRating = (double) sum / reviewCount;
            }
        }

        if (customerId != null)
        {
            try (PreparedStatement ps = con.prepareStatement(
                     "SELECT 1 FROM orderproduct op JOIN ordersummary os ON os.orderId = op.orderId "
                   + "WHERE os.customerId = ? AND op.productId = ?"))
            {
                ps.setInt(1, customerId);
                ps.setInt(2, productId);
                try (ResultSet rs = ps.executeQuery()) { hasPurchased = rs.next(); }
            }
        }
        related = alsoBought(con, productId, 4, sessionIsAdmin(session));
    }
}
catch (SQLException ex)
{
    log("Unable to retrieve product details", ex);
    dbError = "Unable to retrieve this product. Please try again later.";
}

if (dbError == null && name == null)
{
    flash(session, "error", "That product does not exist.");
    redirect(request, response, "products/listprod.jsp");
    return;
}

// Values kept after a failed review submission (see review.jsp).
String reviewDraft = (String) session.getAttribute("reviewDraft");
session.removeAttribute("reviewDraft");
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | <%= escapeHtml(name == null ? "Product" : name) %></title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<% if (dbError != null) { %>
<div class="flash flash-error"><%= escapeHtml(dbError) %></div>
<% } else { %>
<p class="muted"><a href="products/listprod.jsp">Shop</a> &rsaquo;
  <% if (category != null) { %><a href="products/listprod.jsp?category=<%= categoryId %>"><%= escapeHtml(category) %></a> &rsaquo; <% } %><%= escapeHtml(name) %></p>

<div class="product-layout">
  <div>
    <div class="product-photo">
      <% if (imageUrl != null) { %>
        <img src="<%= escapeHtml(imageUrl) %>" alt="<%= escapeHtml(name) %>">
      <% } else if (hasDatabaseImage) { %>
        <img src="products/displayImage.jsp?id=<%= productId %>" alt="<%= escapeHtml(name) %>">
      <% } else { %>
        <span class="no-img">Product photo coming soon</span>
      <% } %>
    </div>
    <% if (imageUrl != null && hasDatabaseImage) { %>
    <p class="muted">Also stored in the database:</p>
    <img src="products/displayImage.jsp?id=<%= productId %>" alt="<%= escapeHtml(name) %> (database image)" style="max-width:200px;border-radius:8px">
    <% } %>
  </div>

  <div class="product-info">
    <div class="product-topline">
      <% if (category != null) { %><a class="card-cat" href="products/listprod.jsp?category=<%= categoryId %>"><%= escapeHtml(category) %></a><% } %>
      <% if (sessionIsAdmin(session)) { %><a class="btn btn-sm btn-outline" href="admin/productform.jsp?id=<%= productId %>&amp;from=product">Edit product</a><% } %>
    </div>
    <h1><%= escapeHtml(name) %></h1>
    <div class="rating">
      <% if (reviewCount > 0) { %>
        <%= stars(avgRating) %> <%= String.format(Locale.CANADA, "%.1f", avgRating) %>
        <a href="products/product.jsp?id=<%= productId %>#reviews">(<%= reviewCount %> review<%= reviewCount == 1 ? "" : "s" %>)</a>
      <% } else { %><span class="muted">No reviews yet</span><% } %>
    </div>
    <p class="price"><%= price == null ? "Price unavailable" : money(price) %></p>
    <% if (hasBelievability) { %><%= believabilityBar(believability) %><% } %>
    <p><%= stockLabel(stock) %></p>
    <% if (desc != null && !desc.isBlank()) { %><p><%= escapeHtml(desc) %></p><% } %>

    <% if (price != null) { %>
    <form class="add-form buy-row" method="post" action="cart/addcart.jsp">
      <input type="hidden" name="id" value="<%= productId %>">
      <label for="qty" class="muted" style="margin:0">Qty</label>
      <input type="number" id="qty" name="qty" value="1" min="1" max="99">
      <button type="submit" class="btn btn-gold">Add to Cart</button>
    </form>
    <% } %>
    <p><a href="products/listprod.jsp">&larr; Continue shopping</a></p>
  </div>
</div>

<section id="reviews">
  <h2>Customer Reviews</h2>
  <div class="product-layout">
    <div class="panel">
      <% if (reviewCount == 0) { %><p class="muted">Nobody has reviewed this yet.</p><% } else { %><%= reviewsHtml %><% } %>
    </div>
    <div class="panel">
      <h3 style="margin-top:0">Write A Review</h3>
      <% if (customerId == null) { %>
        <p><a href="account/login.jsp">Log in</a> to review products you have purchased.</p>
      <% } else if (hasReviewed) { %>
        <p class="muted">You have already reviewed this product. Thanks!</p>
      <% } else if (!hasPurchased) { %>
        <p class="muted">Only customers who have bought this product can review it.</p>
      <% } else { %>
      <form method="post" action="products/review.jsp">
        <input type="hidden" name="productId" value="<%= productId %>">
        <div class="field">
          <label>Your rating</label>
          <div class="star-input">
            <% for (int i = 5; i >= 1; i--) { %>
              <input type="radio" id="star<%= i %>" name="rating" value="<%= i %>" required>
              <label for="star<%= i %>" title="<%= i %> star<%= i == 1 ? "" : "s" %>">&#9733;</label>
            <% } %>
          </div>
        </div>
        <div class="field">
          <label for="comment">Your review</label>
          <textarea id="comment" name="comment" minlength="10" maxlength="1000" required data-counter="comment-count"
            placeholder="How convincing was it? Did anyone notice?"><%= escapeHtml(reviewDraft) %></textarea>
          <div class="char-count" id="comment-count"></div>
        </div>
        <button type="submit" class="btn">Submit review</button>
      </form>
      <% } %>
    </div>
  </div>
</section>

<% if (!related.isEmpty()) { %>
<h2>Customers Who Bought This Also Bought</h2>
<div class="grid"><%= related %></div>
<% } %>
<% } %>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
