<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%
// Adds a product to the cart. Name and price always come from the database, never
// from the request. Accepts GET (Lab 7 links) or POST; ajax=1 returns JSON.
boolean ajax = "1".equals(param(request, "ajax"));
Integer productId = parseIntOrNull(param(request, "id"));
Integer qty = parseIntOrNull(param(request, "qty"));
if (qty == null) qty = 1;

String message = null;
String productName = null;
if (productId == null || productId <= 0 || qty < 1 || qty > 99)
{
    message = "Invalid product or quantity.";
}
else
{
    try (Connection con = getConnection();
         PreparedStatement ps = con.prepareStatement("SELECT productName, productPrice FROM product WHERE productId = ?"))
    {
        ps.setInt(1, productId);
        try (ResultSet rs = ps.executeQuery())
        {
            if (!rs.next() || rs.getBigDecimal("productPrice") == null)
                message = "That product is not available.";
            else
            {
                productName = rs.getString("productName");
                HashMap<String, ArrayList<Object>> cart = getCart(session);
                String key = String.valueOf(productId);
                ArrayList<Object> item = cart.get(key);
                if (item == null)
                {
                    item = new ArrayList<>();
                    item.add(key);
                    item.add(productName);
                    item.add(rs.getBigDecimal("productPrice").toPlainString());
                    item.add(Math.min(qty, 99));
                    cart.put(key, item);
                }
                else
                {
                    item.set(1, productName);
                    item.set(2, rs.getBigDecimal("productPrice").toPlainString());
                    item.set(3, Math.min((Integer) item.get(3) + qty, 99));
                }
            }
        }
        if (message == null)
            saveCart(con, session);
    }
    catch (SQLException ex)
    {
        log("Unable to add to cart", ex);
        if (productName == null)
            message = "Unable to add this product right now.";
    }
}

if (ajax)
{
    response.setContentType("application/json; charset=UTF-8");
    if (message != null)
        response.setStatus(400);
    out.print("{\"ok\":" + (message == null) + ",\"count\":" + cartCount(session)
        + ",\"name\":" + jsonString(productName) + ",\"message\":" + jsonString(message) + "}");
    return;
}
if (message != null)
    flash(session, "error", message);
else
    flash(session, "success", "Added " + productName + " to your cart.");
redirect(request, response, "cart/showcart.jsp");
%>
