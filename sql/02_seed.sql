-- =====================================================================
--  Carga inicial: dimensoes estaticas + gerador de dados sinteticos
--  Executar DEPOIS de 01_schema.sql:
--    mysql -u root --default-character-set=utf8mb4 < 02_seed.sql
--  O gerador cria ~1.070 dias, ~900 clientes e ~5 mil pedidos
--  com sazonalidade (Black Friday, Natal), crescimento e Pareto de produtos.
-- =====================================================================

USE bi_vendas;

-- reexecutavel: zera dimensoes e fatos antes da carga
SET FOREIGN_KEY_CHECKS = 0;
DELETE FROM fato_vendas;
DELETE FROM dim_meta;
DELETE FROM dim_produto;
DELETE FROM dim_canal;
ALTER TABLE dim_produto AUTO_INCREMENT = 1;
ALTER TABLE dim_canal   AUTO_INCREMENT = 1;
SET FOREIGN_KEY_CHECKS = 1;

-- ---------------------------------------------------------------------
-- CANAIS DE VENDA
-- ---------------------------------------------------------------------
INSERT INTO dim_canal (canal, tipo) VALUES
  ('Site',        'Proprio'),
  ('App',         'Proprio'),
  ('Marketplace', 'Parceiro'),
  ('Loja Física', 'Fisico');

-- ---------------------------------------------------------------------
-- PRODUTOS (peso_venda controla a popularidade -> curva de Pareto)
-- ---------------------------------------------------------------------
INSERT INTO dim_produto (produto, categoria, subcategoria, preco_lista, custo_unitario, peso_venda) VALUES
  ('Smartphone 128GB Pro',      'Eletrônicos',     'Celulares',      2499.00, 1750.00, 10),
  ('Smart TV 55" 4K',           'Eletrônicos',     'TV e Vídeo',     2899.00, 2100.00,  8),
  ('Fone Bluetooth ANC',        'Eletrônicos',     'Áudio',           349.00,  180.00, 10),
  ('Caixa de Som Portátil',     'Eletrônicos',     'Áudio',           299.00,  150.00,  6),
  ('Smartwatch Fit',            'Eletrônicos',     'Wearables',       599.00,  340.00,  7),
  ('Tablet 10" 64GB',           'Eletrônicos',     'Tablets',        1699.00, 1200.00,  4),
  ('Notebook 15" i5',           'Informática',     'Notebooks',      3899.00, 3050.00,  7),
  ('Notebook Gamer RTX',        'Informática',     'Notebooks',      6499.00, 5300.00,  4),
  ('Monitor 27" IPS',           'Informática',     'Monitores',      1299.00,  890.00,  5),
  ('Teclado Mecânico RGB',      'Informática',     'Periféricos',     379.00,  190.00,  8),
  ('Mouse Sem Fio Ergonômico',  'Informática',     'Periféricos',     189.00,   85.00,  9),
  ('SSD NVMe 1TB',              'Informática',     'Armazenamento',   549.00,  380.00,  7),
  ('Air Fryer 5L Digital',      'Casa & Cozinha',  'Eletroportáteis', 499.00,  290.00, 10),
  ('Cafeteira Expresso',        'Casa & Cozinha',  'Café',            899.00,  560.00,  6),
  ('Jogo de Panelas Antiad.',   'Casa & Cozinha',  'Utensílios',      459.00,  240.00,  6),
  ('Robô Aspirador Wi-Fi',      'Casa & Cozinha',  'Limpeza',        1499.00,  980.00,  5),
  ('Liquidificador Turbo',      'Casa & Cozinha',  'Eletroportáteis', 259.00,  140.00,  7),
  ('Conjunto 6 Taças Cristal',  'Casa & Cozinha',  'Mesa Posta',      189.00,   90.00,  4),
  ('Tênis Running Pro',         'Moda',            'Calçados',        429.00,  210.00,  9),
  ('Jaqueta Corta-Vento',       'Moda',            'Roupas',          349.00,  150.00,  5),
  ('Camiseta Básica Algodão',   'Moda',            'Roupas',           79.00,   28.00, 10),
  ('Calça Jeans Slim',          'Moda',            'Roupas',          229.00,   95.00,  6),
  ('Bolsa Transversal',         'Moda',            'Acessórios',      199.00,   75.00,  5),
  ('Óculos de Sol Polarizado',  'Moda',            'Acessórios',      259.00,   90.00,  4),
  ('Bicicleta Aro 29 21v',      'Esporte & Lazer', 'Ciclismo',       1899.00, 1350.00,  3),
  ('Kit Halteres 20kg',         'Esporte & Lazer', 'Musculação',      499.00,  280.00,  4),
  ('Yoga Mat Premium',          'Esporte & Lazer', 'Fitness',         129.00,   45.00,  6),
  ('Bola de Futebol Oficial',   'Esporte & Lazer', 'Futebol',          89.00,   35.00,  5),
  ('Mochila de Trilha 40L',     'Esporte & Lazer', 'Camping',         399.00,  180.00,  4),
  ('Corda de Pular Speed',      'Esporte & Lazer', 'Fitness',          59.00,   18.00,  5),
  ('Kit Skincare Facial',       'Beleza',          'Cuidados',        279.00,  110.00,  7),
  ('Perfume Feminino 100ml',    'Beleza',          'Perfumaria',      389.00,  160.00,  8),
  ('Secador de Cabelo Íon',     'Beleza',          'Cabelos',         329.00,  150.00,  5),
  ('Escova Modeladora',         'Beleza',          'Cabelos',         249.00,  100.00,  6),
  ('Kit Maquiagem Completo',    'Beleza',          'Maquiagem',       319.00,  120.00,  5),
  ('Creme Hidratante 400ml',    'Beleza',          'Cuidados',         89.00,   30.00,  9);

