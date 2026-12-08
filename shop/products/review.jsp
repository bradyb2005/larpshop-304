<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%
// Saves a product review. Rules: logged in, POST only, rating 1-5, comment 10-1000
// characters, must have purchased the product, one review per customer per product.
request.setCharacterEncoding("UTF-8");
Integer productId = parseIntOrNull(param(request, "productId"));
if (!"POST".equalsIgnoreCase(request.getMethod()) || productId == null)
{
    redirect(request, response, "products/listprod.jsp");
    return;
}
String back = "products/product.jsp?id=" + productId;
Integer customerId = sessionCustomerId(session);
if (customerId == null)
{
    session.setAttribute("loginMessage", "Please log in to write a review.");
    session.setAttribute("returnTo", request.getContextPath() + "/" + back);
    redirect(request, response, "account/login.jsp");
    return;
}

Integer rating = parseIntOrNull(param(request, "rating"));
String comment = param(request, "comment").replaceAll("\\s+", " ");
String problem = null;
if (rating == null || rating < 1 || rating > 5)
    problem = "Choose a rating from 1 to 5 stars.";
else if (comment.length() < 10)
    problem = "Your review must be at least 10 characters.";
else if (comment.length() > 1000)
    problem = "Your review must be at most 1000 characters.";

if (problem == null)
{
    try (Connection con = getConnection())
    {
        boolean purchased;
        try (PreparedStatement ps = con.prepareStatement(
                 "SELECT 1 FROM orderproduct op JOIN ordersummary os ON os.orderId = op.orderId "
               + "WHERE os.customerId = ? AND op.productId = ?"))
        {
            ps.setInt(1, customerId);
            ps.setInt(2, productId);
            try (ResultSet rs = ps.executeQuery()) { purchased = rs.next(); }
        }
        boolean already;
        try (PreparedStatement ps = con.prepareStatement("SELECT 1 FROM review WHERE customerId = ? AND productId = ?"))
        {
            ps.setInt(1, customerId);
            ps.setInt(2, productId);
            try (ResultSet rs = ps.executeQuery()) { already = rs.next(); }
        }
        if (!purchased)
            problem = "You can only review products you have purchased.";
        else if (already)
            problem = "You have already reviewed this product.";
        else
        {
            try (PreparedStatement ps = con.prepareStatement(
                     "INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (?, GETDATE(), ?, ?, ?)"))
            {
                ps.setInt(1, rating);
                ps.setInt(2, customerId);
                ps.setInt(3, productId);
                ps.setString(4, comment);
                ps.executeUpdate();
            }
        }
    }
    catch (SQLException ex)
    {
        log("Unable to save review", ex);
        problem = "Unable to save your review. Please try again.";
    }
}

if (problem != null)
{
    flash(session, "error", problem);
    session.setAttribute("reviewDraft", comment);
}
else
{
    flash(session, "success", "Thanks! Your review has been posted.");
}
redirect(request, response, back);
%>
