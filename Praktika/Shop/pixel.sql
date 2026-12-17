-- Магазин «Пиксель». Выполните весь файл в SSMS с проверкой подлинности Windows.
USE [master];
GO
IF DB_ID(N'PixelRPO5') IS NULL
BEGIN
    IF SERVERPROPERTY('IsLocalDB') = 1
    BEGIN
        -- В LocalDB размещаем данные рядом с системной базой экземпляра.
        DECLARE @dir nvarchar(4000);
        SELECT @dir = LEFT(physical_name, LEN(physical_name) - CHARINDEX('\', REVERSE(physical_name)) + 1)
        FROM sys.master_files WHERE database_id = 1 AND file_id = 1;
        SET @dir = REPLACE(@dir, '''', '''''');
        EXEC(N'CREATE DATABASE [PixelRPO5]
          ON (NAME = PixelRPO5_data, FILENAME = N''' + @dir + N'PixelRPO5.mdf'')
          LOG ON (NAME = PixelRPO5_log, FILENAME = N''' + @dir + N'PixelRPO5_log.ldf'')');
    END
    ELSE
        EXEC(N'CREATE DATABASE [PixelRPO5]');
END;
GO
USE [PixelRPO5];
GO
IF DB_NAME() <> N'PixelRPO5'
    THROW 50001, N'Не удалось открыть базу PixelRPO5.', 1;
IF OBJECT_ID(N'dbo.products', N'U') IS NOT NULL
BEGIN
    PRINT N'Таблицы уже существуют. Данные не изменены.';
    RETURN;
END;

SET XACT_ABORT ON;
SET NOCOUNT ON;
BEGIN TRANSACTION;

CREATE TABLE dbo.roles (
    id int PRIMARY KEY,
    name nvarchar(350) NOT NULL UNIQUE
);

CREATE TABLE dbo.categories (
    id int PRIMARY KEY,
    name nvarchar(350) NOT NULL UNIQUE
);

CREATE TABLE dbo.brands (
    id int PRIMARY KEY,
    name nvarchar(350) NOT NULL UNIQUE
);

CREATE TABLE dbo.suppliers (
    id int PRIMARY KEY,
    name nvarchar(350) NOT NULL UNIQUE
);

CREATE TABLE dbo.units (
    id int PRIMARY KEY,
    name nvarchar(350) NOT NULL UNIQUE
);

CREATE TABLE dbo.points (
    id int PRIMARY KEY,
    name nvarchar(350) NOT NULL UNIQUE
);

CREATE TABLE dbo.statuses (
    id int PRIMARY KEY,
    name nvarchar(350) NOT NULL UNIQUE
);

CREATE TABLE dbo.users (
    id int PRIMARY KEY,
    full_name nvarchar(180) NOT NULL,
    role_id int NOT NULL REFERENCES dbo.roles(id),
    login nvarchar(80) NOT NULL UNIQUE,
    salt char(32) NOT NULL,
    password_hash char(64) NOT NULL
);

-- Цена в копейках, скидка в сотых долях процента.
CREATE TABLE dbo.products (
    id int PRIMARY KEY,
    sku nvarchar(80) NOT NULL UNIQUE,
    name nvarchar(250) NOT NULL,
    category_id int NOT NULL REFERENCES dbo.categories(id),
    description nvarchar(max) NOT NULL,
    brand_id int NOT NULL REFERENCES dbo.brands(id),
    supplier_id int NOT NULL REFERENCES dbo.suppliers(id),
    price bigint NOT NULL CHECK (price >= 0),
    unit_id int NOT NULL REFERENCES dbo.units(id),
    stock int NOT NULL CHECK (stock >= 0),
    discount int NOT NULL CHECK (discount BETWEEN 0 AND 10000),
    photo nvarchar(350) NULL
);

CREATE TABLE dbo.orders (
    id int PRIMARY KEY,
    sku nvarchar(80) NOT NULL UNIQUE,
    status_id int NOT NULL REFERENCES dbo.statuses(id),
    point_id int NOT NULL REFERENCES dbo.points(id),
    created date NOT NULL,
    pickup date NOT NULL,
    CHECK (pickup >= created)
);

CREATE TABLE dbo.order_items (
    order_id int NOT NULL REFERENCES dbo.orders(id) ON DELETE CASCADE,
    product_id int NOT NULL REFERENCES dbo.products(id) ON DELETE NO ACTION,
    quantity int NOT NULL CHECK (quantity > 0),
    PRIMARY KEY (order_id, product_id)
);

INSERT INTO dbo.roles (id, name) VALUES
    (1, N'Администратор'),
    (2, N'Менеджер'),
    (3, N'Клиент');

INSERT INTO dbo.categories (id, name) VALUES
    (1, N'Клавиатуры'),
    (2, N'Мыши'),
    (3, N'Гарнитуры'),
    (4, N'Веб-камеры'),
    (5, N'Коврики'),
    (6, N'USB-концентраторы');

INSERT INTO dbo.brands (id, name) VALUES
    (1, N'KeyForge'),
    (2, N'Orbit Devices'),
    (3, N'Nova Gear'),
    (4, N'Pulse Tech'),
    (5, N'Vector Lab');

INSERT INTO dbo.suppliers (id, name) VALUES
    (1, N'ООО «ТехноСклад»'),
    (2, N'ООО «Вектор Поставка»'),
    (3, N'АО «Цифровой опт»'),
    (4, N'ООО «Периферия Плюс»');

INSERT INTO dbo.units (id, name) VALUES
    (1, N'шт.');

INSERT INTO dbo.points (id, name) VALUES
    (1, N'г. Учебный, ул. Центральная, 12'),
    (2, N'г. Учебный, ул. Лесная, 8'),
    (3, N'г. Учебный, пр. Мира, 31'),
    (4, N'г. Учебный, ул. Садовая, 5');

INSERT INTO dbo.statuses (id, name) VALUES
    (1, N'Новый'),
    (2, N'В обработке'),
    (3, N'Готов к выдаче'),
    (4, N'Выдан'),
    (5, N'Отменен');

INSERT INTO dbo.users (id, full_name, role_id, login, salt, password_hash) VALUES
    (1, N'Смирнова Анна Олеговна', 1, N'px_admin1', N'2a67f46437e684f7fc32d78d07ea47b7', N'81521241f44bf1d6b5ced135f86daf858c4eb0394182a94e5557a6016178122a'),
    (2, N'Кузнецов Павел Игоревич', 1, N'px_admin2', N'f2289abe057d91de48370c4a1dd1719b', N'f59b8146ae46f0d22c60f06e7c568a42ff56e53a12fc6b1433d669195c2024d7'),
    (3, N'Орлова Мария Сергеевна', 2, N'px_manager3', N'77f16b11999398899994760fccfba790', N'f2673f6383f9faf8cc4b3ca34a83f8f3a58bc8d88887a020028a79ad91fa59a9'),
    (4, N'Волков Дмитрий Андреевич', 2, N'px_manager4', N'4e33d5ee09b3ddebe70f5c5455470ff5', N'709737ecfffbc105598c4f67317035fd6dac2327f4924a66ae95a81c2d5f6969'),
    (5, N'Морозова Елена Викторовна', 2, N'px_manager5', N'f3f38a92de46a80361a45fe033aefca6', N'57deb652469bff423fb9637e67bd4f113c7b3016b426f99e1648b696007d7245'),
    (6, N'Соколов Артем Денисович', 3, N'px_client6', N'1a8a899137280dde3fdf6379546c3614', N'20a427e885566dd8957b949f94787510979f2f74155d2b5c48d58f2e62f9c0a1'),
    (7, N'Лебедева Ирина Максимовна', 3, N'px_client7', N'898af1677c0e157c1680ba1ef2012ce1', N'faa738bc4c6e5909fedd3360fc980b26889c7b8b317e638c4b4b620a4cd29ad5'),
    (8, N'Новиков Роман Алексеевич', 3, N'px_client8', N'a8d6e9de08bf0deb9bb25337bd724352', N'56fda802ade81f59661212e3c1068e208732e019df64be7012eed1722b669dcf'),
    (9, N'Федорова Ольга Ивановна', 3, N'px_client9', N'b87e41766f7a44573968bb8246121625', N'f1dd9845618a5aa1cbef15157ece021ea2f525fe319af74523be614e846a231a'),
    (10, N'Козлов Никита Романович', 3, N'px_client10', N'6c1874884ad982f1b976e7fbec8dc71e', N'cdbc19a7eabd18ba1c84dc75556a8f19ed1e4a4ae551d9055c3657f244fa8feb');

INSERT INTO dbo.products (id, sku, name, category_id, description, brand_id, supplier_id, price, unit_id, stock, discount, photo) VALUES
    (1, N'PX-001', N'Клавиатура механическая K68', 1, N'68 клавиш, USB-C, белая подсветка', 1, 1, 429050, 1, 0, 0, N'images/PX-001.png'),
    (2, N'PX-002', N'Клавиатура мембранная K104', 1, N'104 клавиши, USB, тихий ход', 2, 2, 149000, 1, 32, 999, N'images/PX-002.png'),
    (3, N'PX-003', N'Клавиатура беспроводная Air 75', 1, N'75 клавиш, Bluetooth, компактный корпус', 3, 3, 369000, 1, 18, 1000, N'images/PX-003.png'),
    (4, N'PX-004', N'Клавиатура TKL Pro', 1, N'87 клавиш, механические переключатели', 4, 4, 529000, 1, 49, 1999, NULL),
    (5, N'PX-005', N'Клавиатура Slim Office', 1, N'Низкопрофильные клавиши, USB', 5, 1, 219000, 1, 62, 2000, N'images/PX-005.png'),
    (6, N'PX-006', N'Мышь Gaming M7', 2, N'Оптический сенсор 12000 DPI, 6 кнопок', 2, 3, 289000, 1, 10, 2001, N'images/PX-006.png'),
    (7, N'PX-007', N'Мышь Silent M2', 2, N'Беспроводная, тихие кнопки', 3, 4, 129000, 1, 0, 2500, N'images/PX-007.png'),
    (8, N'PX-008', N'Мышь Ergo V1', 2, N'Вертикальная форма, USB', 4, 1, 249050, 1, 3, 3000, N'images/PX-008.png'),
    (9, N'PX-009', N'Мышь Travel Mini', 2, N'Bluetooth, компактная', 5, 2, 169000, 1, 62, 500, N'images/PX-009.png'),
    (10, N'PX-010', N'Мышь Precision X', 2, N'Сенсор 26000 DPI, 8 кнопок', 1, 3, 459000, 1, 35, 1200, N'images/PX-010.png'),
    (11, N'PX-011', N'Гарнитура Sound H5', 3, N'Закрытые чашки, микрофон, 3,5 мм', 3, 1, 299000, 1, 31, 1500, N'images/PX-011.png'),
    (12, N'PX-012', N'Гарнитура Air H9', 3, N'Беспроводная, съемный микрофон', 4, 2, 659000, 1, 26, 1800, NULL),
    (13, N'PX-013', N'Гарнитура Office H1', 3, N'USB, поворотный микрофон', 5, 3, 199000, 1, 62, 0, N'images/PX-013.png'),
    (14, N'PX-014', N'Гарнитура Studio H7', 3, N'50 мм динамики, регулируемое оголовье', 1, 4, 479000, 1, 0, 700, N'images/PX-014.png'),
    (15, N'PX-015', N'Гарнитура Light H3', 3, N'Легкая конструкция, 3,5 мм', 2, 1, 239050, 1, 62, 2200, N'images/PX-015.png'),
    (16, N'PX-016', N'Веб-камера Vision C1', 4, N'720p, встроенный микрофон', 4, 3, 159000, 1, 52, 1000, N'images/PX-016.png'),
    (17, N'PX-017', N'Веб-камера Vision C2', 4, N'1080p, автофокус', 5, 4, 329000, 1, 21, 3500, N'images/PX-017.png'),
    (18, N'PX-018', N'Веб-камера Stream C4', 4, N'4K, шторка приватности', 1, 1, 749000, 1, 31, 300, N'images/PX-018.png'),
    (19, N'PX-019', N'Веб-камера Meeting C3', 4, N'1080p, широкоугольная оптика', 2, 2, 389000, 1, 21, 1400, N'images/PX-019.png'),
    (20, N'PX-020', N'Веб-камера Clip C5', 4, N'1080p, поворотное крепление', 3, 3, 269000, 1, 68, 2000, N'images/PX-020.png'),
    (21, N'PX-021', N'Коврик Control S', 5, N'250×210 мм, тканевая поверхность', 5, 1, 49000, 1, 51, 2400, N'images/PX-021.png'),
    (22, N'PX-022', N'Коврик Speed M', 5, N'350×280 мм, нескользящее основание', 1, 2, 79050, 1, 3, 0, N'images/PX-022.png'),
    (23, N'PX-023', N'Коврик Desk XL', 5, N'900×400 мм, прошитый край', 2, 3, 149000, 1, 0, 1100, N'images/PX-023.png'),
    (24, N'PX-024', N'Коврик RGB L', 5, N'800×300 мм, подсветка USB', 3, 4, 219000, 1, 10, 2700, NULL),
    (25, N'PX-025', N'Коврик Ergo Pad', 5, N'Подушка под запястье, 240×200 мм', 4, 1, 99000, 1, 22, 600, N'images/PX-025.png'),
    (26, N'PX-026', N'Концентратор Hub 4', 6, N'4 порта USB-A 3.0', 1, 3, 139000, 1, 7, 1600, N'images/PX-026.png'),
    (27, N'PX-027', N'Концентратор Hub 7', 6, N'7 портов USB-A, внешнее питание', 2, 4, 299000, 1, 40, 1900, N'images/PX-027.png'),
    (28, N'PX-028', N'Концентратор Type C 5', 6, N'USB-C, HDMI, 3 USB-A', 3, 1, 359000, 1, 5, 2100, N'images/PX-028.png'),
    (29, N'PX-029', N'Концентратор Travel 3', 6, N'3 порта USB-A, компактный корпус', 4, 2, 99050, 1, 36, 0, N'images/PX-029.png'),
    (30, N'PX-030', N'Концентратор Dock 8', 6, N'USB-C, HDMI, Ethernet, картридер', 5, 3, 599000, 1, 0, 800, NULL);

INSERT INTO dbo.orders (id, sku, status_id, point_id, created, pickup) VALUES
    (1, N'PX-O001', 1, 1, N'2026-11-04', N'2026-11-06'),
    (2, N'PX-O002', 2, 2, N'2026-11-06', N'2026-11-09'),
    (3, N'PX-O003', 3, 3, N'2026-11-08', N'2026-11-12'),
    (4, N'PX-O004', 4, 4, N'2026-11-10', N'2026-11-15'),
    (5, N'PX-O005', 5, 1, N'2026-11-12', N'2026-11-14'),
    (6, N'PX-O006', 1, 2, N'2026-11-14', N'2026-11-17'),
    (7, N'PX-O007', 2, 3, N'2026-11-16', N'2026-11-20'),
    (8, N'PX-O008', 3, 4, N'2026-11-18', N'2026-11-23'),
    (9, N'PX-O009', 4, 1, N'2026-11-20', N'2026-11-22'),
    (10, N'PX-O010', 5, 2, N'2026-11-22', N'2026-11-25'),
    (11, N'PX-O011', 1, 3, N'2026-11-24', N'2026-11-28'),
    (12, N'PX-O012', 2, 4, N'2026-11-26', N'2026-12-01');

INSERT INTO dbo.order_items (order_id, product_id, quantity) VALUES
    (1, 16, 4),
    (1, 20, 4),
    (1, 24, 4),
    (2, 24, 4),
    (2, 19, 2),
    (3, 12, 1),
    (3, 4, 2),
    (4, 16, 4),
    (4, 7, 3),
    (4, 9, 4),
    (5, 17, 3),
    (5, 13, 4),
    (6, 19, 3),
    (6, 8, 1),
    (7, 9, 2),
    (7, 20, 3),
    (7, 22, 1),
    (8, 23, 2),
    (8, 21, 3),
    (9, 10, 1),
    (9, 4, 4),
    (10, 21, 3),
    (10, 16, 1),
    (10, 3, 4),
    (11, 5, 3),
    (11, 1, 4),
    (12, 14, 1),
    (12, 4, 1);

COMMIT TRANSACTION;
GO