-- ---------------------------------------------------------------------
-- PROCEDURE GERADORA DE DADOS
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_gerar_dados;

DELIMITER $$

CREATE PROCEDURE sp_gerar_dados()
BEGIN
  DECLARE v_ini       DATE;
  DECLARE v_fim       DATE;
  DECLARE v_dia       DATE;
  DECLARE v_i         INT DEFAULT 1;
  DECLARE v_pedido    INT DEFAULT 100000;
  DECLARE v_dias      INT;
  DECLARE v_no        DECIMAL(10,4);
  DECLARE v_rnd       DECIMAL(10,6);
  DECLARE v_ok        TINYINT;
  DECLARE v_ct        INT;
  DECLARE v_qtd       INT;
  DECLARE v_prod      INT;
  DECLARE v_cliente   INT;
  DECLARE v_canal     INT;
  DECLARE v_status    VARCHAR(12);
  DECLARE v_usados    VARCHAR(200);
  DECLARE v_para      INT;
  DECLARE v_preco_l   DECIMAL(10,2);
  DECLARE v_custo     DECIMAL(10,2);
  DECLARE v_preco     DECIMAL(10,2);
  DECLARE v_desc_pct  DECIMAL(6,4);
  DECLARE v_desc      DECIMAL(10,2);
  DECLARE v_receita   DECIMAL(12,2);
  DECLARE v_custo_t   DECIMAL(12,2);
  DECLARE v_season    DECIMAL(6,3);
  DECLARE v_dow       DECIMAL(6,3);
  DECLARE v_growth    DECIMAL(6,3);
  DECLARE v_nome      VARCHAR(90);
  DECLARE v_seg       VARCHAR(10);

  SET v_ini = '2025-01-01';
  SET v_fim = CURDATE() - INTERVAL 1 DAY;
  SET v_dias = DATEDIFF(v_fim, v_ini) + 1;

  -- semente fixa para resultados reproduziveis
  SET @seed_dummy = RAND(7);

  DELETE FROM fato_vendas;
  DELETE FROM dim_meta;
  DELETE FROM dim_tempo;
  DELETE FROM dim_cliente;
  ALTER TABLE dim_cliente AUTO_INCREMENT = 1;

  -- -------------------------------------------------------------------
  -- 1) DIMENSAO TEMPO (ate 31/12 do ano corrente, para o Power BI)
  -- -------------------------------------------------------------------
  SET v_dia = v_ini;
  WHILE v_dia <= MAKEDATE(YEAR(CURDATE()), 1) + INTERVAL 1 YEAR - INTERVAL 1 DAY DO
    INSERT INTO dim_tempo
    SELECT CAST(DATE_FORMAT(v_dia, '%Y%m%d') AS UNSIGNED),
           v_dia,
           YEAR(v_dia),
           MONTH(v_dia),
           ELT(MONTH(v_dia), 'Janeiro','Fevereiro','Março','Abril','Maio','Junho',
                             'Julho','Agosto','Setembro','Outubro','Novembro','Dezembro'),
           DATE_FORMAT(v_dia, '%Y-%m'),
           QUARTER(v_dia),
           WEEKDAY(v_dia) + 1,
           ELT(WEEKDAY(v_dia) + 1, 'Segunda','Terça','Quarta','Quinta','Sexta','Sábado','Domingo'),
           IF(WEEKDAY(v_dia) >= 5, 1, 0);
    SET v_dia = DATE_ADD(v_dia, INTERVAL 1 DAY);
  END WHILE;

  -- -------------------------------------------------------------------
  -- 2) CLIENTES (~900)
  -- -------------------------------------------------------------------
  SET v_i = 1;
  WHILE v_i <= 900 DO
    SET v_nome = CONCAT(
      ELT(1 + FLOOR(RAND() * 20), 'Ana','Bruno','Carla','Diego','Eduarda','Felipe','Gabriela',
          'Henrique','Isabela','João','Karina','Lucas','Mariana','Nathan','Olívia','Pedro',
          'Rafaela','Sérgio','Tatiane','Vinícius'),
      ' ',
      ELT(1 + FLOOR(RAND() * 20), 'Almeida','Barbosa','Cardoso','Dias','Esteves','Ferreira',
          'Gomes','Hoffmann','Ibrahim','Junqueira','Lima','Martins','Nogueira','Oliveira',
          'Pereira','Queiroz','Ramos','Silva','Teixeira','Vasconcelos')
    );

    -- cidades ponderadas (SP e RJ aparecem mais)
    INSERT INTO dim_cliente (cliente, email, cidade, uf, regiao, segmento, data_cadastro)
    SELECT v_nome,
           CONCAT('cliente', v_i, '@exemplo.com.br'),
           cidade, uf, regiao, 'Bronze',
           v_ini - INTERVAL (FLOOR(RAND() * 900)) DAY
    FROM (
      SELECT 'São Paulo' cidade, 'SP' uf, 'Sudeste' regiao UNION ALL
      SELECT 'São Paulo', 'SP', 'Sudeste' UNION ALL
      SELECT 'Campinas', 'SP', 'Sudeste' UNION ALL
      SELECT 'Rio de Janeiro', 'RJ', 'Sudeste' UNION ALL
      SELECT 'Rio de Janeiro', 'RJ', 'Sudeste' UNION ALL
      SELECT 'Belo Horizonte', 'MG', 'Sudeste' UNION ALL
      SELECT 'Curitiba', 'PR', 'Sul' UNION ALL
      SELECT 'Porto Alegre', 'RS', 'Sul' UNION ALL
      SELECT 'Florianópolis', 'SC', 'Sul' UNION ALL
      SELECT 'Salvador', 'BA', 'Nordeste' UNION ALL
      SELECT 'Recife', 'PE', 'Nordeste' UNION ALL
      SELECT 'Fortaleza', 'CE', 'Nordeste' UNION ALL
      SELECT 'Goiânia', 'GO', 'Centro-Oeste' UNION ALL
      SELECT 'Brasília', 'DF', 'Centro-Oeste' UNION ALL
      SELECT 'Cuiabá', 'MT', 'Centro-Oeste' UNION ALL
      SELECT 'Manaus', 'AM', 'Norte' UNION ALL
      SELECT 'Belém', 'PA', 'Norte' UNION ALL
      SELECT 'Campo Grande', 'MS', 'Centro-Oeste' UNION ALL
      SELECT 'Natal', 'RN', 'Nordeste' UNION ALL
      SELECT 'Londrina', 'PR', 'Sul'
    ) cidades
    ORDER BY RAND()
    LIMIT 1;

    SET v_i = v_i + 1;
  END WHILE;

  UPDATE dim_cliente SET email = CONCAT('cliente', cliente_key, '@exemplo.com.br');

  -- -------------------------------------------------------------------
  -- 3) POOL DE PRODUTOS PONDERADO POR POPULARIDADE
  -- -------------------------------------------------------------------
  DROP TEMPORARY TABLE IF EXISTS tmp_pool;
  CREATE TEMPORARY TABLE tmp_pool (produto_key INT NOT NULL);

  INSERT INTO tmp_pool (produto_key)
  SELECT p.produto_key
  FROM dim_produto p
  JOIN (
    SELECT 1 n UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5
    UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10
  ) nums ON nums.n <= p.peso_venda
  WHERE p.ativo = 1;

  -- -------------------------------------------------------------------
  -- 4) FATO VENDAS
  -- -------------------------------------------------------------------
  SET v_dia = v_ini;
  WHILE v_dia <= v_fim DO
    SET v_season = ELT(MONTH(v_dia),
      0.85, 0.90, 0.95, 1.00, 1.05, 0.95,
      1.00, 1.05, 1.00, 1.10, 1.45, 1.30);
    SET v_dow  = ELT(WEEKDAY(v_dia) + 1, 1.00, 1.00, 1.00, 1.00, 1.05, 0.90, 0.75);
    SET v_growth = 1 + (DATEDIFF(v_dia, v_ini) / 365.25) * 0.14;

    SET v_ct = FLOOR(3.9 * v_season * v_dow * v_growth * (0.55 + RAND() * 0.95));

    WHILE v_ct > 0 DO
      SET v_pedido = v_pedido + 1;

      -- canal ponderado: Site 38% | App 22% | Marketplace 27% | Loja 13%
      SET v_no = 1 + FLOOR(RAND() * 100);
      SET v_canal = CASE
        WHEN v_no <= 38 THEN 1
        WHEN v_no <= 60 THEN 2
        WHEN v_no <= 87 THEN 3
        ELSE 4 END;

      SET v_cliente = 1 + FLOOR(RAND() * 900);

      SET v_rnd = RAND();
      SET v_status = CASE
        WHEN v_rnd > 0.985 THEN 'Cancelado'
        WHEN v_rnd > 0.975 THEN 'Devolvido'
        ELSE 'Concluido' END;

      SET v_qtd  = ELT(1 + FLOOR(RAND() * 10), 1, 1, 1, 1, 1, 1, 2, 2, 3, 3);
      SET v_para = FLOOR(RAND() * 2.7);  -- 0..2 itens extras
      SET v_usados = '';

      WHILE v_para >= 0 DO
        SET v_ok = 0;
        WHILE v_ok = 0 DO
          SELECT produto_key INTO v_prod FROM tmp_pool ORDER BY RAND() LIMIT 1;
          IF FIND_IN_SET(v_prod, v_usados) = 0 THEN
            SET v_ok = 1;
          END IF;
        END WHILE;

        SET v_usados = CONCAT(v_usados, IF(v_usados = '', '', ','), v_prod);

        SELECT preco_lista, custo_unitario INTO v_preco_l, v_custo
        FROM dim_produto WHERE produto_key = v_prod;

        SET v_preco = ROUND(v_preco_l * (0.95 + RAND() * 0.10), 2);

        -- desconto: campanhas mais fortes em nov/dez
        IF RAND() < 0.45 THEN
          SET v_desc_pct = 0;
        ELSEIF MONTH(v_dia) = 11 THEN
          SET v_desc_pct = 0.05 + RAND() * 0.25;
        ELSEIF MONTH(v_dia) = 12 THEN
          SET v_desc_pct = 0.03 + RAND() * 0.18;
        ELSE
          SET v_desc_pct = RAND() * 0.10;
        END IF;

        SET v_desc     = ROUND(v_qtd * v_preco * v_desc_pct, 2);
        SET v_receita  = ROUND(v_qtd * v_preco - v_desc, 2);
        SET v_custo_t  = ROUND(v_qtd * v_custo, 2);

        INSERT INTO fato_vendas
          (pedido_id, data_key, produto_key, cliente_key, canal_key,
           quantidade, preco_unitario, desconto, receita_liquida, custo_total, lucro_bruto, status)
        VALUES
          (v_pedido, CAST(DATE_FORMAT(v_dia, '%Y%m%d') AS UNSIGNED), v_prod, v_cliente, v_canal,
           v_qtd, v_preco, v_desc, v_receita, v_custo_t, v_receita - v_custo_t, v_status);

        SET v_para = v_para - 1;
      END WHILE;

      SET v_ct = v_ct - 1;
    END WHILE;

    SET v_dia = DATE_ADD(v_dia, INTERVAL 1 DAY);
  END WHILE;

  -- -------------------------------------------------------------------
  -- 5) METAS MENSAIS POR CANAL (~90% a 110% do realizado, com variacao)
  -- -------------------------------------------------------------------
  INSERT INTO dim_meta (ano, mes, canal_key, meta_receita)
  SELECT t.ano, t.mes, f.canal_key,
         ROUND(SUM(f.receita_liquida) *
               (0.90 + 0.20 * ABS(SIN(t.mes * 1.9 + f.canal_key * 2.7 + t.ano))), 2)
  FROM fato_vendas f
  JOIN dim_tempo t ON t.data_key = f.data_key
  WHERE f.status = 'Concluido'
  GROUP BY t.ano, t.mes, f.canal_key;

  -- -------------------------------------------------------------------
  -- 6) SEGMENTACAO DE CLIENTES POR GASTO (quintis)
  -- -------------------------------------------------------------------
  UPDATE dim_cliente dc
  JOIN (
    SELECT cliente_key, NTILE(5) OVER (ORDER BY total DESC) AS quintil
    FROM (
      SELECT cliente_key, SUM(receita_liquida) AS total
      FROM fato_vendas
      WHERE status = 'Concluido'
      GROUP BY cliente_key
    ) gasto
  ) q ON q.cliente_key = dc.cliente_key
  SET dc.segmento = CASE
    WHEN q.quintil = 1 THEN 'Ouro'
    WHEN q.quintil = 2 THEN 'Prata'
    ELSE 'Bronze' END;

  DROP TEMPORARY TABLE IF EXISTS tmp_pool;
END$$

DELIMITER ;

CALL sp_gerar_dados();
