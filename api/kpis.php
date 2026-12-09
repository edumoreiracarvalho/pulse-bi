<?php
// GET /api/kpis.php?inicio=&fim=&canal=&categoria=&uf=
// Retorna os indicadores do periodo e a comparacao com o periodo anterior equivalente.

require __DIR__ . '/db.php';

$f = filtrosDaQuery();

$montar = static function (array $linha, float $meta): array {
    $receita = (float) $linha['receita'];
    $lucro = (float) $linha['lucro'];
    $pedidos = (int) $linha['pedidos'];
    $itens = (int) $linha['itens'];

    return [
        'receita'          => arred($receita),
        'lucro'            => arred($lucro),
        'margem_pct'       => $receita > 0 ? arred(100 * $lucro / $receita, 1) : 0.0,
        'pedidos'          => $pedidos,
        'itens'            => $itens,
        'ticket_medio'     => $pedidos > 0 ? arred($receita / $pedidos) : 0.0,
        'itens_por_pedido' => $pedidos > 0 ? arred($itens / $pedidos) : 0.0,
        'clientes'         => (int) $linha['clientes'],
        'meta'             => arred($meta),
        'pct_meta'         => $meta > 0 ? arred(100 * $receita / $meta, 1) : null,
    ];
};

$agregar = static function (array $filtro): array {
    [$where, $params, $types] = filtroVendas($filtro);

    $sql = 'SELECT COALESCE(SUM(f.receita_liquida), 0) AS receita,
                   COALESCE(SUM(f.lucro_bruto), 0)     AS lucro,
                   COUNT(DISTINCT f.pedido_id)         AS pedidos,
                   COALESCE(SUM(f.quantidade), 0)      AS itens,
                   COUNT(DISTINCT f.cliente_key)       AS clientes'
        . JOINS_VENDAS
        . " WHERE {$where}";

    $linhas = consultar($sql, $params, $types);

    return $linhas
        ? $linhas[0]
        : ['receita' => 0, 'lucro' => 0, 'pedidos' => 0, 'itens' => 0, 'clientes' => 0];
};

$metaAplicavel = $f['categoria'] === null && $f['uf'] === null;

$metaAtual = $metaAplicavel ? metaDoPeriodo($f['inicio'], $f['fim'], $f['canal']) : 0.0;
$atualResumo = $montar($agregar($f), $metaAtual);

// ---- Periodo anterior (mesma duracao, imediatamente antes) ----
$anteriorResumo = null;
$variacoes = null;

if ($f['inicio'] !== null && $f['fim'] !== null) {
    $ini = new DateTimeImmutable($f['inicio']);
    $fim = new DateTimeImmutable($f['fim']);

    if ($fim >= $ini) {
        $dias = (int) $ini->diff($fim)->days + 1;
        $fimAnt = $ini->modify('-1 day');
        $iniAnt = $fimAnt->modify('-' . ($dias - 1) . ' days');

        $filtroAnt = $f;
        $filtroAnt['inicio'] = $iniAnt->format('Y-m-d');
        $filtroAnt['fim'] = $fimAnt->format('Y-m-d');

        $metaAnt = $metaAplicavel ? metaDoPeriodo($filtroAnt['inicio'], $filtroAnt['fim'], $f['canal']) : 0.0;
        $anteriorResumo = $montar($agregar($filtroAnt), $metaAnt);

        $variacoes = [
            'receita'      => variacao($atualResumo['receita'], $anteriorResumo['receita']),
            'lucro'        => variacao($atualResumo['lucro'], $anteriorResumo['lucro']),
            'pedidos'      => variacao((float) $atualResumo['pedidos'], (float) $anteriorResumo['pedidos']),
            'ticket_medio' => variacao($atualResumo['ticket_medio'], $anteriorResumo['ticket_medio']),
            'clientes'     => variacao((float) $atualResumo['clientes'], (float) $anteriorResumo['clientes']),
            'margem_pp'    => arred($atualResumo['margem_pct'] - $anteriorResumo['margem_pct'], 1),
        ];
    }
}

responder([
    'periodo' => [
        'inicio' => $f['inicio'],
        'fim'    => $f['fim'],
    ],
    'atual'     => $atualResumo,
    'anterior'  => $anteriorResumo,
    'variacao'  => $variacoes,
    'meta_aplicavel' => $metaAplicavel,
    'meta_nota' => $metaAplicavel
        ? 'A meta é definida por mês/canal.'
        : 'A meta não se aplica a filtros de categoria/estado.',
]);
