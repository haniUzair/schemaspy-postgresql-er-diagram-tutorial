-- Sample "ShopDB" schema for the SchemaSpy assignment (PostgreSQL).
-- Create the database first:  CREATE DATABASE shopdb;  then run this file inside it.
-- review and shipment intentionally have NO foreign keys, so SchemaSpy shows them as implied relationships.
CREATE SCHEMA shop;
SET search_path = shop;

CREATE TABLE country (country_id serial PRIMARY KEY, name text NOT NULL UNIQUE, iso_code char(2) NOT NULL);
CREATE TABLE customer (customer_id serial PRIMARY KEY, full_name text NOT NULL, email text NOT NULL UNIQUE,
  country_id int REFERENCES country, created_at timestamptz DEFAULT now());
CREATE TABLE address (address_id serial PRIMARY KEY, customer_id int NOT NULL REFERENCES customer ON DELETE CASCADE,
  street text, city text, postal_code text, is_billing boolean DEFAULT false);
CREATE TABLE category (category_id serial PRIMARY KEY, name text NOT NULL, parent_category_id int REFERENCES category);
CREATE TABLE supplier (supplier_id serial PRIMARY KEY, name text NOT NULL, country_id int REFERENCES country);
CREATE TABLE product (product_id serial PRIMARY KEY, sku varchar(20) UNIQUE NOT NULL, name text NOT NULL,
  unit_price numeric(10,2) NOT NULL CHECK (unit_price >= 0), category_id int REFERENCES category, supplier_id int REFERENCES supplier);
CREATE TABLE orders (order_id serial PRIMARY KEY, customer_id int NOT NULL REFERENCES customer,
  order_date date NOT NULL DEFAULT current_date, status text NOT NULL DEFAULT 'NEW', shipping_address_id int REFERENCES address);
CREATE TABLE order_item (order_id int REFERENCES orders ON DELETE CASCADE, product_id int REFERENCES product,
  quantity int NOT NULL CHECK (quantity > 0), unit_price numeric(10,2) NOT NULL, PRIMARY KEY (order_id, product_id));
CREATE TABLE payment (payment_id serial PRIMARY KEY, order_id int NOT NULL REFERENCES orders, amount numeric(10,2) NOT NULL,
  method text, paid_at timestamptz);

-- legacy tables without declared foreign keys
CREATE TABLE review (review_id serial PRIMARY KEY, product_id int NOT NULL, customer_id int NOT NULL, rating smallint, body text);
CREATE TABLE shipment (shipment_id serial PRIMARY KEY, order_id int NOT NULL, carrier text, shipped_at timestamptz, tracking_no text);

CREATE INDEX idx_orders_customer ON orders(customer_id);
CREATE INDEX idx_product_category ON product(category_id);

COMMENT ON TABLE customer IS 'Registered shoppers';
COMMENT ON COLUMN customer.email IS 'Login e-mail (PII)';
COMMENT ON TABLE orders IS 'One row per checkout';
COMMENT ON TABLE review IS 'Legacy table - no FK constraints declared';

CREATE VIEW v_order_totals AS
  SELECT o.order_id, o.customer_id, sum(oi.quantity * oi.unit_price) AS total
  FROM orders o JOIN order_item oi USING (order_id) GROUP BY o.order_id, o.customer_id;

-- small amount of sample data
INSERT INTO country(name, iso_code) VALUES ('Pakistan','PK'), ('Germany','DE'), ('USA','US');
INSERT INTO customer(full_name, email, country_id) SELECT 'Customer '||g, 'c'||g||'@example.com', 1+g%3 FROM generate_series(1,50) g;
INSERT INTO category(name) VALUES ('Electronics'), ('Books'), ('Home');
INSERT INTO supplier(name, country_id) VALUES ('Acme',1), ('Globex',2);
INSERT INTO product(sku, name, unit_price, category_id, supplier_id) SELECT 'SKU'||g, 'Product '||g, 10+g, 1+g%3, 1+g%2 FROM generate_series(1,20) g;
INSERT INTO address(customer_id, street, city, postal_code) SELECT g, 'Street '||g, 'City', '1000'||g FROM generate_series(1,50) g;
INSERT INTO orders(customer_id, shipping_address_id) SELECT g, g FROM generate_series(1,50) g;
INSERT INTO order_item SELECT g, 1+g%20, 2, 11 FROM generate_series(1,50) g;
INSERT INTO payment(order_id, amount, method) SELECT g, 22, 'card' FROM generate_series(1,50) g;
INSERT INTO review(product_id, customer_id, rating, body) SELECT 1+g%20, g, 5, 'ok' FROM generate_series(1,30) g;
INSERT INTO shipment(order_id, carrier) SELECT g, 'DHL' FROM generate_series(1,40) g;
