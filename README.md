# Pulse BI · Dashboard de Indicadores de Vendas

Projeto de portfólio de **Business Intelligence** que cobre o ciclo completo:
modelagem de dados, SQL analítico, API e visualização — com **duas camadas de
apresentação sobre o mesmo modelo estrela**: um dashboard web (PHP + JavaScript)
e um relatório **Power BI** com medidas DAX prontas.

![Dashboard](docs/img/dashboard-desktop.png)

`MySQL` · `SQL` · `Power BI` · `DAX` · `PHP` · `JavaScript` · `Chart.js`

> Os dados são **sintéticos**, gerados por procedure para simular uma operação de
> e-commerce com sazonalidade, metas e curva de Pareto de produtos.

> **Desenvolvido em colaboração com IA.** Usei o Qoder para acelerar a
> implementação (SQL, API e front-end), revisando e validando cada etapa:
> modelagem, regras de negócio, consultas e testes no navegador.

---

## Destaques

- **Modelo estrela** com fato no grão de item de pedido (~5,2 mil itens, ~2,8 mil pedidos,
  900 clientes, 36 produtos) cobrindo 2025–2026.
- **Dados realistas**: crescimento ano a ano, pico de Black Friday (+45% em novembro),
  descontos sazonais, 2,5% de cancelamentos/devoluções e segmentação de clientes por gasto.
- **6 KPIs principais** com comparativo automático contra o período anterior.
- **Meta x realizado** por mês e canal, com pró-rata em períodos parciais.
- **SQL analítico** com window functions: MoM, YoY, Pareto, rankings e RFM.
- **API REST** em PHP com prepared statements e filtros dinâmicos.
- **Dashboard responsivo** (desktop, tablet e celular) em tema escuro.
- **Power BI**: guia de montagem, 22 medidas DAX e tema visual no mesmo padrão.

---

## Stack

| Camada | Tecnologia |
| --- | --- |
| Banco de dados | MySQL 8 / MariaDB 10.4+ (XAMPP) |
| Modelagem | Star schema + views de indicadores |
| API | PHP 8 + mysqli (prepared statements) |
| Front-end | HTML5, CSS3, JavaScript (ES6), Chart.js 4 |
| BI | Power BI Desktop, DAX, tema JSON |

---

## Estrutura do projeto

```
.
├── sql/
│   ├── 01_schema.sql               # banco, dimensões e fato (star schema)
│   ├── 02_seed.sql                 # produtos, canais e procedure geradora de dados
│   ├── 03_views.sql                # views de KPI (mensal, canal, categoria, UF, meta)
│   └── 04_consultas_analiticas.sql # MoM, YoY, Pareto, RFM, sazonalidade
├── api/
│   ├── config.php                  # credenciais do MySQL
│   ├── db.php                      # conexão, filtros e helpers
│   ├── dimensoes.php               # opções de filtro + período dos dados
│   ├── kpis.php                    # indicadores + período anterior
│   ├── serie_mensal.php            # série mensal + metas
│   └── rankings.php                # rankings por produto/categoria/canal/UF/cliente
├── web/
│   ├── index.html
│   ├── css/style.css
│   └── js/app.js
├── powerbi/
│   ├── GUIA_POWER_BI.md            # passo a passo do relatório
│   ├── medidas.dax                 # medidas prontas
│   └── tema-pulse.json             # tema visual
└── docs/
    ├── DICIONARIO_DADOS.md
    ├── POST_LINKEDIN.md
    └── img/
```

---

## Como executar

### 1. Suba o MySQL

No painel do **XAMPP**, inicie o módulo **MySQL**.

### 2. Crie e popule o banco

No Windows, com o XAMPP instalado em `C:\xampp`:

```bash
cd sql

C:\xampp\mysql\bin\mysql.exe -u root --default-character-set=utf8mb4 < 01_schema.sql
C:\xampp\mysql\bin\mysql.exe -u root --default-character-set=utf8mb4 < 02_seed.sql
C:\xampp\mysql\bin\mysql.exe -u root --default-character-set=utf8mb4 < 03_views.sql
```

> A carga leva ~1 minuto (o gerador cria ~5,3 mil itens de pedido).
> Para regenerar os dados a qualquer momento, rode o `02_seed.sql` novamente — ele é idempotente.

As consultas de [`sql/04_consultas_analiticas.sql`](sql/04_consultas_analiticas.sql)
são opcionais e servem para estudo/análise direto no banco.

### 3. Rode a aplicação

**Opção A — servidor embutido do PHP** (na raiz do projeto):

```bash
C:\xampp\php\php.exe -S localhost:8000 -t .
```

Acesse: <http://localhost:8000/web/>

**Opção B — Apache do XAMPP**: copie a pasta do projeto para
`C:\xampp\htdocs\pulse-bi` e acesse
<http://localhost/pulse-bi/web/>.

### 4. Ajuste a conexão, se necessário

[`api/config.php`](api/config.php) usa `root` sem senha (padrão do XAMPP).
Se o seu MySQL tiver senha ou outra porta, altere esse arquivo.

**Requisitos:** PHP 8.0+ com extensão `mysqli`, MySQL 8 ou MariaDB 10.4+.

---

## Modelo de dados

