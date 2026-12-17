import hashlib
import re
import os
import pyodbc
import sys
from datetime import date
from decimal import Decimal
from pathlib import Path
from uuid import uuid4

from PIL import Image, ImageOps

folder = Path(__file__).resolve().parent
if getattr(sys, 'frozen', False):
    folder = Path(sys.executable).parent

product_sql = """
SELECT p.id, p.sku, p.name, c.name AS category, p.description,
       b.name AS brand, s.name AS supplier, p.price, u.name AS unit,
       p.stock, p.discount, p.photo
FROM products p
JOIN categories c ON p.category_id=c.id
JOIN brands b ON p.brand_id=b.id
JOIN suppliers s ON p.supplier_id=s.id
JOIN units u ON p.unit_id=u.id
"""
order_sql = """
SELECT o.id, o.sku, s.name AS status, p.name AS point,
       CONVERT(char(10), o.created, 23) AS created,
       CONVERT(char(10), o.pickup, 23) AS pickup
FROM orders o
JOIN statuses s ON o.status_id=s.id
JOIN points p ON o.point_id=p.id
"""


def server_name():
    server = os.getenv('PIXEL_SERVER')
    if not server:
        server = (folder / 'server.txt').read_text(encoding='utf-8-sig').strip()
    if not server or ';' in server or '\n' in server:
        raise ValueError('Укажите одно имя сервера в server.txt.')
    return server


def open_server():
    drivers = pyodbc.drivers()
    for version in (18, 17):
        driver = f'ODBC Driver {version} for SQL Server'
        if driver in drivers:
            break
    else:
        raise ValueError('Нужен Microsoft ODBC Driver 17 или 18 for SQL Server.')
    server = server_name()
    options = 'Trusted_Connection=yes;Encrypt=yes;'
    if server.lower().startswith(('(localdb)\\', 'np:\\\\.\\pipe\\localdb#')):
        options = 'Trusted_Connection=yes;Encrypt=no;'
    elif server.lower().startswith(('.\\', 'localhost\\')) or server in ('.', 'localhost'):
        options += 'TrustServerCertificate=yes;'
    return pyodbc.connect(f'DRIVER={{{driver}}};SERVER={server};DATABASE=master;' + options,
                          autocommit=True, timeout=12)


def create_tables(db, name):
    script = (folder / 'pixel.sql').read_text(encoding='utf-8-sig')
    script = script.replace('PixelRPO5', name)
    # GO разделяет пакеты в SSMS. Драйверу отправляем их по одному.
    for batch in re.split(r'(?im)^GO\s*$', script):
        if batch.strip():
            cursor = db.execute(batch)
            while cursor.nextset():
                pass


def connect():
    db = open_server()
    try:
        if db.execute("SELECT DB_ID(N'PixelRPO5')").fetchone()[0] is None:
            create_tables(db, 'PixelRPO5')
        db.execute('USE [PixelRPO5]')
        if not db.execute("SELECT OBJECT_ID(N'dbo.products', 'U')").fetchone()[0]:
            create_tables(db, 'PixelRPO5')
        db.autocommit = False
        return db
    except Exception:
        db.close()
        raise


def select(db, sql, *params):
    cursor = db.execute(sql, *params)
    fields = [column[0] for column in cursor.description]
    return [dict(zip(fields, row)) for row in cursor]


def login(db, user, password):
    rows = select(db, """SELECT full_name, name, salt, password_hash
                       FROM users JOIN roles ON roles.id=users.role_id
                       WHERE login=?""", user.strip())
    if rows:
        row = rows[0]
        salt = bytes.fromhex(row['salt'])
        result = hashlib.pbkdf2_hmac('sha256', password.encode(), salt, 600000)
        if result.hex() == row['password_hash']:
            return row['full_name'], row['name']


def number(text, field):
    text = text.replace(',', '.')
    if not re.fullmatch(r'[0-9]+([.][0-9]{1,2})?', text):
        raise ValueError(field + ' — число от нуля, до двух знаков после запятой.')
    return int(Decimal(text) * 100)


def money(value):
    return f'{value // 100},{value % 100:02d}'


def final_price(price, discount):
    # Цена в копейках, скидка в сотых долях процента. Округляем до копейки.
    return (price * (10000 - discount) + 5000) // 10000


def products(db, query='', group=0, sort=0):
    result = []
    words = query.casefold().split()
    for row in select(db, product_sql + ' ORDER BY p.id'):
        discount = row['discount']
        if group == 1 and discount >= 1000:
            continue
        if group == 2 and not 1000 <= discount < 2000:
            continue
        if group == 3 and discount < 2000:
            continue
        text = ' '.join(str(x) for x in row.values() if x is not None)
        text += ' ' + money(row['price']) + ' ' + money(discount) + '%'
        text += ' ' + money(final_price(row['price'], discount))
        if all(word in text.casefold() for word in words):
            result.append(row)
    if sort in (1, 2):
        result.sort(key=lambda r: r['price'], reverse=sort == 2)
    if sort in (3, 4):
        result.sort(key=lambda r: r['stock'], reverse=sort == 4)
    return result


