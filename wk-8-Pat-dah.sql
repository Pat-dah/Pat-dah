/* ecommerce_schema.sql
E-COMMERCE STORE DATABASE SCHEMA (MySQL / InnoDB)
Creates database, tables, constraints, and relationships.
Save as ecommerce_schema.sql and run in your MySQL server. */

SET FOREIGN_KEY_CHECKS = 0;

DROP DATABASE IF EXISTS ecommerce_store;
CREATE DATABASE ecommerce_store
  CHARACTER SET = utf8mb4
  COLLATE = utf8mb4_unicode_ci;
USE ecommerce_store;

SET FOREIGN_KEY_CHECKS = 1;

 /*  TABLE: users (customers and admin)
  - stores login info */

DROP TABLE IF EXISTS users;
CREATE TABLE users (
  user_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  email VARCHAR(255) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,    -- store hashed password
  role ENUM('customer','admin') NOT NULL DEFAULT 'customer',
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

/* 
 TABLE: customer_profiles (1:1 with users for customers)
 one-to-one: only for users.role = 'customer'
 */
DROP TABLE IF EXISTS customer_profiles;
CREATE TABLE customer_profiles (
  user_id BIGINT UNSIGNED PRIMARY KEY,
  first_name VARCHAR(100) NOT NULL,
  last_name VARCHAR(100) NOT NULL,
  phone VARCHAR(30),
  birth_date DATE,
  gender ENUM('male','female','other') DEFAULT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(user_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;


 /* TABLE: addresses
 customers may have multiple addresses (1:M)
 */
DROP TABLE IF EXISTS addresses;
CREATE TABLE addresses (
  address_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  label VARCHAR(50) DEFAULT 'Home',   -- e.g., Home, Work
  street VARCHAR(255) NOT NULL,
  city VARCHAR(100) NOT NULL,
  state VARCHAR(100),
  postal_code VARCHAR(30),
  country VARCHAR(100) NOT NULL DEFAULT 'Nigeria',
  is_default TINYINT(1) NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(user_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  INDEX (user_id)
) ENGINE=InnoDB;

/* 
 TABLE: categories
 hierarchical categories (self-referencing parent_id)
  */
DROP TABLE IF EXISTS categories;
CREATE TABLE categories (
  category_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(150) NOT NULL,
  slug VARCHAR(150) NOT NULL UNIQUE,
  parent_id INT UNSIGNED DEFAULT NULL,
  description TEXT,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (parent_id) REFERENCES categories(category_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE=InnoDB;


/* TABLE: suppliers */

DROP TABLE IF EXISTS suppliers;
CREATE TABLE suppliers (
  supplier_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  contact_email VARCHAR(255),
  contact_phone VARCHAR(50),
  address VARCHAR(500),
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;


/* TABLE: products */

DROP TABLE IF EXISTS products;
CREATE TABLE products (
  product_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  sku VARCHAR(64) NOT NULL UNIQUE,
  name VARCHAR(255) NOT NULL,
  short_description VARCHAR(512),
  description TEXT,
  price DECIMAL(12,2) NOT NULL CHECK (price >= 0),
  cost_price DECIMAL(12,2) DEFAULT NULL,
  active TINYINT(1) NOT NULL DEFAULT 1,
  category_id INT UNSIGNED,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (category_id) REFERENCES categories(category_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE=InnoDB;


/* TABLE: product_images
 multiple images per product (1:M) */

DROP TABLE IF EXISTS product_images;
CREATE TABLE product_images (
  image_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  product_id BIGINT UNSIGNED NOT NULL,
  url VARCHAR(1000) NOT NULL,
  alt_text VARCHAR(255),
  sort_order INT UNSIGNED DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  INDEX (product_id)
) ENGINE=InnoDB;


/* -- TABLE: product_suppliers (M:N product <-> supplier) */

DROP TABLE IF EXISTS product_suppliers;
CREATE TABLE product_suppliers (
  product_id BIGINT UNSIGNED NOT NULL,
  supplier_id BIGINT UNSIGNED NOT NULL,
  supplier_sku VARCHAR(128),
  lead_time_days SMALLINT UNSIGNED DEFAULT 0,
  PRIMARY KEY (product_id, supplier_id),
  FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  FOREIGN KEY (supplier_id) REFERENCES suppliers(supplier_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;


/* -- TABLE: tags */

DROP TABLE IF EXISTS tags;
CREATE TABLE tags (
  tag_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  slug VARCHAR(100) NOT NULL UNIQUE
) ENGINE=InnoDB;


/* -- TABLE: product_tags (M:N product <-> tag) */

DROP TABLE IF EXISTS product_tags;
CREATE TABLE product_tags (
  product_id BIGINT UNSIGNED NOT NULL,
  tag_id INT UNSIGNED NOT NULL,
  PRIMARY KEY (product_id, tag_id),
  FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  FOREIGN KEY (tag_id) REFERENCES tags(tag_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE
) ENGINE=InnoDB;


/* -- TABLE: warehouses */

DROP TABLE IF EXISTS warehouses;
CREATE TABLE warehouses (
  warehouse_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(150) NOT NULL,
  location VARCHAR(255),
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;


/*  TABLE: inventory (product stock per warehouse) */

DROP TABLE IF EXISTS inventory;
CREATE TABLE inventory (
  product_id BIGINT UNSIGNED NOT NULL,
  warehouse_id INT UNSIGNED NOT NULL,
  quantity INT NOT NULL DEFAULT 0,
  safety_stock INT NOT NULL DEFAULT 0,
  last_restocked DATETIME,
  PRIMARY KEY (product_id, warehouse_id),
  FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  FOREIGN KEY (warehouse_id) REFERENCES warehouses(warehouse_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE
) ENGINE=InnoDB;


/* -- TABLE: orders
--  - order has many order_items (1:M) */

DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
  order_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL,
  order_number VARCHAR(50) NOT NULL UNIQUE, -- e.g., ORD-2025-0001
  status ENUM('pending','paid','shipped','delivered','cancelled','refunded') NOT NULL DEFAULT 'pending',
  total_amount DECIMAL(12,2) NOT NULL CHECK (total_amount >= 0),
  shipping_address_id BIGINT UNSIGNED, -- FK to addresses
  billing_address_id BIGINT UNSIGNED,
  placed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(user_id)
    ON DELETE RESTRICT
    ON UPDATE CASCADE,
  FOREIGN KEY (shipping_address_id) REFERENCES addresses(address_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  FOREIGN KEY (billing_address_id) REFERENCES addresses(address_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  INDEX (user_id),
  INDEX (status)
) ENGINE=InnoDB;


/* TABLE: order_items (line items) — composite PK */

DROP TABLE IF EXISTS order_items;
CREATE TABLE order_items (
  order_id BIGINT UNSIGNED NOT NULL,
  item_id INT UNSIGNED NOT NULL AUTO_INCREMENT, -- local line id
  product_id BIGINT UNSIGNED NOT NULL,
  sku_snapshot VARCHAR(64) NOT NULL, -- SKU at time of order
  product_name_snapshot VARCHAR(255) NOT NULL,
  unit_price DECIMAL(12,2) NOT NULL CHECK (unit_price >= 0),
  quantity INT UNSIGNED NOT NULL CHECK (quantity > 0),
  line_total DECIMAL(12,2) NOT NULL AS (unit_price * quantity) VIRTUAL,
  PRIMARY KEY (order_id, item_id),
  FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE
) ENGINE=InnoDB;

/* 
TABLE: payments (1:1 with orders normally; allow multiple attempts) */

DROP TABLE IF EXISTS payments;
CREATE TABLE payments (
  payment_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_id BIGINT UNSIGNED NOT NULL,
  payment_method ENUM('card','bank_transfer','paypal','wallet') NOT NULL,
  amount DECIMAL(12,2) NOT NULL CHECK (amount >= 0),
  currency CHAR(3) NOT NULL DEFAULT 'NGN',
  status ENUM('initiated','succeeded','failed','refunded') NOT NULL DEFAULT 'initiated',
  provider_reference VARCHAR(255),
  paid_at DATETIME,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  INDEX (order_id),
  INDEX (status)
) ENGINE=InnoDB;


/* -- TABLE: shipments
--  - one order may have one or many shipments */

DROP TABLE IF EXISTS shipments;
CREATE TABLE shipments (
  shipment_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  order_id BIGINT UNSIGNED NOT NULL,
  shipped_at DATETIME,
  carrier VARCHAR(100),
  tracking_number VARCHAR(200) UNIQUE,
  status ENUM('ready','in_transit','delivered','returned') DEFAULT 'ready',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (order_id) REFERENCES orders(order_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  INDEX (order_id)
) ENGINE=InnoDB;


 /* TABLE: product_reviews (customers review products) */

DROP TABLE IF EXISTS product_reviews;
CREATE TABLE product_reviews (
  review_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  product_id BIGINT UNSIGNED NOT NULL,
  user_id BIGINT UNSIGNED NOT NULL,
  rating TINYINT UNSIGNED NOT NULL CHECK (rating BETWEEN 1 AND 5),
  title VARCHAR(255),
  body TEXT,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (product_id) REFERENCES products(product_id)
    ON DELETE CASCADE
    ON UPDATE CASCADE,
  FOREIGN KEY (user_id) REFERENCES users(user_id)
    ON DELETE SET NULL
    ON UPDATE CASCADE,
  INDEX (product_id),
  INDEX (user_id)
) ENGINE=InnoDB;


/* -- SAMPLE VIEWS and useful INDEXES */

-- View: order_summary (example)
DROP VIEW IF EXISTS vw_order_summary;
CREATE VIEW vw_order_summary AS
SELECT o.order_id, o.order_number, o.user_id, u.email AS user_email, o.status, o.total_amount, o.placed_at
FROM orders o
JOIN users u ON u.user_id = o.user_id;

/* 
Example triggers (optional): keep order_number unique pattern
 */
DROP TRIGGER IF EXISTS trg_orders_set_order_number;
DELIMITER $$
CREATE TRIGGER trg_orders_set_order_number
BEFORE INSERT ON orders
FOR EACH ROW
BEGIN
  IF NEW.order_number IS NULL OR NEW.order_number = '' THEN
    SET NEW.order_number = CONCAT('ORD-', DATE_FORMAT(NOW(), '%Y%m%d'), '-', LPAD( (SELECT COALESCE(MAX(order_id),0)+1 FROM orders), 6, '0'));
  END IF;
END$$
DELIMITER ;


