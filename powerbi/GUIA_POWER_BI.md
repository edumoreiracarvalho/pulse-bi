# Guia: relatório Power BI sobre o mesmo modelo

O banco `bi_vendas` foi desenhado em **modelo estrela** justamente para ser consumido
pelo Power BI. Este guia leva do zero ao `.pbix` publicado, usando as medidas prontas
de [`medidas.dax`](medidas.dax) e o tema [`tema-pulse.json`](tema-pulse.json).

> Tempo estimado: 40 a 60 minutos na primeira montagem.

---

## 1. Pré-requisitos

| Item | Observação |
| --- | --- |
| Power BI Desktop | Versão atual (gratuita) |
| MySQL rodando | Painel do XAMPP → Start em **MySQL** |
| Driver de conexão | **MySQL ODBC 8.0+ (64-bit)** ou **MySQL Connector/NET** |
| Banco populado | Ter rodado `sql/01_schema.sql` e `sql/02_seed.sql` |

Baixe o driver ODBC no site oficial do MySQL (Downloads → Connector/ODBC).
Instale a versão **64-bit** — o Power BI Desktop é 64-bit.

---

## 2. Conexão (caminho recomendado: ODBC)

### 2.1 Criar o DSN

1. Abra **Fonte de Dados ODBC (64-bit)** no Windows.
2. Aba **DSN de Usuário** → **Adicionar** → **MySQL ODBC 8.x Unicode Driver**.
3. Preencha:
   - *Data Source Name*: `bi_vendas_dsn`
   - *TCP/IP Server*: `127.0.0.1`  **Porta**: `3306`
   - *User*: `root`  **Password**: (em branco, padrão do XAMPP)
   - *Database*: `bi_vendas`
4. **Test** → deve retornar *Connection successful*. Salve.

### 2.2 Conectar no Power BI

1. **Página Inicial → Obter dados → Mais → ODBC**.
2. Selecione `bi_vendas_dsn` → **OK**.
3. No navegador, marque **somente as 6 tabelas**:

   `fato_vendas`, `dim_tempo`, `dim_produto`, `dim_cliente`, `dim_canal`, `dim_meta`

   > Não marque as *views* (`vw_...`): elas duplicam dados e quebram o modelo estrela.
   > Elas servem para consultas SQL e para o dashboard web.

4. **Carregar** (modo Importação).

> **Alternativa:** instale o *MySQL Connector/NET* e use
> **Obter dados → Banco de dados MySQL** com `localhost:3306` + banco `bi_vendas`.
> O resultado é o mesmo.

---

## 3. Modelagem (10 minutos)

### 3.1 Conferir relacionamentos

Na visão **Modelo**, verifique se existem estas relações (o Power BI costuma
detectá-las automaticamente; se não, arraste a chave da dimensão para a fato):

| De (1) | Para (muitos) | Cardinalidade |
| --- | --- | --- |
| `dim_tempo[data_key]` | `fato_vendas[data_key]` | 1 → * |
| `dim_produto[produto_key]` | `fato_vendas[produto_key]` | 1 → * |
| `dim_cliente[cliente_key]` | `fato_vendas[cliente_key]` | 1 → * |
| `dim_canal[canal_key]` | `fato_vendas[canal_key]` | 1 → * |
| `dim_canal[canal_key]` | `dim_meta[canal_key]` | 1 → * |

Todas com **direção única** (dimensão filtra a fato).

### 3.2 Tabela de datas

1. Selecione `dim_tempo` na visão **Tabela**.
2. **Ferramentas de Tabela → Marcar como tabela de data → data**.
3. Ordene `nome_mes` por `mes`: clique em `nome_mes` → *Classificar por coluna* → `mes`.

Isso habilita as funções de inteligência temporal (YoY, YTD, MoM).

### 3.3 Organizar e esconder

- Oculte as chaves técnicas (`data_key`, `produto_key`, `cliente_key`, `canal_key`,
  `meta_key`, `item_key`) em **Exibir → Ocultar no modo de exibição de relatório**.
- Crie uma tabela vazia para agrupar medidas:
  **Inserir dados → coluna `Placeholder`** → renomeie a tabela para `_Medidas`
  → cole as medidas e depois oculte a coluna `Placeholder`.

### 3.4 Medidas

