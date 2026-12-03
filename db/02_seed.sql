/* =====================================================================
   02_seed.sql  ·  RestaurantDB
   Restaurant Orders – Final Project Phase 1
   Lorik Krasniqi · Software Engineering · Cacttus Education 2026–2027

   Invented test data for a restaurant in Kosovo.
   Run right after 01_schema.sql (fresh database, so IDENTITY values
   start at 1 and the IDs used below are predictable).
   ===================================================================== */

USE RestaurantDB;
GO

SET NOCOUNT ON;
GO

/* ---------------------------------------------------------------------
   Lookup: OrderStatuses  (order matters: Open must be StatusId 1,
   because Orders.StatusId has DEFAULT 1)
   --------------------------------------------------------------------- */
INSERT INTO dbo.OrderStatuses (Name)
VALUES (N'Open'),       -- 1
       (N'Served'),     -- 2
       (N'Paid'),       -- 3
       (N'Cancelled');  -- 4
GO

/* ---------------------------------------------------------------------
   Lookup: Categories
   --------------------------------------------------------------------- */
INSERT INTO dbo.Categories (Name)
VALUES (N'Pizza'),      -- 1
       (N'Pasta'),      -- 2
       (N'Grill'),      -- 3
       (N'Salads'),     -- 4
       (N'Desserts'),   -- 5
       (N'Drinks');     -- 6
GO

/* ---------------------------------------------------------------------
   MenuItems
   --------------------------------------------------------------------- */
INSERT INTO dbo.MenuItems (CategoryId, Name, Description, Price, IsAvailable)
VALUES (1, N'Pizza Margherita',       N'Tomato sauce, mozzarella, basil',            6.50, 1),  -- 1
       (1, N'Pizza Capricciosa',      N'Ham, mushrooms, artichokes, olives',         8.00, 1),  -- 2
       (1, N'Pizza Quattro Formaggi', N'Four cheeses',                               8.50, 1),  -- 3
       (2, N'Spaghetti Bolognese',    N'Spaghetti with beef ragu',                   7.00, 1),  -- 4
       (2, N'Penne Arrabbiata',       N'Penne in spicy tomato sauce',                6.00, 1),  -- 5
       (3, N'Qebapa',                 N'10 pieces with bread and onion',             5.50, 1),  -- 6
       (3, N'Pleskavica',             N'Grilled beef patty with fries',              6.00, 1),  -- 7
       (4, N'Sallatë Shope',          N'Tomato, cucumber, pepper, white cheese',     3.50, 1),  -- 8
       (4, N'Sallatë Cezar',          N'Chicken, lettuce, parmesan, croutons',       5.00, 1),  -- 9
       (5, N'Trileçe',                N'Three-milk cake with caramel',               2.50, 1),  -- 10
       (5, N'Bakllava',               N'Walnut baklava, two pieces',                 3.00, 1),  -- 11
       (6, N'Makiato',                N'Espresso with milk foam',                    1.20, 1),  -- 12
       (6, N'Coca-Cola 0.33l',        NULL,                                          1.50, 1),  -- 13
       (6, N'Ujë Rugove 0.5l',        N'Still mineral water',                        1.00, 1);  -- 14
GO

/* ---------------------------------------------------------------------
   Employees  (2 managers, 8 waiters)
   --------------------------------------------------------------------- */
INSERT INTO dbo.Employees (FirstName, LastName, Email, Phone, Role, HireDate, IsActive)
VALUES (N'Arben',    N'Gashi',    N'arben.gashi@restaurant.test',    N'+383 44 111 201', N'Manager', '2021-03-01', 1),  -- 1
       (N'Vjosa',    N'Berisha',  N'vjosa.berisha@restaurant.test',  N'+383 44 111 202', N'Manager', '2022-05-15', 1),  -- 2
       (N'Drilon',   N'Krasniqi', N'drilon.krasniqi@restaurant.test',N'+383 45 222 301', N'Waiter',  '2023-02-10', 1),  -- 3
       (N'Blerta',   N'Hoxha',    N'blerta.hoxha@restaurant.test',   N'+383 45 222 302', N'Waiter',  '2023-06-01', 1),  -- 4
       (N'Arta',     N'Morina',   N'arta.morina@restaurant.test',    N'+383 49 333 401', N'Waiter',  '2024-01-20', 1),  -- 5
       (N'Valon',    N'Shala',    N'valon.shala@restaurant.test',    N'+383 49 333 402', N'Waiter',  '2024-04-08', 1),  -- 6
       (N'Liridona', N'Bytyqi',   N'liridona.bytyqi@restaurant.test',N'+383 44 444 501', N'Waiter',  '2024-09-12', 1),  -- 7
       (N'Egzon',    N'Rexhepi',  N'egzon.rexhepi@restaurant.test',  N'+383 44 444 502', N'Waiter',  '2025-03-03', 1),  -- 8
       (N'Fjolla',   N'Kastrati', N'fjolla.kastrati@restaurant.test',NULL,               N'Waiter',  '2025-07-21', 1),  -- 9
       (N'Besnik',   N'Haliti',   N'besnik.haliti@restaurant.test',  N'+383 45 555 601', N'Waiter',  '2026-02-02', 1);  -- 10
