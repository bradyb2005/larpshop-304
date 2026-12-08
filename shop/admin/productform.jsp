<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%@ include file="/WEB-INF/includes/common.jspf" %>
<%@ include file="/WEB-INF/includes/adminauth.jspf" %>
<%
// Add a product (no id) or edit one (?id=). Optionally creates a new category
// and, for new products, initial stock in a warehouse.
String adminPage = "products";
request.setCharacterEncoding("UTF-8");
Integer productId = parseIntOrNull(param(request, "id"));
boolean editing = productId != null;
boolean fromProductPage = editing && "product".equals(param(request, "from"));   // opened from the shop's product page
String backUrl = fromProductPage ? "products/product.jsp?id=" + productId : "admin/products.jsp";
Map<String, String> form = new HashMap<>();
List<String> errors = new ArrayList<>();

// Images available in img/ (product photos only, not logos or thumbnails).
List<String> imageFiles = new ArrayList<>();
String imgDir = application.getRealPath("/img");
if (imgDir != null)
{
    java.io.File[] files = new java.io.File(imgDir).listFiles();
    if (files != null)
        for (java.io.File f : files)
            if (f.isFile() && f.getName().matches("(?i)[A-Za-z0-9_.-]+\\.(jpe?g|png|webp|gif)"))
                imageFiles.add("img/" + f.getName());
    Collections.sort(imageFiles);
}

List<String[]> categories = new ArrayList<>();
List<String[]> warehouses = new ArrayList<>();
try (Connection con = getConnection(); Statement st = con.createStatement())
{
    try (ResultSet rs = st.executeQuery("SELECT categoryId, categoryName FROM category ORDER BY categoryName"))
    {
        while (rs.next()) categories.add(new String[] { String.valueOf(rs.getInt(1)), rs.getString(2) });
    }
    try (ResultSet rs = st.executeQuery("SELECT warehouseId, warehouseName FROM warehouse ORDER BY warehouseId"))
    {
        while (rs.next()) warehouses.add(new String[] { String.valueOf(rs.getInt(1)), rs.getString(2) });
    }
}
catch (SQLException ex)
{
    log("Unable to load product form lists", ex);
    errors.add("Unable to load categories.");
}

