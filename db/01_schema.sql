/* =====================================================================
   01_schema.sql  ·  RestaurantDB
   Restaurant Orders – Final Project Phase 1
   Lorik Krasniqi · Software Engineering · Cacttus Education 2026–2027

   Drops and re-creates the database, all tables and named constraints.
   Safe to run again.
   ===================================================================== */

/* ======================= COMMIT 2 – START ============================
   Database + lookup tables (Categories, OrderStatuses)
   ===================================================================== */

USE master;
GO

IF DB_ID('RestaurantDB') IS NOT NULL
BEGIN
    ALTER DATABASE RestaurantDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE RestaurantDB;
END
GO

CREATE DATABASE RestaurantDB;
GO

USE RestaurantDB;
GO

-- Lookup: menu categories (Pizza, Drinks, Desserts...)
CREATE TABLE dbo.Categories
(
    CategoryId   INT IDENTITY(1,1) NOT NULL,
    Name         NVARCHAR(50)      NOT NULL,

    CONSTRAINT PK_Categories       PRIMARY KEY (CategoryId),
    CONSTRAINT UQ_Categories_Name  UNIQUE (Name)
);
GO

-- Lookup: order statuses (Open, Served, Paid, Cancelled)
CREATE TABLE dbo.OrderStatuses
(
    StatusId     INT IDENTITY(1,1) NOT NULL,
    Name         NVARCHAR(20)      NOT NULL,

    CONSTRAINT PK_OrderStatuses       PRIMARY KEY (StatusId),
    CONSTRAINT UQ_OrderStatuses_Name  UNIQUE (Name)
);
GO

/* ======================= COMMIT 2 – END ============================== */


/* ======================= COMMIT 3 – START ============================
   MenuItems, Employees, DiningTables
   ===================================================================== */

-- One Category has many MenuItems
CREATE TABLE dbo.MenuItems
(
    MenuItemId   INT IDENTITY(1,1) NOT NULL,
    CategoryId   INT               NOT NULL,
    Name         NVARCHAR(80)      NOT NULL,
    Description  NVARCHAR(200)     NULL,
    Price        DECIMAL(8,2)      NOT NULL,
    IsAvailable  BIT               NOT NULL CONSTRAINT DF_MenuItems_IsAvailable DEFAULT (1),

    CONSTRAINT PK_MenuItems             PRIMARY KEY (MenuItemId),
    CONSTRAINT FK_MenuItems_Categories  FOREIGN KEY (CategoryId) REFERENCES dbo.Categories (CategoryId),
    CONSTRAINT UQ_MenuItems_Name        UNIQUE (Name),
    CONSTRAINT CK_MenuItems_Price       CHECK (Price > 0)
);
GO

-- Waiters and managers
CREATE TABLE dbo.Employees
(
    EmployeeId   INT IDENTITY(1,1) NOT NULL,
    FirstName    NVARCHAR(30)      NOT NULL,
    LastName     NVARCHAR(30)      NOT NULL,
    Email        NVARCHAR(100)     NOT NULL,
    Phone        NVARCHAR(20)      NULL,
    Role         NVARCHAR(20)      NOT NULL,
    HireDate     DATE              NOT NULL CONSTRAINT DF_Employees_HireDate DEFAULT (CAST(GETDATE() AS DATE)),
    IsActive     BIT               NOT NULL CONSTRAINT DF_Employees_IsActive DEFAULT (1),

    CONSTRAINT PK_Employees        PRIMARY KEY (EmployeeId),
    CONSTRAINT UQ_Employees_Email  UNIQUE (Email),
    CONSTRAINT CK_Employees_Email  CHECK (Email LIKE '%_@_%._%'),
    CONSTRAINT CK_Employees_Role   CHECK (Role IN ('Waiter', 'Manager'))
);
GO

-- Physical tables in the restaurant
CREATE TABLE dbo.DiningTables
(
    TableId      INT IDENTITY(1,1) NOT NULL,
    TableNumber  INT               NOT NULL,
    Seats        INT               NOT NULL,
    IsActive     BIT               NOT NULL CONSTRAINT DF_DiningTables_IsActive DEFAULT (1),

    CONSTRAINT PK_DiningTables              PRIMARY KEY (TableId),
    CONSTRAINT UQ_DiningTables_TableNumber  UNIQUE (TableNumber),
    CONSTRAINT CK_DiningTables_Seats        CHECK (Seats BETWEEN 1 AND 12)
);
GO

