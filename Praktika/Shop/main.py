import pyodbc
import tkinter as tk
from tkinter import ttk, messagebox, filedialog
from PIL import Image, ImageTk
import database as base

bg = '#F2F7FA'
blue = '#245C78'
font = ('Arial', 12)
bold = ('Arial', 12, 'bold')
title = ('Arial', 16, 'bold')


def label(parent, text, style=font, **options):
    return tk.Label(parent, text=text, font=style, bg=parent['bg'], **options)


def button(parent, text, command, color=blue):
    return tk.Button(parent, text=text, command=command, bg=color, fg='white',
                     activebackground='#18445B', activeforeground='white',
                     font=bold, relief='flat', padx=12, pady=5, cursor='hand2')


def picture(parent, path, size):
    try:
        image = Image.open(base.folder / (path or 'picture.png'))
        image.load()
    except (OSError, Image.DecompressionBombError):
        image = Image.open(base.folder / 'picture.png')
    image.thumbnail(size)
    box = label(parent, '')
    box.image = ImageTk.PhotoImage(image)
    box.config(image=box.image)
    return box


def combo(parent, values, width):
    field = ttk.Combobox(parent, values=values, state='readonly', width=width, font=font)
    field.current(0)
    field.bind('<MouseWheel>', lambda e: 'break')
    return field


def reset(name):
    for child in root.winfo_children():
        child.destroy()
    root.title('Пиксель — ' + name)
    root.unbind_all('<MouseWheel>')


def sign_in():
    global username, role
    username = 'Гость'
    role = 'Гость'
    reset('Вход')
    root.minsize(440, 470)
    root.geometry(f'500x540+{max(0, (root.winfo_screenwidth()-500)//2)}+{max(0, (root.winfo_screenheight()-580)//2)}')
    panel = tk.Frame(root, bg='white', padx=36, pady=24)
    panel.place(relx=0.5, rely=0.5, anchor='center')
    picture(panel, 'logo.png', (220, 65)).pack()
    label(panel, 'Вход в систему', title).pack(pady=14)
    label(panel, 'Логин').pack(anchor='w')
    user = tk.Entry(panel, font=font, width=30)
    user.pack(ipady=5, pady=(2, 10))
    label(panel, 'Пароль').pack(anchor='w')
    password = tk.Entry(panel, font=font, show='*')
    password.pack(ipady=5, fill='x', pady=(2, 18))

    def enter(event=None):
        global username, role
        result = base.login(db, user.get(), password.get())
        if not result:
            messagebox.showwarning('Вход не выполнен', 'Проверьте логин и пароль.')
            return
        username, role = result
        catalog()

    button(panel, 'Войти', enter).pack(fill='x')
    button(panel, 'Войти как гость', catalog, '#496775').pack(fill='x', pady=(8, 0))
    root.bind('<Return>', enter)
    user.focus_set()


