-- =====================================================================
-- 03. DML: заполнение измерений и фактов из mock_data.
-- Скрипт идемпотентен: перед загрузкой таблицы модели очищаются.
--
-- Естественные ключи (по анализу данных):
--   покупатель  - customer_email      продавец  - seller_email
--   магазин     - store_email         поставщик - supplier_email
--   товар       - полный набор атрибутов товара + поставщик
--   город       - (город, штат, страна)
-- Поля id / sale_*_id в mock_data повторяются в каждом файле (1..1000),
-- поэтому как ключи не используются.
-- =====================================================================

BEGIN;

TRUNCATE TABLE
    fact_sales, product, supplier, store, seller, customer,
    city, country, pet_type, pet_breed, pet_category,
    product_category, brand, color, size, material, date
RESTART IDENTITY CASCADE;

-- ---------------------------------------------------------------------
-- Справочники
-- ---------------------------------------------------------------------

INSERT INTO country (country_name)
SELECT country
FROM (
    SELECT customer_country AS country FROM mock_data
    UNION SELECT seller_country   FROM mock_data
    UNION SELECT store_country    FROM mock_data
    UNION SELECT supplier_country FROM mock_data
) c
WHERE country IS NOT NULL
ORDER BY country;

INSERT INTO city (city_name, state, country_id)
SELECT DISTINCT s.city, s.state, co.country_id
FROM (
    SELECT store_city AS city, store_state AS state, store_country AS country FROM mock_data
    UNION
    SELECT supplier_city, NULL, supplier_country FROM mock_data
) s
JOIN country co ON co.country_name = s.country
WHERE s.city IS NOT NULL
ORDER BY 1, 2, 3;

INSERT INTO pet_type (pet_type_name)
SELECT DISTINCT customer_pet_type FROM mock_data
WHERE customer_pet_type IS NOT NULL ORDER BY 1;

INSERT INTO pet_breed (pet_breed_name)
SELECT DISTINCT customer_pet_breed FROM mock_data
WHERE customer_pet_breed IS NOT NULL ORDER BY 1;

INSERT INTO pet_category (pet_category_name)
SELECT DISTINCT pet_category FROM mock_data
WHERE pet_category IS NOT NULL ORDER BY 1;

INSERT INTO product_category (category_name)
SELECT DISTINCT product_category FROM mock_data
WHERE product_category IS NOT NULL ORDER BY 1;

INSERT INTO brand (brand_name)
SELECT DISTINCT product_brand FROM mock_data
WHERE product_brand IS NOT NULL ORDER BY 1;

INSERT INTO color (color_name)
SELECT DISTINCT product_color FROM mock_data
WHERE product_color IS NOT NULL ORDER BY 1;

INSERT INTO size (size_name)
SELECT DISTINCT product_size FROM mock_data
WHERE product_size IS NOT NULL ORDER BY 1;

INSERT INTO material (material_name)
SELECT DISTINCT product_material FROM mock_data
WHERE product_material IS NOT NULL ORDER BY 1;

-- ---------------------------------------------------------------------
-- Измерение даты
-- ---------------------------------------------------------------------

INSERT INTO date (date_id, full_date, day, month, month_name, quarter, year, day_of_week, is_weekend)
SELECT
    TO_CHAR(d, 'YYYYMMDD')::INTEGER,
    d,
    EXTRACT(DAY     FROM d),
    EXTRACT(MONTH   FROM d),
    TRIM(TO_CHAR(d, 'Month')),
    EXTRACT(QUARTER FROM d),
    EXTRACT(YEAR    FROM d),
    EXTRACT(ISODOW  FROM d),
    EXTRACT(ISODOW  FROM d) IN (6, 7)
FROM (SELECT DISTINCT sale_date AS d FROM mock_data WHERE sale_date IS NOT NULL) s
ORDER BY d;

-- ---------------------------------------------------------------------
-- Покупатели, продавцы, магазины, поставщики
-- ---------------------------------------------------------------------

INSERT INTO customer (first_name, last_name, age, email, country_id, postal_code,
                          pet_name, pet_type_id, pet_breed_id)
SELECT DISTINCT ON (m.customer_email)
    m.customer_first_name,
    m.customer_last_name,
    m.customer_age,
    m.customer_email,
    co.country_id,
    m.customer_postal_code,
    m.customer_pet_name,
    pt.pet_type_id,
    pb.pet_breed_id
FROM mock_data m
LEFT JOIN country   co ON co.country_name   = m.customer_country
LEFT JOIN pet_type  pt ON pt.pet_type_name  = m.customer_pet_type
LEFT JOIN pet_breed pb ON pb.pet_breed_name = m.customer_pet_breed
ORDER BY m.customer_email, m.mock_row_id;

INSERT INTO seller (first_name, last_name, email, country_id, postal_code)
SELECT DISTINCT ON (m.seller_email)
    m.seller_first_name,
    m.seller_last_name,
    m.seller_email,
    co.country_id,
    m.seller_postal_code
FROM mock_data m
LEFT JOIN country co ON co.country_name = m.seller_country
ORDER BY m.seller_email, m.mock_row_id;

