<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%
// Changes a cart line's quantity (0 removes it) or empties the cart (action=clear).
// POST only. ajax=1 returns JSON with the new totals; otherwise redirects to the cart.
boolean ajax = "1".equals(param(request, "ajax"));
String message = null;
boolean removed = false;
int newQty = 0;
BigDecimal lineTotal = BigDecimal.ZERO;
HashMap<String, ArrayList<Object>> cart = getCart(session);

if (!"POST".equalsIgnoreCase(request.getMethod()))
{
    message = "Cart changes must be submitted with a form.";
}
else if ("clear".equals(param(request, "action")))
{
    cart.clear();
    removed = true;
}
else
{
    String id = param(request, "id");
    Integer qty = parseIntOrNull(param(request, "qty"));
    ArrayList<Object> item = cart.get(id);
    if (item == null)
        message = "That item is no longer in your cart.";
    else if (qty == null || qty < 0 || qty > 99)
        message = "Quantity must be between 0 and 99.";
    else if (qty == 0)
    {
        cart.remove(id);
        removed = true;
    }
    else
    {
        item.set(3, qty);
        newQty = qty;
        lineTotal = new BigDecimal(item.get(2).toString()).multiply(BigDecimal.valueOf(qty));
    }
}
if (message == null)
    saveCartQuietly(session);

if (ajax)
{
    response.setContentType("application/json; charset=UTF-8");
    if (message != null)
        response.setStatus(400);
    out.print("{\"ok\":" + (message == null) + ",\"removed\":" + removed + ",\"qty\":" + newQty
        + ",\"lineTotal\":" + lineTotal.toPlainString() + ",\"total\":" + cartTotal(session).toPlainString()
        + ",\"count\":" + cartCount(session) + ",\"message\":" + jsonString(message) + "}");
    return;
}
if (message != null)
    flash(session, "error", message);
redirect(request, response, "cart/showcart.jsp");
%>