Abra [`medidas.dax`](medidas.dax) e crie cada medida em `_Medidas`
(**Modelagem → Nova medida**). Formatos recomendados estão no fim do arquivo.

Base mínima para os cartões:

- `Receita`, `Lucro Bruto`, `Margem Bruta %`
- `Pedidos`, `Ticket Medio`, `Clientes Ativos`
- `Meta de Receita`, `% da Meta`
- `Crescimento YoY %`, `Crescimento MoM %`

---

## 4. Layout do relatório

Aplique o tema: **Exibir → Temas → Procurar temas** → `tema-pulse.json`.
Depois ajuste o fundo da página para `#060A13` (Formatar página → Tela de fundo).

### Página 1 — Resumo

| Visual | Campos |
| --- | --- |
| 6 cartões | Receita · Lucro Bruto · Margem Bruta % · Pedidos · Ticket Medio · % da Meta |
| Gráfico de linhas | Eixo: `dim_tempo[ano_mes]`; Valores: `Receita` e `Meta de Receita` |
| Rosca | Legenda: `dim_canal[canal]`; Valores: `Receita` |
| Barras horizontais | Eixo: `dim_produto[produto]`; Valores: `Receita`; filtro **Top N = 10** |
| Barras | Eixo: `dim_produto[categoria]`; Valores: `Receita` |
| Segmentações | `dim_tempo[data]` (Entre), `dim_canal[canal]`, `dim_produto[categoria]`, `dim_cliente[uf]` |

Dica: no cartão de Receita, use *Indicador KPI* ou adicione uma segunda linha com
`Crescimento YoY %` para dar contexto.

### Página 2 — Metas

- Matriz: Linhas `dim_tempo[ano_mes]`, Colunas `dim_canal[canal]`,
  Valores `% da Meta` + `Receita` + `Meta de Receita`.
- Formatação condicional em `% da Meta` (escala de cores: vermelho → verde).
- Colunas agrupadas: `Receita` x `Meta de Receita` por mês.

> ⚠️ A meta é definida **por mês e canal**. Não coloque `categoria` nem `uf`
> como filtro desta página — o resultado ficaria distorcido (mesma regra do dashboard web).

### Página 3 — Produtos

- Dispersão (scatter): eixo X `Receita`, eixo Y `Margem Bruta %`,
  tamanho `Itens Vendidos`, detalhes `dim_produto[produto]`.
- Tabela: `produto`, `categoria`, `Receita`, `Margem Bruta %`, `Ranking Produto`.
- Filtro Top N por `Receita`.

### Página 4 — Clientes

- Mapa ou barras por `dim_cliente[uf]`.
- Rosca por `dim_cliente[segmento]` (Bronze/Prata/Ouro).
- Tabela Top 20 clientes por `Receita` com `Ranking Cliente`.

### 4.1 Sincronizar filtros

**Exibir → Sincronizar segmentações**: selecione as segmentações de data, canal,
categoria e UF e marque **Sincronizar** + **Visível** nas 4 páginas.
Assim o filtro acompanha a navegação.

---

## 5. Publicação e atualização

1. **Publicar** → escolha o workspace.
2. Para atualização automática de dados locais, instale o
   **Gateway de dados pessoal** no seu PC e cadastre a fonte `bi_vendas_dsn`.
3. No serviço: **Configurações do conjunto de dados → Atualização agendada**.
4. Guarde o `.pbix` em `powerbi/pulse-bi.pbix` e versione no Git
   (arquivos muito grandes: use Git LFS).

---

## 6. Checklist de qualidade

- [ ] Somente as 6 tabelas importadas (sem views duplicadas)
- [ ] Relacionamentos 1 → * com direção única
- [ ] `dim_tempo` marcada como tabela de data
- [ ] `nome_mes` classificado por `mes`
- [ ] Chaves técnicas ocultas
- [ ] Medidas com formatos de moeda/porcentagem
- [ ] Segmentações sincronizadas entre páginas
- [ ] Meta analisada apenas por mês/canal
- [ ] Tema aplicado e contraste adequado

---

## 7. Dicas de performance

- Prefira **Importação** a DirectQuery (base pequena: ~5 mil itens, ~900 clientes).
- Remova colunas que não serão usadas no relatório.
- Evite medidas calculadas em tabelas da fato; prefira medidas DAX.
- Use `DIVIDE()` em vez de `/` para evitar erros de divisão por zero.
