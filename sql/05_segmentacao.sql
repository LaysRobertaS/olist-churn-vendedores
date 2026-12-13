/*
  05 - Segmentação: curva ABC e tempo parado

  Grandes = vendedores que, somados do maior para o menor faturamento,
  chegam a 80% da receita. O restante é a cauda longa.
*/

USE Olist;
GO

ALTER TABLE vendedores ADD segmento varchar(20);
GO

WITH ranking AS (
    SELECT seller_id,
           SUM(receita) OVER (ORDER BY receita DESC ROWS UNBOUNDED PRECEDING)
               / SUM(receita) OVER () AS pct_acumulado
    FROM vendedores
)
UPDATE v
SET segmento = CASE WHEN r.pct_acumulado <= 0.8 THEN 'Grandes' ELSE 'Cauda longa' END
FROM vendedores v
JOIN ranking r ON r.seller_id = v.seller_id;
GO

-- Resultado: 536 grandes (80% da receita) e 2.493 na cauda longa
SELECT segmento, status, COUNT(*) AS vendedores, SUM(receita) AS receita
FROM vendedores
GROUP BY segmento, status
ORDER BY segmento, status;

-- Vendedores em churn por segmento e tempo sem vender
SELECT
    segmento,
    CASE WHEN dias_sem_vender <= 180 THEN '1. 91 a 180 dias'
         WHEN dias_sem_vender <= 365 THEN '2. 181 a 365 dias'
         ELSE '3. mais de 365 dias' END   AS tempo_parado,
    COUNT(*)                              AS vendedores,
    SUM(receita)                          AS receita
FROM vendedores
WHERE status = 'Churn'
GROUP BY segmento,
    CASE WHEN dias_sem_vender <= 180 THEN '1. 91 a 180 dias'
         WHEN dias_sem_vender <= 365 THEN '2. 181 a 365 dias'
         ELSE '3. mais de 365 dias' END
ORDER BY segmento, tempo_parado;
