<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/auth.jspf" %>
<%
// Edit account details and (optionally) change the password.
request.setCharacterEncoding("UTF-8");
int customerId = sessionCustomerId(session);
Map<String, String> form = new LinkedHashMap<>();
List<String> errors = new ArrayList<>();

if ("POST".equalsIgnoreCase(request.getMethod()))
{
    form = readCustomerForm(request);
    errors.addAll(validateCustomerForm(form));
    String current = request.getParameter("currentPassword");
    String newPassword = request.getParameter("newPassword");
    boolean changePassword = newPassword != null && !newPassword.isEmpty();
    if (changePassword)
    {
        String pwProblem = passwordProblem(newPassword, request.getParameter("confirm"));
        if (pwProblem != null)
            errors.add(pwProblem);
    }

    if (errors.isEmpty())
    {
        try (Connection con = getConnection())
        {
            try (PreparedStatement ps = con.prepareStatement("SELECT 1 FROM customer WHERE email = ? AND customerId <> ?"))
            {
                ps.setString(1, form.get("email"));
                ps.setInt(2, customerId);
                try (ResultSet rs = ps.executeQuery()) { if (rs.next()) errors.add("Another account already uses that email."); }
            }
            if (changePassword)
            {
                try (PreparedStatement ps = con.prepareStatement("SELECT password FROM customer WHERE customerId = ?"))
                {
                    ps.setInt(1, customerId);
                    try (ResultSet rs = ps.executeQuery())
                    {
                        if (!rs.next() || current == null || !current.equals(rs.getString(1)))
                            errors.add("Your current password is incorrect.");
                    }
                }
            }
            if (errors.isEmpty())
            {
                String sql = "UPDATE customer SET firstName = ?, lastName = ?, email = ?, phonenum = ?, address = ?, "
                    + "city = ?, state = ?, postalCode = ?, country = ?" + (changePassword ? ", password = ?" : "")
                    + " WHERE customerId = ?";
                try (PreparedStatement ps = con.prepareStatement(sql))
                {
                    int i = 1;
                    for (String v : form.values())
                        ps.setString(i++, v.isEmpty() ? null : v);
                    if (changePassword)
                        ps.setString(i++, newPassword);
                    ps.setInt(i, customerId);
                    ps.executeUpdate();
                }
                flash(session, "success", changePassword ? "Your account and password were updated." : "Your account was updated.");
                redirect(request, response, "account/customer.jsp");
                return;
            }
        }
        catch (SQLException ex)
        {
            log("Unable to update account", ex);
            errors.add("Unable to save your changes right now.");
        }
    }
}
else
{
    try (Connection con = getConnection();
         PreparedStatement ps = con.prepareStatement(
             "SELECT firstName, lastName, email, phonenum, address, city, state, postalCode, country FROM customer WHERE customerId = ?"))
    {
        ps.setInt(1, customerId);
        try (ResultSet rs = ps.executeQuery())
        {
            if (rs.next())
                for (String[] f : CUSTOMER_FIELDS)
                    form.put(f[0], rs.getString(f[0]) == null ? "" : rs.getString(f[0]));
        }
    }
    catch (SQLException ex)
    {
        log("Unable to load account", ex);
        errors.add("Unable to load your account right now.");
    }
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | Edit Account</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<div class="panel narrow" style="max-width:680px">
  <h1>Edit account</h1>
  <%= errorList(errors) %>
  <form method="post" action="account/editaccount.jsp" novalidate>
    <%@ include file="/WEB-INF/includes/customerfields.jspf" %>
    <h3>Change password <small class="muted">(leave blank to keep your current password)</small></h3>
    <div class="form-grid">
      <div class="field full"><label for="currentPassword">Current password</label>
        <input type="password" id="currentPassword" name="currentPassword" maxlength="30" autocomplete="current-password"></div>
      <div class="field"><label for="newPassword">New password</label>
        <input type="password" id="newPassword" name="newPassword" minlength="8" maxlength="30" autocomplete="new-password"></div>
      <div class="field"><label for="confirm">Confirm new password</label>
        <input type="password" id="confirm" name="confirm" minlength="8" maxlength="30" autocomplete="new-password"></div>
    </div>
    <button type="submit" class="btn btn-gold">Save changes</button>
    <a class="btn btn-outline" href="account/customer.jsp">Cancel</a>
  </form>
</div>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
