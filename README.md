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
4. Visit `/shop/loaddata.jsp` to check the database connection (it also has a **Reset Database** button).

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

## Project layout
| Path | Purpose |
|---|---|
| `shop/` | The web store (JSP pages) |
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

## Product images
Images live in `shop/img/` and are named `<category>_<item>.jpeg` (e.g. `larptech_phone.jpeg`). The file for each product is set in `ddl/SQLServer_orderdb.ddl` (search for `productImageURL`). A product without an image file shows a "photo coming soon" placeholder.

## Feature walkthrough
TODO (list each feature, where to find it, and how to test it; matches developProjectFeatureMarking.docx)

## External sources / AI assistance
| Tool / source | How it was used |
|---|---|
| Google Gemini (Nano Banana 2.1) | Generated all product images (`shop/img/`) and all logos (`shop/img/logos/`, `shop/img/favicon.svg`). |
