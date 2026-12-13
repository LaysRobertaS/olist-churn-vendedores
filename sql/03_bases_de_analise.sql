/*
  03 - Bases de análise

  vw_vendas: um item vendido por linha, sem pedidos cancelados ou
  indisponíveis, de jan/2017 a ago/2018. Os meses de 2016 têm volume
  muito baixo e set/2018 tem só 1 pedido (fim da extração).

  vendedores: uma linha por vendedor, com recência, frequência e valor.
  Churn = mais de 90 dias sem venda em 31/08/2018, último dia da base.
  É gravada como tabela para não refazer o JOIN a cada consulta.
*/

USE Olist;
GO

-- Vendedores ativos e pedidos por mês (usado para definir a janela)
SELECT
    FORMAT(o.order_purchase_timestamp, 'yyyy-MM') AS mes,
    COUNT(DISTINCT oi.seller_id)                  AS vendedores_ativos,
    COUNT(DISTINCT o.order_id)                    AS pedidos
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY FORMAT(o.order_purchase_timestamp, 'yyyy-MM')
ORDER BY mes;
GO

CREATE VIEW vw_vendas AS
SELECT
    o.order_id,
    o.customer_id,
    CAST(o.order_purchase_timestamp AS date) AS data_pedido,
    oi.order_item_id,
    oi.seller_id,
    oi.product_id,
    oi.price,
    oi.freight_value
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp <  '2018-09-01';
GO

CREATE VIEW vw_vendedores AS
SELECT
    seller_id,
    MIN(data_pedido)                                AS primeira_venda,
    MAX(data_pedido)                                AS ultima_venda,
    COUNT(DISTINCT order_id)                        AS pedidos,
    SUM(price)                                      AS receita,
    DATEDIFF(day, MAX(data_pedido), '2018-08-31')   AS dias_sem_vender,
    CASE WHEN DATEDIFF(day, MAX(data_pedido), '2018-08-31') > 90
         THEN 'Churn' ELSE 'Ativo' END              AS status
FROM vw_vendas
GROUP BY seller_id;
GO

SELECT * INTO vendedores FROM vw_vendedores;
GO

-- Resultado: 3.029 vendedores, 1.232 em churn (40,7%)
SELECT
    status,
    COUNT(*)                                        AS vendedores,
    SUM(receita)                                    AS receita_total,
    AVG(pedidos * 1.0)                              AS pedidos_medios,
    SUM(CASE WHEN pedidos = 1 THEN 1 ELSE 0 END)    AS venderam_so_uma_vez
FROM vendedores
GROUP BY status;
