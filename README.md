# brady-and-harrison-304

COSC 304 Lab 10: Project Completion. Java/JSP web store on Tomcat with SQL Server.

Group members: TODO (names, student numbers, emails for the badge)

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

## Website URL
TODO (if deployed)

## Login credentials
TODO (customer and admin accounts for the TAs)

## Feature walkthrough
TODO (list each feature, where to find it, and how to test it; matches developProjectFeatureMarking.docx)

## External sources / AI assistance
TODO