def catalog(orders=False):
    global canvas, rows, count, search, group, sort, order_mode
    if orders and role not in ('Менеджер', 'Администратор'):
        return
    order_mode = orders
    name = 'Заказы' if orders else 'Каталог товаров'
    reset(name)
    root.unbind('<Return>')
    if root.winfo_width() < 960:
        width = min(1080, root.winfo_screenwidth() - 30)
        height = min(760, root.winfo_screenheight() - 90)
        x = max(0, (root.winfo_screenwidth() - width) // 2)
        y = max(0, (root.winfo_screenheight() - height - 60) // 2)
        root.geometry(f'{width}x{height}+{x}+{y}')
    root.minsize(960, 520)
    header = tk.Frame(root, bg='white', padx=18, pady=10)
    header.pack(fill='x')
    picture(header, 'logo.png', (154, 46)).pack(side='left')
    label(header, name, title).pack(side='left', padx=15)
    button(header, 'Выйти', sign_in).pack(side='right')
    person = username if role == 'Гость' else username + '\n' + role
    label(header, person, justify='right').pack(side='right', padx=18)
    line = tk.Frame(root, bg=bg)
    line.pack(fill='x', padx=20, pady=10)
    count = label(line, '', bold)
    count.pack(side='left')
    if role == 'Администратор':
        text = 'Добавить заказ' if orders else 'Добавить товар'
        button(line, text, edit).pack(side='right')
    if role in ('Менеджер', 'Администратор'):
        text = 'Назад к товарам' if orders else 'Заказы'
        button(line, text, lambda: catalog(not orders)).pack(side='right', padx=10)
        if not orders:
            tools = tk.Frame(root, bg=bg)
            tools.pack(fill='x', padx=20, pady=(0, 12))
            label(tools, 'Поиск').pack(side='left')
            search = tk.StringVar()
            tk.Entry(tools, textvariable=search, font=font).pack(
                side='left', fill='x', expand=True, padx=(6, 16), ipady=3)
            label(tools, 'Скидка').pack(side='left')
            group = combo(tools, ['Все диапазоны', '0–9,99 %', '10–19,99 %', '20 % и более'], 16)
            group.pack(side='left', padx=(6, 16))
            label(tools, 'Сортировка').pack(side='left')
            sort = combo(tools, ['По умолчанию', 'Цена по возрастанию', 'Цена по убыванию',
                                 'Остаток по возрастанию', 'Остаток по убыванию'], 25)
            sort.pack(side='left', padx=(6, 0))
            group.bind('<<ComboboxSelected>>', refresh)
            sort.bind('<<ComboboxSelected>>', refresh)
            search.trace_add('write', refresh)
    canvas = tk.Canvas(root, bg=bg, highlightthickness=0)
    scroll = ttk.Scrollbar(root, command=canvas.yview)
    scroll.pack(side='right', fill='y')
    canvas.pack(fill='both', expand=True, padx=(20, 4))
    canvas.configure(yscrollcommand=scroll.set)
    rows = tk.Frame(canvas, bg=bg)
    window = canvas.create_window(0, 0, window=rows, anchor='nw')
    rows.bind('<Configure>', lambda e: canvas.configure(scrollregion=canvas.bbox('all')))
    canvas.bind('<Configure>', lambda e: canvas.itemconfigure(window, width=e.width))
    root.bind_all('<MouseWheel>', wheel)
    refresh()


def wheel(event):
    if not root.grab_current() and rows.winfo_height() > canvas.winfo_height():
        canvas.yview_scroll(-int(event.delta / 120), 'units')


def refresh(*args):
    for child in rows.winfo_children():
        child.destroy()
    canvas.yview_moveto(0)
    if order_mode:
        items = base.select(db, base.order_sql + ' ORDER BY o.id DESC')
        count.config(text='Всего заказов — ' + str(len(items)))
    else:
        if role in ('Менеджер', 'Администратор'):
            items = base.products(db, search.get(), group.current(), sort.current())
        else:
            items = base.products(db)
        total = db.execute('SELECT COUNT(*) FROM products').fetchone()[0]
        count.config(text=f'Товары — {len(items)} из {total}')
    if not items:
        label(rows, 'Ничего не найдено').pack(pady=32)
    for item in items:
        if order_mode:
            card = order_card(item)
        else:
            card = product_card(item)
        if role == 'Администратор':
            clickable(card, item['id'])


def clickable(widget, key):
    widget.config(cursor='hand2')
    widget.bind('<Button-1>', lambda event: edit(key))
    for child in widget.winfo_children():
        clickable(child, key)


def product_card(item):
    color = 'white'
    discount = item['discount']
    if discount > 2000:
        color = '#D9EAD3'
    if item['stock'] == 0:
        color = '#D9D9D9'
    card = tk.Frame(rows, bg=color, padx=14, pady=10)
    card.pack(fill='x', pady=(0, 9))
    left = tk.Frame(card, bg=color, width=164, height=116)
    left.pack(side='left', padx=(0, 14))
    left.pack_propagate(False)
    picture(left, item['photo'], (158, 110)).pack(expand=True)
    right = tk.Frame(card, bg=color, width=130)
    right.pack(side='right', padx=6)
    label(right, 'Скидка').pack()
    label(right, base.money(discount) + ' %', title).pack()
    label(right, item['sku'], fg=blue).pack(pady=(6, 0))
    info = tk.Frame(card, bg=color)
    info.pack(side='left', fill='x', expand=True)
    label(info, item['category'] + '  |  ' + item['name'], bold,
          wraplength=560, justify='left').pack(anchor='w')
    label(info, item['description'], wraplength=560, justify='left').pack(anchor='w')
    label(info, 'Производитель: ' + item['brand'] + '     Поставщик: ' + item['supplier'],
          wraplength=560, justify='left').pack(anchor='w')
    prices = tk.Frame(info, bg=color)
    prices.pack(anchor='w')
    label(prices, 'Цена:').pack(side='left')
    if discount:
        label(prices, base.money(item['price']) + ' ₽', ('Arial', 12, 'overstrike'),
              fg='#C00000').pack(side='left', padx=4)
    value = base.final_price(item['price'], discount)
    label(prices, base.money(value) + ' ₽ / ' + item['unit'], bold).pack(side='left')
    label(info, f"На складе: {item['stock']} {item['unit']}").pack(anchor='w')
    return card


def order_card(item):
    card = tk.Frame(rows, bg='white', padx=18, pady=13)
    card.pack(fill='x', pady=(0, 9))
    label(card, item['sku'], bold, width=15, fg=blue, wraplength=140).pack(side='left')
    label(card, 'Заказ: ' + item['created'] + '\nВыдача: ' + item['pickup'],
          justify='left').pack(side='right', padx=12)
    middle = tk.Frame(card, bg='white')
    middle.pack(side='left', padx=12)
    label(middle, item['status'], bold).pack(anchor='w')
    label(middle, item['point'], wraplength=490, justify='left').pack(anchor='w')
    return card



def edit(key=None):
    if role != 'Администратор' or root.grab_current():
        return
    if order_mode:
        caption = 'Добавить заказ' if key is None else 'Редактировать заказ'
        sql = base.order_sql + ' WHERE o.id=?'
        fields = [('sku', 'Артикул заказа'), ('status', 'Статус'), ('point', 'Пункт выдачи'),
                  ('created', 'Дата заказа'), ('pickup', 'Дата выдачи')]
    else:
        caption = 'Добавить товар' if key is None else 'Редактировать товар'
        sql = base.product_sql + ' WHERE p.id=?'
        fields = [('sku', 'Артикул'), ('name', 'Наименование'), ('category', 'Категория'),
                  ('description', 'Описание'), ('brand', 'Производитель'),
                  ('supplier', 'Поставщик'), ('price', 'Цена, ₽'), ('unit', 'Ед. измерения'),
                  ('stock', 'На складе'), ('discount', 'Скидка, %')]
    item = {}
    if key is not None:
        records = base.select(db, sql, key)
        if not records:
            messagebox.showwarning('Запись не найдена', 'Запись была удалена.')
            refresh()
            return
        item = records[0]
        if not order_mode:
            fields.insert(0, ('id', 'ID'))
            item['price'] = base.money(item['price'])
            item['discount'] = base.money(item['discount'])
    form = tk.Toplevel(root, bg=bg, padx=20, pady=14)
    form.title('Пиксель — ' + caption)
    form.resizable(False, False)
    form.transient(root)
    form.grab_set()
    top = tk.Frame(form, bg=bg)
    top.pack(fill='x', pady=(0, 12))
    label(top, caption, title).pack(side='left')
    label(top, username).pack(side='right', padx=(20, 0))
    content = tk.Frame(form, bg=bg)
    content.pack(fill='x')
    entries = {}
    tables = {'category': 'categories', 'supplier': 'suppliers', 'status': 'statuses',
              'point': 'points', 'brand': 'brands', 'unit': 'units'}
    for i, (name, title_text) in enumerate(fields):
        label(content, title_text).grid(row=i, column=0, sticky='w', padx=(0, 12))
        if name in tables:
            values = [r[0] for r in db.execute('SELECT name FROM ' + tables[name])]
            field = combo(content, values, 34)
            if name in ('point', 'brand', 'unit'):
                field.configure(state='normal')
            if item:
                field.set(item[name])
        else:
            field = tk.Entry(content, font=font, width=36)
            field.insert(0, item.get(name, ''))
            if not order_mode and item and name in ('id', 'sku'):
                field.config(state='readonly')
        field.grid(row=i, column=1, sticky='ew', pady=5, ipady=2)
        entries[name] = field
    new_file = ''
    if order_mode:
        label(form, 'Формат дат — ГГГГ-ММ-ДД', fg=blue).pack(anchor='w', pady=6)
    else:
        side = tk.Frame(content, bg=bg)
        side.grid(row=0, column=2, rowspan=len(fields), padx=(16, 0))
        preview = picture(side, item.get('photo'), (190, 132))
        preview.pack(pady=10)

        def choose():
            nonlocal new_file, preview
            path = filedialog.askopenfilename(parent=form, title='Выбор фото',
                                              filetypes=[('Изображения', '*.jpg *.jpeg *.png')])
            if not path:
                return
            try:
                with Image.open(path) as image:
                    image.load()
            except (OSError, ValueError, Image.DecompressionBombError):
                messagebox.showerror('Ошибка фото', 'Не удалось прочитать фото.', parent=form)
                return
            new_file = path
            preview.destroy()
            preview = picture(side, path, (190, 132))
            preview.pack(before=pick, pady=10)

        pick = button(side, 'Выбрать фото', choose)
        pick.pack()

    def apply():
        data = {k: v.get().strip() for k, v in entries.items()}
        try:
            if order_mode:
                base.save_order(db, data, key)
            else:
                base.save_product(db, data, key, new_file)
        except pyodbc.IntegrityError:
            messagebox.showerror('Ошибка записи', 'Такой артикул уже есть в базе.', parent=form)
            return
        except ValueError as error:
            messagebox.showwarning('Проверьте поля', str(error), parent=form)
            return
        except (OSError, Image.DecompressionBombError):
            messagebox.showerror('Ошибка фото', 'Не удалось сохранить фото.', parent=form)
            return
        form.destroy()
        refresh()

    def remove():
        text = 'Удалить товар без возможности восстановления?'
        if order_mode:
            text = 'Удалить заказ и его позиции без возможности восстановления? Товары останутся.'
        if not messagebox.askyesno('Подтвердите удаление', text, icon='warning',
                                   default='no', parent=form):
            return
        try:
            base.delete(db, key, order_mode)
        except (ValueError, pyodbc.IntegrityError):
            messagebox.showwarning('Удаление запрещено',
                                   'Товар входит в заказ. Удалять такой товар нельзя.', parent=form)
            return
        form.destroy()
        refresh()

    actions = tk.Frame(form, bg=bg)
    actions.pack(fill='x', pady=(18, 4))
    button(actions, 'Сохранить', apply).pack(side='right')
    button(actions, 'Назад', form.destroy, '#496775').pack(side='right', padx=8)
    if item:
        button(actions, 'Удалить', remove, '#973737').pack(side='left')
    form.bind('<Escape>', lambda event: form.destroy())
    form.update_idletasks()
    x = root.winfo_rootx() + (root.winfo_width() - form.winfo_width()) // 2
    y = root.winfo_rooty() + (root.winfo_height() - form.winfo_height()) // 2
    form.geometry(f'+{max(0, x)}+{max(34, y)}')


def problem(kind, error, trace):
    text = 'Не удалось выполнить операцию. Проверьте доступ к файлам приложения.'
    if isinstance(error, pyodbc.Error):
        text = 'Ошибка SQL Server. Проверьте подключение и длину полей.\n' + str(error)[:300]
    if isinstance(error, OverflowError):
        text = 'Слишком большое число. Уменьшите значение.'
    messagebox.showerror('Ошибка операции', text, parent=root.grab_current() or root)


def start():
    global db, root
    root = tk.Tk()
    root.configure(bg=bg)
    root.option_add('*TCombobox*Listbox.font', font)
    root.report_callback_exception = problem
    try:
        root.iconbitmap(default=str(base.folder / 'icon.ico'))
        db = base.connect()
        sign_in()
    except (pyodbc.Error, ValueError) as error:
        messagebox.showerror('Нет подключения к SQL Server',
                             'Проверьте имя в server.txt и доступ к базе PixelRPO5.\n'
                             'Для создания базы откройте pixel.sql в SSMS и нажмите F5.\n\n'
                             + str(error)[:450])
        root.destroy()
        return
    except (OSError, tk.TclError):
        messagebox.showerror('Ошибка запуска', 'Проверьте базу, значок и изображения в папке программы.')
        root.destroy()
        return
    root.mainloop()
    db.close()


if __name__ == '__main__':
    start()
