-- =====================================================================
-- 02. DDL: модель "снежинка" для продаж зоомагазинов.
--
--   fact_sales ──┬── date
--                ├── customer ──┬── country
--                │              ├── pet_type
--                │              └── pet_breed
--                ├── seller ───── country
--                ├── store ────── city ── country
--                └── product ──┬── product_category
--                              ├── pet_category
--                              ├── brand
--                              ├── color
--                              ├── size
--                              ├── material
--                              └── supplier ── city ── country
-- =====================================================================

DROP TABLE IF EXISTS fact_sales       CASCADE;
DROP TABLE IF EXISTS product          CASCADE;
DROP TABLE IF EXISTS supplier         CASCADE;
DROP TABLE IF EXISTS store            CASCADE;
DROP TABLE IF EXISTS seller           CASCADE;
DROP TABLE IF EXISTS customer         CASCADE;
DROP TABLE IF EXISTS city             CASCADE;
DROP TABLE IF EXISTS country          CASCADE;
DROP TABLE IF EXISTS pet_type         CASCADE;
DROP TABLE IF EXISTS pet_breed        CASCADE;
DROP TABLE IF EXISTS pet_category     CASCADE;
DROP TABLE IF EXISTS product_category CASCADE;
DROP TABLE IF EXISTS brand            CASCADE;
DROP TABLE IF EXISTS color            CASCADE;
DROP TABLE IF EXISTS size             CASCADE;
DROP TABLE IF EXISTS material         CASCADE;
DROP TABLE IF EXISTS date             CASCADE;

-- ---------------------------------------------------------------------
-- Справочники второго уровня (нормализация измерений)
-- ---------------------------------------------------------------------

CREATE TABLE country (
    country_id   SERIAL PRIMARY KEY,
    country_name VARCHAR(64) NOT NULL UNIQUE
);

CREATE TABLE city (
    city_id    SERIAL PRIMARY KEY,
    city_name  VARCHAR(64) NOT NULL,
    state      VARCHAR(16),
    country_id INTEGER NOT NULL,
    CONSTRAINT uq_city UNIQUE NULLS NOT DISTINCT (city_name, state, country_id),
    CONSTRAINT fk_city_country
        FOREIGN KEY (country_id) REFERENCES country (country_id)
);

CREATE TABLE pet_type (
    pet_type_id   SERIAL PRIMARY KEY,
    pet_type_name VARCHAR(32) NOT NULL UNIQUE
);

CREATE TABLE pet_breed (
    pet_breed_id   SERIAL PRIMARY KEY,
    pet_breed_name VARCHAR(64) NOT NULL UNIQUE
);

CREATE TABLE pet_category (
    pet_category_id   SERIAL PRIMARY KEY,
    pet_category_name VARCHAR(32) NOT NULL UNIQUE
);

CREATE TABLE product_category (
    category_id   SERIAL PRIMARY KEY,
    category_name VARCHAR(32) NOT NULL UNIQUE
);

CREATE TABLE brand (
    brand_id   SERIAL PRIMARY KEY,
    brand_name VARCHAR(64) NOT NULL UNIQUE
);

CREATE TABLE color (
    color_id   SERIAL PRIMARY KEY,
    color_name VARCHAR(32) NOT NULL UNIQUE
);

CREATE TABLE size (
    size_id   SERIAL PRIMARY KEY,
    size_name VARCHAR(16) NOT NULL UNIQUE
);

CREATE TABLE material (
    material_id   SERIAL PRIMARY KEY,
    material_name VARCHAR(32) NOT NULL UNIQUE
);

-- ---------------------------------------------------------------------
-- Измерения первого уровня
-- ---------------------------------------------------------------------

CREATE TABLE date (
    date_id      INTEGER PRIMARY KEY,          -- YYYYMMDD
    full_date    DATE NOT NULL UNIQUE,
    day          SMALLINT NOT NULL,
    month        SMALLINT NOT NULL,
    month_name   VARCHAR(16) NOT NULL,
    quarter      SMALLINT NOT NULL,
    year         SMALLINT NOT NULL,
    day_of_week  SMALLINT NOT NULL,          
    is_weekend   BOOLEAN NOT NULL
);

CREATE TABLE customer (
    customer_id  SERIAL PRIMARY KEY,
    first_name   VARCHAR(64) NOT NULL,
    last_name    VARCHAR(64) NOT NULL,
    age          SMALLINT,
    email        VARCHAR(128) NOT NULL UNIQUE,
    country_id   INTEGER,
    postal_code  VARCHAR(16),
    pet_name     VARCHAR(64),
    pet_type_id  INTEGER,
    pet_breed_id INTEGER,
    CONSTRAINT fk_customer_country
        FOREIGN KEY (country_id) REFERENCES country (country_id),
    CONSTRAINT fk_customer_pet_type
        FOREIGN KEY (pet_type_id) REFERENCES pet_type (pet_type_id),
    CONSTRAINT fk_customer_pet_breed
        FOREIGN KEY (pet_breed_id) REFERENCES pet_breed (pet_breed_id)
);

