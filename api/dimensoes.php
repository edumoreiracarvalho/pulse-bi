<?php
// GET /api/dimensoes.php
// Opcoes de filtro (canais, categorias, UFs) e periodo disponivel nos dados.

require __DIR__ . '/db.php';

$canais = consultar('SELECT canal FROM dim_canal ORDER BY canal');
$categorias = consultar('SELECT DISTINCT categoria FROM dim_produto ORDER BY categoria');
$ufs = consultar('SELECT DISTINCT uf, regiao FROM dim_cliente ORDER BY regiao, uf');
$periodo = consultar('SELECT MIN(data) AS inicio, MAX(data) AS fim FROM vw_vendas_detalhe');

responder([
    'canais'     => array_map(static fn($l) => $l['canal'], $canais),
    'categorias' => array_map(static fn($l) => $l['categoria'], $categorias),
    'ufs'        => array_map(static fn($l) => ['uf' => $l['uf'], 'regiao' => $l['regiao']], $ufs),
    'periodo'    => [
        'inicio' => $periodo[0]['inicio'] ?? null,
        'fim'    => $periodo[0]['fim'] ?? null,
    ],
]);
