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


/* =====================================================================
   STORED PROCEDURES – CRUD for MenuItems
   Each procedure checks its input first and stops with THROW and a
   clear message if something is wrong. Error numbers:
     50001 Menu item not found          50004 Name is required
     50002 Price must be greater than 0 50005 A menu item with this name already exists
     50003 Category does not exist      50006 IsAvailable must be 0 or 1
   ===================================================================== */

-- CREATE: adds a new menu item and returns its new MenuItemId.
CREATE OR ALTER PROCEDURE dbo.usp_MenuItem_Insert
    @CategoryId   INT,
    @Name         NVARCHAR(80),
    @Description  NVARCHAR(200) = NULL,
    @Price        DECIMAL(8,2)
AS
BEGIN
    SET NOCOUNT ON;

    SET @Name = LTRIM(RTRIM(@Name));

    IF @Name IS NULL OR @Name = N''
        THROW 50004, 'Name is required', 1;

    IF @Price IS NULL OR @Price <= 0
        THROW 50002, 'Price must be greater than 0', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE CategoryId = @CategoryId)
        THROW 50003, 'Category does not exist', 1;

    IF EXISTS (SELECT 1 FROM dbo.MenuItems WHERE Name = @Name)
        THROW 50005, 'A menu item with this name already exists', 1;

    INSERT INTO dbo.MenuItems (CategoryId, Name, Description, Price)
    VALUES (@CategoryId, @Name, @Description, @Price);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS MenuItemId;
END;
GO

-- UPDATE: changes every field of an existing menu item.
CREATE OR ALTER PROCEDURE dbo.usp_MenuItem_Update
    @MenuItemId   INT,
    @CategoryId   INT,
    @Name         NVARCHAR(80),
    @Description  NVARCHAR(200) = NULL,
    @Price        DECIMAL(8,2),
    @IsAvailable  BIT
AS
BEGIN
    SET NOCOUNT ON;

    SET @Name = LTRIM(RTRIM(@Name));

    IF NOT EXISTS (SELECT 1 FROM dbo.MenuItems WHERE MenuItemId = @MenuItemId)
        THROW 50001, 'Menu item not found', 1;

    IF @Name IS NULL OR @Name = N''
        THROW 50004, 'Name is required', 1;

    IF @Price IS NULL OR @Price <= 0
        THROW 50002, 'Price must be greater than 0', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE CategoryId = @CategoryId)
        THROW 50003, 'Category does not exist', 1;

    -- Another item (not this one) already uses the name?
    IF EXISTS (SELECT 1 FROM dbo.MenuItems WHERE Name = @Name AND MenuItemId <> @MenuItemId)
        THROW 50005, 'A menu item with this name already exists', 1;

    IF @IsAvailable IS NULL
        THROW 50006, 'IsAvailable must be 0 or 1', 1;

    UPDATE dbo.MenuItems
    SET    CategoryId  = @CategoryId,
           Name        = @Name,
           Description = @Description,
           Price       = @Price,
           IsAvailable = @IsAvailable
    WHERE  MenuItemId  = @MenuItemId;
END;
GO

-- DELETE (soft): the item is only hidden (IsAvailable = 0), not removed,
-- because old OrderItems still point to it (FK_OrderItems_MenuItems).
CREATE OR ALTER PROCEDURE dbo.usp_MenuItem_Delete
    @MenuItemId   INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.MenuItems WHERE MenuItemId = @MenuItemId)
        THROW 50001, 'Menu item not found', 1;

    UPDATE dbo.MenuItems
    SET    IsAvailable = 0
    WHERE  MenuItemId  = @MenuItemId;
END;
GO

-- READ: the whole menu with the category name, grouped by category.
-- Unavailable items are included (IsAvailable column) so a manager can
-- see and re-enable them.
CREATE OR ALTER PROCEDURE dbo.usp_MenuItem_GetAll
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  m.MenuItemId,
            c.Name        AS CategoryName,
            m.Name,
            m.Description,
            m.Price,
            m.IsAvailable
    FROM    dbo.MenuItems  AS m
    JOIN    dbo.Categories AS c ON c.CategoryId = m.CategoryId
    ORDER BY c.Name, m.Name;
END;
GO


/* =====================================================================
   STORED PROCEDURE – usp_PayOrder
   Pays an order in one transaction: checks the order, calculates the
   total from OrderItems, inserts the payment and closes the order.
   If any step fails, everything is rolled back and the error is
   re-thrown to the caller. Error numbers:
     50010 Order not found              50013 Method must be Cash or Card
     50011 Order is already paid        50014 Order has no items
     50012 Order is cancelled
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.usp_PayOrder
    @OrderId  INT,
    @Method   NVARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Status NVARCHAR(20),
            @Total  DECIMAL(10,2);

    BEGIN TRY
        BEGIN TRANSACTION;

        -- UPDLOCK: no one else can pay the same order at the same time
        SELECT  @Status = s.Name
        FROM    dbo.Orders        AS o WITH (UPDLOCK, HOLDLOCK)
        JOIN    dbo.OrderStatuses AS s ON s.StatusId = o.StatusId
        WHERE   o.OrderId = @OrderId;

        IF @Status IS NULL
            THROW 50010, 'Order not found', 1;

        IF @Status = N'Paid'
            THROW 50011, 'Order is already paid', 1;

        IF @Status = N'Cancelled'
            THROW 50012, 'Order is cancelled', 1;

        -- Only Open or Served orders reach this point
        IF @Method IS NULL OR @Method NOT IN (N'Cash', N'Card')
            THROW 50013, 'Method must be Cash or Card', 1;

        SELECT  @Total = SUM(Qty * UnitPrice)
        FROM    dbo.OrderItems
        WHERE   OrderId = @OrderId;

        IF @Total IS NULL OR @Total <= 0
            THROW 50014, 'Order has no items', 1;

        INSERT INTO dbo.Payments (OrderId, Amount, Method, PaidAt)
        VALUES (@OrderId, @Total, @Method, SYSDATETIME());

        UPDATE  dbo.Orders
        SET     StatusId = (SELECT StatusId FROM dbo.OrderStatuses WHERE Name = N'Paid'),
                ClosedAt = SYSDATETIME()
        WHERE   OrderId  = @OrderId;

        COMMIT TRANSACTION;

        SELECT @OrderId AS OrderId, @Total AS Amount, @Method AS Method;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO


/* =====================================================================
   REPORTS
   Revenue = money actually received, so only Paid orders are counted.
   ===================================================================== */

