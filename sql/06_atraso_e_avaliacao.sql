/*
  06 - Atraso na entrega e nota de avaliação

  Métricas calculadas primeiro por vendedor e depois por grupo, para que
  cada vendedor pese igual. Só entram pedidos entregues, porque sem data
  de entrega não há como medir atraso.
*/

USE Olist;
GO

WITH pedidos_vendedor AS (
    SELECT DISTINCT
        oi.seller_id, o.order_id,
        CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
             THEN 1 ELSE 0 END AS atrasou
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
),
notas AS (
    -- alguns pedidos têm mais de uma avaliação
    SELECT order_id, AVG(review_score * 1.0) AS nota
    FROM order_reviews
    GROUP BY order_id
)
SELECT
    p.seller_id,
    COUNT(*)               AS pedidos_entregues,
    AVG(p.atrasou * 1.0)   AS pct_atraso,
    AVG(n.nota)            AS nota
INTO vendedor_qualidade
FROM pedidos_vendedor p
LEFT JOIN notas n ON n.order_id = p.order_id
GROUP BY p.seller_id;
GO

-- Resultado: ativos 7,6% de atraso e nota 4,24; churn 10,0% e nota 4,08
SELECT
    v.status,
    COUNT(*)                                        AS vendedores,
    CAST(100 * AVG(q.pct_atraso) AS decimal(5,1))   AS pct_atraso_medio,
    CAST(AVG(q.nota) AS decimal(3,2))               AS nota_media
FROM vendedor_qualidade q
JOIN vendedores v ON v.seller_id = q.seller_id
GROUP BY v.status;

-- Taxa de churn por faixa de atraso (vendedores com 5 ou mais pedidos entregues)
SELECT
    CASE WHEN q.pct_atraso = 0     THEN '1. sem atraso'
         WHEN q.pct_atraso <= 0.10 THEN '2. até 10%'
         WHEN q.pct_atraso <= 0.25 THEN '3. 10% a 25%'
         ELSE '4. mais de 25%' END                                      AS faixa_atraso,
    COUNT(*)                                                            AS vendedores,
    CAST(100.0 * SUM(CASE WHEN v.status = 'Churn' THEN 1 ELSE 0 END)
         / COUNT(*) AS decimal(5,1))                                    AS taxa_churn
FROM vendedor_qualidade q
JOIN vendedores v ON v.seller_id = q.seller_id
WHERE q.pedidos_entregues >= 5
GROUP BY CASE WHEN q.pct_atraso = 0     THEN '1. sem atraso'
              WHEN q.pct_atraso <= 0.10 THEN '2. até 10%'
              WHEN q.pct_atraso <= 0.25 THEN '3. 10% a 25%'
              ELSE '4. mais de 25%' END
ORDER BY faixa_atraso;

-- Taxa de churn por faixa de nota (vendedores com 5 ou mais pedidos entregues)
SELECT
    CASE WHEN q.nota IS NULL THEN '0. sem nota'
         WHEN q.nota < 3.5   THEN '1. abaixo de 3,5'
         WHEN q.nota < 4.0   THEN '2. de 3,5 a 4,0'
         WHEN q.nota < 4.5   THEN '3. de 4,0 a 4,5'
         ELSE '4. 4,5 ou mais' END                                      AS faixa_nota,
    COUNT(*)                                                            AS vendedores,
    CAST(100.0 * SUM(CASE WHEN v.status = 'Churn' THEN 1 ELSE 0 END)
         / COUNT(*) AS decimal(5,1))                                    AS taxa_churn
FROM vendedor_qualidade q
JOIN vendedores v ON v.seller_id = q.seller_id
WHERE q.pedidos_entregues >= 5
GROUP BY CASE WHEN q.nota IS NULL THEN '0. sem nota'
              WHEN q.nota < 3.5   THEN '1. abaixo de 3,5'
              WHEN q.nota < 4.0   THEN '2. de 3,5 a 4,0'
              WHEN q.nota < 4.5   THEN '3. de 4,0 a 4,5'
              ELSE '4. 4,5 ou mais' END
ORDER BY faixa_nota;
