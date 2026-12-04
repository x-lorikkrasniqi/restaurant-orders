# Restaurant Orders

Lorik Krasniqi · Software Engineering · Cacttus Education 2026–2027 · Final Project Phase 1

Restaurant Orders replaces the paper order block of a small restaurant with a SQL Server database (`RestaurantDB`). It manages the menu and its categories, the dining tables, the waiters and managers, the orders with their items, and the payments. Order totals are always calculated from the stored items, and a stored procedure pays an order inside one transaction. Report queries show revenue per category, the best waiters, items that were never ordered, the top items per category and orders above the average value. The Phase 1 document is in `docs/Phase1_Lorik_Krasniqi.docx`.

## Requirements

- Docker Desktop
- A SQL client (Azure Data Studio, DataGrip, VS Code with the mssql extension) or the `sqlcmd` that ships inside the container

## 1. Start SQL Server in Docker (Apple Silicon)

SQL Server has no ARM image, so on an Apple Silicon Mac it must run with `--platform linux/amd64`.
Replace `<YourPassword>` with your own strong password (at least 8 characters, upper case, lower case, digit and symbol).

```bash
docker run --platform linux/amd64 \
  -e "ACCEPT_EULA=Y" \
  -e "MSSQL_SA_PASSWORD=<YourPassword>" \
  -p 1433:1433 \
  --name sqlserver \
  -d mcr.microsoft.com/mssql/server:2022-latest
```

## 2. Run the scripts in this order

| Step | Script              | What it does                                                               |
|------|---------------------|----------------------------------------------------------------------------|
| 1    | `db/01_schema.sql`  | Drops and re-creates `RestaurantDB` with all tables and named constraints  |
| 2    | `db/02_seed.sql`    | Inserts the test data, including edge cases                                |
| 3    | `db/03_logic.sql`   | Creates views and stored procedures, runs the reports and the EXEC calls   |

With `sqlcmd` inside the container:

```bash
for f in 01_schema 02_seed 03_logic; do
  docker cp db/$f.sql sqlserver:/tmp/$f.sql
  docker exec sqlserver /opt/mssql-tools18/bin/sqlcmd \
    -S localhost -U sa -P "<YourPassword>" -C -b -i /tmp/$f.sql
done
```

The last statement of `03_logic.sql` tries to pay order 19, which is already paid. It fails **on purpose** with `Order is already paid`, which shows the error handling of `usp_PayOrder`.

## Optional test page (not part of Phase 1)

A minimal Spring Boot page (Java 25, Maven, JdbcTemplate, Thymeleaf) to try the database in a browser. It only calls the existing views and procedures; all logic stays in SQL.

1. Run the three scripts above so `RestaurantDB` exists.
2. Give the app the database password, either way:
   - copy `src/main/resources/application-dev.properties.example` to `application-dev.properties` (git-ignored) and fill in your password, or
   - set the environment variable: `export DB_PASSWORD='<YourPassword>'`
3. Start it from the project root:

   ```bash
   ./mvnw spring-boot:run
   ```

4. Open <http://localhost:8080>:
   - `/`: the menu (`usp_MenuItem_GetAll`), open orders (`vw_OpenOrders`) and a **Pay order** form (`usp_PayOrder`). Paying order 19 shows the red error `Order is already paid`.
   - `/reports`: the 5 report queries, read directly from `db/03_logic.sql`.

Paying an order changes the data. Run the three scripts again to reset it.
