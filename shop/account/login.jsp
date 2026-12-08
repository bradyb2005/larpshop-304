<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%
String loginMessage = (String) session.getAttribute("loginMessage");
session.removeAttribute("loginMessage");
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | Log In</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<div class="panel narrow">
  <h1>Log In</h1>
  <% if (loginMessage != null) { %><div class="flash flash-error"><%= escapeHtml(loginMessage) %></div><% } %>
  <form method="post" action="account/validateLogin.jsp">
    <div class="field"><label for="username">User ID</label>
      <input id="username" name="username" type="text" maxlength="20" required autofocus autocomplete="username"></div>
    <div class="field"><label for="password">Password</label>
      <input id="password" name="password" type="password" maxlength="30" required autocomplete="current-password"></div>
    <button type="submit" class="btn btn-gold btn-block">Log In</button>
  </form>
  <div class="test-logins">
    <p class="muted center"><small>Test accounts: fill in the form with</small></p>
    <p class="center test-login-buttons">
      <button type="button" class="btn btn-outline btn-sm" data-user="arnold" data-pass="304Arnold!">arnold</button>
      <button type="button" class="btn btn-outline btn-sm" data-user="bobby" data-pass="304Bobby!">bobby</button>
      <button type="button" class="btn btn-outline btn-sm" data-user="candace" data-pass="304Candace!">candace</button>
      <button type="button" class="btn btn-outline btn-sm" data-user="darren" data-pass="304Darren!">darren</button>
      <button type="button" class="btn btn-outline btn-sm" data-user="beth" data-pass="304Beth!">beth</button>
    </p>
  </div>
  <p class="center">New here? <a href="account/register.jsp">Create an account</a></p>
</div>
<script>
  // Test-account buttons fill in the login form; the user still clicks Log In.
  document.querySelectorAll('.test-logins [data-user]').forEach(function (b) {
    b.addEventListener('click', function () {
      document.getElementById('username').value = b.dataset.user;
      document.getElementById('password').value = b.dataset.pass;
      document.getElementById('password').focus();
    });
  });
</script>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
