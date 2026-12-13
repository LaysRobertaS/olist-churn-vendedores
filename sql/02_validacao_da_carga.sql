/*
  02 - Validação da carga

  Contagens esperadas:
    orders 99.441 | order_items 112.650 | sellers 3.095 | customers 99.441
    products 32.951 | category_translation 71 | order_reviews 99.224
*/

USE Olist;

SELECT 'orders' AS tabela, COUNT(*) AS linhas FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'customers', COUNT(*) FROM customers
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'category_translation', COUNT(*) FROM category_translation
UNION ALL SELECT 'order_reviews', COUNT(*) FROM order_reviews;

-- Tipos de dados: preços devem ser decimal, CEPs nvarchar e datas datetime2
SELECT TABLE_NAME, COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME IN ('orders', 'order_items', 'sellers', 'customers')
ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- Ordem de grandeza: o GMV de pedidos não cancelados fica perto de R$ 13,5 milhões.
-- Um valor 100 vezes maior indica preço importado sem o ponto decimal.
SELECT SUM(oi.price) AS gmv_total
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable');
