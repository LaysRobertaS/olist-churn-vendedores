# Churn de vendedores no marketplace da Olist

Análise em SQL Server dos vendedores que pararam de vender na Olist entre 2017 e 2018: quantos saem por mês, quem são, o que eles têm em comum e quanto uma campanha de reativação recuperaria.

Base: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), com cerca de 100 mil pedidos reais. Período analisado: jan/2017 a ago/2018.

## Pergunta

Quais vendedores do marketplace estão em churn, o que diferencia esses vendedores dos que continuam ativos e quanto de receita uma campanha de reativação recuperaria?

## Definição de churn

Um vendedor está em churn quando passa mais de 90 dias sem vender. A data de referência é 31/08/2018, último dia da base. Nas análises mensais, a regra vira 3 meses sem venda.

Ficaram de fora os pedidos cancelados ou indisponíveis, os meses de 2016 (volume muito baixo) e setembro de 2018, que tem um único pedido.

## Resultados

**1. A base de vendedores cresceu mais rápido que a demanda.** Os vendedores ativos passaram de 534 para 1.266 entre jun/2017 e ago/2018, mas o volume de pedidos parou de crescer depois da Black Friday de 2017. Cada vendedor passou a vender menos: de 7,7 pedidos por mês no pico para 5,1.

![Vendedores ativos e pedidos por vendedor](imagens/01_ativos_e_pedidos_por_vendedor.png)

**2. Cerca de 8% dos vendedores ativos saem a cada mês, e poucos voltam.** Em ago/2018, 1.232 dos 3.029 vendedores do período estavam em churn (40,7%). A reativação caiu de 6,6% para 4,5% ao mês entre 2017 e 2018, enquanto a carteira de inativos passou de 104 para 1.134 vendedores. Quanto mais tempo parado, menor a chance de voltar.

![Taxas de churn e de reativação](imagens/02_taxas_de_churn_e_reativacao.png)

**3. A maior perda acontece logo depois da entrada.** Em média, só 58% dos vendedores vendem no mês seguinte ao da primeira venda. Depois disso a curva quase estabiliza:

| Meses depois da entrada | 1 | 3 | 6 | 12 |
| --- | --- | --- | --- | --- |
| Vendedores que venderam no mês (média das coortes) | 58% | 53% | 44% | 35% |

A coorte que entrou em nov/2017, mês da Black Friday, foi a maior do período (193 vendedores) e teve a pior retenção em 3 meses (43%). O pico de saídas de fev/2018 vem desse mesmo grupo.

**4. Em número de vendedores, o churn é da cauda longa. Em receita, é dos grandes.** Pela curva ABC, 536 vendedores (18%) fazem 80% da receita. Só 90 deles estão em churn, mas faturavam R$ 1,16 milhão, 56,5% de tudo o que os vendedores perdidos venderam no período. Na cauda longa, o churn chega a 45,8%, mas cada vendedor perdido faturava em média R$ 780, contra R$ 12.867 de um grande.

![Receita perdida por segmento](imagens/03_receita_perdida_por_segmento.png)

**5. Quem saiu atrasava mais e era pior avaliado.** Os vendedores em churn tinham 10,0% dos pedidos entregues com atraso, contra 7,6% dos ativos, e nota média de 4,08, contra 4,24. A diferença é modesta e indica associação, não causa. Outros 81 vendedores em churn nunca tiveram um pedido entregue.

## Plano de reativação

A campanha separa os vendedores em churn em dois grupos:

- **P1:** 44 grandes vendedores parados há 91 a 180 dias, com contato personalizado. GMV médio de R$ 1.278 por mês enquanto estavam ativos.
- **P2:** 33 grandes parados há 181 a 365 dias e 325 vendedores da cauda longa parados há 91 a 180 dias, com uma ação em massa e barata. GMV médio de R$ 342 por mês.

Os outros 830 ficam fora: estão parados há muito tempo ou faturavam pouco.

Premissas do cenário base: reativação de 30% no P1 e 10% no P2, custo de R$ 200 por vendedor no P1 e R$ 10 no P2, horizonte de 6 meses e comissão de 10% para a Olist. A comissão é hipotética, porque a base pública não traz esse dado.

| Cenário | Reativação P1 / P2 | ROI P1 | ROI P2 | ROI total |
| --- | --- | --- | --- | --- |
| Conservador | 20% / 5% | -23% | 3% | -16% |
| Base | 30% / 10% | 15% | 105% | 41% |
| Otimista | 40% / 15% | 53% | 208% | 98% |

No cenário base, a campanha recupera R$ 175 mil em GMV em 6 meses, R$ 17,5 mil em comissão, com custo de R$ 12,4 mil.

O P1 traz mais GMV (R$ 101 mil), mas o P2 tem retorno maior por real investido, porque a ação personalizada custa 20 vezes mais por vendedor. O P2 se paga em todos os cenários. O P1 só se paga em 6 meses com reativação de pelo menos 26%; num horizonte de 12 meses, o ROI do P1 sobe para 130% no cenário base.

Recomendação: rodar o P2 em escala e fazer um piloto com parte dos 44 vendedores do P1 para medir a taxa real de reativação antes de ampliar.

## Limitações

- A simulação supõe que o vendedor reativado volta a vender na mesma média de antes e não desconta quem voltaria sem campanha (hoje, de 4,5% a 6,6% dos inativos voltam por mês).
- A receita usada é o GMV, o valor vendido pelo vendedor. A receita da Olist depende da comissão, que não está na base.
- A base termina em ago/2018. Vendedores parados há pouco tempo podem ter voltado depois.

## Qualidade dos dados

A primeira carga, feita pelo assistente de importação do SSMS, gravou os preços como float, lendo o ponto como separador de milhar, e os CEPs como número. A receita total saiu 100 vezes maior do que a real e os CEPs perderam os zeros à esquerda. O erro apareceu ao comparar o total com a ordem de grandeza esperada para a base. As tabelas foram recarregadas com tipos definidos em código, e o script `02_validacao_da_carga.sql` reúne essas checagens.

## Como reproduzir

1. Baixe a base no Kaggle e extraia os CSVs numa pasta local.
2. Ajuste o caminho dos arquivos em `sql/01_carga_dos_dados.sql`.
3. Rode os scripts na ordem:

| Script | O que faz |
| --- | --- |
| `01_carga_dos_dados.sql` | Cria o banco e as tabelas e carrega os CSVs |
| `02_validacao_da_carga.sql` | Confere contagens, tipos de dados e ordem de grandeza da receita |
| `03_bases_de_analise.sql` | Cria as views de vendas e de vendedores e marca o churn |
| `04_indicadores_mensais.sql` | Calcula churn, reativação e coortes mês a mês |
| `05_segmentacao.sql` | Curva ABC e tempo parado dos vendedores em churn |
| `06_atraso_e_avaliacao.sql` | Compara atraso na entrega e nota entre ativos e churn |
| `07_simulacao_da_campanha.sql` | Monta os grupos da campanha e simula custo e retorno |

Ferramentas: SQL Server 2022 e SSMS. Os gráficos foram feitos em Python (matplotlib) a partir dos resultados das consultas.
