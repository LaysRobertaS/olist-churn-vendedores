/*
  07 - Simulação da campanha de reativação

  Prioridades:
    P1   = grandes vendedores parados há 91 a 180 dias (contato personalizado)
    P2   = grandes parados há 181 a 365 dias e cauda longa parada há 91 a 180 dias (ação em massa)
    Fora = demais vendedores em churn

  receita_mensal = GMV médio por mês enquanto o vendedor esteve ativo.
  As premissas ficam nas variáveis do início da simulação. A comissão da
  Olist é hipotética: a base pública não traz esse dado.
*/

USE Olist;
GO

SELECT
    seller_id,
    segmento,
    dias_sem_vender,
    receita,
    DATEDIFF(month, primeira_venda, ultima_venda) + 1                AS meses_ativo,
    receita / (DATEDIFF(month, primeira_venda, ultima_venda) + 1)    AS receita_mensal,
    CASE WHEN segmento = 'Grandes' AND dias_sem_vender <= 180 THEN 'P1'
         WHEN (segmento = 'Grandes'     AND dias_sem_vender <= 365)
           OR (segmento = 'Cauda longa' AND dias_sem_vender <= 180) THEN 'P2'
         ELSE 'Fora' END                                             AS prioridade
INTO alvo_campanha
FROM vendedores
WHERE status = 'Churn';
GO

SELECT
    prioridade,
    COUNT(*)              AS vendedores,
    SUM(receita_mensal)   AS receita_mensal_total,
    AVG(receita_mensal)   AS receita_mensal_media
FROM alvo_campanha
GROUP BY prioridade
ORDER BY prioridade;
GO

-- Cenário base. Conservador: taxas 0.20 / 0.05. Otimista: 0.40 / 0.15.
DECLARE @meses     int           = 6;
DECLARE @comissao  decimal(5,2)  = 0.10;
DECLARE @taxa_p1   decimal(5,2)  = 0.30;
DECLARE @taxa_p2   decimal(5,2)  = 0.10;
DECLARE @custo_p1  decimal(10,2) = 200;
DECLARE @custo_p2  decimal(10,2) = 10;

WITH grupos AS (
    SELECT prioridade,
           COUNT(*)             AS vendedores,
           SUM(receita_mensal)  AS gmv_mensal
    FROM alvo_campanha
    WHERE prioridade IN ('P1', 'P2')
    GROUP BY prioridade
),
simulacao AS (
    SELECT prioridade, vendedores, gmv_mensal,
           CASE prioridade WHEN 'P1' THEN @taxa_p1  ELSE @taxa_p2  END AS taxa,
           CASE prioridade WHEN 'P1' THEN @custo_p1 ELSE @custo_p2 END AS custo_unitario
    FROM grupos
)
SELECT
    prioridade,
    vendedores,
    vendedores * taxa                                    AS reativados,
    gmv_mensal * taxa * @meses                           AS gmv_recuperado,
    gmv_mensal * taxa * @meses * @comissao               AS receita_olist,
    vendedores * custo_unitario                          AS custo,
    (gmv_mensal * taxa * @meses * @comissao - vendedores * custo_unitario)
        / (vendedores * custo_unitario)                  AS roi
FROM simulacao;
