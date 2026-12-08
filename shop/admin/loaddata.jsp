
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ page import="java.io.*,java.nio.file.*,java.nio.charset.StandardCharsets" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%
// Only administrators may reset the database once an admin account exists.
// Before that (first setup, or an older schema without customer.isAdmin) the
// page stays open so the database can be created or upgraded.
boolean adminExists = false;
try (Connection con = getConnection(); Statement st = con.createStatement();
     ResultSet rs = st.executeQuery("SELECT COUNT(*) FROM customer WHERE isAdmin = 1"))
{
    adminExists = rs.next() && rs.getInt(1) > 0;
}
catch (SQLException ex)
{
    adminExists = false;
}
if (adminExists && !sessionIsAdmin(session))
{
    if (session.getAttribute("authenticatedUser") == null)
    {
        session.setAttribute("loginMessage", "Please log in with an administrator account.");
        session.setAttribute("returnTo", request.getContextPath() + "/admin/loaddata.jsp");
        redirect(request, response, "account/login.jsp");
    }
    else
        response.sendError(403, "Administrator access required.");
    return;
}
String adminPage = "loaddata";
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | Database Setup</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<h1>Store Database</h1>
<% if (sessionIsAdmin(session)) { %><%@ include file="/WEB-INF/includes/adminnav.jspf" %><% } %>
<div class="panel">

<%
String fileName = "/opt/cosc304/ddl/SQLServer_orderdb.ddl";

if ("POST".equalsIgnoreCase(request.getMethod()))
{
    // The DDL creates the admin account without a password (so none is kept
    // in the repo). Use LARPSHOP_ADMIN_PASSWORD from .env, or else keep the
    // current one, so a reset doesn't lock admin out.
    String savedAdminPassword = System.getenv("LARPSHOP_ADMIN_PASSWORD");
    if (savedAdminPassword == null || savedAdminPassword.isBlank())
    {
        savedAdminPassword = null;
        try (Connection con = getConnection();
             PreparedStatement ps = con.prepareStatement(
                 "SELECT password FROM customer WHERE userid = 'admin'");
             ResultSet rs = ps.executeQuery())
        {
            if (rs.next())
                savedAdminPassword = rs.getString(1);
        }
        catch (SQLException ex)
        {
            savedAdminPassword = null;
        }
    }

    // Reset the database by executing the DDL script.
    try (Connection con = DriverManager.getConnection(urlForLoadData, uid, pw);
         Statement stmt = con.createStatement();
         BufferedReader reader = Files.newBufferedReader(
             Path.of(fileName), StandardCharsets.UTF_8))
    {
        StringBuilder batch = new StringBuilder();
        String line;

        // SQL Server scripts use GO to separate batches.
        while ((line = reader.readLine()) != null)
        {
            if (line.trim().equalsIgnoreCase("GO"))
            {
                if (!batch.toString().isBlank())
                    stmt.execute(batch.toString());

                batch.setLength(0);
            }
            else
            {
                batch.append(line).append("\n");
            }
        }

        // Execute the last batch if no final GO is present.
        if (!batch.toString().isBlank())
            stmt.execute(batch.toString());

        if (savedAdminPassword != null)
        {
            try (Connection con2 = getConnection();
                 PreparedStatement ps = con2.prepareStatement(
                     "UPDATE customer SET password = ? WHERE userid = 'admin'"))
            {
                ps.setString(1, savedAdminPassword);
                ps.executeUpdate();
            }
        }

        out.println("<div class=\"flash flash-success\">Database reset completed successfully.</div>");
        // Old session data may point at rows that no longer exist.
        getCart(session).clear();
    }
    catch (Exception ex)
    {
        log("Database reset failed", ex);
        out.println("<p><strong>Database reset failed.</strong> "
                  + "Check the Tomcat logs for details.</p>");
    }
}

// Check database connectivity and verify the tables.
try (Connection con = getConnection();
     Statement stmt = con.createStatement();
     ResultSet rst = stmt.executeQuery(
         "SELECT "
       + "(SELECT COUNT(*) FROM customer) AS customers, "
       + "(SELECT COUNT(*) FROM product) AS products, "
       + "(SELECT COUNT(*) FROM ordersummary) AS orders"))
{
    if (rst.next())
    {
        out.println("<h3>Database Connection Successful</h3>");
        out.println("<p>Customers: " + rst.getInt("customers") + "</p>");
        out.println("<p>Products: " + rst.getInt("products") + "</p>");
        out.println("<p>Orders: " + rst.getInt("orders") + "</p>");
    }
}
catch (SQLException ex)
{
    log("Database connectivity check failed", ex);
    out.println("<p><strong>Unable to access the store database.</strong></p>");
    out.println("<p>Check that Docker and SQL Server are running "
              + "and that the database has been initialized.</p>");
}
%>

<hr>

<h3>Reset Database</h3>
<p>
Resetting the database will delete existing orders, customers,
products, and other store data, and restore the original sample data.
</p>

<form method="post" action="admin/loaddata.jsp" data-confirm="Reset database and delete existing data?">
    <button type="submit" class="btn btn-danger">Reset Database</button>
</form>
</div>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
