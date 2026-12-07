<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%
request.setCharacterEncoding("UTF-8");
String username = param(request, "username");
String password = request.getParameter("password");
Integer customerId = null;
boolean isAdmin = false;

if ("POST".equalsIgnoreCase(request.getMethod()) && !username.isEmpty() && password != null && !password.isEmpty())
{
    try (Connection con = getConnection())
    {
        try (PreparedStatement ps = con.prepareStatement(
                 "SELECT customerId, userid, isAdmin, password FROM customer WHERE userid = ?"))
        {
            ps.setString(1, username);
            try (ResultSet rs = ps.executeQuery())
            {
                // Compare in Java: the default SQL Server collation is case-insensitive.
                if (rs.next() && password.equals(rs.getString("password")))
                {
                    customerId = rs.getInt("customerId");
                    username = rs.getString("userid");
                    isAdmin = rs.getBoolean("isAdmin");
                }
            }
        }
        if (customerId != null)
        {
            request.changeSessionId();   // prevent session fixation
            session.setAttribute("authenticatedUser", username);
            session.setAttribute("customerId", customerId);
            session.setAttribute("isAdmin", isAdmin);
            mergeSavedCart(con, session);   // restore the cart saved last time
        }
    }
    catch (SQLException ex)
    {
        log("Unable to validate login", ex);
    }
}

if (customerId != null)
{
    session.removeAttribute("loginMessage");
    String returnTo = (String) session.getAttribute("returnTo");
    session.removeAttribute("returnTo");
    int saved = cartCount(session);
    flash(session, "success", "Welcome back, " + username + "!"
        + (saved > 0 ? " Your cart has " + saved + (saved == 1 ? " item." : " items.") : ""));
    if (returnTo != null && returnTo.startsWith(request.getContextPath() + "/") && !returnTo.contains("//"))
        response.sendRedirect(returnTo);
    else
        redirect(request, response, "index.jsp");
}
else
{
    session.setAttribute("loginMessage", "Invalid user ID or password.");
    redirect(request, response, "account/login.jsp");
}
%>
