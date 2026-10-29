/* =====================================================================
   BD - Lesson 08: JOINING ENTITIES AND NESTED QUERIES
   Autonomous Practice AP08
   Student: Gonçalo Almeida - a22408651
   ===================================================================== 
*/

USE BikeStores;
GO

-- A1
SELECT p.product_id, p.product_name, b.brand_name
FROM production.products p
INNER JOIN production.brands b ON b.brand_id = p.brand_id
WHERE p.product_id BETWEEN 1 AND 10
ORDER BY p.product_id;
GO

-- A2
SELECT c.product_id AS candidate_id,
       r.product_id AS reference_id,
       c.list_price AS candidate_price,
       r.list_price AS reference_price
FROM production.products c
INNER JOIN production.products r ON c.list_price > r.list_price
WHERE c.product_id BETWEEN 1 AND 20
  AND r.product_id BETWEEN 1 AND 3
ORDER BY c.product_id, r.product_id;
GO

-- A3
SELECT c.customer_id, COUNT(o.order_id) AS order_count
FROM sales.customers c
LEFT JOIN sales.orders o ON o.customer_id = c.customer_id
WHERE c.customer_id BETWEEN 1 AND 20
GROUP BY c.customer_id
ORDER BY c.customer_id;
GO

-- A4
SELECT s.staff_id,
       s.first_name + ' ' + s.last_name AS staff_name,
       st.store_name,
       m.first_name + ' ' + m.last_name AS manager_name
FROM sales.staffs s
INNER JOIN sales.stores st ON st.store_id = s.store_id
LEFT JOIN sales.staffs m ON m.staff_id = s.manager_id
WHERE s.active = 1
ORDER BY s.store_id, s.staff_id;
GO

-- A5
SELECT oi.item_id,
       p.product_name,
       c.category_name,
       oi.quantity,
       oi.quantity * oi.list_price * (1 - oi.discount) AS line_amount
FROM sales.order_items oi
INNER JOIN production.products p ON p.product_id = oi.product_id
INNER JOIN production.categories c ON c.category_id = p.category_id
WHERE oi.order_id = 1
ORDER BY oi.item_id;
GO

-- A6
SELECT b.brand_name, d.product_count, d.average_price
FROM (
    SELECT brand_id,
           COUNT(*) AS product_count,
           AVG(list_price) AS average_price
    FROM production.products
    GROUP BY brand_id
    HAVING COUNT(*) >= 5
) AS d
INNER JOIN production.brands b ON b.brand_id = d.brand_id
ORDER BY d.average_price DESC;
GO

-- A7
SELECT p.product_id, p.product_name, p.category_id, p.list_price
FROM production.products p
WHERE p.list_price > (
    SELECT AVG(p2.list_price)
    FROM production.products p2
    WHERE p2.category_id = p.category_id
)
ORDER BY p.category_id, p.product_id;
GO

-- A8
SELECT p.product_id, p.product_name
FROM production.products p
WHERE NOT EXISTS (
    SELECT 1
    FROM sales.order_items oi
    WHERE oi.product_id = p.product_id
)
ORDER BY p.product_id;
GO