INSERT INTO store (store_name, location, city_id, phone, email)
SELECT DISTINCT ON (m.store_email)
    m.store_name,
    m.store_location,
    ci.city_id,
    m.store_phone,
    m.store_email
FROM mock_data m
LEFT JOIN country co ON co.country_name = m.store_country
LEFT JOIN city    ci ON ci.city_name    = m.store_city
                        AND ci.state IS NOT DISTINCT FROM m.store_state
                        AND ci.country_id   = co.country_id
ORDER BY m.store_email, m.mock_row_id;

INSERT INTO supplier (supplier_name, contact_name, email, phone, address, city_id)
SELECT DISTINCT ON (m.supplier_email)
    m.supplier_name,
    m.supplier_contact,
    m.supplier_email,
    m.supplier_phone,
    m.supplier_address,
    ci.city_id
FROM mock_data m
LEFT JOIN country co ON co.country_name = m.supplier_country
LEFT JOIN city    ci ON ci.city_name    = m.supplier_city
                        AND ci.state IS NULL
                        AND ci.country_id   = co.country_id
ORDER BY m.supplier_email, m.mock_row_id;

-- ---------------------------------------------------------------------
-- Товары: исходные строки с уже разрешёнными ссылками на справочники
-- ---------------------------------------------------------------------

CREATE TEMP TABLE tmp_product_src ON COMMIT DROP AS
SELECT
    m.mock_row_id,
    m.product_name,
    pc.category_id,
    pec.pet_category_id,
    b.brand_id,
    c.color_id,
    sz.size_id,
    mt.material_id,
    sp.supplier_id,
    m.product_price        AS price,
    m.product_quantity     AS stock_quantity,
    m.product_weight       AS weight,
    m.product_description  AS description,
    m.product_rating       AS rating,
    m.product_reviews      AS reviews,
    m.product_release_date AS release_date,
    m.product_expiry_date  AS expiry_date
FROM mock_data m
LEFT JOIN product_category pc  ON pc.category_name      = m.product_category
LEFT JOIN pet_category     pec ON pec.pet_category_name = m.pet_category
LEFT JOIN brand            b   ON b.brand_name          = m.product_brand
LEFT JOIN color            c   ON c.color_name          = m.product_color
LEFT JOIN size             sz  ON sz.size_name          = m.product_size
LEFT JOIN material         mt  ON mt.material_name      = m.product_material
LEFT JOIN supplier         sp  ON sp.email              = m.supplier_email;

INSERT INTO product (product_name, category_id, pet_category_id, brand_id, color_id, size_id,
                         material_id, supplier_id, price, stock_quantity, weight, description,
                         rating, reviews, release_date, expiry_date)
SELECT DISTINCT
    product_name, category_id, pet_category_id, brand_id, color_id, size_id,
    material_id, supplier_id, price, stock_quantity, weight, description,
    rating, reviews, release_date, expiry_date
FROM tmp_product_src;

-- соответствие "строка источника -> товар"
CREATE TEMP TABLE tmp_product_map ON COMMIT DROP AS
SELECT s.mock_row_id, p.product_id
FROM tmp_product_src s
JOIN product p
  ON  p.product_name = s.product_name
  AND p.supplier_id  IS NOT DISTINCT FROM s.supplier_id
  AND p.price        IS NOT DISTINCT FROM s.price
  AND p.category_id     IS NOT DISTINCT FROM s.category_id
  AND p.pet_category_id IS NOT DISTINCT FROM s.pet_category_id
  AND p.brand_id        IS NOT DISTINCT FROM s.brand_id
  AND p.color_id        IS NOT DISTINCT FROM s.color_id
  AND p.size_id         IS NOT DISTINCT FROM s.size_id
  AND p.material_id     IS NOT DISTINCT FROM s.material_id
  AND p.stock_quantity  IS NOT DISTINCT FROM s.stock_quantity
  AND p.weight          IS NOT DISTINCT FROM s.weight
  AND p.description     IS NOT DISTINCT FROM s.description
  AND p.rating          IS NOT DISTINCT FROM s.rating
  AND p.reviews         IS NOT DISTINCT FROM s.reviews
  AND p.release_date    IS NOT DISTINCT FROM s.release_date
  AND p.expiry_date     IS NOT DISTINCT FROM s.expiry_date;

-- ---------------------------------------------------------------------
-- Факты продаж
-- ---------------------------------------------------------------------

INSERT INTO fact_sales (date_id, customer_id, seller_id, product_id, store_id,
                        quantity, total_price, mock_row_id)
SELECT
    d.date_id,
    cu.customer_id,
    se.seller_id,
    pm.product_id,
    st.store_id,
    m.sale_quantity,
    m.sale_total_price,
    m.mock_row_id
FROM mock_data m
JOIN date        d  ON d.full_date    = m.sale_date
JOIN customer    cu ON cu.email       = m.customer_email
JOIN seller      se ON se.email       = m.seller_email
JOIN store       st ON st.email       = m.store_email
JOIN tmp_product_map pm ON pm.mock_row_id = m.mock_row_id
ORDER BY m.mock_row_id;

COMMIT;

ANALYZE;
