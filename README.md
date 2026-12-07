<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="shop/img/logos/larpshop-logo-dark.svg">
    <img src="shop/img/logos/larpshop-logo.svg" alt="LarpShop: Luxury Decoys &amp; Flex Props" width="480">
  </picture>
</p>

<p align="center"><em>Look rich. Spend less. Own nothing real.</em></p>

# LarpShop

COSC 304 Lab 10: Project Completion (development stream). Java/JSP web store on Tomcat with SQL Server.

LarpShop is a satirical luxury store selling "flex props": items that look expensive and high-status but are cheap, hollow, or non-functional inside. Every product has a **believability** rating (0–100%).

## Group members
| Name | Student number | Email |
|---|---|---|
| Brady Bracken | 40361743 | bradyryanbracken@gmail.com |
| Harrison Kayihura | TODO | harrisonkayihura@gmail.com |

## Running the project

### Option A: GitHub Codespaces
1. On GitHub: **Code → Codespaces → Create codespace on main**.
2. On startup the codespace runs `docker compose up -d --build`. SQL Server can take 1–2 minutes to be ready the first time.
3. Open the **Ports** tab and open port **80**, then go to `/shop/`.
4. Visit `/shop/admin/loaddata.jsp` to check the database connection (it also has a **Reset Database** button).

### Option B: Local Docker Desktop
```bash
docker compose up -d --build
docker compose ps
```
Then open http://localhost/shop/

Useful commands:
```bash
docker compose logs --tail=100    # view logs
docker compose stop               # stop, keep data
docker compose down               # remove containers, keep database volume
```
Do **not** run `docker compose down -v` unless you want to delete the database.

### Upgrading an existing database
The Lab 10 schema adds `customer.isAdmin`, `cartitem` and `shipment.orderId`. If your database volume was created before this, open `/shop/admin/loaddata.jsp` and click **Reset Database** once. The page is open to anyone until an admin account exists; after that it is admin-only.

## Project layout
| Path | Purpose |
|---|---|
| `shop/index.jsp` | Home page |
| `shop/products/` | Product listing/search, product details, reviews, search suggestions, database images |
| `shop/cart/` | Add to cart, update cart, cart page, checkout, order placement |
| `shop/account/` | Login/logout, registration, account details and editing, order history |
| `shop/admin/` | Dashboard and charts, orders and shipping, inventory, product management, database reset |
| `shop/WEB-INF/includes/` | Shared fragments (DB connection, helpers, header/footer, auth checks); never served directly |
| `shop/css/`, `shop/js/` | Stylesheet and client-side script (AJAX) |
| `shop/img/` | Product photos; `img/thumbs/` holds small versions for product cards |
| `ddl/` | SQL Server scripts that create and load the databases |
| `lib/` | SQL Server JDBC driver |
| `examples/` | Course examples (reference only) |
| `docker-compose.yml`, `Dockerfile` | Tomcat + SQL Server environment |
| `.devcontainer/` | Codespaces configuration |

## Brand assets
All logos are SVGs in `shop/img/logos/`, using the gold-foil gradient (`#9A7432` → `#EAD092` → `#8C6828`) with near-black `#141414`.

| Asset | File | Use |
|---|---|---|
| <img src="shop/img/logos/larpshop-logo.svg" width="200" alt="Main logo"> | `larpshop-logo.svg` | Main logo with tagline (light backgrounds) |
| <img src="shop/img/logos/larpshop-navbar.svg" width="160" alt="Navbar logo"> | `larpshop-navbar.svg` | Site header / navbar |
| <img src="shop/img/logos/larpshop-navbar-black.svg" width="160" alt="Black wordmark"> | `larpshop-navbar-black.svg` | One-colour wordmark, light backgrounds |
| <img src="shop/img/logos/larpshop-navbar-white.svg" width="160" alt="White wordmark"> | `larpshop-navbar-white.svg` | One-colour wordmark, dark backgrounds |
| <img src="shop/img/favicon.svg" width="40" alt="Favicon"> | `../favicon.svg` | Browser tab icon |

## Website URL
TODO (if deployed)

## Login credentials
| User ID | Password |
|---|---|
| arnold | 304Arnold! |
| bobby | 304Bobby! |
| candace | 304Candace! |
| darren | 304Darren! |
| beth | 304Beth! |
| admin | 304Admin! (administrator) |

Only accounts with `isAdmin = 1` (the `admin` user) can open the admin pages.

**Test card for checkout:** `4111 1111 1111 1111`, any future expiry, any 3-digit security code. No real payment is taken; only the last 4 digits are stored when "save card" is ticked.

