import pyodbc
from uuid import uuid4
import tempfile
import unittest
from pathlib import Path
from PIL import Image
import database as base


def test_database():
    name = 'PixelTest_' + uuid4().hex
    db = base.open_server()
    base.create_tables(db, name)
    db.autocommit = False
    return db, name


def close_test_database(db, name):
    db.rollback()
    db.autocommit = True
    db.execute('USE master')
    if name.startswith('PixelTest_') and name.isidentifier():
        db.execute(f'DROP DATABASE [{name}]')
    db.close()


class ShopTests(unittest.TestCase):
    def setUp(self):
        self.db, self.name = test_database()

    def tearDown(self):
        close_test_database(self.db, self.name)

    def test_import(self):
        for table, count in [('products', 30), ('users', 10), ('orders', 12), ('order_items', 28)]:
            total = self.db.execute('SELECT COUNT(*) FROM ' + table).fetchone()[0]
            self.assertEqual(total, count)
        cursor = self.db.execute('DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS')
        if cursor.description:
            self.assertEqual(cursor.fetchall(), [])


    def test_login(self):
        self.assertIsNone(base.login(self.db, 'px_admin1', 'ошибка'))
        self.assertEqual(base.login(self.db, 'px_manager3', 'Test3-03!')[1], 'Менеджер')

    def test_price(self):
        self.assertEqual(base.final_price(289000, 2001), 231171)
        self.assertEqual(base.final_price(1, 5000), 1)
        self.assertEqual(base.final_price(12345, 10000), 0)
        self.assertEqual(base.number('20,01', 'Скидка'), 2001)
        for text in ['-1', '2.001', 'abc']:
            self.assertRaises(ValueError, base.number, text, 'Цена')

    def test_filter(self):
        items = base.products(self.db, 'мышь', 3, 4)
        self.assertEqual([r['stock'] for r in items], [10, 3, 0])
        self.assertEqual(base.products(self.db, 'мышь orbit', 3)[0]['sku'], 'PX-006')
        for sku, group in [('002', 1), ('003', 2), ('004', 2), ('005', 3)]:
            self.assertEqual(len(base.products(self.db, 'PX-' + sku, group)), 1)

    def test_delete(self):
        self.assertRaises(ValueError, base.delete, self.db, 1, False)
        base.delete(self.db, 1, True)
        self.assertFalse(self.db.execute('SELECT 1 FROM order_items WHERE order_id=1').fetchone())
        self.assertEqual(len(base.products(self.db)), 30)

    def test_order(self):
        order = base.select(self.db, base.order_sql + ' WHERE o.id=1')[0]
        self.assertRaises(pyodbc.IntegrityError, base.save_order, self.db, order)
        order['sku'] = 'Z-1'
        order['pickup'] = '2020-01-01'
        self.assertRaises(ValueError, base.save_order, self.db, order)
        order['pickup'] = order['created']
        base.save_order(self.db, order)
        order['status'] = 'Выдан'
        base.save_order(self.db, order, 13)
        row = base.select(self.db, base.order_sql + ' WHERE o.id=13')[0]
        self.assertEqual(row['status'], 'Выдан')

    def test_product(self):
        data = dict(base.products(self.db)[0])
        data.update(sku='NEW', price='150,50', stock='3', discount='0')
        data.pop('photo')
        base.save_product(self.db, data)
        self.assertRaises(pyodbc.IntegrityError, base.save_product, self.db, data)
        data.update(stock='4', sku='OTHER')
        base.save_product(self.db, data, 31)
        row = base.products(self.db, 'NEW')[0]
        self.assertEqual((row['id'], row['stock'], row['price']), (31, 4, 15050))
        for field, value in [('stock', '-1'), ('stock', '0.5'), ('discount', '101')]:
            self.assertRaises(ValueError, base.save_product, self.db, dict(data, **{field: value}), 31)
        base.delete(self.db, 31, False)
        self.assertEqual(len(base.products(self.db)), 30)

    def test_photo(self):
        old = base.folder
        self.addCleanup(setattr, base, 'folder', old)
        with tempfile.TemporaryDirectory() as temp:
            base.folder = Path(temp)
            source = base.folder / 'test.png'
            Image.new('RGB', (800, 400)).save(source)
            data = dict(base.products(self.db)[0])
            data.update(sku='TEST', price='1', stock='1', discount='2')
            base.save_product(self.db, data, None, source)
            path = base.folder / base.products(self.db, 'TEST')[0]['photo']
            with Image.open(path) as image:
                self.assertEqual(image.size, (300, 150))
            base.save_product(self.db, data, 31, source)
            self.assertFalse(path.exists())


if __name__ == '__main__':
    unittest.main()
