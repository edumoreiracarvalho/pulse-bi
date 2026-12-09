-- =====================================================================
--  Consultas analiticas (SQL de portfolio)
--  Requer MariaDB 10.2+ / MySQL 8+ (CTE + window functions)
--  Rodar: mysql -u root --default-character-set=utf8mb4 bi_vendas < 04_consultas_analiticas.sql
-- =====================================================================

USE bi_vendas;

-- ---------------------------------------------------------------------
-- 1) Receita mensal com variacao MoM (month over month) e acumulado
-- ---------------------------------------------------------------------
WITH mensal AS (
  SELECT ano_mes, receita, lucro, pedidos
  FROM vw_kpi_mensal
)
SELECT ano_mes,
       receita,
       LAG(receita) OVER (ORDER BY ano_mes) AS receita_mes_anterior,
       ROUND(100 * (receita - LAG(receita) OVER (ORDER BY ano_mes))
             / NULLIF(LAG(receita) OVER (ORDER BY ano_mes), 0), 1) AS variacao_mom_pct,
       ROUND(SUM(receita) OVER (ORDER BY ano_mes), 2) AS receita_acumulada,
       ROUND(100 * lucro / NULLIF(receita, 0), 1) AS margem_pct
FROM mensal
ORDER BY ano_mes;

-- ---------------------------------------------------------------------
-- 2) Comparativo ano a ano (YoY) por mes
-- ---------------------------------------------------------------------
WITH mensal AS (
  SELECT ano, mes, receita FROM vw_kpi_mensal
)
SELECT a.mes,
       MAX(CASE WHEN a.ano = YEAR(CURDATE()) - 1 THEN a.receita END) AS receita_ano_anterior,
       MAX(CASE WHEN a.ano = YEAR(CURDATE())     THEN a.receita END) AS receita_ano_atual,
       ROUND(100 * (MAX(CASE WHEN a.ano = YEAR(CURDATE()) THEN a.receita END)
                  - MAX(CASE WHEN a.ano = YEAR(CURDATE()) - 1 THEN a.receita END))
             / NULLIF(MAX(CASE WHEN a.ano = YEAR(CURDATE()) - 1 THEN a.receita END), 0), 1) AS variacao_yoy_pct
FROM mensal a
GROUP BY a.mes
ORDER BY a.mes;

-- ---------------------------------------------------------------------
-- 3) Pareto de categorias: participacao e acumulado
-- ---------------------------------------------------------------------
WITH cat AS (
  SELECT categoria,
         SUM(receita) AS receita
  FROM vw_kpi_categoria
  GROUP BY categoria
)
SELECT categoria,
       ROUND(receita, 2) AS receita,
       ROUND(100 * receita / SUM(receita) OVER (), 1) AS participacao_pct,
       ROUND(100 * SUM(receita) OVER (ORDER BY receita DESC)
             / SUM(receita) OVER (), 1) AS acumulado_pct
FROM cat
ORDER BY receita DESC;

-- ---------------------------------------------------------------------
-- 4) Top 10 produtos e sua participacao no faturamento
-- ---------------------------------------------------------------------
WITH prod AS (
  SELECT produto, categoria, receita, itens, margem_pct
  FROM vw_top_produtos
)
SELECT produto,
       categoria,
       ROUND(receita, 2) AS receita,
       itens,
       margem_pct,
       ROUND(100 * receita / SUM(receita) OVER (), 2) AS participacao_pct,
       ROW_NUMBER() OVER (ORDER BY receita DESC) AS posicao
FROM prod
ORDER BY receita DESC
LIMIT 10;

-- ---------------------------------------------------------------------
-- 5) Meta x realizado: meses abaixo da meta por canal
-- ---------------------------------------------------------------------
SELECT ano_mes,
       canal,
       meta,
       realizado,
       pct_meta,
       CASE WHEN pct_meta >= 100 THEN 'Atingida' ELSE 'Abaixo' END AS situacao