-- REPORT 1 (JOIN + GROUP BY)
-- Question: How much revenue does each menu category bring in?
SELECT  c.Name                                AS Category,
        SUM(oi.Qty)                           AS ItemsSold,
        CAST(SUM(oi.Qty * oi.UnitPrice) AS DECIMAL(10,2)) AS Revenue
FROM    dbo.OrderItems    AS oi
JOIN    dbo.Orders        AS o ON o.OrderId    = oi.OrderId
JOIN    dbo.OrderStatuses AS s ON s.StatusId   = o.StatusId
JOIN    dbo.MenuItems     AS m ON m.MenuItemId = oi.MenuItemId
JOIN    dbo.Categories    AS c ON c.CategoryId = m.CategoryId
WHERE   s.Name = N'Paid'
GROUP BY c.Name
ORDER BY Revenue DESC;
GO

-- REPORT 2 (HAVING)
-- Question: Which waiters brought in more than 30.00 EUR of revenue?
SELECT  e.FirstName + N' ' + e.LastName       AS Waiter,
        COUNT(*)                              AS PaidOrders,
        SUM(p.Amount)                         AS Revenue
FROM    dbo.Payments  AS p
JOIN    dbo.Orders    AS o ON o.OrderId    = p.OrderId
JOIN    dbo.Employees AS e ON e.EmployeeId = o.EmployeeId
WHERE   e.Role = N'Waiter'
GROUP BY e.EmployeeId, e.FirstName, e.LastName
HAVING  SUM(p.Amount) > 30.00
ORDER BY Revenue DESC;
GO

-- REPORT 3 (LEFT JOIN)
-- Question: Which menu items have never been ordered?
SELECT  m.MenuItemId,
        m.Name,
        c.Name                                AS Category,
        m.Price
FROM        dbo.MenuItems  AS m
JOIN        dbo.Categories AS c  ON c.CategoryId  = m.CategoryId
LEFT JOIN   dbo.OrderItems AS oi ON oi.MenuItemId = m.MenuItemId
WHERE   oi.OrderItemId IS NULL;
GO

-- REPORT 4 (ROW_NUMBER)
-- Question: What are the top 3 best-selling items (by quantity) in each category?
WITH ItemSales AS
(
    SELECT  c.Name        AS Category,
            m.Name        AS MenuItem,
            SUM(oi.Qty)   AS QtySold,
            ROW_NUMBER() OVER (PARTITION BY c.CategoryId
                               ORDER BY SUM(oi.Qty) DESC, m.Name) AS RankInCategory
    FROM    dbo.OrderItems    AS oi
    JOIN    dbo.Orders        AS o ON o.OrderId    = oi.OrderId
    JOIN    dbo.OrderStatuses AS s ON s.StatusId   = o.StatusId
    JOIN    dbo.MenuItems     AS m ON m.MenuItemId = oi.MenuItemId
    JOIN    dbo.Categories    AS c ON c.CategoryId = m.CategoryId
    WHERE   s.Name = N'Paid'
    GROUP BY c.CategoryId, c.Name, m.MenuItemId, m.Name
)
SELECT  Category, RankInCategory, MenuItem, QtySold
FROM    ItemSales
WHERE   RankInCategory <= 3
ORDER BY Category, RankInCategory;
GO

-- REPORT 5 (CTE)
-- Question: Which paid orders are worth more than the average paid order?
WITH PaidOrders AS
(
    SELECT  OrderId, OrderDate, TableNumber, WaiterName, Total
    FROM    dbo.vw_OrderTotals
    WHERE   Status = N'Paid'
),
AverageOrder AS
(
    SELECT  CAST(AVG(Total) AS DECIMAL(10,2)) AS AvgTotal
    FROM    PaidOrders
)
SELECT  po.OrderId, po.OrderDate, po.TableNumber, po.WaiterName,
        po.Total, a.AvgTotal
FROM    PaidOrders   AS po
CROSS JOIN AverageOrder AS a
WHERE   po.Total > a.AvgTotal
ORDER BY po.Total DESC;
GO


/* =====================================================================
   EXEC CALLS – demonstrate the procedures
   ===================================================================== */

-- Show the whole menu
EXEC dbo.usp_MenuItem_GetAll;
GO

-- Pay the open order 17 by card (works: status becomes Paid, payment is inserted)
EXEC dbo.usp_PayOrder @OrderId = 17, @Method = N'Card';
GO

-- EXPECTED FAILURE (on purpose): order 19 is already paid, so this call
-- throws 'Order is already paid' (50011) and the transaction is rolled back.
-- It is the last statement in the script, so nothing after it is skipped.
EXEC dbo.usp_PayOrder @OrderId = 19, @Method = N'Cash';
GO
