/* =====================================================================
   SQL PRACTICE ASSIGNMENT: E-Commerce Order Management Database
   Dialect: MySQL 8.0+ (Compatible with MySQL Workbench)
   Includes: Exact Schema Setup, Sample Data, and Q1 to Q10
   Each task documents: Approach, Required tables, Metric, Output grain,
   SQL query, and Pattern.
   ===================================================================== */

-- =====================================================================
-- PART 1: DATABASE & TABLES SETUP (Exact PDF Schema)
-- =====================================================================
DROP DATABASE IF EXISTS ecommerce_practice;
CREATE DATABASE ecommerce_practice;
USE ecommerce_practice;

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    city VARCHAR(60) NOT NULL,
    signup_date DATE NOT NULL
);

CREATE TABLE categories (
    category_id INT PRIMARY KEY,
    category_name VARCHAR(80) UNIQUE NOT NULL
);

CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(120) NOT NULL,
    category_id INT,
    list_price DECIMAL(10, 2) NOT NULL,
    is_active BOOLEAN NOT NULL,
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
);

CREATE TABLE orders (
    order_id INT PRIMARY KEY,
    customer_id INT,
    order_date DATE NOT NULL,
    order_status VARCHAR(20) NOT NULL, -- placed / shipped / delivered / cancelled / returned
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE order_items (
    order_id INT,
    product_id INT,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10, 2) NOT NULL, -- Price at purchase time
    PRIMARY KEY (order_id, product_id),
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE payments (
    payment_id INT PRIMARY KEY,
    order_id INT,
    payment_date DATE NOT NULL,
    payment_method VARCHAR(20) NOT NULL, -- card / upi / net_banking / cash_on_delivery / wallet
    amount DECIMAL(10, 2) NOT NULL,
    payment_status VARCHAR(20) NOT NULL, -- successful / failed / refunded / pending
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

-- =====================================================================
-- PART 2: SAMPLE DATA (Covers all edge cases in Q1 to Q10)
-- =====================================================================
INSERT INTO categories (category_id, category_name) VALUES
(1, 'Electronics'),
(2, 'Clothing'),
(3, 'Home & Kitchen');

INSERT INTO customers (customer_id, customer_name, email, city, signup_date) VALUES
(1, 'Rahul Sharma', 'rahul@example.com', 'Kanpur', '2026-01-10'),
(2, 'Amit Verma', 'amit@example.com', 'Lucknow', '2026-02-15'),
(3, 'Priya Singh', 'priya@example.com', 'Delhi', '2026-03-05'),
(4, 'Neha Gupta', 'neha@example.com', 'Noida', '2026-04-20'),
(5, 'Mohan Yadav', 'mohan@example.com', 'Kanpur', '2026-05-12'); -- Edge case: No orders

INSERT INTO products (product_id, product_name, category_id, list_price, is_active) VALUES
(101, 'Laptop', 1, 50000.00, TRUE),
(102, 'Smartphone', 1, 25000.00, TRUE),
(103, 'T-Shirt', 2, 800.00, TRUE),
(104, 'Jeans', 2, 2000.00, TRUE),
(105, 'Mixer Grinder', 3, 3500.00, TRUE),
(106, 'Coffee Maker', 3, 4500.00, TRUE),
(107, 'Webcam', 1, 1500.00, FALSE); -- Edge case: Never ordered

INSERT INTO orders (order_id, customer_id, order_date, order_status) VALUES
(1001, 1, '2026-10-05', 'delivered'),
(1002, 1, '2026-11-12', 'delivered'),
(1003, 2, '2026-10-18', 'delivered'),
(1004, 3, '2026-11-02', 'delivered'),
(1005, 4, '2026-11-20', 'cancelled'), -- Edge case: Cancelled order
(1006, 2, '2026-12-01', 'shipped'),   -- Edge case: Non-delivered recent order
(1007, 4, '2026-12-05', 'delivered');

INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
(1001, 101, 1, 48000.00), -- Rahul: Electronics
(1001, 103, 2, 750.00),   -- Rahul: Clothing
(1002, 106, 1, 4200.00),  -- Rahul: Home & Kitchen (Bought from all 3 categories)
(1003, 102, 2, 24000.00), -- Amit: Electronics (Tied revenue with Laptop: 48000)
(1003, 104, 2, 1900.00),  -- Amit: Clothing
(1004, 105, 1, 3300.00),  -- Priya: Home & Kitchen
(1004, 103, 3, 750.00),   -- Priya: Clothing
(1005, 101, 1, 48000.00), -- Cancelled order (excluded from revenue)
(1006, 102, 1, 24000.00), -- Shipped order (excluded from revenue)
(1007, 106, 1, 4200.00);  -- Neha: Home & Kitchen

INSERT INTO payments (payment_id, order_id, payment_date, payment_method, amount, payment_status) VALUES
(1, 1001, '2026-10-05', 'upi', 49500.00, 'successful'),
(2, 1002, '2026-11-12', 'card', 4200.00, 'successful'),
(3, 1003, '2026-10-18', 'card', 51800.00, 'successful'),
(4, 1004, '2026-11-02', 'upi', 5550.00, 'successful'),
(5, 1005, '2026-11-20', 'card', 48000.00, 'refunded'),
(6, 1007, '2026-12-05', 'net_banking', 4200.00, 'successful');


-- =====================================================================
-- PART 3: ASSIGNMENT SOLUTIONS (Q1 TO Q10)
-- =====================================================================

/* ---------------------------------------------------------------------
Q1. Customers with no orders
- Approach: Start with all customers and LEFT JOIN orders on customer_id.
  Filter rows where o.order_id IS NULL to find customers with no orders.
- Required tables: customers, orders
- Metric: N/A (filtering unmatched records)
- Output grain: One row per customer who has never placed an order
- Pattern: Anti-Join (LEFT JOIN + IS NULL)
--------------------------------------------------------------------- */
SELECT
    c.customer_id,
    c.customer_name,
    c.email,
    c.city,
    c.signup_date
FROM customers AS c
LEFT JOIN orders AS o
    ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;


/* ---------------------------------------------------------------------
Q2. Orders per customer
- Approach: LEFT JOIN customers to orders so customers with zero orders
  are preserved. Use COUNT(o.order_id) (not COUNT(*)) so unmatched rows
  return 0 instead of 1.
- Required tables: customers, orders
- Metric: total_orders = COUNT(o.order_id)
- Output grain: One row per customer
- Pattern: LEFT JOIN + Aggregation (GROUP BY)
--------------------------------------------------------------------- */
SELECT
    c.customer_id,
    c.customer_name,
    COUNT(o.order_id) AS total_orders
FROM customers AS c
LEFT JOIN orders AS o
    ON c.customer_id = o.customer_id
GROUP BY
    c.customer_id,
    c.customer_name
ORDER BY
    total_orders DESC,
    c.customer_id ASC;


/* ---------------------------------------------------------------------
Q3. Revenue by product
- Approach: Start with products so products with zero delivered sales are
  included. LEFT JOIN order_items and orders (filtering order_status =
  'delivered' in the ON clause, not WHERE, to preserve unmatched products).
  Use historical order_items.unit_price * quantity.
- Required tables: products, order_items, orders
- Metric: total_revenue = SUM(oi.quantity * oi.unit_price) for delivered orders
- Output grain: One row per product
- Pattern: LEFT JOIN with conditional join predicate + COALESCE + SUM
--------------------------------------------------------------------- */
SELECT
    p.product_id,
    p.product_name,
    COALESCE(
        SUM(
            CASE
                WHEN o.order_id IS NOT NULL THEN oi.quantity * oi.unit_price
                ELSE 0
            END
        ),
        0
    ) AS total_revenue
FROM products AS p
LEFT JOIN order_items AS oi
    ON p.product_id = oi.product_id
LEFT JOIN orders AS o
    ON oi.order_id = o.order_id
    AND o.order_status = 'delivered'
GROUP BY
    p.product_id,
    p.product_name
ORDER BY
    total_revenue DESC,
    p.product_id ASC;


/* ---------------------------------------------------------------------
Q4. Top 3 customers by spending
- Approach: INNER JOIN customers, orders, and order_items, filter to
  delivered orders, aggregate spending per customer using unit_price,
  sort descending, and return top 3.
- Required tables: customers, orders, order_items
- Metric: total_spending = SUM(oi.quantity * oi.unit_price)
- Output grain: One row per customer (top 3 only)
- Pattern: Multi-table INNER JOIN + Aggregation + Top-N (ORDER BY + LIMIT)
--------------------------------------------------------------------- */
SELECT
    c.customer_id,
    c.customer_name,
    SUM(oi.quantity * oi.unit_price) AS total_spending
FROM customers AS c
INNER JOIN orders AS o
    ON c.customer_id = o.customer_id
INNER JOIN order_items AS oi
    ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY
    c.customer_id,
    c.customer_name
ORDER BY
    total_spending DESC,
    c.customer_id ASC
LIMIT 3;


/* ---------------------------------------------------------------------
Q5. Products never ordered
- Approach: LEFT JOIN products to order_items on product_id regardless of
  order status, and keep rows where oi.product_id IS NULL.
- Required tables: products, order_items
- Metric: N/A (unmatched records filter)
- Output grain: One row per product never appearing in order_items
- Pattern: Anti-Join (LEFT JOIN + IS NULL)
--------------------------------------------------------------------- */
SELECT
    p.product_id,
    p.product_name,
    p.list_price,
    p.is_active
FROM products AS p
LEFT JOIN order_items AS oi
    ON p.product_id = oi.product_id
WHERE oi.product_id IS NULL;


/* ---------------------------------------------------------------------
Q6. Highest-revenue product per category
- Approach: Compute delivered-order revenue per product within each
  category in a CTE, rank products per category using RANK() so ties are
  preserved, then filter where revenue_rank = 1.
- Required tables: categories, products, order_items, orders
- Metric: total_revenue = SUM(oi.quantity * oi.unit_price)
- Output grain: One row per highest-revenue product per category (ties included)
- Pattern: CTE + Window Function (RANK() OVER PARTITION BY)
--------------------------------------------------------------------- */
WITH product_revenue AS (
    SELECT
        cat.category_id,
        cat.category_name,
        p.product_id,
        p.product_name,
        COALESCE(
            SUM(
                CASE
                    WHEN o.order_id IS NOT NULL THEN oi.quantity * oi.unit_price
                    ELSE 0
                END
            ),
            0
        ) AS total_revenue
    FROM categories AS cat
    INNER JOIN products AS p
        ON cat.category_id = p.category_id
    LEFT JOIN order_items AS oi
        ON p.product_id = oi.product_id
    LEFT JOIN orders AS o
        ON oi.order_id = o.order_id
        AND o.order_status = 'delivered'
    GROUP BY
        cat.category_id,
        cat.category_name,
        p.product_id,
        p.product_name
),
ranked_products AS (
    SELECT
        category_id,
        category_name,
        product_id,
        product_name,
        total_revenue,
        RANK() OVER (
            PARTITION BY category_id
            ORDER BY total_revenue DESC
        ) AS revenue_rank
    FROM product_revenue
)
SELECT
    category_name,
    product_id,
    product_name,
    total_revenue
FROM ranked_products
WHERE revenue_rank = 1
ORDER BY
    category_name ASC,
    product_id ASC;


/* ---------------------------------------------------------------------
Q7. Above-average customer spending
- Approach: Calculate total delivered spending per customer who has at
  least one delivered order in a CTE. Compare each customer's total
  against the AVG(total_spending) across that exact population using a
  scalar subquery.
- Required tables: customers, orders, order_items
- Metric: total_spending vs AVG(total_spending) across delivered customers
- Output grain: One row per customer spending above average
- Pattern: CTE + Scalar Subquery Comparison
--------------------------------------------------------------------- */
WITH customer_spending AS (
    SELECT
        c.customer_id,
        c.customer_name,
        SUM(oi.quantity * oi.unit_price) AS total_spending
    FROM customers AS c
    INNER JOIN orders AS o
        ON c.customer_id = o.customer_id
    INNER JOIN order_items AS oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY
        c.customer_id,
        c.customer_name
)
SELECT
    customer_id,
    customer_name,
    total_spending
FROM customer_spending
WHERE total_spending > (
    SELECT AVG(total_spending)
    FROM customer_spending
)
ORDER BY
    total_spending DESC;


/* ---------------------------------------------------------------------
Q8. Most recent order per customer
- Approach: Consider ALL order statuses per business rule 6. Rank each
  customer's orders by order_date DESC, order_id DESC (tie-breaker for
  same-day orders) using ROW_NUMBER(). LEFT JOIN customers to row_num = 1
  so customers without orders are still displayed with NULL order fields.
- Required tables: customers, orders
- Metric: Most recent order_date, order_id, order_status
- Output grain: One row per customer
- Pattern: CTE + ROW_NUMBER() + LEFT JOIN
--------------------------------------------------------------------- */
WITH ranked_orders AS (
    SELECT
        o.order_id,
        o.customer_id,
        o.order_date,
        o.order_status,
        ROW_NUMBER() OVER (
            PARTITION BY o.customer_id
            ORDER BY o.order_date DESC, o.order_id DESC
        ) AS row_num
    FROM orders AS o
)
SELECT
    c.customer_id,
    c.customer_name,
    ro.order_id,
    ro.order_date,
    ro.order_status
FROM customers AS c
LEFT JOIN ranked_orders AS ro
    ON c.customer_id = ro.customer_id
    AND ro.row_num = 1
ORDER BY
    c.customer_id ASC;


/* ---------------------------------------------------------------------
Q9. Customers purchasing from every category
- Approach: Join customers, orders, order_items, and products, filtering
  to delivered orders only. Group by customer and compare
  COUNT(DISTINCT p.category_id) against total category count from the
  categories table.
- Required tables: customers, orders, order_items, products, categories
- Metric: COUNT(DISTINCT p.category_id) = total categories
- Output grain: One row per customer who purchased from every category
- Pattern: Relational Division (GROUP BY + HAVING COUNT(DISTINCT))
--------------------------------------------------------------------- */
SELECT
    c.customer_id,
    c.customer_name
FROM customers AS c
INNER JOIN orders AS o
    ON c.customer_id = o.customer_id
INNER JOIN order_items AS oi
    ON o.order_id = oi.order_id
INNER JOIN products AS p
    ON oi.product_id = p.product_id
WHERE o.order_status = 'delivered'
GROUP BY
    c.customer_id,
    c.customer_name
HAVING COUNT(DISTINCT p.category_id) = (
    SELECT COUNT(*)
    FROM categories
)
ORDER BY
    c.customer_id ASC;


/* ---------------------------------------------------------------------
Q10. Second-highest revenue product per category
- Approach: Compute delivered-order revenue per product in each category.
  Use DENSE_RANK() deliberately so that if two products tie for highest
  revenue (rank 1), the next lower revenue product is still ranked 2
  (RANK() would skip rank 2 and assign rank 3; ROW_NUMBER() would break
  ties arbitrarily).
- Required tables: categories, products, order_items, orders
- Metric: total_revenue = SUM(oi.quantity * oi.unit_price)
- Output grain: One row per second-highest revenue product per category (ties included)
- Pattern: CTE + Window Function (DENSE_RANK() OVER PARTITION BY)
--------------------------------------------------------------------- */
WITH product_revenue AS (
    SELECT
        cat.category_id,
        cat.category_name,
        p.product_id,
        p.product_name,
        SUM(oi.quantity * oi.unit_price) AS total_revenue
    FROM categories AS cat
    INNER JOIN products AS p
        ON cat.category_id = p.category_id
    INNER JOIN order_items AS oi
        ON p.product_id = oi.product_id
    INNER JOIN orders AS o
        ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY
        cat.category_id,
        cat.