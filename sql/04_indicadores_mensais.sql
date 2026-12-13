/*
  04 - Churn, reativação e coortes mês a mês

  A régua de 90 dias vira 3 meses:
    ativo      = vendeu no mês ou em algum dos 2 meses anteriores
    churn      = estava ativo no mês anterior e deixou de estar
    reativado  = vendeu depois de 3 meses ou mais parado, já tendo vendido antes
    novo       = primeira venda no mês
*/

USE Olist;
GO

-- Uma linha por vendedor e por mês em que ele vendeu
SELECT
    seller_id,
    DATEFROMPARTS(YEAR(data_pedido), MONTH(data_pedido), 1) AS mes,
    COUNT(DISTINCT order_id)                                AS pedidos,
    SUM(price)                                              AS receita
INTO vendedor_mes
FROM vw_vendas
GROUP BY seller_id, DATEFROMPARTS(YEAR(data_pedido), MONTH(data_pedido), 1);
GO

-- Grade com todos os meses de cada vendedor desde a entrada, inclusive os meses sem venda
WITH meses AS (
    SELECT DISTINCT mes FROM vendedor_mes
),
entrada AS (
    SELECT seller_id, MIN(mes) AS mes_entrada
    FROM vendedor_mes
    GROUP BY seller_id
),
grade AS (
    SELECT e.seller_id, e.mes_entrada, m.mes,
           CASE WHEN vm.seller_id IS NULL THEN 0 ELSE 1 END AS vendeu
    FROM entrada e
    JOIN meses m ON m.mes >= e.mes_entrada
    LEFT JOIN vendedor_mes vm ON vm.seller_id = e.seller_id AND vm.mes = m.mes
)
SELECT
    seller_id, mes_entrada, mes, vendeu,
    LAG(vendeu, 1, 0) OVER (PARTITION BY seller_id ORDER BY mes) AS vendeu_m1,
    LAG(vendeu, 2, 0) OVER (PARTITION BY seller_id ORDER BY mes) AS vendeu_m2,
    LAG(vendeu, 3, 0) OVER (PARTITION BY seller_id ORDER BY mes) AS vendeu_m3
INTO vendedor_status
FROM grade;
GO

-- Movimento da base: base_inicio + novos + reativados - churn = base_fim
SELECT
    mes,
    SUM(CASE WHEN vendeu_m1 + vendeu_m2 + vendeu_m3 > 0 THEN 1 ELSE 0 END)   AS base_inicio,
    SUM(CASE WHEN mes = mes_entrada THEN 1 ELSE 0 END)                       AS novos,
    SUM(CASE WHEN vendeu = 1 AND vendeu_m1 + vendeu_m2 + vendeu_m3 = 0
              AND mes > mes_entrada THEN 1 ELSE 0 END)                       AS reativados,
    SUM(CASE WHEN vendeu_m1 + vendeu_m2 + vendeu_m3 > 0
              AND vendeu + vendeu_m1 + vendeu_m2 = 0 THEN 1 ELSE 0 END)      AS churn,
    SUM(CASE WHEN vendeu + vendeu_m1 + vendeu_m2 > 0 THEN 1 ELSE 0 END)      AS base_fim
FROM vendedor_status
GROUP BY mes
ORDER BY mes;

-- Taxas mensais. Começa em abr/2017: antes disso ninguém completa 3 meses parado.
WITH indicadores AS (
    SELECT
        mes,
        SUM(CASE WHEN vendeu_m1 + vendeu_m2 + vendeu_m3 > 0 THEN 1 ELSE 0 END)  AS base_inicio,
        SUM(CASE WHEN mes > mes_entrada
                  AND vendeu_m1 + vendeu_m2 + vendeu_m3 = 0 THEN 1 ELSE 0 END)  AS inativos_inicio,
        SUM(CASE WHEN vendeu = 1 AND vendeu_m1 + vendeu_m2 + vendeu_m3 = 0
                  AND mes > mes_entrada THEN 1 ELSE 0 END)                      AS reativados,
        SUM(CASE WHEN vendeu_m1 + vendeu_m2 + vendeu_m3 > 0
                  AND vendeu + vendeu_m1 + vendeu_m2 = 0 THEN 1 ELSE 0 END)     AS churn
    FROM vendedor_status
    GROUP BY mes
)
SELECT
    mes, base_inicio, churn,
    CAST(100.0 * churn / NULLIF(base_inicio, 0) AS decimal(5,1))           AS taxa_churn_pct,
    inativos_inicio, reativados,
    CAST(100.0 * reativados / NULLIF(inativos_inicio, 0) AS decimal(5,1))  AS taxa_reativacao_pct
FROM indicadores
WHERE mes >= '2017-04-01'
ORDER BY mes;

-- Coortes: % de cada coorte de entrada que vendeu 1, 3, 6 e 12 meses depois.
-- Fica NULL quando a coorte ainda não completou aquele mês ao fim da base.
SELECT
    mes_entrada                 AS coorte,
    COUNT(DISTINCT seller_id)   AS vendedores,
    CASE WHEN DATEADD(month, 1, mes_entrada) <= '2018-08-01' THEN
    CAST(100.0 * SUM(CASE WHEN DATEDIFF(month, mes_entrada, mes) = 1  THEN vendeu ELSE 0 END)
         / COUNT(DISTINCT seller_id) AS decimal(5,1)) END AS m1,
    CASE WHEN DATEADD(month, 3, mes_entrada) <= '2018-08-01' THEN
    CAST(100.0 * SUM(CASE WHEN DATEDIFF(month, mes_entrada, mes) = 3  THEN vendeu ELSE 0 END)
         / COUNT(DISTINCT seller_id) AS decimal(5,1)) END AS m3,
    CASE WHEN DATEADD(month, 6, mes_entrada) <= '2018-08-01' THEN
    CAST(100.0 * SUM(CASE WHEN DATEDIFF(month, mes_entrada, mes) = 6  THEN vendeu ELSE 0 END)
         / COUNT(DISTINCT seller_id) AS decimal(5,1)) END AS m6,
    CASE WHEN DATEADD(month, 12, mes_entrada) <= '2018-08-01' THEN
    CAST(100.0 * SUM(CASE WHEN DATEDIFF(month, mes_entrada, mes) = 12 THEN vendeu ELSE 0 END)
         / COUNT(DISTINCT seller_id) AS decimal(5,1)) END AS m12
FROM vendedor_status
GROUP BY mes_entrada
ORDER BY mes_entrada;
