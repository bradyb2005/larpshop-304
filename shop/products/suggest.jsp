<%@ page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%
// AJAX: up to 6 products whose name matches q, as JSON [{id, name, price}].
String term = param(request, "q");
StringBuilder json = new StringBuilder("[");
if (term.length() >= 2 && term.length() <= 80)
{
    String like = "%" + term.replace("[", "[[]").replace("%", "[%]").replace("_", "[_]") + "%";
    try (Connection con = getConnection();
         PreparedStatement ps = con.prepareStatement(
             "SELECT TOP 6 productId, productName, productPrice FROM product WHERE productName LIKE ? "
           + "ORDER BY CASE WHEN productName LIKE ? THEN 0 ELSE 1 END, productName"))
    {
        ps.setString(1, like);
        ps.setString(2, term.replace("[", "[[]").replace("%", "[%]").replace("_", "[_]") + "%");
        try (ResultSet rs = ps.executeQuery())
        {
            boolean first = true;
            while (rs.next())
            {
                if (!first) json.append(',');
                first = false;
                json.append("{\"id\":").append(rs.getInt(1))
                    .append(",\"name\":").append(jsonString(rs.getString(2)))
                    .append(",\"price\":").append(rs.getBigDecimal(3).toPlainString()).append('}');
            }
        }
    }
    catch (SQLException ex)
    {
        log("Search suggestions failed", ex);
    }
}
out.print(json.append(']'));
%>
