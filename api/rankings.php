<?php
// GET /api/rankings.php?tipo=produto|categoria|canal|uf|cliente&limite=10&inicio=&fim=&canal=&categoria=&uf=
// Ranking de receita com participacao percentual.

require __DIR__ . '/db.php';

$tipos = [
    'produto'   => 'p.produto',
    'categoria' => 'p.categoria',
    'canal'     => 'c.canal',
    'uf'        => 'cl.uf',
    'cliente'   => 'cl.cliente',
];

$tipo = $_GET['tipo'] ?? 'produto';
if (!isset($tipos[$tipo])) {
    erro('tipo invalido; use produto, categoria, canal, uf ou cliente');
}

$limite = (int) ($_GET['limite'] ?? 10);
$limite = max(3, min(25, $limite));

$f = filtrosDaQuery();
[$where, $params, $types] = filtroVendas($f);

$coluna = $tipos[$tipo];

$sql = "SELECT {$coluna} AS rotulo,
               ROUND(SUM(f.receita_liquida), 2) AS receita,
               ROUND(SUM(f.lucro_bruto), 2)     AS lucro,
               ROUND(100 * SUM(f.lucro_bruto) / NULLIF(SUM(f.receita_liquida), 0), 1) AS margem_pct,
               SUM(f.quantidade)                AS itens,
               COUNT(DISTINCT f.pedido_id)      AS pedidos"
    . JOINS_VENDAS
    . " WHERE {$where}
        GROUP BY {$coluna}
        ORDER BY receita DESC
        LIMIT {$limite}";

$linhas = consultar($sql, $params, $types);

$total = array_sum(array_map(static fn($l) => (float) $l['receita'], $linhas));

foreach ($linhas as &$linha) {
    $linha['rotulo'] = (string) $linha['rotulo'];
    $linha['receita'] = (float) $linha['receita'];
    $linha['lucro'] = (float) $linha['lucro'];
    $linha['margem_pct'] = (float) $linha['margem_pct'];
    $linha['itens'] = (int) $linha['itens'];
    $linha['pedidos'] = (int) $linha['pedidos'];
    $linha['participacao_pct'] = $total > 0 ? arred(100 * $linha['receita'] / $total, 1) : 0.0;
}
unset($linha);

responder([
    'tipo'   => $tipo,
    'linhas' => $linhas,
]);