def next_id(db, table):
    # Блокировка действует до конца записи, чтобы два окна не получили один ID.
    sql = f'SELECT ISNULL(MAX(id), 0) + 1 FROM dbo.{table} WITH (UPDLOCK, HOLDLOCK)'
    return db.execute(sql).fetchone()[0]


def lookup(db, table, name):
    row = db.execute(f'SELECT id FROM dbo.{table} WHERE name=?', name).fetchone()
    if row:
        return row[0]
    key = next_id(db, table)
    db.execute(f'INSERT INTO dbo.{table}(id, name) VALUES (?, ?)', key, name)
    return key


def check_fields(data):
    if not all(data.values()):
        raise ValueError('Заполните все текстовые поля.')


def remove_photo(db, photo):
    if not photo or photo == 'picture.png':
        return
    used = db.execute('SELECT 1 FROM products WHERE photo=?', (photo,)).fetchone()
    path = (folder / photo).resolve()
    if not used and path.parent == (folder / 'images').resolve():
        try:
            path.unlink(missing_ok=True)
        except OSError:
            return


def save_product(db, data, item_id=None, new_file=''):
    check_fields(data)
    price = number(data['price'], 'Цена')
    discount = number(data['discount'], 'Скидка')
    if discount > 10000:
        raise ValueError('Скидка не может превышать 100 %.')
    if not data['stock'].isdecimal():
        raise ValueError('Остаток должен быть целым числом от нуля.')
    stock = int(data['stock'])
    if stock > 2147483647 or price > 9223372036854775807:
        raise ValueError('Слишком большое значение цены или остатка.')
    old = None
    if item_id is not None:
        row = db.execute('SELECT photo FROM products WHERE id=?', (item_id,)).fetchone()
        if not row:
            raise ValueError('Товар уже удалён. Обновите список.')
        old = row[0]
    photo = old
    if new_file:
        (folder / 'images').mkdir(exist_ok=True)
        photo = 'images/' + uuid4().hex + '.png'
        with Image.open(new_file) as image:
            image = ImageOps.exif_transpose(image)
            image.thumbnail((300, 200))
            image.convert('RGBA').save(folder / photo)
    try:
        with db:
            values = (data['name'], lookup(db, 'categories', data['category']),
                      data['description'], lookup(db, 'brands', data['brand']),
                      lookup(db, 'suppliers', data['supplier']), price,
                      lookup(db, 'units', data['unit']), stock, discount, photo)
            if item_id is None:
                db.execute("""INSERT INTO products
                    (id, name, category_id, description, brand_id, supplier_id,
                     price, unit_id, stock, discount, photo, sku)
                    VALUES (?,?,?,?,?,?,?,?,?,?,?,?)""",
                           (next_id(db, 'products'),) + values + (data['sku'],))
            else:
                db.execute("""UPDATE products SET name=?,category_id=?,description=?,
                    brand_id=?,supplier_id=?,price=?,unit_id=?,stock=?,discount=?,photo=?
                    WHERE id=?""", values + (item_id,))
    except (pyodbc.Error, OverflowError):
        if new_file:
            remove_photo(db, photo)
        raise
    if new_file:
        remove_photo(db, old)


def save_order(db, data, order_id=None):
    check_fields(data)
    try:
        start = date.fromisoformat(data['created'])
        end = date.fromisoformat(data['pickup'])
        if str(start) != data['created'] or str(end) != data['pickup']:
            raise ValueError
    except ValueError:
        raise ValueError('Введите существующие даты в формате ГГГГ-ММ-ДД.')
    if end < start:
        raise ValueError('Дата выдачи не может быть раньше даты заказа.')
    with db:
        values = (data['sku'], lookup(db, 'statuses', data['status']),
                  lookup(db, 'points', data['point']), start, end)
        if order_id is None:
            db.execute('INSERT INTO orders VALUES(?,?,?,?,?,?)',
                       (next_id(db, 'orders'),) + values)
        else:
            db.execute("""UPDATE orders SET sku=?,status_id=?,point_id=?,
                       created=?,pickup=? WHERE id=?""", values + (order_id,))


def delete(db, item_id, order):
    if order:
        with db:
            db.execute('DELETE FROM orders WHERE id=?', (item_id,))
        return
    if db.execute('SELECT 1 FROM order_items WHERE product_id=?', (item_id,)).fetchone():
        raise ValueError('Товар входит в заказ. Удалять такой товар нельзя.')
    photo = db.execute('SELECT photo FROM products WHERE id=?', (item_id,)).fetchone()
    with db:
        db.execute('DELETE FROM products WHERE id=?', (item_id,))
    if photo:
        remove_photo(db, photo[0])