GO

/* ---------------------------------------------------------------------
   DiningTables
   --------------------------------------------------------------------- */
INSERT INTO dbo.DiningTables (TableNumber, Seats, IsActive)
VALUES (1, 2, 1), (2, 2, 1), (3, 4, 1), (4, 4, 1), (5, 4, 1),
       (6, 4, 1), (7, 6, 1), (8, 6, 1), (9, 8, 1), (10, 8, 1);
GO

/* ---------------------------------------------------------------------
   Orders  (15 orders over several days, served by different waiters)
   StatusId: 1 Open, 2 Served, 3 Paid, 4 Cancelled
   --------------------------------------------------------------------- */
INSERT INTO dbo.Orders (TableId, EmployeeId, StatusId, OrderDate, ClosedAt)
VALUES (1,  3, 3, '2026-11-23 12:15', '2026-11-23 12:58'),  -- 1
       (4,  4, 3, '2026-11-23 13:05', '2026-11-23 13:50'),  -- 2
       (2,  5, 3, '2026-11-23 19:30', '2026-11-23 20:45'),  -- 3
       (7,  6, 3, '2026-11-24 12:40', '2026-11-24 13:20'),  -- 4
       (3,  7, 3, '2026-11-24 20:10', '2026-11-24 21:05'),  -- 5
       (5,  8, 3, '2026-11-25 13:00', '2026-11-25 13:35'),  -- 6
       (9,  9, 3, '2026-11-25 19:45', '2026-11-25 21:00'),  -- 7
       (6, 10, 3, '2026-11-26 12:20', '2026-11-26 13:10'),  -- 8
       (8,  3, 3, '2026-11-26 20:30', '2026-11-26 21:40'),  -- 9
       (10, 4, 3, '2026-11-27 18:50', '2026-11-27 20:05'),  -- 10
       (1,  5, 3, '2026-11-28 13:15', '2026-11-28 14:00'),  -- 11
       (2,  6, 3, '2026-11-29 20:00', '2026-11-29 21:15'),  -- 12
       (3,  7, 2, '2026-12-03 19:10', NULL),                -- 13 Served, not paid yet
       (5,  8, 2, '2026-12-03 19:40', NULL),                -- 14 Served, not paid yet
       (7,  9, 2, '2026-12-03 19:55', NULL);                -- 15 Served, not paid yet
GO

/* ---------------------------------------------------------------------
   OrderItems  (every order has items)
   UnitPrice is taken from MenuItems.Price, so it always equals the
   menu price at the time of ordering.
   --------------------------------------------------------------------- */
INSERT INTO dbo.OrderItems (OrderId, MenuItemId, Qty, UnitPrice, Note)
SELECT v.OrderId, v.MenuItemId, v.Qty, m.Price, v.Note
FROM (VALUES
        (1,  1, 2, NULL),
        (1, 13, 2, NULL),
        (2,  6, 1, N'Extra onion'),
        (2,  8, 1, NULL),
        (2, 14, 1, NULL),
        (3,  2, 1, NULL),
        (3,  3, 1, NULL),
        (3,  9, 1, N'No croutons'),
        (3, 13, 2, NULL),
        (3, 11, 2, NULL),
        (4,  4, 1, NULL),
        (4, 12, 1, NULL),
        (5,  7, 2, N'Well done'),
        (5,  8, 2, NULL),
        (5, 14, 2, NULL),
        (6,  5, 1, N'Extra spicy'),
        (6, 13, 1, NULL),
        (7,  1, 1, NULL),
        (7,  2, 1, NULL),
        (7,  6, 2, NULL),
        (7, 10, 3, NULL),
        (7, 14, 4, NULL),
        (8,  9, 1, NULL),
        (8, 12, 2, NULL),
        (9,  3, 2, NULL),
        (9, 13, 2, NULL),
        (9, 10, 2, NULL),
        (10, 6, 3, NULL),
        (10, 7, 1, NULL),
        (10, 8, 2, N'No onion'),
        (10,14, 3, NULL),
        (11, 4, 2, NULL),
        (11,11, 1, NULL),
        (11,12, 2, NULL),
        (12, 1, 1, NULL),
        (12, 5, 1, NULL),
        (12, 9, 1, NULL),
        (12,13, 2, NULL),
        (13, 2, 1, NULL),
        (13,14, 1, NULL),
        (14, 7, 1, NULL),
        (14, 8, 1, NULL),
        (14,13, 1, NULL),
        (15,12, 2, NULL),
        (15,10, 2, NULL)
     ) AS v (OrderId, MenuItemId, Qty, Note)
