<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="shop/img/logos/larpshop-logo-dark.svg">
    <img src="shop/img/logos/larpshop-logo.svg" alt="LarpShop: Luxury Decoys &amp; Flex Props" width="480">
  </picture>
</p>

<p align="center"><em>Look rich. Spend less. Own nothing real.</em></p>

# LarpShop

COSC 304 Lab 10: Project Completion (development stream). A Java/JSP web store running on Tomcat with SQL Server.

LarpShop is a satirical luxury store that sells "flex props": things that look expensive but are cheap, hollow or don't work. Every product has a **believability** rating from 0 to 100%.

## Live link

**<https://larpshop.app>**

Hosted on an Azure VM with Docker Compose. Caddy handles HTTPS.

## Group members

| | Name | Student number | Email |
|---|---|---|---|
| <img src="shop/img/team/brady.jpg" alt="Brady Bracken" width="48"> | Brady Bracken | 40361743 | bradyryanbracken@gmail.com |
| <img src="shop/img/team/harrison.jpg" alt="Harrison Kayihura" width="48"> | Harrison Kayihura | 91642389 | harrisonkayihura@gmail.com |

## Running the project

### Local (Docker Desktop)

```bash
docker compose up -d --build
```

Then open <http://localhost/shop/>. SQL Server can take 1–2 minutes to start the first time.

```bash
docker compose logs --tail=100    # view logs
docker compose stop               # stop, keep data
docker compose down               # remove containers, keep the database
```

Don't run `docker compose down -v` unless you want to delete the database.

### GitHub Codespaces

1. On GitHub: **Code → Codespaces → Create codespace on main**. It runs `docker compose up -d --build` on startup.
2. In the **Ports** tab, open port **80** and go to `/shop/`.

### Resetting the database

Open `/shop/admin/loaddata.jsp` and click **Reset Database**. Do this once if your database was created before the Lab 10 schema changes. The page is open to anyone until an admin account exists; after that it's admin-only.

## Test accounts

The `admin` password isn't stored in the repo. Choose your own by creating a `.env` file in the project folder (it's git-ignored) before starting the shop:

```
LARPSHOP_ADMIN_PASSWORD=YourPassword1
```

Use letters and numbers only. The database setup and **Reset Database** both set the admin password from this file. Without a `.env`, the admin account has no password and nobody can log in as admin.

If your database already exists, apply a new password right away with:

```
docker compose up -d
docker exec cosc304-sqlserver /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P '304#sa#pw' -No -v AdminPw="YourPassword1" -i /scripts/admin_password.sql
```

| User ID | Password | Role |
|---|---|---|
| `arnold` | `304Arnold!` | Customer |
| `bobby` | `304Bobby!` | Customer |
| `candace` | `304Candace!` | Customer |
| `darren` | `304Darren!` | Customer |
| `beth` | `304Beth!` | Customer |

The login page has **Customer** and **Administrator** buttons that fill in `arnold` and `admin`. Only `admin` can open the admin pages.

## Feature walkthrough

All paths are under `/shop/`. The features follow the development stream marking sheet.

### Foundational functionality

| Feature | Where | How to test |
|---|---|---|
| Product listing, search, product details | `products/listprod.jsp`, `products/product.jsp` | Click **Shop**, search "larp", open a product |
| Shopping cart, checkout, ordering | `cart/` | Add items, open **Cart**, **Check Out**, enter a shipping address, place the order |
| Login/logout and order history | `account/login.jsp`, `account/profile.jsp` | Log in as `arnold`, open **My Orders** |
| Product page with images | `products/product.jsp` | Open any product |
| Sales report by day | `admin/index.jsp` | As `admin`, open **Admin**, then **Table** on "Sales By Day" |
| Transactional shipping | `admin/listorder.jsp`, `admin/ship.jsp` | Ship order 1 from LarpShop Decoy Vault (works). Ship order 3 from the same warehouse: it fails because only 1 green screen is in stock, lists every short item, and changes nothing. An order can't be shipped twice. |

### Additional features

