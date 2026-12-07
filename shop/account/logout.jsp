<%@ include file="/WEB-INF/includes/common.jspf" %>
<%
// The cart is already saved in the database for this customer, so start a clean session.
session.invalidate();
HttpSession fresh = request.getSession(true);
flash(fresh, "info", "You have been logged out. Your cart will be waiting when you log back in.");
redirect(request, response, "index.jsp");
%>
