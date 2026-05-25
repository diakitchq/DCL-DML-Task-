
-- Удаляем пользователей и роли
drop user if exists db_reader_user;
drop user if exists db_admin_user;
drop role if exists marketplace_readonly;
drop role if exists marketplace_admin;

-- Удаляем все таблицы и последовательности
drop table if exists productreviews cascade;
drop table if exists supporttickets cascade;
drop table if exists payments cascade;
drop table if exists orders cascade;
drop table if exists supportstaff cascade;
drop table if exists products cascade;
drop table if exists pickuppoints cascade;
drop table if exists categories cascade;
drop table if exists suppliers cascade;
drop table if exists customers cascade;

-- Удаляем все последовательности, если остались
do $$
declare
    r record;
begin
    for r in (select sequencename from pg_sequences where schemaname = 'public') loop
        execute format('drop sequence if exists %I cascade', r.sequencename);
    end loop;
end $$;

-- ============================================================
--  СОЗДАНИЕ ТАБЛИЦ
-- ============================================================

create table customers (
    customerid serial primary key,
    customername varchar(100) not null,
    customerlastname varchar(100) not null,
    customeraddress varchar(255) not null,
    customerdob date not null,
    customerjoin date default current_date,
    phonenumber varchar(20) not null unique
);

create table suppliers (
    supplierid serial primary key,
    suppliername varchar(100) not null,
    supplierrating decimal(3,2) check (supplierrating >= 0 and supplierrating <= 5),
    supplierdatejoined date not null,
    fullnumber varchar(20) not null unique
);

create table categories (
    categoryid serial primary key,
    categoryname varchar(50) not null unique,
    categorydesc text not null,
    status varchar(20) default 'active'
);

create table products (
    productid serial primary key,
    productname varchar(255) not null,
    supplierid int not null,
    categoryid int,
    salecount int default 0,
    price numeric(12,2) not null check (price >= 0),
    productrating decimal(3,2) check (productrating >= 0 and productrating <= 5),
    stock int not null default 0,
    foreign key (supplierid) references suppliers(supplierid) on delete cascade,
    foreign key (categoryid) references categories(categoryid) on delete set null
);

create table pickuppoints (
    pointid serial primary key,
    pointaddress varchar(255) not null,
    pointnumber varchar(20) not null unique
);

create table orders (
    orderid serial primary key,
    orderdate date not null default current_date,
    customerid int not null,
    supplierid int not null,
    productid int not null,
    pointid int not null,
    senddate date,
    estarrival date,
    status varchar(20) default 'on the way',
    foreign key (customerid) references customers(customerid),
    foreign key (supplierid) references suppliers(supplierid),
    foreign key (productid) references products(productid),
    foreign key (pointid) references pickuppoints(pointid)
);

create table payments (
    paymentid serial primary key,
    orderid int not null unique,
    paymenttype varchar(20) not null,
    bonusadded numeric(10,2) default 0,
    paymenttime timestamp default current_timestamp,
    foreign key (orderid) references orders(orderid)
);

create table supportstaff (
    staffid serial primary key,
    staffname varchar(100) not null,
    stafflastname varchar(100) not null,
    dateofjoin date not null,
    position varchar(100) not null,
    salary numeric(12,2) not null,
    phonenumber varchar(20) not null unique
);

create table supporttickets (
    ticketid serial primary key,
    orderid int not null,
    paymentid int not null,
    staffid int not null,
    status varchar(20) default 'not resolved',
    foreign key (orderid) references orders(orderid),
    foreign key (paymentid) references payments(paymentid),
    foreign key (staffid) references supportstaff(staffid)
);

create table productreviews (
    customerid int not null,
    productid int not null,
    reviewtext text not null,
    reviewrating decimal(3,2) check (reviewrating >= 0 and reviewrating <= 5),
    primary key (customerid, productid),
    foreign key (customerid) references customers(customerid),
    foreign key (productid) references products(productid)
);

-- ============================================================
--  ЧАСТЬ A: РОЛИ И ПРАВА
-- ============================================================

create role marketplace_admin;
grant select, insert, update, delete on all tables in schema public to marketplace_admin;
grant usage on schema public to marketplace_admin;

create role marketplace_readonly;
grant select on all tables in schema public to marketplace_readonly;
grant usage on schema public to marketplace_readonly;

create user db_admin_user with password 'admin@2026';
grant marketplace_admin to db_admin_user;

create user db_reader_user with password 'reader@2026';
grant marketplace_readonly to db_reader_user;

revoke update, delete on all tables in schema public from marketplace_readonly;

-- ============================================================
--  ЧАСТЬ B: ВСТАВКА ДАННЫХ
-- ============================================================

truncate table productreviews, supporttickets, payments, orders, supportstaff, products, pickuppoints, categories, suppliers, customers restart identity cascade;

