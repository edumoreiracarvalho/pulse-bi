-- =====================================================================
--  Projeto: Dashboard de Indicadores de Vendas (E-commerce)
--  Modelagem: Star Schema (modelo estrela) para BI
--  SGBD: MySQL 8 / MariaDB 10.4+
--  Execucao: mysql -u root --default-character-set=utf8mb4 < 01_schema.sql
-- =====================================================================

DROP DATABASE IF EXISTS bi_vendas;
CREATE DATABASE bi_vendas
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE bi_vendas;

-- ---------------------------------------------------------------------
-- DIMENSAO TEMPO (calendario)
-- ---------------------------------------------------------------------
CREATE TABLE dim_tempo (
  data_key        INT       NOT NULL COMMENT 'Chave no formato YYYYMMDD',
  data            DATE      NOT NULL,
  ano             SMALLINT  NOT NULL,
  mes             TINYINT   NOT NULL,
  nome_mes        VARCHAR(12) NOT NULL,
  ano_mes         CHAR(7)   NOT NULL COMMENT 'YYYY-MM',
  trimestre       TINYINT   NOT NULL,
  dia_semana      TINYINT   NOT NULL COMMENT '1=Segunda ... 7=Domingo',
  nome_dia_semana VARCHAR(14) NOT NULL,
  is_fim_semana   TINYINT(1) NOT NULL,
  PRIMARY KEY (data_key),
  KEY ix_tempo_ano_mes (ano_mes),
  KEY ix_tempo_data (data)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- DIMENSAO PRODUTO
-- ---------------------------------------------------------------------
CREATE TABLE dim_produto (
  produto_key     INT AUTO_INCREMENT PRIMARY KEY,
  produto         VARCHAR(80) NOT NULL,
  categoria       VARCHAR(40) NOT NULL,
  subcategoria    VARCHAR(40) NOT NULL,
  preco_lista     DECIMAL(10,2) NOT NULL,
  custo_unitario  DECIMAL(10,2) NOT NULL,
  peso_venda      TINYINT NOT NULL DEFAULT 5 COMMENT 'Peso de popularidade usado no gerador de dados',
  ativo           TINYINT(1) NOT NULL DEFAULT 1,
  KEY ix_produto_categoria (categoria)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- DIMENSAO CLIENTE
-- ---------------------------------------------------------------------
CREATE TABLE dim_cliente (
  cliente_key     INT AUTO_INCREMENT PRIMARY KEY,
  cliente         VARCHAR(90) NOT NULL,
  email           VARCHAR(140) NOT NULL,
  cidade          VARCHAR(50) NOT NULL,
  uf              CHAR(2) NOT NULL,
  regiao          VARCHAR(20) NOT NULL,
  segmento        VARCHAR(10) NOT NULL DEFAULT 'Bronze' COMMENT 'Bronze / Prata / Ouro (calculado por gasto)',
  data_cadastro   DATE NOT NULL,
  UNIQUE KEY uq_cliente_email (email),
  KEY ix_cliente_uf (uf)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- DIMENSAO CANAL DE VENDA
-- ---------------------------------------------------------------------
CREATE TABLE dim_canal (
  canal_key       INT AUTO_INCREMENT PRIMARY KEY,
  canal           VARCHAR(30) NOT NULL,
  tipo            VARCHAR(20) NOT NULL,
  UNIQUE KEY uq_canal (canal)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- DIMENSAO META (meta mensal de receita por canal)
-- ---------------------------------------------------------------------
CREATE TABLE dim_meta (
  meta_key        INT AUTO_INCREMENT PRIMARY KEY,
  ano             SMALLINT NOT NULL,
  mes             TINYINT  NOT NULL,
  canal_key       INT      NOT NULL,
  meta_receita    DECIMAL(12,2) NOT NULL,
  UNIQUE KEY uq_meta (ano, mes, canal_key),
  CONSTRAINT fk_meta_canal FOREIGN KEY (canal_key) REFERENCES dim_canal (canal_key)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- FATO VENDAS (grao: item de pedido)
-- ---------------------------------------------------------------------
CREATE TABLE fato_vendas (
  item_key        BIGINT AUTO_INCREMENT PRIMARY KEY,
  pedido_id       INT NOT NULL,
  data_key        INT NOT NULL,
  produto_key     INT NOT NULL,
  cliente_key     INT NOT NULL,
  canal_key       INT NOT NULL,
  quantidade      SMALLINT NOT NULL,
  preco_unitario  DECIMAL(10,2) NOT NULL,
  desconto        DECIMAL(10,2) NOT NULL DEFAULT 0 COMMENT 'Valor em R$ do desconto do item',
  receita_liquida DECIMAL(12,2) NOT NULL,
  custo_total     DECIMAL(12,2) NOT NULL,
  lucro_bruto     DECIMAL(12,2) NOT NULL,
  status          ENUM('Concluido','Cancelado','Devolvido') NOT NULL DEFAULT 'Concluido',
  KEY ix_fato_data (data_key),
  KEY ix_fato_produto (produto_key),
  KEY ix_fato_cliente (cliente_key),
  KEY ix_fato_canal (canal_key),
  KEY ix_fato_status (status),
  KEY ix_fato_pedido (pedido_id),
  CONSTRAINT fk_fato_tempo   FOREIGN KEY (data_key)    REFERENCES dim_tempo   (data_key),
  CONSTRAINT fk_fato_produto FOREIGN KEY (produto_key) REFERENCES dim_produto (produto_key),
  CONSTRAINT fk_fato_cliente FOREIGN KEY (cliente_key) REFERENCES dim_cliente (cliente_key),
  CONSTRAINT fk_fato_canal   FOREIGN KEY (canal_key)   REFERENCES dim_canal   (canal_key)
) ENGINE=InnoDB;
