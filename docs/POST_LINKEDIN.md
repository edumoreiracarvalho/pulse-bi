# Post para o LinkedIn

Sugestão de publicação com o projeto. Anexe 2 ou 3 imagens
(`docs/img/dashboard-desktop.png`, uma página do Power BI e o diagrama do modelo)
e o link do repositório.

---

## Texto do post

> **Do banco de dados ao insight: construí um dashboard de indicadores de vendas de ponta a ponta** 📊
>
> Queria praticar o fluxo completo de um projeto de BI, então criei uma base de
> e-commerce com dados sintéticos e entreguei o resultado em duas camadas:
>
> 🗄️ **SQL + MySQL** — modelo estrela (fato no grão de item de pedido + 5 dimensões),
> views de KPI e consultas analíticas com window functions: MoM, YoY, Pareto de
> categorias e RFM de clientes.
>
> 📈 **Power BI** — mesmo modelo estrela, com 22 medidas DAX (meta x realizado,
> crescimento YoY/MoM, ranking, YTD) e tema visual próprio.
>
> 💻 **Dashboard web** — API em PHP + front-end em JavaScript com Chart.js:
> 6 KPIs, comparativo automático com o período anterior, metas, top produtos,
> receita por canal/categoria/estado e uma análise automática dos resultados.
>
> 🤖 **Desenvolvido em colaboração com IA:** usei o Qoder para acelerar a
> implementação, mas revisei e validei cada etapa — modelagem, regras de negócio,
> SQL, API e testes no navegador. A IA ajudou a construir; o critério continuou meu.
>
> O que o projeto me fez praticar de verdade:
> ✅ modelagem dimensional (por que star schema e não tudo numa tabela só)
> ✅ métricas de negócio (margem, ticket médio, % de meta)
> ✅ limpeza e geração de dados com sazonalidade realista (Black Friday, Natal)
> ✅ filtros que conversam entre si (período, canal, categoria, estado)
>
> Um detalhe que gostei de resolver: meta é definida por mês e canal — então ela
> não pode ser filtrada por categoria. Escolhi esconder o KPI de meta nesse caso
> em vez de mostrar um número distorcido. 💡
>
> Código, scripts SQL, guia do Power BI e medidas DAX estão no GitHub 👇
> https://github.com/edumoreiracarvalho/pulse-bi
>
> #SQL #PowerBI #DAX #MySQL #DataAnalytics #BusinessIntelligence #PHP #JavaScript #PortfolioDeDados

---

## Dicas de publicação

1. **Anexe o print do dashboard** como primeira imagem — é o que gera clique.
2. Prints do Power BI (página Resumo e página Metas) mostram o mesmo projeto em
   outra ferramenta e aumentam o alcance para recrutadores de BI.
3. Publique o `.pbix` ou o PDF do relatório no repositório e cite no post.
4. Marque (sem exagero) pessoas/empresas que inspiram o trabalho no comentário,
   não no post.
5. Responda aos comentários citando decisões técnicas — é o que transforma
   curtida em conversa.
6. Se quiser destacar o SQL, poste uma segunda publicação com o print da consulta
   de Pareto/MoM e explique o raciocínio em 3 frases.