if ("POST".equalsIgnoreCase(request.getMethod()))
{
    // Optional image upload (multipart; limits are set in WEB-INF/web.xml).
    jakarta.servlet.http.Part upload = null;
    String uploadExt = null;
    try
    {
        upload = request.getPart("imageFile");
        if (upload != null && upload.getSize() == 0) upload = null;
    }
    catch (Exception ex)   // too large, or not a multipart request
    {
        errors.add("The image could not be uploaded. Images must be 5 MB or smaller.");
    }
    if (upload != null)
    {
        String fileName = upload.getSubmittedFileName() == null ? "" : upload.getSubmittedFileName();
        int dot = fileName.lastIndexOf('.');
        uploadExt = dot < 0 ? "" : fileName.substring(dot + 1).toLowerCase();
        if (uploadExt.equals("jpg")) uploadExt = "jpeg";
        String type = upload.getContentType() == null ? "" : upload.getContentType();
        if (upload.getSize() > 5L * 1024 * 1024)
            errors.add("The image must be 5 MB or smaller.");
        else if (!uploadExt.matches("jpeg|png|webp|gif") || !type.startsWith("image/"))
            errors.add("The image must be a JPEG, PNG, WebP or GIF file.");
    }

    for (String f : new String[] {"productName", "productPrice", "categoryId", "newCategory", "believability",
                                  "productDesc", "productImageURL", "initialQty", "warehouseId"})
        form.put(f, param(request, f));
    String name = form.get("productName");
    BigDecimal price = parseMoneyOrNull(form.get("productPrice"));
    Integer categoryId = parseIntOrNull(form.get("categoryId"));
    String newCategory = form.get("newCategory");
    Integer believability = form.get("believability").isEmpty() ? null : parseIntOrNull(form.get("believability"));
    String desc = form.get("productDesc");
    String image = form.get("productImageURL");
    Integer initialQty = form.get("initialQty").isEmpty() ? Integer.valueOf(0) : parseIntOrNull(form.get("initialQty"));
    Integer warehouseId = parseIntOrNull(form.get("warehouseId"));

    if (name.isEmpty() || name.length() > 80) errors.add("Name is required (at most 80 characters).");
    if (price == null || price.signum() <= 0 || price.compareTo(new BigDecimal("99999999.99")) > 0)
        errors.add("Price must be a positive amount.");
    if (!newCategory.isEmpty() && newCategory.length() > 50) errors.add("New category name must be at most 50 characters.");
    if (newCategory.isEmpty() && categoryId == null) errors.add("Choose a category or enter a new one.");
    if (!form.get("believability").isEmpty() && (believability == null || believability < 0 || believability > 100))
        errors.add("Believability must be a whole number from 0 to 100.");
    if (desc.length() > 1000) errors.add("Description must be at most 1000 characters.");
    if (!image.isEmpty() && !imageFiles.contains(image)) image = "";   // the current image must be one of ours
    if ("1".equals(param(request, "removeImage"))) image = "";
    if (!editing && (initialQty == null || initialQty < 0 || initialQty > 100000))
        errors.add("Initial stock must be a whole number from 0 to 100000.");

    java.nio.file.Path savedImage = null;
    if (errors.isEmpty() && upload != null)
    {
        // Save as img/<product-name>.<ext>, adding a number if that file already exists.
        String base = name.toLowerCase().replaceAll("[^a-z0-9]+", "_").replaceAll("^_+|_+$", "");
        if (base.isEmpty()) base = "product";
        if (base.length() > 60) base = base.substring(0, 60);
        java.nio.file.Path dir = java.nio.file.Paths.get(imgDir);
        java.nio.file.Path target = dir.resolve(base + "." + uploadExt);
        for (int n = 2; java.nio.file.Files.exists(target); n++)
            target = dir.resolve(base + "_" + n + "." + uploadExt);
        try (java.io.InputStream in = upload.getInputStream())
        {
            java.nio.file.Files.copy(in, target);
            savedImage = target;
            image = "img/" + target.getFileName();
        }
        catch (java.io.IOException ex)
        {
            log("Unable to save uploaded image", ex);
            errors.add("Unable to save the image.");
        }
    }

    if (errors.isEmpty())
    {
        try (Connection con = getConnection())
        {
            con.setAutoCommit(false);
            try
            {
                if (!newCategory.isEmpty())
                {
                    try (PreparedStatement ps = con.prepareStatement("SELECT categoryId FROM category WHERE categoryName = ?"))
                    {
                        ps.setString(1, newCategory);
                        try (ResultSet rs = ps.executeQuery()) { categoryId = rs.next() ? rs.getInt(1) : null; }
                    }
                    if (categoryId == null)
                    {
                        try (PreparedStatement ps = con.prepareStatement("INSERT INTO category (categoryName) VALUES (?)", Statement.RETURN_GENERATED_KEYS))
                        {
                            ps.setString(1, newCategory);
                            ps.executeUpdate();
                            try (ResultSet keys = ps.getGeneratedKeys()) { keys.next(); categoryId = keys.getInt(1); }
                        }
                    }
                }
                String sql = editing
                    ? "UPDATE product SET productName = ?, productPrice = ?, categoryId = ?, believability = ?, productDesc = ?, productImageURL = ? WHERE productId = ?"
                    : "INSERT INTO product (productName, productPrice, categoryId, believability, productDesc, productImageURL) VALUES (?, ?, ?, ?, ?, ?)";
                try (PreparedStatement ps = con.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS))
                {
                    ps.setString(1, name);
                    ps.setBigDecimal(2, price);
                    ps.setInt(3, categoryId);
                    if (believability == null) ps.setNull(4, Types.INTEGER); else ps.setInt(4, believability);
                    ps.setString(5, desc.isEmpty() ? null : desc);
                    ps.setString(6, image.isEmpty() ? null : image);
                    if (editing)
                    {
                        ps.setInt(7, productId);
                        if (ps.executeUpdate() != 1)
                            throw new SQLException("Product " + productId + " not found");
                    }
                    else
                    {
                        ps.executeUpdate();
                        try (ResultSet keys = ps.getGeneratedKeys()) { keys.next(); productId = keys.getInt(1); }
                    }
                }
                if (!editing && warehouseId != null)
                {
                    try (PreparedStatement ps = con.prepareStatement(
                             "INSERT INTO productinventory (productId, warehouseId, quantity, price) VALUES (?, ?, ?, ?)"))
                    {
                        ps.setInt(1, productId);
                        ps.setInt(2, warehouseId);
                        ps.setInt(3, initialQty);
                        ps.setBigDecimal(4, price);
                        ps.executeUpdate();
                    }
                }
                con.commit();
            }
            catch (SQLException ex)
            {
                con.rollback();
                throw ex;
            }
            flash(session, "success", (editing ? "Saved changes to " : "Added ") + name + ".");
            redirect(request, response, editing ? backUrl : "admin/products.jsp");
            return;
        }
        catch (SQLException ex)
        {
            log("Unable to save product", ex);
            errors.add("Unable to save the product.");
            if (savedImage != null)
                try { java.nio.file.Files.deleteIfExists(savedImage); } catch (java.io.IOException ignored) { }
        }
    }
}
else if (editing)
{
    try (Connection con = getConnection();
         PreparedStatement ps = con.prepareStatement(
             "SELECT productName, productPrice, categoryId, believability, productDesc, productImageURL FROM product WHERE productId = ?"))
    {
        ps.setInt(1, productId);
        try (ResultSet rs = ps.executeQuery())
        {
            if (!rs.next())
            {
                flash(session, "error", "That product does not exist.");
                redirect(request, response, "admin/products.jsp");
                return;
            }
            form.put("productName", rs.getString(1));
            form.put("productPrice", rs.getBigDecimal(2) == null ? "" : rs.getBigDecimal(2).toPlainString());
            form.put("categoryId", rs.getString(3));
            form.put("believability", rs.getString(4));
            form.put("productDesc", rs.getString(5));
            form.put("productImageURL", rs.getString(6));
        }
    }
    catch (SQLException ex)
    {
        log("Unable to load product", ex);
        errors.add("Unable to load this product.");
    }
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
<%@ include file="/WEB-INF/includes/head.jspf" %>
<title>LarpShop | <%= editing ? "Edit" : "Add" %> Product</title>
</head>
<body>
<%@ include file="/WEB-INF/includes/header.jspf" %>
<h1><%= editing ? "Edit product #" + productId : "Add a product" %></h1>
<%@ include file="/WEB-INF/includes/adminnav.jspf" %>
<%= errorList(errors) %>
<form method="post" action="admin/productform.jsp<%= editing ? "?id=" + productId + (fromProductPage ? "&amp;from=product" : "") : "" %>" class="panel" style="max-width:820px" enctype="multipart/form-data">
  <div class="form-grid">
    <div class="field full"><label for="productName">Name</label>
      <input type="text" id="productName" name="productName" maxlength="80" required value="<%= escapeHtml(form.get("productName")) %>"></div>
    <div class="field"><label for="productPrice">Price (CAD)</label>
      <input type="number" id="productPrice" name="productPrice" min="0.01" step="0.01" required value="<%= escapeHtml(form.get("productPrice")) %>"></div>
    <div class="field"><label for="believability">Believability % <small>(0-100)</small></label>
      <input type="number" id="believability" name="believability" min="0" max="100" value="<%= escapeHtml(form.get("believability")) %>"></div>
    <div class="field"><label for="categoryId">Category</label>
      <select id="categoryId" name="categoryId" data-icon-select>
        <% for (String[] c : categories) { %><option value="<%= c[0] %>" data-icon="<%= escapeHtml(categoryIconFlat(c[1])) %>" <%= c[0].equals(form.get("categoryId")) ? "selected" : "" %>><%= escapeHtml(c[1]) %></option><% } %>
      </select></div>
    <div class="field"><label for="newCategory">&hellip;or new category <small>(optional)</small></label>
      <input type="text" id="newCategory" name="newCategory" maxlength="50" value="<%= escapeHtml(form.get("newCategory")) %>"></div>
    <div class="field full"><label for="productDesc">Description</label>
      <textarea id="productDesc" name="productDesc" maxlength="1000" data-counter="desc-count"><%= escapeHtml(form.get("productDesc")) %></textarea>
      <div class="char-count" id="desc-count"></div></div>
    <% String currentImage = form.get("productImageURL") == null ? "" : form.get("productImageURL"); %>
    <div class="field full"><label for="imageFile">Image</label>
      <input type="hidden" name="productImageURL" value="<%= escapeHtml(currentImage) %>">
      <div class="image-upload">
        <div class="image-upload-preview">
          <img id="img-preview" src="<%= escapeHtml(currentImage) %>" alt="" <%= currentImage.isEmpty() ? "hidden" : "" %>>
          <span id="img-none" <%= currentImage.isEmpty() ? "" : "hidden" %>>No image</span>
        </div>
        <div class="image-upload-controls">
          <input type="file" id="imageFile" name="imageFile" accept="image/jpeg,image/png,image/webp,image/gif">
          <small>JPEG, PNG, WebP or GIF, up to 5 MB.<%= currentImage.isEmpty() ? "" : " Leave empty to keep the current image." %></small>
          <% if (!currentImage.isEmpty()) { %>
          <label class="check-label"><input type="checkbox" id="removeImage" name="removeImage" value="1"> Remove image</label>
          <% } %>
        </div>
      </div>
      <script>
        (function () {
          var file = document.getElementById('imageFile'), img = document.getElementById('img-preview'),
              none = document.getElementById('img-none'), remove = document.getElementById('removeImage'), original = img.getAttribute('src');
          var show = function (src) { img.hidden = !src; none.hidden = !!src; if (src) img.src = src; };
          file.addEventListener('change', function () {
            var tooBig = file.files[0] && file.files[0].size > 5 * 1024 * 1024;
            file.setCustomValidity(tooBig ? 'The image must be 5 MB or smaller.' : '');
            if (tooBig) file.reportValidity();
            if (file.files[0]) { show(URL.createObjectURL(file.files[0])); if (remove) remove.checked = false; }
            else show(remove && remove.checked ? '' : original);
          });
          if (remove) remove.addEventListener('change', function () {
            if (remove.checked) { file.value = ''; show(''); } else show(original);
          });
        })();
      </script>
    </div>
    <% if (!editing) { %>
    <div class="field"><label for="initialQty">Initial stock</label>
      <input type="number" id="initialQty" name="initialQty" min="0" max="100000" value="<%= escapeHtml(form.getOrDefault("initialQty", "0")) %>"></div>
    <div class="field"><label for="warehouseId">In warehouse</label>
      <select id="warehouseId" name="warehouseId">
        <% for (String[] w : warehouses) { %><option value="<%= w[0] %>" <%= w[0].equals(form.get("warehouseId")) ? "selected" : "" %>><%= escapeHtml(w[1]) %></option><% } %>
      </select></div>
    <% } %>
  </div>
  <button class="btn btn-gold" type="submit"><%= editing ? "Save changes" : "Add product" %></button>
  <a class="btn btn-outline" href="<%= backUrl %>">Cancel</a>
</form>
<%@ include file="/WEB-INF/includes/footer.jspf" %>
</body>
</html>