insert into customers (customername, customerlastname, customeraddress, customerdob, customerjoin, phonenumber) values
    ('айгерим', 'бекова', 'атырау, ул. абая 12', '1998-06-15', '2025-01-10', '87001234561'),
    ('нурлан', 'сейтжанов', 'алматы, пр. достык 45', '1995-11-03', '2025-02-14', '87001234562'),
    ('зарина', 'айтжанова', 'астана, ул. кенесары 88', '2001-04-20', '2025-03-01', '87001234563'),
    ('максат', 'дюсенов', 'шымкент, ул. байтурсынова 7', '1993-09-08', '2025-04-05', '87001234564'),
    ('дильназ', 'умарова', 'атырау, мкр. нурсат 3', '2000-12-25', '2025-05-20', '87001234565'),
    ('диана', 'чигрина', 'атырау, ул. сатпаева 10', '2005-05-10', '2026-02-01', '87001111111'),
    ('диас', 'ермеков', 'алматы, ул. жандосова 25', '2004-03-22', '2026-02-05', '87002222222');

insert into suppliers (suppliername, supplierrating, supplierdatejoined, fullnumber) values
    ('techkz', 4.80, '2024-01-15', '87711112201'),
    ('qazaqhome', 4.20, '2024-03-10', '87711112202'),
    ('sportelite', 4.60, '2024-05-01', '87711112203'),
    ('foodprime', 3.90, '2024-07-20', '87711112204'),
    ('kidsworld', 4.50, '2024-09-05', '87711112205');

insert into categories (categoryname, categorydesc, status) values
    ('электроника', 'смартфоны, ноутбуки и аксессуары', 'active'),
    ('дом и кухня', 'бытовая техника и товары для дома', 'active'),
    ('спорт', 'спортивный инвентарь и одежда', 'active'),
    ('продукты', 'продукты питания и напитки', 'active'),
    ('детские товары', 'игрушки, одежда и товары для детей', 'active');

insert into products (productname, supplierid, categoryid, salecount, price, productrating, stock) values
    ('смартфон samsung galaxy a55', (select supplierid from suppliers where suppliername = 'techkz'), (select categoryid from categories where categoryname = 'электроника'), 120, 189900.00, 4.70, 35),
    ('пылесос xiaomi robot', (select supplierid from suppliers where suppliername = 'qazaqhome'), (select categoryid from categories where categoryname = 'дом и кухня'), 45, 125000.00, 4.30, 12),
    ('беговая дорожка pro', (select supplierid from suppliers where suppliername = 'sportelite'), (select categoryid from categories where categoryname = 'спорт'), 20, 350000.00, 4.60, 8),
    ('набор органических чаёв', (select supplierid from suppliers where suppliername = 'foodprime'), (select categoryid from categories where categoryname = 'продукты'), 300, 4500.00, 4.10, 200),
    ('конструктор lego city', (select supplierid from suppliers where suppliername = 'kidsworld'), (select categoryid from categories where categoryname = 'детские товары'), 85, 29900.00, 4.80, 50);

insert into pickuppoints (pointaddress, pointnumber) values
    ('атырау, ул. студенческая 1', 'aty-001'),
    ('алматы, пр. аль-фараби 77', 'ala-001'),
    ('астана, ул. сауран 12', 'ast-001'),
    ('шымкент, ул. казыбек би 4', 'shy-001'),
    ('актобе, пр. абилкайыр хана 55', 'akt-001');

insert into orders (orderdate, customerid, supplierid, productid, pointid, senddate, estarrival, status) values
    ('2026-04-01', (select customerid from customers where phonenumber = '87001234561'), (select supplierid from suppliers where suppliername = 'techkz'), (select productid from products where productname = 'смартфон samsung galaxy a55'), (select pointid from pickuppoints where pointnumber = 'aty-001'), '2026-04-02', '2026-04-06', 'on the way'),
    ('2026-04-03', (select customerid from customers where phonenumber = '87001234562'), (select supplierid from suppliers where suppliername = 'qazaqhome'), (select productid from products where productname = 'пылесос xiaomi robot'), (select pointid from pickuppoints where pointnumber = 'ala-001'), '2026-04-04', '2026-04-09', 'on the way'),
    ('2026-04-05', (select customerid from customers where phonenumber = '87001234563'), (select supplierid from suppliers where suppliername = 'sportelite'), (select productid from products where productname = 'беговая дорожка pro'), (select pointid from pickuppoints where pointnumber = 'ast-001'), '2026-04-06', '2026-04-12', 'delivered'),
    ('2026-04-07', (select customerid from customers where phonenumber = '87001234564'), (select supplierid from suppliers where suppliername = 'foodprime'), (select productid from products where productname = 'набор органических чаёв'), (select pointid from pickuppoints where pointnumber = 'shy-001'), '2026-04-08', '2026-04-11', 'cancelled'),
    ('2026-04-09', (select customerid from customers where phonenumber = '87001234565'), (select supplierid from suppliers where suppliername = 'kidsworld'), (select productid from products where productname = 'конструктор lego city'), (select pointid from pickuppoints where pointnumber = 'akt-001'), '2026-04-10', '2026-04-15', 'on the way'),
    ('2026-02-10', (select customerid from customers where phonenumber = '87001111111'), (select supplierid from suppliers where suppliername = 'techkz'), (select productid from products where productname = 'смартфон samsung galaxy a55'), (select pointid from pickuppoints where pointnumber = 'aty-001'), '2026-02-11', '2026-02-15', 'delivered'),
    ('2026-02-12', (select customerid from customers where phonenumber = '87002222222'), (select supplierid from suppliers where suppliername = 'qazaqhome'), (select productid from products where productname = 'пылесос xiaomi robot'), (select pointid from pickuppoints where pointnumber = 'ala-001'), '2026-02-13', '2026-02-18', 'on the way');

