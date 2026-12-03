/* =====================================================================
   03_logic.sql  ·  RestaurantDB
   Restaurant Orders – Final Project Phase 1
   Lorik Krasniqi · Software Engineering · Cacttus Education 2026–2027

   Views and stored procedures. Run after 01_schema.sql and 02_seed.sql.
   Uses CREATE OR ALTER, so it is safe to run again.
   ===================================================================== */

USE RestaurantDB;
GO

/* =====================================================================
   VIEWS
   ===================================================================== */

-- One row per order with its table, waiter, status and total.
-- LEFT JOIN on OrderItems so an order without items still shows (total 0).
CREATE OR ALTER VIEW dbo.vw_OrderTotals
AS
SELECT  o.OrderId,
        o.OrderDate,
        t.TableNumber,
        e.FirstName + N' ' + e.LastName              AS WaiterName,
        s.Name                                       AS Status,
        CAST(ISNULL(SUM(oi.Qty * oi.UnitPrice), 0) AS DECIMAL(10,2)) AS Total
FROM        dbo.Orders        AS o
JOIN        dbo.DiningTables  AS t  ON t.TableId    = o.TableId
JOIN        dbo.Employees     AS e  ON e.EmployeeId = o.EmployeeId
JOIN        dbo.OrderStatuses AS s  ON s.StatusId   = o.StatusId
LEFT JOIN   dbo.OrderItems    AS oi ON oi.OrderId   = o.OrderId
GROUP BY o.OrderId, o.OrderDate, t.TableNumber, e.FirstName, e.LastName, s.Name;
GO

-- Orders that are still running in the restaurant (not paid, not cancelled).
-- Built on vw_OrderTotals so the total is calculated in one place only.
CREATE OR ALTER VIEW dbo.vw_OpenOrders
AS
SELECT  OrderId, OrderDate, TableNumber, WaiterName, Status, Total
FROM    dbo.vw_OrderTotals
WHERE   Status IN (N'Open', N'Served');
GO
