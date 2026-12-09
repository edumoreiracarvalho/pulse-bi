<?php
// Infraestrutura compartilhada da API: conexao, filtros e resposta JSON.

declare(strict_types=1);

function conexao(): mysqli
{
    static $db = null;
    if ($db instanceof mysqli) {
        return $db;
    }

    $cfg = require __DIR__ . '/config.php';

    mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
    $db = new mysqli($cfg['host'], $cfg['user'], $cfg['pass'], $cfg['db'], (int) $cfg['port']);
    $db->set_charset('utf8mb4');

    return $db;
}

function responder($dados, int $status = 200): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-store');
    echo json_encode($dados, JSON_UNESCAPED_UNICODE | JSON_PRESERVE_ZERO_FRACTION);
    exit;
}

function erro(string $mensagem, int $status = 400): never
{
    responder(['erro' => $mensagem], $status);
}

function consultar(string $sql, array $params = [], string $types = ''): array
{
    $stmt = conexao()->prepare($sql);
    if ($params) {
        $stmt->bind_param($types, ...$params);
    }
    $stmt->execute();
    $resultado = $stmt->get_result();

    return $resultado ? $resultado->fetch_all(MYSQLI_ASSOC) : [];
}

/**
 * Le e valida os filtros da query string.
 * Datas em formato YYYY-MM-DD; textos apenas repassados como parametro.
 */
function filtrosDaQuery(): array
{
    $q = $_GET;
    $dataValida = static fn(?string $v): ?string =>
        ($v !== null && preg_match('/^\d{4}-\d{2}-\d{2}$/', $v)) ? $v : null;

    return [
        'inicio'    => $dataValida($q['inicio'] ?? null),
        'fim'       => $dataValida($q['fim'] ?? null),
        'canal'     => isset($q['canal']) && $q['canal'] !== '' ? (string) $q['canal'] : null,
        'categoria' => isset($q['categoria']) && $q['categoria'] !== '' ? (string) $q['categoria'] : null,
        'uf'        => isset($q['uf']) && $q['uf'] !== '' ? (string) $q['uf'] : null,
    ];
}

/**
 * Monta o WHERE (sempre com status Concluido) e os parametros do prepared statement.
 * Espera os joins: fato_vendas f, dim_tempo t, dim_produto p, dim_cliente cl, dim_canal c.
 */
function filtroVendas(array $f): array
{
    $condicoes = ["f.status = 'Concluido'"];
    $params = [];
    $types = '';

    if ($f['inicio'] !== null) {
        $condicoes[] = 't.data >= ?';
        $params[] = $f['inicio'];
        $types .= 's';
    }
    if ($f['fim'] !== null) {
        $condicoes[] = 't.data <= ?';
        $params[] = $f['fim'];
        $types .= 's';
    }
    if ($f['canal'] !== null) {
        $condicoes[] = 'c.canal = ?';
        $params[] = $f['canal'];
        $types .= 's';
    }
    if ($f['categoria'] !== null) {
        $condicoes[] = 'p.categoria = ?';
        $params[] = $f['categoria'];
        $types .= 's';
    }
    if ($f['uf'] !== null) {
        $condicoes[] = 'cl.uf = ?';
        $params[] = $f['uf'];
        $types .= 's';
    }

    return [implode(' AND ', $condicoes), $params, $types];
}

const JOINS_VENDAS = '
    FROM fato_vendas f
    JOIN dim_tempo   t  ON t.data_key    = f.data_key
    JOIN dim_produto p  ON p.produto_key = f.produto_key
    JOIN dim_cliente cl ON cl.cliente_key = f.cliente_key
    JOIN dim_canal   c  ON c.canal_key   = f.canal_key';

/**
 * Meta de receita proporcional ao periodo informado (por canal).
 * A meta corporativa e definida por canal/mes; por isso os filtros de
 * categoria e UF nao se aplicam a ela.
 */
function metaDoPeriodo(?string $inicio, ?string $fim, ?string $canal): float
{
    $sql = 'SELECT m.ano, m.mes, SUM(m.meta_receita) AS meta
            FROM dim_meta m
            JOIN dim_canal c ON c.canal_key = m.canal_key';
    $params = [];
    $types = '';

    if ($canal !== null) {
        $sql .= ' WHERE c.canal = ?';
        $params[] = $canal;
        $types .= 's';
    }
    $sql .= ' GROUP BY m.ano, m.mes';

    $linhas = consultar($sql, $params, $types);

    if ($inicio === null && $fim === null) {
        return (float) array_sum(array_map(static fn($l) => (float) $l['meta'], $linhas));
    }

    $ini = new DateTimeImmutable($inicio ?? '2025-01-01');
    $fimDt = new DateTimeImmutable($fim ?? $ini->modify('last day of december'));
    if ($fimDt < $ini) {
        return 0.0;
    }

    $total = 0.0;
    foreach ($linhas as $linha) {
        $primeiroDia = new DateTimeImmutable(sprintf('%04d-%02d-01', (int) $linha['ano'], (int) $linha['mes']));
        $ultimoDia = $primeiroDia->modify('last day of this month');

        $de = max($ini, $primeiroDia);
        $ate = min($fimDt, $ultimoDia);
        if ($ate < $de) {
            continue;
        }

        $diasNoIntervalo = (int) $de->diff($ate)->days + 1;
        $diasNoMes = (int) $primeiroDia->diff($ultimoDia)->days + 1;

        $total += (float) $linha['meta'] * ($diasNoIntervalo / $diasNoMes);
    }

    return round($total, 2);
}

function variacao(?float $atual, ?float $anterior): ?float
{
    if ($atual === null || $anterior === null || abs($anterior) < 0.000001) {
        return null;
    }

    return round(100 * ($atual - $anterior) / abs($anterior), 1);
}

function arred(float $v, int $casas = 2): float
{
    return round($v, $casas);
}