insert into payments (orderid, paymenttype, bonusadded) values
    (1, 'card', 189.90), (2, 'card', 125.00), (3, 'cash', 0.00), (4, 'card', 4.50), (5, 'transfer', 29.90), (6, 'card', 100.00), (7, 'cash', 0.00);

insert into supportstaff (staffname, stafflastname, dateofjoin, position, salary, phonenumber) values
    ('алихан', 'нуртасов', '2024-01-10', 'старший менеджер', 280000.00, '87711119901'),
    ('дана', 'кайратова', '2024-02-15', 'оператор', 160000.00, '87711119902'),
    ('бауыржан', 'ибраев', '2024-04-01', 'менеджер', 200000.00, '87711119903'),
    ('айнур', 'рахимова', '2024-06-20', 'оператор', 155000.00, '87711119904'),
    ('серик', 'жаксыбеков', '2024-09-05', 'руководитель отдела', 350000.00, '87711119905');

insert into supporttickets (orderid, paymentid, staffid, status) values
    (1, 1, (select staffid from supportstaff where phonenumber = '87711119901'), 'resolved'),
    (2, 2, (select staffid from supportstaff where phonenumber = '87711119902'), 'not resolved'),
    (3, 3, (select staffid from supportstaff where phonenumber = '87711119903'), 'not resolved'),
    (4, 4, (select staffid from supportstaff where phonenumber = '87711119904'), 'resolved'),
    (5, 5, (select staffid from supportstaff where phonenumber = '87711119905'), 'not resolved'),
    (6, 6, (select staffid from supportstaff where phonenumber = '87711119901'), 'resolved'),
    (7, 7, (select staffid from supportstaff where phonenumber = '87711119902'), 'not resolved');

insert into productreviews (customerid, productid, reviewtext, reviewrating) values
    ((select customerid from customers where phonenumber = '87001234561'), (select productid from products where productname = 'смартфон samsung galaxy a55'), 'отличный телефон', 4.80),
    ((select customerid from customers where phonenumber = '87001234562'), (select productid from products where productname = 'пылесос xiaomi robot'), 'убирает хорошо', 4.20),
    ((select customerid from customers where phonenumber = '87001234563'), (select productid from products where productname = 'беговая дорожка pro'), 'сборка качественная', 4.60),
    ((select customerid from customers where phonenumber = '87001234564'), (select productid from products where productname = 'набор органических чаёв'), 'вкусный чай', 4.00),
    ((select customerid from customers where phonenumber = '87001234565'), (select productid from products where productname = 'конструктор lego city'), 'ребёнок в восторге', 4.90),
    ((select customerid from customers where phonenumber = '87001111111'), (select productid from products where productname = 'смартфон samsung galaxy a55'), 'очень хороший телефон', 4.50),
    ((select customerid from customers where phonenumber = '87002222222'), (select productid from products where productname = 'пылесос xiaomi robot'), 'хорошо работает', 4.00);

-- ============================================================
--  ЧАСТЬ C: ОБНОВЛЕНИЕ ДАННЫХ
-- ============================================================

-- update #1: клиент сменил адрес
select customerid, customername, customeraddress from customers where phonenumber = '87001234561';
update customers set customeraddress = 'атырау, мкр. нурсат 14, кв. 5' where phonenumber = '87001234561';

-- update #2: снижение цены продукта
select productid, productname, price from products where productname = 'смартфон samsung galaxy a55';
update products set price = round(price * 0.90, 2) where productname = 'смартфон samsung galaxy a55';

-- update #3: обновить статус заказов у клиентов из атырау
select o.orderid, o.status, c.customeraddress from orders o join customers c on o.customerid = c.customerid where c.customeraddress ilike '%атырау%' and o.status = 'on the way';
update orders set status = 'delivered' from customers where orders.customerid = customers.customerid and customers.customeraddress ilike '%атырау%' and orders.status = 'on the way';

-- ============================================================
--  ЧАСТЬ D: УДАЛЕНИЕ В ТРАНЗАКЦИИ
-- ============================================================

select orderid, status, orderdate from orders where status = 'cancelled';

begin;
    delete from supporttickets where orderid in (select orderid from orders where status = 'cancelled');
    delete from payments where orderid in (select orderid from orders where status = 'cancelled');
    delete from orders where status = 'cancelled';
    select count(*) as orders_remaining from orders;
rollback;