CREATE TABLE seller (
    seller_id   SERIAL PRIMARY KEY,
    first_name  VARCHAR(64) NOT NULL,
    last_name   VARCHAR(64) NOT NULL,
    email       VARCHAR(128) NOT NULL UNIQUE,
    country_id  INTEGER,
    postal_code VARCHAR(16),
    CONSTRAINT fk_seller_country
        FOREIGN KEY (country_id) REFERENCES country (country_id)
);

CREATE TABLE store (
    store_id   SERIAL PRIMARY KEY,
    store_name VARCHAR(64) NOT NULL,
    location   VARCHAR(64),
    city_id    INTEGER,
    phone      VARCHAR(32),
    email      VARCHAR(128) NOT NULL UNIQUE,
    CONSTRAINT fk_store_city
        FOREIGN KEY (city_id) REFERENCES city (city_id)
);

CREATE TABLE supplier (
    supplier_id   SERIAL PRIMARY KEY,
    supplier_name VARCHAR(64) NOT NULL,
    contact_name  VARCHAR(64),
    email         VARCHAR(128) NOT NULL UNIQUE,
    phone         VARCHAR(32),
    address       VARCHAR(64),
    city_id       INTEGER,
    CONSTRAINT fk_supplier_city
        FOREIGN KEY (city_id) REFERENCES city (city_id)
);

CREATE TABLE product (
    product_id      SERIAL PRIMARY KEY,
    product_name    VARCHAR(64) NOT NULL,
    category_id     INTEGER,
    pet_category_id INTEGER,
    brand_id        INTEGER,
    color_id        INTEGER,
    size_id         INTEGER,
    material_id     INTEGER,
    supplier_id     INTEGER,
    price           NUMERIC(10, 2),
    stock_quantity  INTEGER,
    weight          NUMERIC(8, 2),
    description     TEXT,
    rating          NUMERIC(3, 1),
    reviews         INTEGER,
    release_date    DATE,
    expiry_date     DATE,
    CONSTRAINT fk_product_category
        FOREIGN KEY (category_id) REFERENCES product_category (category_id),
    CONSTRAINT fk_product_pet_category
        FOREIGN KEY (pet_category_id) REFERENCES pet_category (pet_category_id),
    CONSTRAINT fk_product_brand
        FOREIGN KEY (brand_id) REFERENCES brand (brand_id),
    CONSTRAINT fk_product_color
        FOREIGN KEY (color_id) REFERENCES color (color_id),
    CONSTRAINT fk_product_size
        FOREIGN KEY (size_id) REFERENCES size (size_id),
    CONSTRAINT fk_product_material
        FOREIGN KEY (material_id) REFERENCES material (material_id),
    CONSTRAINT fk_product_supplier
        FOREIGN KEY (supplier_id) REFERENCES supplier (supplier_id)
);

-- ---------------------------------------------------------------------
-- Таблица фактов
-- ---------------------------------------------------------------------

CREATE TABLE fact_sales (
    sale_id     BIGSERIAL PRIMARY KEY,
    date_id     INTEGER NOT NULL,
    customer_id INTEGER NOT NULL,
    seller_id   INTEGER NOT NULL,
    product_id  INTEGER NOT NULL,
    store_id    INTEGER NOT NULL,
    quantity    INTEGER NOT NULL,
    total_price NUMERIC(12, 2) NOT NULL,
    mock_row_id BIGINT UNIQUE,  
    CONSTRAINT fk_fact_sales_date
        FOREIGN KEY (date_id) REFERENCES date (date_id),
    CONSTRAINT fk_fact_sales_customer
        FOREIGN KEY (customer_id) REFERENCES customer (customer_id),
    CONSTRAINT fk_fact_sales_seller
        FOREIGN KEY (seller_id) REFERENCES seller (seller_id),
    CONSTRAINT fk_fact_sales_product
        FOREIGN KEY (product_id) REFERENCES product (product_id),
    CONSTRAINT fk_fact_sales_store
        FOREIGN KEY (store_id) REFERENCES store (store_id)
);

CREATE INDEX ix_fact_sales_date     ON fact_sales (date_id);
CREATE INDEX ix_fact_sales_customer ON fact_sales (customer_id);
CREATE INDEX ix_fact_sales_seller   ON fact_sales (seller_id);
CREATE INDEX ix_fact_sales_product  ON fact_sales (product_id);
CREATE INDEX ix_fact_sales_store    ON fact_sales (store_id);