FROM vw_meta_vs_realizado
WHERE pct_meta < 100
ORDER BY pct_meta, ano_mes;

-- ---------------------------------------------------------------------
-- 6) Produtos com maior lucro absoluto (min. 20 pedidos)
-- ---------------------------------------------------------------------
SELECT p.produto,
       p.categoria,
       ROUND(SUM(f.lucro_bruto), 2) AS lucro,
       ROUND(SUM(f.receita_liquida), 2) AS receita,
       ROUND(100 * SUM(f.lucro_bruto) / NULLIF(SUM(f.receita_liquida), 0), 1) AS margem_pct,
       COUNT(DISTINCT f.pedido_id) AS pedidos
FROM fato_vendas f
JOIN dim_produto p ON p.produto_key = f.produto_key
WHERE f.status = 'Concluido'
GROUP BY p.produto, p.categoria
HAVING COUNT(DISTINCT f.pedido_id) >= 20
ORDER BY lucro DESC
LIMIT 10;

-- ---------------------------------------------------------------------
-- 7) RFM simplificado: recencia, frequencia e valor por cliente
-- ---------------------------------------------------------------------
WITH compras AS (
  SELECT f.cliente_key,
         MAX(t.data)               AS ultima_compra,
         COUNT(DISTINCT f.pedido_id) AS frequencia,
         SUM(f.receita_liquida)    AS valor
  FROM fato_vendas f
  JOIN dim_tempo t ON t.data_key = f.data_key
  WHERE f.status = 'Concluido'
  GROUP BY f.cliente_key
),
ref AS (
  SELECT MAX(t.data) AS ref_data
  FROM fato_vendas f
  JOIN dim_tempo t ON t.data_key = f.data_key
  WHERE f.status = 'Concluido'
)
SELECT cl.cliente,
       cl.uf,
       cl.segmento,
       DATEDIFF(ref.ref_data, co.ultima_compra) AS recencia_dias,
       co.frequencia,
       ROUND(co.valor, 2) AS valor_total,
       NTILE(4) OVER (ORDER BY DATEDIFF(ref.ref_data, co.ultima_compra) ASC) AS quartil_recencia,
       NTILE(4) OVER (ORDER BY co.frequencia DESC) AS quartil_frequencia,
       NTILE(4) OVER (ORDER BY co.valor DESC)      AS quartil_valor
FROM compras co
JOIN dim_cliente cl ON cl.cliente_key = co.cliente_key
CROSS JOIN ref
ORDER BY valor_total DESC
LIMIT 50;

-- ---------------------------------------------------------------------
-- 8) Sazonalidade: receita media por dia da semana e por mes
-- ---------------------------------------------------------------------
SELECT nome_dia_semana,
       ROUND(AVG(receita_dia), 2) AS receita_media_dia
FROM (
  SELECT t.data, t.nome_dia_semana, SUM(f.receita_liquida) AS receita_dia
  FROM fato_vendas f
  JOIN dim_tempo t ON t.data_key = f.data_key
  WHERE f.status = 'Concluido'
  GROUP BY t.data, t.nome_dia_semana
) d
GROUP BY nome_dia_semana
ORDER BY receita_media_dia DESC;

-- ---------------------------------------------------------------------
-- 9) Ticket medio por canal x media geral (desvio percentual)
-- ---------------------------------------------------------------------
WITH canal AS (
  SELECT canal, ticket_medio, pedidos
  FROM vw_kpi_canal
),
geral AS (
  SELECT SUM(ticket_medio * pedidos) / SUM(pedidos) AS ticket_geral
  FROM canal
)
SELECT c.canal,
       c.ticket_medio,
       ROUND(g.ticket_geral, 2) AS ticket_medio_geral,
       ROUND(100 * c.ticket_medio / g.ticket_geral - 100, 1) AS desvio_pct
FROM canal c
CROSS JOIN geral g
ORDER BY c.ticket_medio DESC;
