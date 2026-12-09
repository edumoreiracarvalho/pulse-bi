# Dicionário de dados

Banco: `bi_vendas` · Charset: `utf8mb4` · Engine: `InnoDB`

Modelo estrela: **1 tabela fato** no grão de item de pedido e **5 dimensões**.

---

## Fato

### `fato_vendas`

Uma linha por **item de pedido** (um pedido pode ter 1 a 3 itens).

| Coluna | Tipo | Descrição |
| --- | --- | --- |
| `item_key` | BIGINT (PK) | Identificador do item |
| `pedido_id` | INT | Número do pedido (várias linhas por pedido) |
| `data_key` | INT (FK) | Data no formato `YYYYMMDD` → `dim_tempo` |
| `produto_key` | INT (FK) | Produto vendido → `dim_produto` |
| `cliente_key` | INT (FK) | Cliente que comprou → `dim_cliente` |
| `canal_key` | INT (FK) | Canal da venda → `dim_canal` |
| `quantidade` | SMALLINT | Unidades do item |
| `preco_unitario` | DECIMAL(10,2) | Preço praticado (lista ±5%) |
| `desconto` | DECIMAL(10,2) | Desconto em R$ sobre o item |
| `receita_liquida` | DECIMAL(12,2) | `quantidade × preco_unitario − desconto` |
| `custo_total` | DECIMAL(12,2) | `quantidade × custo_unitario` |
| `lucro_bruto` | DECIMAL(12,2) | `receita_liquida − custo_total` |
| `status` | ENUM | `Concluido` (97,5%), `Cancelado` (1,5%), `Devolvido` (1%) |

**Regra:** todos os indicadores de receita/lucro consideram apenas `status = 'Concluido'`.

---

## Dimensões

### `dim_tempo`

Calendário de **2025-01-01 a 2026-12-31** (730 linhas).

| Coluna | Tipo | Descrição |
| --- | --- | --- |
| `data_key` | INT (PK) | `YYYYMMDD` |
| `data` | DATE | Data |
| `ano` | SMALLINT | Ano |
| `mes` | TINYINT | Mês (1–12) — usado para ordenar `nome_mes` |
| `nome_mes` | VARCHAR(12) | Nome do mês em português |
| `ano_mes` | CHAR(7) | `YYYY-MM` |
| `trimestre` | TINYINT | Trimestre (1–4) |
| `dia_semana` | TINYINT | 1=Segunda … 7=Domingo |
| `nome_dia_semana` | VARCHAR(14) | Nome do dia |
| `is_fim_semana` | TINYINT(1) | 1 para sábado/domingo |

### `dim_produto`

36 produtos em 6 categorias (Eletrônicos, Informática, Casa & Cozinha, Moda,
Esporte & Lazer, Beleza).

| Coluna | Tipo | Descrição |
| --- | --- | --- |
| `produto_key` | INT (PK) | Identificador |
| `produto` | VARCHAR(80) | Nome do produto |
| `categoria` | VARCHAR(40) | Categoria |
| `subcategoria` | VARCHAR(40) | Subcategoria |
| `preco_lista` | DECIMAL(10,2) | Preço de tabela |
| `custo_unitario` | DECIMAL(10,2) | Custo unitário |
| `peso_venda` | TINYINT | Popularidade usada pelo gerador (curva de Pareto) |
| `ativo` | TINYINT(1) | Produto disponível |

### `dim_cliente`

900 clientes distribuídos em 20 cidades de todas as regiões do Brasil.

| Coluna | Tipo | Descrição |
| --- | --- | --- |
| `cliente_key` | INT (PK) | Identificador |
| `cliente` | VARCHAR(90) | Nome completo |
| `email` | VARCHAR(140) | E-mail único |
| `cidade` | VARCHAR(50) | Cidade |
| `uf` | CHAR(2) | Estado |
| `regiao` | VARCHAR(20) | Região (Sudeste, Sul, Nordeste, Centro-Oeste, Norte) |
| `segmento` | VARCHAR(10) | `Ouro` (top 20% em gasto), `Prata` (20–40%), `Bronze` (demais) |
| `data_cadastro` | DATE | Data de cadastro (até 900 dias antes do início) |

### `dim_canal`

| Coluna | Tipo | Descrição |
| --- | --- | --- |
| `canal_key` | INT (PK) | Identificador |
| `canal` | VARCHAR(30) | Site, App, Marketplace, Loja Física |
| `tipo` | VARCHAR(20) | `Proprio`, `Parceiro` ou `Fisico` |

### `dim_meta`

Meta mensal de receita **por canal** (uma linha por mês/canal com vendas).
Gerada entre 90% e 110% do realizado, com variação determinística por período.

| Coluna | Tipo | Descrição |
| --- | --- | --- |
| `meta_key` | INT (PK) | Identificador |
| `ano` | SMALLINT | Ano |
| `mes` | TINYINT | Mês |
| `canal_key` | INT (FK) | Canal → `dim_canal` |
| `meta_receita` | DECIMAL(12,2) | Meta de receita do mês/canal |

> A meta **não se aplica** a filtros de categoria ou UF: ela é definida apenas
> por mês e canal. O dashboard e as medidas DAX respeitam essa regra.

---

## Views de indicadores

| View | Grão | Conteúdo |
| --- | --- | --- |
| `vw_vendas_detalhe` | item | Base denormalizada (fato + todas as dimensões) |
| `vw_kpi_mensal` | mês | Receita, lucro, margem, pedidos, ticket, clientes ativos |
| `vw_kpi_canal` | canal | Receita, lucro, margem, pedidos, ticket |
| `vw_kpi_categoria` | categoria | Receita, lucro, margem, itens, pedidos |
| `vw_kpi_uf` | UF | Receita, pedidos, clientes |
| `vw_top_produtos` | produto | Receita, itens, pedidos, margem |
| `vw_meta_vs_realizado` | mês/canal | Meta, realizado e `%` atingido |

---

## Gerador de dados (`sp_gerar_dados`)

Definido em [`sql/02_seed.sql`](../sql/02_seed.sql) e executado no fim da carga:

- Período de vendas: **2025-01-01 até ontem**.
- Pedidos por dia com sazonalidade mensal (nov 1,45 · dez 1,30), efeito de dia da
  semana e crescimento de ~14% ao ano.
- Canal ponderado: Site 38% · Marketplace 27% · App 22% · Loja Física 13%.
- Produtos sorteados com peso de popularidade → curva de Pareto.
- Descontos maiores em novembro/dezembro (campanhas).
- Metas e segmento de clientes calculados **após** a geração das vendas.
- Semente fixa (`RAND(7)`) para reduzir a variação entre execuções (a quantidade exata pode oscilar um pouco entre cargas).