| Feature | Where | How to test |
|---|---|---|
| Search, filtering and sorting | `products/listprod.jsp` | Search matches name, description and category. Filter by category (with icons), price, minimum believability and in-stock; sort by name, price, believability, rating or best selling. Results update without reloading. |
| Category pages | `products/listprod.jsp?category=N` | Click a category on the home page or a product card: banner with the category's icon, description and stats |
| Product reviews | `products/product.jsp`, `products/review.jsp` | As `arnold`, review product 7 or 10 (both bought). Must be logged in and have bought it; one review per product; 1–5 stars; 10–1000 characters. |
| Recommendations | `index.jsp`, `products/product.jsp` | Logged in: "Recommended For You" favours categories you buy, keep in your cart and rate highly, and skips what you already own. Product pages show "Customers Who Bought This Also Bought". |
| Cart editing | `cart/showcart.jsp` | Change quantities (totals update live), remove items, empty the cart |
| Cart saved between sessions | `cartitem` table | Log in, add items, log out, log back in: the cart comes back |
| Registration and account editing | `account/register.jsp`, `account/editaccount.jsp` | Register (unique user ID and email, password rules), then **My Account → Edit**. Changing the password needs the current one. |
| Orders and shipping | `admin/listorder.jsp` | Sortable columns, expandable item lists, a status tag per order, and a warehouse picker to ship from |
| Warehouse inventory | `admin/inventory.jsp` | One row per product with a quantity box for each warehouse. Click a warehouse card or name to see only that warehouse, with prices and a form to stock a product there. **+ Add warehouse** creates one in place. |
| Product management | `admin/products.jsp`, `admin/productform.jsp` | Add, edit and delete products (delete is blocked once a product has orders). Upload an image, pick a category or create one. Admins also get **Edit Item** on product cards and **Edit product** on product pages. |
| Dashboard and charts | `admin/index.jsp` | Totals, sales by day (chart or table), low stock, revenue by category and top products. Chart bars and labels link to the category or product. |
| AJAX and client-side features | `js/shop.js`, `products/suggest.jsp` | Add to cart without leaving the page, live cart totals, live filtering, search suggestions in the header, type-to-search product pickers, sortable admin tables |
| UI and navigation | `css/style.css`, `WEB-INF/includes/` | Branded layout, sticky header with search and cart count, category icons, mobile menu, confirmation before logging out |

## Project layout

| Path | Contents |
|---|---|
| `shop/index.jsp` | Home page |
| `shop/credits.jsp` | Credits page (linked in the footer) |
| `shop/products/` | Listing and search, product page, reviews, search suggestions |
| `shop/cart/` | Cart, checkout, order placement |
| `shop/account/` | Login, registration, account details, order history |
| `shop/admin/` | Dashboard, orders and shipping, products, inventory, database reset |
| `shop/WEB-INF/includes/` | Shared code: database connection, helpers, header, footer, login checks. Never served to the browser. |
| `shop/WEB-INF/web.xml` | Enables image uploads on the product form (5 MB limit) |
| `shop/css/`, `shop/js/` | Stylesheet and client-side script |
| `shop/img/` | Product photos (`img/thumbs/` has smaller copies for cards), logos and team photos |
| `ddl/` | SQL Server scripts that create and load the database |
| `lib/` | SQL Server JDBC driver |
| `docker-compose.yml`, `Dockerfile` | Tomcat and SQL Server setup |
| `.devcontainer/` | Codespaces setup |

## Product images

Photos are in `shop/img/`, named `<category>_<item>.jpeg` (for example `larptech_phone.jpeg`). Sample products get their image in `ddl/SQLServer_orderdb.ddl` (search for `productImageURL`). Images uploaded on the admin product form are saved to `shop/img/` under the product's name. A product with no image shows a "Photo coming soon" placeholder.

## Brand assets

All logos are SVGs in `shop/img/logos/`, using a gold gradient (`#9A7432` → `#EAD092` → `#8C6828`) and near-black `#141414`.

| Asset | File | Use |
|---|---|---|
| <img src="shop/img/logos/larpshop-logo.svg" width="200" alt="Main logo"> | `larpshop-logo.svg` | Main logo with tagline, light backgrounds |
| <img src="shop/img/logos/larpshop-navbar.svg" width="160" alt="Navbar logo"> | `larpshop-navbar.svg` | Wordmark, light backgrounds |
| <img src="shop/img/logos/larpshop-navbar-dark.svg" width="160" alt="Navbar logo, dark"> | `larpshop-navbar-dark.svg` | Site header (dark background) |
| <img src="shop/img/logos/larpshop-navbar-black.svg" width="160" alt="Black wordmark"> | `larpshop-navbar-black.svg` | One-colour wordmark, light backgrounds |
| <img src="shop/img/logos/larpshop-navbar-white.svg" width="160" alt="White wordmark"> | `larpshop-navbar-white.svg` | One-colour wordmark, dark backgrounds (footer) |
| <img src="shop/img/favicon.svg" width="40" alt="Favicon"> | `../favicon.svg` | Browser tab icon |

## Security notes

- Every SQL statement is a prepared statement, and all output is HTML-escaped.
- Admin pages check `isAdmin`. Customer pages require login and only show that customer's data.
- Cart prices always come from the database, never from the browser.
- Uploaded images must be JPEG, PNG, WebP or GIF and at most 5 MB.
- `WEB-INF/includes/jdbc.jspf` (which holds the database password) can't be requested from a browser.
- Passwords are stored in plain text, as in the course sample database.

## External sources and AI tools

| Tool / source | How it was used |
|---|---|
| Google Gemini (Nano Banana) | Generated all product photos and logos |
| Claude Code (Anthropic) | Helped write the Lab 10 features, page layouts and this README |
| Docker AI | Fixed a container error during setup |
| VS Code autocomplete | Code suggestions while editing |
| [Chart.js 4](https://www.chartjs.org/) (CDN) | Charts on the admin dashboard |