/* ======================= COMMIT 3 – END ============================== */


/* ======================= COMMIT 4 – START ============================
   Orders, OrderItems (junction), Payments
   ===================================================================== */

-- One DiningTable / Employee / Status has many Orders
-- StatusId DEFAULT 1 = 'Open' (inserted first in 02_seed.sql)
CREATE TABLE dbo.Orders
(
    OrderId      INT IDENTITY(1,1) NOT NULL,
    TableId      INT               NOT NULL,
    EmployeeId   INT               NOT NULL,
    StatusId     INT               NOT NULL CONSTRAINT DF_Orders_StatusId  DEFAULT (1),
    OrderDate    DATETIME2(0)      NOT NULL CONSTRAINT DF_Orders_OrderDate DEFAULT (SYSDATETIME()),
    ClosedAt     DATETIME2(0)      NULL,

    CONSTRAINT PK_Orders                PRIMARY KEY (OrderId),
    CONSTRAINT FK_Orders_DiningTables   FOREIGN KEY (TableId)    REFERENCES dbo.DiningTables (TableId),
    CONSTRAINT FK_Orders_Employees      FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees (EmployeeId),
    CONSTRAINT FK_Orders_OrderStatuses  FOREIGN KEY (StatusId)   REFERENCES dbo.OrderStatuses (StatusId),
    CONSTRAINT CK_Orders_ClosedAt       CHECK (ClosedAt IS NULL OR ClosedAt >= OrderDate)
);
GO

-- Junction table: many-to-many between Orders and MenuItems
-- UnitPrice is copied from MenuItems when the item is ordered,
-- so old orders keep the price the customer actually paid.
CREATE TABLE dbo.OrderItems
(
    OrderItemId  INT IDENTITY(1,1) NOT NULL,
    OrderId      INT               NOT NULL,
    MenuItemId   INT               NOT NULL,
    Qty          INT               NOT NULL CONSTRAINT DF_OrderItems_Qty DEFAULT (1),
    UnitPrice    DECIMAL(8,2)      NOT NULL,
    Note         NVARCHAR(100)     NULL,

    CONSTRAINT PK_OrderItems                 PRIMARY KEY (OrderItemId),
    CONSTRAINT FK_OrderItems_Orders          FOREIGN KEY (OrderId)    REFERENCES dbo.Orders (OrderId),
    CONSTRAINT FK_OrderItems_MenuItems       FOREIGN KEY (MenuItemId) REFERENCES dbo.MenuItems (MenuItemId),
    CONSTRAINT UQ_OrderItems_Order_MenuItem  UNIQUE (OrderId, MenuItemId),
    CONSTRAINT CK_OrderItems_Qty             CHECK (Qty > 0),
    CONSTRAINT CK_OrderItems_UnitPrice       CHECK (UnitPrice > 0)
);
GO

-- One payment per order (UNIQUE OrderId)
CREATE TABLE dbo.Payments
(
    PaymentId    INT IDENTITY(1,1) NOT NULL,
    OrderId      INT               NOT NULL,
    Amount       DECIMAL(10,2)     NOT NULL,
    Method       NVARCHAR(10)      NOT NULL,
    PaidAt       DATETIME2(0)      NOT NULL CONSTRAINT DF_Payments_PaidAt DEFAULT (SYSDATETIME()),

    CONSTRAINT PK_Payments          PRIMARY KEY (PaymentId),
    CONSTRAINT FK_Payments_Orders   FOREIGN KEY (OrderId) REFERENCES dbo.Orders (OrderId),
    CONSTRAINT UQ_Payments_OrderId  UNIQUE (OrderId),
    CONSTRAINT CK_Payments_Amount   CHECK (Amount > 0),
    CONSTRAINT CK_Payments_Method   CHECK (Method IN ('Cash', 'Card'))
);
GO

/* ======================= COMMIT 4 – END ============================== */

PRINT 'RestaurantDB schema created.';
GO