## Product images
Images live in `shop/img/` and are named `<category>_<item>.jpeg` (e.g. `larptech_phone.jpeg`). The file for each product is set in `ddl/SQLServer_orderdb.ddl` (search for `productImageURL`). A product without an image file shows a "photo coming soon" placeholder.

## Feature walkthrough
All paths are under `/shop/`. Features map to developProjectFeatureMarking.

### Foundational functionality
| Feature | Where | How to test |
|---|---|---|
| Product listing, search, product details | `products/listprod.jsp`, `products/product.jsp` | Click **Shop**, search "larp", open any product |
| Shopping cart, checkout, ordering | `cart/addcart.jsp`, `cart/showcart.jsp`, `cart/checkout.jsp`, `cart/order.jsp` | Add items, open **Cart**, **Check Out**, place an order with the test card |
| Login/logout and customer order history | `account/login.jsp`, `account/logout.jsp`, `account/profile.jsp` | Log in as `arnold`, open **My Orders** |
| Product page with images | `products/product.jsp`, `products/displayImage.jsp` | Open any product; items without a photo show a placeholder |
| Administrator sales reporting | `admin/index.jsp` | Log in as `admin`, open **Admin**: "Sales Report By Day" table |
| Transactional shipping and inventory updates | `admin/ship.jsp`, `admin/listorder.jsp` | `admin/ship.jsp?orderId=1` succeeds; `?orderId=3` fails (only 1 green screen) and rolls back; shipping an order twice is refused |

### Additional development features
| Feature | Where | How to test |
|---|---|---|
| Advanced search, filtering, sorting | `products/listprod.jsp` | Search matches name, description and category; filter by category, price range, minimum believability, in stock; sort by name, price, believability, rating, best selling |
| Product reviews and validation | `products/product.jsp`, `products/review.jsp` | As `arnold`, review product 7 or 10 (bought). Rules: logged in, verified purchase, one review per product, 1-5 stars, 10-1000 characters |
| Personalized recommendations | `index.jsp`, `products/product.jsp`, `WEB-INF/includes/common.jspf` (`recommendationsFor`, `alsoBought`) | Logged in with history: "Recommended for you" weights categories you buy, keep in your cart and rate highly and leaves out what you own. Product pages show "Customers who bought this also bought" |
| Cart quantity updates and removing items | `cart/showcart.jsp`, `cart/updatecart.jsp` | Change a quantity (totals update live), **Remove**, **Empty cart** |
| Cart stored in database between sessions | `cartitem` table, `common.jspf` (`saveCart`, `mergeSavedCart`) | Log in, add items, log out (cart empties), log back in: the cart is restored |
| User registration and account editing | `account/register.jsp`, `account/editaccount.jsp`, `account/customer.jsp` | **Register** (unique user ID and email, password rules), then **My Account &rarr; Edit** (password change needs the current password) |
| Authenticated checkout with payment and shipping | `cart/checkout.jsp`, `cart/order.jsp` | Checkout requires login; address is prefilled; card type, Luhn-checked number, expiry and CVV are validated; cards can be saved and reused |
| View and update warehouse inventory | `admin/inventory.jsp` | Filter by warehouse/product/low stock, edit quantity and price, stock a product, add a warehouse |
| Administrator product management | `admin/products.jsp`, `admin/productform.jsp` | Add (with new category, image picker, initial stock), edit, delete (blocked for products with past orders) |
| Advanced reporting with charts | `admin/index.jsp` | KPI tiles, bar charts of sales by day, revenue by category and top products, low-stock list |
| AJAX / client-side interactivity | `js/shop.js`, `products/suggest.jsp` | Add to cart without leaving the page (badge updates), live cart totals, live filtering and sorting, header search suggestions (arrow keys work), review character counter |
| UI/navigation improvements | `css/style.css`, `WEB-INF/includes/header.jspf` | Consistent branded layout, sticky header with search and cart badge, product cards, mobile menu, flash messages |

### Security notes
- All SQL uses prepared statements; all output is HTML-escaped.
- Admin pages check `isAdmin`; customer pages require login and only show the logged-in customer's data.
- Cart prices always come from the database, never from the URL.
- `WEB-INF/includes/jdbc.jspf` (DB password) cannot be requested from a browser.
- Passwords are stored in plain text, as in the course sample database.

## External sources / AI assistance
| Tool / source | How it was used |
|---|---|
| Google Gemini (Nano Banana 2.1) | Generated all product images (`shop/img/`) and all logos (`shop/img/logos/`, `shop/img/favicon.svg`). |
| Claude Code (Anthropic) | Helped implement the Lab 10 features, folder reorganization and README walkthrough. |
| [Chart.js 4](https://www.chartjs.org/) (CDN) | Charts on the admin dashboard. |
