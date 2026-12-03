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
