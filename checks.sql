
-- 1. Количество строк в исходной таблице и в модели
SELECT 'mock_data'            AS table_name, COUNT(*) AS rows FROM mock_data
UNION ALL SELECT 'fact_sales',           COUNT(*) FROM fact_sales
UNION ALL SELECT 'customer',         COUNT(*) FROM customer
UNION ALL SELECT 'seller',           COUNT(*) FROM seller
UNION ALL SELECT 'store',            COUNT(*) FROM store
UNION ALL SELECT 'supplier',         COUNT(*) FROM supplier
UNION ALL SELECT 'product',          COUNT(*) FROM product
UNION ALL SELECT 'date',             COUNT(*) FROM date
UNION ALL SELECT 'city',             COUNT(*) FROM city
UNION ALL SELECT 'country',          COUNT(*) FROM country
UNION ALL SELECT 'pet_type',         COUNT(*) FROM pet_type
UNION ALL SELECT 'pet_breed',        COUNT(*) FROM pet_breed
UNION ALL SELECT 'pet_category',     COUNT(*) FROM pet_category
UNION ALL SELECT 'product_category', COUNT(*) FROM product_category
UNION ALL SELECT 'brand',            COUNT(*) FROM brand
UNION ALL SELECT 'color',            COUNT(*) FROM color
UNION ALL SELECT 'size',             COUNT(*) FROM size
UNION ALL SELECT 'material',         COUNT(*) FROM material;

-- 2. Суммы продаж в модели совпадают с исходными данными
SELECT
    (SELECT SUM(sale_total_price) FROM mock_data)  AS src_total,
    (SELECT SUM(total_price)      FROM fact_sales) AS fact_total,
    (SELECT SUM(sale_quantity)    FROM mock_data)  AS src_qty,
    (SELECT SUM(quantity)         FROM fact_sales) AS fact_qty;

-- 3. Восстановление исходной строки из модели и сравнение с mock_data
SELECT COUNT(*) AS mismatches
FROM fact_sales f
JOIN mock_data            m   ON m.mock_row_id = f.mock_row_id
JOIN date             d   ON d.date_id     = f.date_id
JOIN customer         cu  ON cu.customer_id = f.customer_id
JOIN country          cuc ON cuc.country_id = cu.country_id
JOIN seller           se  ON se.seller_id  = f.seller_id
JOIN store            st  ON st.store_id   = f.store_id
JOIN city             stc ON stc.city_id   = st.city_id
JOIN country          stco ON stco.country_id = stc.country_id
JOIN product          p   ON p.product_id  = f.product_id
JOIN product_category pc  ON pc.category_id = p.category_id
JOIN brand            b   ON b.brand_id    = p.brand_id
JOIN supplier         su  ON su.supplier_id = p.supplier_id
JOIN city             suc ON suc.city_id   = su.city_id
JOIN country          suco ON suco.country_id = suc.country_id
WHERE d.full_date      <> m.sale_date
   OR cu.email         <> m.customer_email
   OR cuc.country_name <> m.customer_country
   OR se.email         <> m.seller_email
   OR st.email         <> m.store_email
   OR stc.city_name    <> m.store_city
   OR stc.state IS DISTINCT FROM m.store_state
   OR stco.country_name <> m.store_country
   OR p.product_name   <> m.product_name
   OR pc.category_name <> m.product_category
   OR b.brand_name     <> m.product_brand
   OR p.price          <> m.product_price
   OR su.email         <> m.supplier_email
   OR suc.city_name    <> m.supplier_city
   OR suco.country_name <> m.supplier_country
   OR f.quantity       <> m.sale_quantity
   OR f.total_price    <> m.sale_total_price;

-- 4. Пример аналитического запроса: выручка по категориям товаров и кварталам
SELECT d.year, d.quarter, pc.category_name, SUM(f.total_price) AS revenue, SUM(f.quantity) AS qty
FROM fact_sales f
JOIN date d             ON d.date_id = f.date_id
JOIN product p          ON p.product_id = f.product_id
JOIN product_category pc ON pc.category_id = p.category_id
GROUP BY d.year, d.quarter, pc.category_name
ORDER BY d.year, d.quarter, pc.category_name;

-- 5. Топ-10 стран покупателей по выручке
SELECT co.country_name, COUNT(*) AS sales, SUM(f.total_price) AS revenue
FROM fact_sales f
JOIN customer cu ON cu.customer_id = f.customer_id
JOIN country co  ON co.country_id  = cu.country_id
GROUP BY co.country_name
ORDER BY revenue DESC
LIMIT 10;
