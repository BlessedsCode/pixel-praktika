PRAGMA foreign_keys=ON;
BEGIN TRANSACTION;
CREATE TABLE roles (id INTEGER PRIMARY KEY, name TEXT UNIQUE NOT NULL);
INSERT INTO roles VALUES(1, 'Администратор');
INSERT INTO roles VALUES(2, 'Менеджер');
INSERT INTO roles VALUES(3, 'Клиент');
CREATE TABLE categories (id INTEGER PRIMARY KEY, name TEXT UNIQUE NOT NULL);
INSERT INTO categories VALUES(1, 'Клавиатуры');
INSERT INTO categories VALUES(2, 'Мыши');
INSERT INTO categories VALUES(3, 'Гарнитуры');
INSERT INTO categories VALUES(4, 'Веб-камеры');
INSERT INTO categories VALUES(5, 'Коврики');
INSERT INTO categories VALUES(6, 'USB-концентраторы');
CREATE TABLE brands (id INTEGER PRIMARY KEY, name TEXT UNIQUE NOT NULL);
INSERT INTO brands VALUES(1, 'KeyForge');
INSERT INTO brands VALUES(2, 'Orbit Devices');
INSERT INTO brands VALUES(3, 'Nova Gear');
INSERT INTO brands VALUES(4, 'Pulse Tech');
INSERT INTO brands VALUES(5, 'Vector Lab');
CREATE TABLE suppliers (id INTEGER PRIMARY KEY, name TEXT UNIQUE NOT NULL);
INSERT INTO suppliers VALUES(1, 'ООО «ТехноСклад»');
INSERT INTO suppliers VALUES(2, 'ООО «Вектор Поставка»');
INSERT INTO suppliers VALUES(3, 'АО «Цифровой опт»');
INSERT INTO suppliers VALUES(4, 'ООО «Периферия Плюс»');
CREATE TABLE units (id INTEGER PRIMARY KEY, name TEXT UNIQUE NOT NULL);
INSERT INTO units VALUES(1, 'шт.');
CREATE TABLE points (id INTEGER PRIMARY KEY, name TEXT UNIQUE NOT NULL);
INSERT INTO points VALUES(1, 'г. Учебный, ул. Центральная, 12');
INSERT INTO points VALUES(2, 'г. Учебный, ул. Лесная, 8');
INSERT INTO points VALUES(3, 'г. Учебный, пр. Мира, 31');
INSERT INTO points VALUES(4, 'г. Учебный, ул. Садовая, 5');
CREATE TABLE statuses (id INTEGER PRIMARY KEY, name TEXT UNIQUE NOT NULL);
INSERT INTO statuses VALUES(1, 'Новый');
INSERT INTO statuses VALUES(2, 'В обработке');
INSERT INTO statuses VALUES(3, 'Готов к выдаче');
INSERT INTO statuses VALUES(4, 'Выдан');
INSERT INTO statuses VALUES(5, 'Отменен');
CREATE TABLE users (
 id INTEGER PRIMARY KEY,
 full_name TEXT NOT NULL,
 role_id INTEGER NOT NULL REFERENCES roles(id),
 login TEXT NOT NULL UNIQUE,
 salt TEXT NOT NULL,
 password_hash TEXT NOT NULL
);
INSERT INTO users VALUES(1, 'Смирнова Анна Олеговна', 1, 'px_admin1', '2a67f46437e684f7fc32d78d07ea47b7', '81521241f44bf1d6b5ced135f86daf858c4eb0394182a94e5557a6016178122a');
INSERT INTO users VALUES(2, 'Кузнецов Павел Игоревич', 1, 'px_admin2', 'f2289abe057d91de48370c4a1dd1719b', 'f59b8146ae46f0d22c60f06e7c568a42ff56e53a12fc6b1433d669195c2024d7');
INSERT INTO users VALUES(3, 'Орлова Мария Сергеевна', 2, 'px_manager3', '77f16b11999398899994760fccfba790', 'f2673f6383f9faf8cc4b3ca34a83f8f3a58bc8d88887a020028a79ad91fa59a9');
INSERT INTO users VALUES(4, 'Волков Дмитрий Андреевич', 2, 'px_manager4', '4e33d5ee09b3ddebe70f5c5455470ff5', '709737ecfffbc105598c4f67317035fd6dac2327f4924a66ae95a81c2d5f6969');
INSERT INTO users VALUES(5, 'Морозова Елена Викторовна', 2, 'px_manager5', 'f3f38a92de46a80361a45fe033aefca6', '57deb652469bff423fb9637e67bd4f113c7b3016b426f99e1648b696007d7245');
INSERT INTO users VALUES(6, 'Соколов Артем Денисович', 3, 'px_client6', '1a8a899137280dde3fdf6379546c3614', '20a427e885566dd8957b949f94787510979f2f74155d2b5c48d58f2e62f9c0a1');
INSERT INTO users VALUES(7, 'Лебедева Ирина Максимовна', 3, 'px_client7', '898af1677c0e157c1680ba1ef2012ce1', 'faa738bc4c6e5909fedd3360fc980b26889c7b8b317e638c4b4b620a4cd29ad5');
INSERT INTO users VALUES(8, 'Новиков Роман Алексеевич', 3, 'px_client8', 'a8d6e9de08bf0deb9bb25337bd724352', '56fda802ade81f59661212e3c1068e208732e019df64be7012eed1722b669dcf');
INSERT INTO users VALUES(9, 'Федорова Ольга Ивановна', 3, 'px_client9', 'b87e41766f7a44573968bb8246121625', 'f1dd9845618a5aa1cbef15157ece021ea2f525fe319af74523be614e846a231a');
INSERT INTO users VALUES(10, 'Козлов Никита Романович', 3, 'px_client10', '6c1874884ad982f1b976e7fbec8dc71e', 'cdbc19a7eabd18ba1c84dc75556a8f19ed1e4a4ae551d9055c3657f244fa8feb');
CREATE TABLE products (
 id INTEGER PRIMARY KEY,
 sku TEXT UNIQUE NOT NULL COLLATE NOCASE,
 name TEXT NOT NULL,
 category_id INTEGER NOT NULL REFERENCES categories(id),
 description TEXT NOT NULL,
 brand_id INTEGER NOT NULL REFERENCES brands(id),
 supplier_id INTEGER NOT NULL REFERENCES suppliers(id),
 price INTEGER NOT NULL CHECK(typeof(price)='integer' AND price>=0),
 unit_id INTEGER NOT NULL REFERENCES units(id),
 stock INTEGER NOT NULL CHECK(typeof(stock)='integer' AND stock>=0),
 discount INTEGER NOT NULL CHECK(typeof(discount)='integer' AND discount BETWEEN 0 AND 10000),
 photo TEXT
);
INSERT INTO products VALUES(1, 'PX-001', 'Клавиатура механическая K68', 1, '68 клавиш, USB-C, белая подсветка', 1, 1, 429050, 1, 0, 0, 'images/PX-001.png');
INSERT INTO products VALUES(2, 'PX-002', 'Клавиатура мембранная K104', 1, '104 клавиши, USB, тихий ход', 2, 2, 149000, 1, 32, 999, 'images/PX-002.png');
INSERT INTO products VALUES(3, 'PX-003', 'Клавиатура беспроводная Air 75', 1, '75 клавиш, Bluetooth, компактный корпус', 3, 3, 369000, 1, 18, 1000, 'images/PX-003.png');
INSERT INTO products VALUES(4, 'PX-004', 'Клавиатура TKL Pro', 1, '87 клавиш, механические переключатели', 4, 4, 529000, 1, 49, 1999, NULL);
INSERT INTO products VALUES(5, 'PX-005', 'Клавиатура Slim Office', 1, 'Низкопрофильные клавиши, USB', 5, 1, 219000, 1, 62, 2000, 'images/PX-005.png');
INSERT INTO products VALUES(6, 'PX-006', 'Мышь Gaming M7', 2, 'Оптический сенсор 12000 DPI, 6 кнопок', 2, 3, 289000, 1, 10, 2001, 'images/PX-006.png');
INSERT INTO products VALUES(7, 'PX-007', 'Мышь Silent M2', 2, 'Беспроводная, тихие кнопки', 3, 4, 129000, 1, 0, 2500, 'images/PX-007.png');
INSERT INTO products VALUES(8, 'PX-008', 'Мышь Ergo V1', 2, 'Вертикальная форма, USB', 4, 1, 249050, 1, 3, 3000, 'images/PX-008.png');
INSERT INTO products VALUES(9, 'PX-009', 'Мышь Travel Mini', 2, 'Bluetooth, компактная', 5, 2, 169000, 1, 62, 500, 'images/PX-009.png');
INSERT INTO products VALUES(10, 'PX-010', 'Мышь Precision X', 2, 'Сенсор 26000 DPI, 8 кнопок', 1, 3, 459000, 1, 35, 1200, 'images/PX-010.png');
INSERT INTO products VALUES(11, 'PX-011', 'Гарнитура Sound H5', 3, 'Закрытые чашки, микрофон, 3,5 мм', 3, 1, 299000, 1, 31, 1500, 'images/PX-011.png');
INSERT INTO products VALUES(12, 'PX-012', 'Гарнитура Air H9', 3, 'Беспроводная, съемный микрофон', 4, 2, 659000, 1, 26, 1800, NULL);
INSERT INTO products VALUES(13, 'PX-013', 'Гарнитура Office H1', 3, 'USB, поворотный микрофон', 5, 3, 199000, 1, 62, 0, 'images/PX-013.png');
INSERT INTO products VALUES(14, 'PX-014', 'Гарнитура Studio H7', 3, '50 мм динамики, регулируемое оголовье', 1, 4, 479000, 1, 0, 700, 'images/PX-014.png');
INSERT INTO products VALUES(15, 'PX-015', 'Гарнитура Light H3', 3, 'Легкая конструкция, 3,5 мм', 2, 1, 239050, 1, 62, 2200, 'images/PX-015.png');
INSERT INTO products VALUES(16, 'PX-016', 'Веб-камера Vision C1', 4, '720p, встроенный микрофон', 4, 3, 159000, 1, 52, 1000, 'images/PX-016.png');
INSERT INTO products VALUES(17, 'PX-017', 'Веб-камера Vision C2', 4, '1080p, автофокус', 5, 4, 329000, 1, 21, 3500, 'images/PX-017.png');
INSERT INTO products VALUES(18, 'PX-018', 'Веб-камера Stream C4', 4, '4K, шторка приватности', 1, 1, 749000, 1, 31, 300, 'images/PX-018.png');
INSERT INTO products VALUES(19, 'PX-019', 'Веб-камера Meeting C3', 4, '1080p, широкоугольная оптика', 2, 2, 389000, 1, 21, 1400, 'images/PX-019.png');
INSERT INTO products VALUES(20, 'PX-020', 'Веб-камера Clip C5', 4, '1080p, поворотное крепление', 3, 3, 269000, 1, 68, 2000, 'images/PX-020.png');
INSERT INTO products VALUES(21, 'PX-021', 'Коврик Control S', 5, '250×210 мм, тканевая поверхность', 5, 1, 49000, 1, 51, 2400, 'images/PX-021.png');
INSERT INTO products VALUES(22, 'PX-022', 'Коврик Speed M', 5, '350×280 мм, нескользящее основание', 1, 2, 79050, 1, 3, 0, 'images/PX-022.png');
INSERT INTO products VALUES(23, 'PX-023', 'Коврик Desk XL', 5, '900×400 мм, прошитый край', 2, 3, 149000, 1, 0, 1100, 'images/PX-023.png');
INSERT INTO products VALUES(24, 'PX-024', 'Коврик RGB L', 5, '800×300 мм, подсветка USB', 3, 4, 219000, 1, 10, 2700, NULL);
INSERT INTO products VALUES(25, 'PX-025', 'Коврик Ergo Pad', 5, 'Подушка под запястье, 240×200 мм', 4, 1, 99000, 1, 22, 600, 'images/PX-025.png');
INSERT INTO products VALUES(26, 'PX-026', 'Концентратор Hub 4', 6, '4 порта USB-A 3.0', 1, 3, 139000, 1, 7, 1600, 'images/PX-026.png');
INSERT INTO products VALUES(27, 'PX-027', 'Концентратор Hub 7', 6, '7 портов USB-A, внешнее питание', 2, 4, 299000, 1, 40, 1900, 'images/PX-027.png');
INSERT INTO products VALUES(28, 'PX-028', 'Концентратор Type C 5', 6, 'USB-C, HDMI, 3 USB-A', 3, 1, 359000, 1, 5, 2100, 'images/PX-028.png');
INSERT INTO products VALUES(29, 'PX-029', 'Концентратор Travel 3', 6, '3 порта USB-A, компактный корпус', 4, 2, 99050, 1, 36, 0, 'images/PX-029.png');
INSERT INTO products VALUES(30, 'PX-030', 'Концентратор Dock 8', 6, 'USB-C, HDMI, Ethernet, картридер', 5, 3, 599000, 1, 0, 800, NULL);
CREATE TABLE orders (
 id INTEGER PRIMARY KEY,
 sku TEXT UNIQUE NOT NULL COLLATE NOCASE,
 status_id INTEGER NOT NULL REFERENCES statuses(id),
 point_id INTEGER NOT NULL REFERENCES points(id),
 created TEXT NOT NULL,
 pickup TEXT NOT NULL CHECK(pickup>=created)
);
INSERT INTO orders VALUES(1, 'PX-O001', 1, 1, '2026-11-04', '2026-11-06');
INSERT INTO orders VALUES(2, 'PX-O002', 2, 2, '2026-11-06', '2026-11-09');
INSERT INTO orders VALUES(3, 'PX-O003', 3, 3, '2026-11-08', '2026-11-12');
INSERT INTO orders VALUES(4, 'PX-O004', 4, 4, '2026-11-10', '2026-11-15');
INSERT INTO orders VALUES(5, 'PX-O005', 5, 1, '2026-11-12', '2026-11-14');
INSERT INTO orders VALUES(6, 'PX-O006', 1, 2, '2026-11-14', '2026-11-17');
INSERT INTO orders VALUES(7, 'PX-O007', 2, 3, '2026-11-16', '2026-11-20');
INSERT INTO orders VALUES(8, 'PX-O008', 3, 4, '2026-11-18', '2026-11-23');
INSERT INTO orders VALUES(9, 'PX-O009', 4, 1, '2026-11-20', '2026-11-22');
INSERT INTO orders VALUES(10, 'PX-O010', 5, 2, '2026-11-22', '2026-11-25');
INSERT INTO orders VALUES(11, 'PX-O011', 1, 3, '2026-11-24', '2026-11-28');
INSERT INTO orders VALUES(12, 'PX-O012', 2, 4, '2026-11-26', '2026-12-01');
CREATE TABLE order_items (
 order_id INTEGER NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
 product_id INTEGER NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
 quantity INTEGER NOT NULL CHECK(typeof(quantity)='integer' AND quantity>0),
 PRIMARY KEY(order_id, product_id)
);
INSERT INTO order_items VALUES(1, 16, 4);
INSERT INTO order_items VALUES(1, 20, 4);
INSERT INTO order_items VALUES(1, 24, 4);
INSERT INTO order_items VALUES(2, 24, 4);
INSERT INTO order_items VALUES(2, 19, 2);
INSERT INTO order_items VALUES(3, 12, 1);
INSERT INTO order_items VALUES(3, 4, 2);
INSERT INTO order_items VALUES(4, 16, 4);
INSERT INTO order_items VALUES(4, 7, 3);
INSERT INTO order_items VALUES(4, 9, 4);
INSERT INTO order_items VALUES(5, 17, 3);
INSERT INTO order_items VALUES(5, 13, 4);
INSERT INTO order_items VALUES(6, 19, 3);
INSERT INTO order_items VALUES(6, 8, 1);
INSERT INTO order_items VALUES(7, 9, 2);
INSERT INTO order_items VALUES(7, 20, 3);
INSERT INTO order_items VALUES(7, 22, 1);
INSERT INTO order_items VALUES(8, 23, 2);
INSERT INTO order_items VALUES(8, 21, 3);
INSERT INTO order_items VALUES(9, 10, 1);
INSERT INTO order_items VALUES(9, 4, 4);
INSERT INTO order_items VALUES(10, 21, 3);
INSERT INTO order_items VALUES(10, 16, 1);
INSERT INTO order_items VALUES(10, 3, 4);
INSERT INTO order_items VALUES(11, 5, 3);
INSERT INTO order_items VALUES(11, 1, 4);
INSERT INTO order_items VALUES(12, 14, 1);
INSERT INTO order_items VALUES(12, 4, 1);
COMMIT;