```mermaid
erDiagram
    dim_tempo ||--o{ fato_vendas : data_key
    dim_produto ||--o{ fato_vendas : produto_key
    dim_cliente ||--o{ fato_vendas : cliente_key
    dim_canal ||--o{ fato_vendas : canal_key
    dim_canal ||--o{ dim_meta : canal_key

    fato_vendas {
        bigint item_key PK
        int pedido_id
        int data_key FK
        int produto_key FK
        int cliente_key FK
        int canal_key FK
        smallint quantidade
        decimal preco_unitario
        decimal desconto
        decimal receita_liquida
        decimal custo_total
        decimal lucro_bruto
        enum status
    }
    dim_tempo {
        int data_key PK
        date data
        smallint ano
        tinyint mes
        varchar ano_mes
        varchar nome_mes
        tinyint trimestre
        varchar nome_dia_semana
    }
    dim_produto {
        int produto_key PK
        varchar produto
        varchar categoria
        varchar subcategoria
        decimal preco_lista
        decimal custo_unitario
    }
    dim_cliente {
        int cliente_key PK
        varchar cliente
        varchar cidade
        char uf
        varchar regiao
        varchar segmento
        date data_cadastro
    }
    dim_canal {
        int canal_key PK
        varchar canal
        varchar tipo
    }
    dim_meta {
        int meta_key PK
        smallint ano
        tinyint mes
        int canal_key FK
        decimal meta_receita
    }
```

Regras de negócio aplicadas nas views e medidas:

| Regra | Detalhe |
| --- | --- |
| Receita | `quantidade × preço − desconto`, apenas pedidos `Concluido` |
| Lucro bruto | `receita_liquida − custo_total` |
| Meta | definida **por mês e canal**; não se aplica a filtros de categoria/UF |
| Segmento do cliente | Ouro (top 20% em gasto), Prata (20–40%), Bronze (demais) |
| Mês parcial | o mês corrente em andamento é omitido da série mensal do gráfico |

Dicionário completo em [`docs/DICIONARIO_DADOS.md`](docs/DICIONARIO_DADOS.md).

---

## Indicadores (KPIs)

| Indicador | Definição |
| --- | --- |
| Receita líquida | soma da receita dos itens concluídos |
| Lucro bruto / margem | lucro e margem percentual sobre a receita |
| Pedidos | pedidos distintos no período |
| Ticket médio | receita ÷ pedidos |
| Itens por pedido | quantidade vendida ÷ pedidos |
| Clientes ativos | clientes distintos com compra no período |
| % da meta | receita ÷ meta proporcional ao período |
| Variações | comparação com o período anterior de mesma duração |

---

## API

Todas as rotas aceitam os filtros `inicio`, `fim`, `canal`, `categoria` e `uf`.

| Endpoint | Retorno |
| --- | --- |
| `GET /api/dimensoes.php` | canais, categorias, UFs e período disponível |
| `GET /api/kpis.php` | KPIs atuais, período anterior e variações |
| `GET /api/serie_mensal.php` | série mensal de receita, lucro, pedidos e meta |
| `GET /api/rankings.php?tipo=produto` | ranking (produto, categoria, canal, uf, cliente) |

Exemplo:

```bash
curl "http://localhost:8000/api/kpis.php?inicio=2026-01-01&fim=2026-11-30&canal=Marketplace"
```

---

## SQL analítico

[`sql/04_consultas_analiticas.sql`](sql/04_consultas_analiticas.sql) reúne 9 consultas
com funções de janela:

1. Receita mensal com **MoM** e acumulado
2. Comparativo **YoY** mês a mês
3. **Pareto** de categorias (participação e acumulado)
4. Top 10 produtos com participação
5. Meses **abaixo da meta** por canal
6. Produtos com maior lucro absoluto
7. **RFM** simplificado (recência, frequência, valor)
8. Sazonalidade por dia da semana
9. Desvio do ticket médio por canal

---

## Power BI

O relatório usa as mesmas tabelas (importação direta):

- Passo a passo: [`powerbi/GUIA_POWER_BI.md`](powerbi/GUIA_POWER_BI.md)
- Medidas DAX prontas: [`powerbi/medidas.dax`](powerbi/medidas.dax)
- Tema visual: [`powerbi/tema-pulse.json`](powerbi/tema-pulse.json)

Páginas sugeridas: **Resumo**, **Metas**, **Produtos** e **Clientes**, com
segmentações sincronizadas por data, canal, categoria e UF.

---

## Próximos passos

- Publicar o `.pbix` no Power BI Service com atualização agendada (gateway pessoal).
- Adicionar autenticação e cache na API.
- Criar testes de dados (Great Expectations) e um dashboard de qualidade.
- Evoluir para um modelo com tabela de devoluções e custo de frete.

---

## Repositório

<https://github.com/edumoreiracarvalho/pulse-bi>

```bash
git clone https://github.com/edumoreiracarvalho/pulse-bi.git
```

Sugestão de descrição do repositório:
*Dashboard de indicadores de e-commerce com modelagem estrela em MySQL, consultas
analíticas com window functions, API em PHP, dashboard em JavaScript e relatório
Power BI com medidas DAX.*

Se for versionar o `.pbix`, ative o **Git LFS** (`git lfs track "*.pbix"`) para não
inflar o histórico.

---

## Autor

**Eduardo Moreira de Carvalho** — [GitHub](https://github.com/edumoreiracarvalho) ·
[LinkedIn](https://www.linkedin.com/in/eduardo-carvalho-51baa833b)

Projeto desenvolvido para portfólio de análise de dados / BI, em colaboração com
IA (Qoder) na implementação e com revisão e validação humana em todas as etapas.
Sinta-se livre para usar como base de estudos. Texto pronto para publicação em
[`docs/POST_LINKEDIN.md`](docs/POST_LINKEDIN.md).
