create database '/tmp/triage-2472.fdb' user sysdba;
create table orders (id bigint not null primary key, discount int default 0);
create table order_items (id bigint not null primary key, id_order bigint references orders(id), price numeric(10,2));
alter table orders add total computed by ((select coalesce(sum(price), 0) from order_items where order_items.id_order = orders.id) * ((100 - discount) / 100));
commit;
