-- =====================================================================
--  Views de indicadores
--  Executar DEPOIS de 01_schema.sql e 02_seed.sql:
--    mysql -u root --default-character-set=utf8mb4 < 03_views.sql
-- =====================================================================

USE bi_vendas;

-- ---------------------------------------------------------------------
-- Base denormalizada (uma linha por item vendido) - consumo direto
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_vendas_detalhe AS
SELECT f.item_key,
       f.pedido_id,
       t.data_key,
       t.data,
       t.ano,
       t.mes,
       t.ano_mes,
       t.nome_mes,
       t.trimestre,
       t.nome_dia_semana,
       t.is_fim_semana,
       c.canal,
       cl.cliente_key,
       cl.cliente,
       cl.cidade,
       cl.uf,
       cl.regiao,
       cl.segmento,
       p.produto_key,
       p.produto,
       p.categoria,
       p.subcategoria,
       f.quantidade,
       f.preco_unitario,
       f.desconto,
       f.receita_liquida,
       f.custo_total,
       f.lucro_bruto,
       f.status
FROM fato_vendas f
JOIN dim_tempo   t  ON t.data_key    = f.data_key
JOIN dim_produto p  ON p.produto_key = f.produto_key
JOIN dim_cliente cl ON cl.cliente_key = f.cliente_key
JOIN dim_canal   c  ON c.canal_key   = f.canal_key;

-- ---------------------------------------------------------------------
-- KPI mensal
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_kpi_mensal AS
SELECT t.ano,
       t.mes,
       t.ano_mes,
       ROUND(SUM(f.receita_liquida), 2)                                  AS receita,
       ROUND(SUM(f.lucro_bruto), 2)                                      AS lucro,
       ROUND(100 * SUM(f.lucro_bruto) / NULLIF(SUM(f.receita_liquida), 0), 2) AS margem_pct,
       COUNT(DISTINCT f.pedido_id)                                       AS pedidos,
       SUM(f.quantidade)                                                 AS itens,
       ROUND(SUM(f.receita_liquida) / NULLIF(COUNT(DISTINCT f.pedido_id), 0), 2) AS ticket_medio,
       COUNT(DISTINCT f.cliente_key)                                     AS clientes_ativos
FROM fato_vendas f
JOIN dim_tempo t ON t.data_key = f.data_key
WHERE f.status = 'Concluido'
GROUP BY t.ano, t.mes, t.ano_mes;

-- ---------------------------------------------------------------------
-- KPI por canal
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_kpi_canal AS
SELECT c.canal,
       ROUND(SUM(f.receita_liquida), 2)                                   AS receita,
       ROUND(SUM(f.lucro_bruto), 2)                                       AS lucro,
       ROUND(100 * SUM(f.lucro_bruto) / NULLIF(SUM(f.receita_liquida), 0), 2) AS margem_pct,
       COUNT(DISTINCT f.pedido_id)                                        AS pedidos,
       ROUND(SUM(f.receita_liquida) / NULLIF(COUNT(DISTINCT f.pedido_id), 0), 2) AS ticket_medio
FROM fato_vendas f
JOIN dim_canal c ON c.canal_key = f.canal_key
WHERE f.status = 'Concluido'
GROUP BY c.canal;

-- ---------------------------------------------------------------------
-- KPI por categoria
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_kpi_categoria AS
SELECT p.categoria,
       ROUND(SUM(f.receita_liquida), 2)                                   AS receita,
       ROUND(SUM(f.lucro_bruto), 2)                                       AS lucro,
       ROUND(100 * SUM(f.lucro_bruto) / NULLIF(SUM(f.receita_liquida), 0), 2) AS margem_pct,
       SUM(f.quantidade)                                                  AS itens,
       COUNT(DISTINCT f.pedido_id)                                        AS pedidos
FROM fato_vendas f
JOIN dim_produto p ON p.produto_key = f.produto_key
WHERE f.status = 'Concluido'
GROUP BY p.categoria;

-- ---------------------------------------------------------------------
-- KPI por estado
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_kpi_uf AS
SELECT cl.uf,
       cl.regiao,
       ROUND(SUM(f.receita_liquida), 2)                                   AS receita,
       COUNT(DISTINCT f.pedido_id)                                        AS pedidos,
       COUNT(DISTINCT f.cliente_key)                                      AS clientes
FROM fato_vendas f
JOIN dim_cliente cl ON cl.cliente_key = f.cliente_key
WHERE f.status = 'Concluido'
GROUP BY cl.uf, cl.regiao;

-- ---------------------------------------------------------------------
-- Ranking de produtos
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_top_produtos AS
SELECT p.produto,
       p.categoria,
       ROUND(SUM(f.receita_liquida), 2)                                   AS receita,
       SUM(f.quantidade)                                                  AS itens,
       COUNT(DISTINCT f.pedido_id)                                        AS pedidos,
       ROUND(100 * SUM(f.lucro_bruto) / NULLIF(SUM(f.receita_liquida), 0), 2) AS margem_pct
FROM fato_vendas f
JOIN dim_produto p ON p.produto_key = f.produto_key
WHERE f.status = 'Concluido'
GROUP BY p.produto, p.categoria;

-- ---------------------------------------------------------------------
-- Meta x realizado (mensal por canal)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_meta_vs_realizado AS
SELECT m.ano,
       m.mes,
       CONCAT(m.ano, '-', LPAD(m.mes, 2, '0'))                            AS ano_mes,
       c.canal,
       ROUND(m.meta_receita, 2)                                           AS meta,
       ROUND(COALESCE(SUM(f.receita_liquida), 0), 2)                      AS realizado,
       ROUND(100 * COALESCE(SUM(f.receita_liquida), 0) / NULLIF(m.meta_receita, 0), 1) AS pct_meta
FROM dim_meta m
JOIN dim_canal c ON c.canal_key = m.canal_key
LEFT JOIN dim_tempo t ON t.ano = m.ano AND t.mes = m.mes
LEFT JOIN fato_vendas f
       ON f.data_key = t.data_key
      AND f.canal_key = m.canal_key
      AND f.status = 'Concluido'
GROUP BY m.ano, m.mes, m.meta_receita, c.canal;
