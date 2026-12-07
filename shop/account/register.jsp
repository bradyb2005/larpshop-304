<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%
// New customer registration. GET shows the form; POST validates, creates the
// account and logs the new customer in.
request.setCharacterEncoding("UTF-8");
if (session.getAttribute("authenticatedUser") != null)
{
    redirect(request, response, "account/customer.jsp");
    return;
}
Map<String, String> form = readCustomerForm(request);
String userid = param(request, "userid");
List<String> errors = new ArrayList<>();

if ("POST".equalsIgnoreCase(request.getMethod()))
{
    errors.addAll(validateCustomerForm(form));
    if (!userid.matches("^[A-Za-z0-9_]{3,20}$"))
        errors.add("User ID must be 3 to 20 letters, numbers or underscores.");
    String password = request.getParameter("password");
    String pwProblem = passwordProblem(password, request.getParameter("confirm"));
    if (pwProblem != null)
        errors.add(pwProblem);

    if (errors.isEmpty())
    {
        try (Connection con = getConnection())
        {
            con.setTransactionIsolation(Connection.TRANSACTION_SERIALIZABLE);
            con.setAutoCommit(false);
            try
            {
                try (PreparedStatement ps = con.prepareStatement(
                         "SELECT SUM(CASE WHEN userid = ? THEN 1 ELSE 0 END), SUM(CASE WHEN email = ? THEN 1 ELSE 0 END) FROM customer"))
                {
                    ps.setString(1, userid);
                    ps.setString(2, form.get("email"));
                    try (ResultSet rs = ps.executeQuery())
                    {
                        rs.next();
                        if (rs.getInt(1) > 0) errors.add("That user ID is already taken.");
                        if (rs.getInt(2) > 0) errors.add("An account with that email already exists.");
                    }
                }
                if (errors.isEmpty())
                {
                    int newId;
                    try (PreparedStatement ps = con.prepareStatement(
                             "INSERT INTO customer (firstName, lastName, email, phonenum, address, city, state, postalCode, country, userid, password) "
                           + "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)", Statement.RETURN_GENERATED_KEYS))
                    {
                        int i = 1;
                        for (String v : form.values())
                            ps.setString(i++, v.isEmpty() ? null : v);
                        ps.setString(i++, userid);
                        ps.setString(i, password);
                        ps.executeUpdate();
                        try (ResultSet keys = ps.getGeneratedKeys())
                        {
                            keys.next();
                            newId = keys.getInt(1);
                        }
                    }
                    con.commit();
                    request.changeSessionId();
                    session.setAttribute("authenticatedUser", userid);
                    session.setAttribute("customerId", newId);
                    session.setAttribute("isAdmin", false);
                    con.setAutoCommit(true);
                    mergeSavedCart(con, session);   // keeps anything added before registering
                    flash(session, "success", "Welcome to LarpShop, " + form.get("firstName") + "! Your account is ready.");
                    redirect(request, response, "index.jsp");
                    return;
                }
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
            log("Unable to register customer", ex);
            errors.add("Unable to create your account right now. Please try again.");
        }
    }
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | Create Account</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<div class="panel narrow" style="max-width:680px">
  <h1>Create your account</h1>
  <%= errorList(errors) %>
  <form method="post" action="account/register.jsp" novalidate>
    <%@ include file="/WEB-INF/includes/customerfields.jspf" %>
    <h3>Sign-in details</h3>
    <div class="form-grid">
      <div class="field full"><label for="userid">User ID <small>(3-20 letters, numbers, _)</small></label>
        <input type="text" id="userid" name="userid" maxlength="20" pattern="[A-Za-z0-9_]{3,20}" required autocomplete="username" value="<%= escapeHtml(userid) %>"></div>
      <div class="field"><label for="password">Password <small>(8+ chars, a letter and a number)</small></label>
        <input type="password" id="password" name="password" minlength="8" maxlength="30" required autocomplete="new-password"></div>
      <div class="field"><label for="confirm">Confirm password</label>
        <input type="password" id="confirm" name="confirm" minlength="8" maxlength="30" required autocomplete="new-password"></div>
    </div>
    <button type="submit" class="btn btn-gold btn-block">Create Account</button>
  </form>
  <p class="center">Already have an account? <a href="account/login.jsp">Log in</a></p>
</div>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
