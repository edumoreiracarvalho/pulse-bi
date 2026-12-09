<?php
// GET /api/serie_mensal.php?inicio=&fim=&canal=&categoria=&uf=
// Receita, lucro, pedidos, ticket medio e meta por mes.

require __DIR__ . '/db.php';

$f = filtrosDaQuery();
[$where, $params, $types] = filtroVendas($f);

$sql = "SELECT t.ano_mes,
               ROUND(SUM(f.receita_liquida), 2) AS receita,
               ROUND(SUM(f.lucro_bruto), 2)     AS lucro,
               COUNT(DISTINCT f.pedido_id)      AS pedidos,
               ROUND(SUM(f.receita_liquida) / NULLIF(COUNT(DISTINCT f.pedido_id), 0), 2) AS ticket_medio"
    . JOINS_VENDAS
    . " WHERE {$where}
        GROUP BY t.ano_mes
        ORDER BY t.ano_mes";

$serie = consultar($sql, $params, $types);

// Remove o ultimo mes quando ele esta incompleto (mes corrente em andamento),
// evitando a "queda" artificial no fim do grafico.
$sqlMax = 'SELECT MAX(t.data) AS max_data' . JOINS_VENDAS . " WHERE {$where}";
$maxLinha = consultar($sqlMax, $params, $types);
$maxData = $maxLinha[0]['max_data'] ?? null;

if ($maxData !== null && count($serie) > 2) {
    $ultimo = $serie[count($serie) - 1];
    $inicioMes = new DateTimeImmutable($ultimo['ano_mes'] . '-01');
    if ($maxData < $inicioMes->modify('last day of this month')->format('Y-m-d')) {
        array_pop($serie);
    }
}

// Metas mensais (definidas por canal)
$sqlMeta = "SELECT CONCAT(m.ano, '-', LPAD(m.mes, 2, '0')) AS ano_mes,
                   SUM(m.meta_receita) AS meta
            FROM dim_meta m
            JOIN dim_canal c ON c.canal_key = m.canal_key";
$paramsMeta = [];
$typesMeta = '';
if ($f['canal'] !== null) {
    $sqlMeta .= ' WHERE c.canal = ?';
    $paramsMeta[] = $f['canal'];
    $typesMeta .= 's';
}
$sqlMeta .= ' GROUP BY m.ano, m.mes';

$metas = [];
foreach (consultar($sqlMeta, $paramsMeta, $typesMeta) as $linha) {
    $metas[$linha['ano_mes']] = (float) $linha['meta'];
}

// A meta e definida por canal/mes; nao se aplica a filtros de categoria ou UF.
if ($f['categoria'] !== null || $f['uf'] !== null) {
    $metas = [];
}

$meses = [1 => 'Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun', 'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez'];

foreach ($serie as &$linha) {
    [$ano, $mes] = explode('-', $linha['ano_mes']);
    $linha['ano'] = (int) $ano;
    $linha['mes'] = (int) $mes;
    $linha['label'] = $meses[(int) $mes] . '/' . substr($ano, 2);
    $linha['receita'] = (float) $linha['receita'];
    $linha['lucro'] = (float) $linha['lucro'];
    $linha['pedidos'] = (int) $linha['pedidos'];
    $linha['ticket_medio'] = (float) $linha['ticket_medio'];
    $linha['meta'] = $metas[$linha['ano_mes']] ?? null;
    $linha['pct_meta'] = $linha['meta'] ? arred(100 * $linha['receita'] / $linha['meta'], 1) : null;
}
unset($linha);

responder([
    'serie' => $serie,
    'meta_nota' => 'A meta é definida por mês/canal.',
]);