JOIN dbo.MenuItems AS m ON m.MenuItemId = v.MenuItemId;
GO

/* ---------------------------------------------------------------------
   Payments  (one per Paid order)
   Amount is calculated from OrderItems, so it is always the exact
   order total (SUM of Qty * UnitPrice). PaidAt = when the order closed.
   --------------------------------------------------------------------- */
INSERT INTO dbo.Payments (OrderId, Amount, Method, PaidAt)
SELECT o.OrderId, SUM(oi.Qty * oi.UnitPrice), p.Method, o.ClosedAt
FROM (VALUES
        (1, N'Cash'), (2, N'Card'), (3, N'Card'), (4, N'Cash'),
        (5, N'Cash'), (6, N'Cash'), (7, N'Card'), (8, N'Cash'),
        (9, N'Card'), (10, N'Card'), (11, N'Cash'), (12, N'Card')
     ) AS p (OrderId, Method)
JOIN dbo.Orders     AS o  ON o.OrderId  = p.OrderId
JOIN dbo.OrderItems AS oi ON oi.OrderId = o.OrderId
WHERE o.StatusId = 3
GROUP BY o.OrderId, p.Method, o.ClosedAt;
GO


/* =====================================================================
   EDGE CASES
   Special rows used to test views, procedures and reports.
   ===================================================================== */

-- EDGE CASE: unavailable menu item (IsAvailable = 0).
-- It was sold in the past (order 18), so it is kept, not deleted.
INSERT INTO dbo.MenuItems (CategoryId, Name, Description, Price, IsAvailable)
VALUES (4, N'Sallatë me ton', N'Tuna salad – removed from the menu', 4.50, 0);  -- 15
GO

-- EDGE CASE: menu item that was never ordered (no rows in OrderItems).
INSERT INTO dbo.MenuItems (CategoryId, Name, Description, Price, IsAvailable)
VALUES (2, N'Supë me perime', N'Vegetable soup', 2.80, 1);  -- 16
GO

-- EDGE CASE: inactive waiter (IsActive = 0) – left the restaurant,
-- but keeps the old orders they served (order 18).
INSERT INTO dbo.Employees (FirstName, LastName, Email, Phone, Role, HireDate, IsActive)
VALUES (N'Leutrim', N'Osmani', N'leutrim.osmani@restaurant.test', N'+383 49 666 701', N'Waiter', '2022-09-01', 0);  -- 11
GO

INSERT INTO dbo.Orders (TableId, EmployeeId, StatusId, OrderDate, ClosedAt)
VALUES (4, 10, 4, '2026-12-01 19:00', '2026-12-01 19:10'),  -- 16 EDGE CASE: cancelled order (no payment)
       (6,  3, 1, '2026-12-03 20:15', NULL),                -- 17 EDGE CASE: Open order without payment
       (8, 11, 3, '2026-11-20 19:30', '2026-11-20 20:40'),  -- 18 EDGE CASE: paid order served by the inactive waiter, contains the unavailable item
       (9,  5, 3, '2026-11-30 13:00', '2026-11-30 13:45');  -- 19 EDGE CASE: already-paid order – used later to show that paying it again fails (EXEC usp_PayOrder)
GO

INSERT INTO dbo.OrderItems (OrderId, MenuItemId, Qty, UnitPrice, Note)
SELECT v.OrderId, v.MenuItemId, v.Qty, m.Price, v.Note
FROM (VALUES
        (16,  3, 1, N'Customer left before it was made'),
        (16, 13, 1, NULL),
        (17,  6, 1, NULL),
        (17, 14, 1, NULL),
        (18, 15, 1, NULL),   -- the item that is now unavailable
        (18,  1, 1, NULL),
        (19,  2, 2, NULL),
        (19, 13, 2, NULL)
     ) AS v (OrderId, MenuItemId, Qty, Note)
JOIN dbo.MenuItems AS m ON m.MenuItemId = v.MenuItemId;
GO

-- Payments for the two paid edge-case orders (18 and 19), exact totals.
INSERT INTO dbo.Payments (OrderId, Amount, Method, PaidAt)
SELECT o.OrderId, SUM(oi.Qty * oi.UnitPrice), p.Method, o.ClosedAt
FROM (VALUES (18, N'Cash'), (19, N'Card')) AS p (OrderId, Method)
JOIN dbo.Orders     AS o  ON o.OrderId  = p.OrderId
JOIN dbo.OrderItems AS oi ON oi.OrderId = o.OrderId
WHERE o.StatusId = 3
GROUP BY o.OrderId, p.Method, o.ClosedAt;
GO

PRINT 'RestaurantDB seed data inserted.';
GO
