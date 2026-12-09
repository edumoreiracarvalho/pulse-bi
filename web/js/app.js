/* =====================================================================
   Pulse BI - Dashboard de Indicadores
   Consome a API PHP em ../api
   ===================================================================== */

(() => {
  'use strict';

  const API = '../api';

  const fmtBRL = new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL' });
  const fmtBRL0 = new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL', maximumFractionDigits: 0 });
  const fmtNum = new Intl.NumberFormat('pt-BR');
  const fmtDec = new Intl.NumberFormat('pt-BR', { maximumFractionDigits: 1 });

  const estado = {
    inicio: null,
    fim: null,
    canal: '',
    categoria: '',
    uf: '',
    preset: null,
    dataMax: null,
  };

  let seq = 0;

  const $ = (id) => document.getElementById(id);

  const cor = {
    ciano: '#38bdf8',
    indigo: '#818cf8',
    teal: '#2dd4bf',
    paleta: ['#38bdf8', '#818cf8', '#2dd4bf', '#f472b6', '#fbbf24', '#a3e635', '#fb7185', '#94a3b8'],
  };

  /* ------------------------------------------------------------------ */
  /* Formatadores                                                       */
  /* ------------------------------------------------------------------ */

  function compacto(v) {
    const abs = Math.abs(v || 0);
    if (abs >= 1e6) return 'R$ ' + fmtDec.format(v / 1e6) + ' mi';
    if (abs >= 1e3) return 'R$ ' + fmtNum.format(Math.round(v / 1e3)) + ' mil';
    return fmtBRL0.format(v || 0);
  }

  const esc = (s) => String(s ?? '')
    .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;').replace(/'/g, '&#39;');

  const paraData = (iso) => {
    const [a, m, d] = iso.split('-').map(Number);
    return new Date(a, m - 1, d);
  };
  const paraISO = (d) =>
    `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
  const somaDias = (d, n) => {
    const c = new Date(d.getTime());
    c.setDate(c.getDate() + n);
    return c;
  };

  /* ------------------------------------------------------------------ */
  /* HTTP                                                               */
  /* ------------------------------------------------------------------ */

  async function get(caminho) {
    const resp = await fetch(`${API}/${caminho}`, { headers: { Accept: 'application/json' } });
    if (!resp.ok) throw new Error(`Falha em ${caminho}: HTTP ${resp.status}`);
    return resp.json();
  }

  function queryString() {
    const p = new URLSearchParams();
    if (estado.inicio) p.set('inicio', estado.inicio);
    if (estado.fim) p.set('fim', estado.fim);
    if (estado.canal) p.set('canal', estado.canal);
    if (estado.categoria) p.set('categoria', estado.categoria);
    if (estado.uf) p.set('uf', estado.uf);
    return p.toString();
  }

  /* ------------------------------------------------------------------ */
  /* Gráficos                                                           */
  /* ------------------------------------------------------------------ */

  let graficos = null;

  function criarGraficos() {
    if (typeof Chart === 'undefined') {
      return;
    }

    Chart.defaults.color = '#8b9bb4';
    Chart.defaults.font.family = getComputedStyle(document.body).fontFamily;
    Chart.defaults.font.size = 12;
    Chart.defaults.borderColor = 'rgba(148, 163, 184, .10)';

    const tt = Chart.defaults.plugins.tooltip;
    tt.backgroundColor = 'rgba(9, 14, 26, .96)';
    tt.borderColor = 'rgba(148, 163, 184, .25)';
    tt.borderWidth = 1;
    tt.padding = 10;
    tt.cornerRadius = 10;
    tt.titleColor = '#e6edf7';
    tt.bodyColor = '#c3cfe0';
    tt.displayColors = true;
    tt.boxWidth = 8;
    tt.boxHeight = 8;
    tt.usePointStyle = true;

    Chart.defaults.plugins.legend.labels.usePointStyle = true;
    Chart.defaults.plugins.legend.labels.boxWidth = 8;
    Chart.defaults.plugins.legend.labels.boxHeight = 8;
    Chart.defaults.plugins.legend.labels.padding = 16;

    const fundoReceita = (ctx) => {
      const { chart } = ctx;
      if (!chart.chartArea) return 'rgba(56, 189, 248, .10)';
      const g = chart.ctx.createLinearGradient(0, chart.chartArea.top, 0, chart.chartArea.bottom);
      g.addColorStop(0, 'rgba(56, 189, 248, .30)');
      g.addColorStop(1, 'rgba(56, 189, 248, 0)');
      return g;
    };

    const serie = new Chart($('grafico-serie'), {
      type: 'line',
      data: {
        labels: [],
        datasets: [
          {
            label: 'Receita',
            data: [],
            borderColor: cor.ciano,
            borderWidth: 2.2,
            backgroundColor: fundoReceita,
            fill: true,
            tension: 0.34,
            pointRadius: 0,
            pointHoverRadius: 4,
            pointHoverBackgroundColor: cor.ciano,
          },
          {
            label: 'Meta',
            data: [],
            borderColor: cor.indigo,
            borderWidth: 1.6,
            borderDash: [6, 6],
            tension: 0.34,
            pointRadius: 0,
            fill: false,
          },
        ],
      },
      options: {
        maintainAspectRatio: false,
        interaction: { mode: 'index', intersect: false },
        plugins: {
          legend: {
            position: 'top',
            align: 'end',
            labels: { filter: (item, data) => !data.datasets[item.datasetIndex].hidden },
          },
          tooltip: {
            callbacks: {
              label: (c) => `${c.dataset.label}: ${fmtBRL0.format(c.parsed.y ?? 0)}`,
            },
          },
        },
        scales: {
          x: { grid: { display: false }, ticks: { maxRotation: 0, autoSkipPadding: 14 } },
          y: {
            beginAtZero: true,
            grid: { color: 'rgba(148, 163, 184, .07)' },
            ticks: { callback: (v) => compacto(v), maxTicksLimit: 6 },
          },
        },
      },
    });

    const canal = new Chart($('grafico-canal'), {
      type: 'doughnut',
      data: {
        labels: [],
        datasets: [{
          data: [],
          backgroundColor: cor.paleta,
          borderColor: '#0d1526',
          borderWidth: 3,
          hoverOffset: 6,
        }],
      },
      options: {
        maintainAspectRatio: false,
        cutout: '65%',
        plugins: {
          legend: { position: 'bottom', labels: { padding: 14 } },
          tooltip: {
            callbacks: {
              label: (c) => {
                const total = c.dataset.data.reduce((s, v) => s + v, 0) || 1;
                return `${c.label}: ${fmtBRL0.format(c.parsed)} (${fmtDec.format(100 * c.parsed / total)}%)`;
              },
            },
          },
        },
      },
    });

    const produtos = new Chart($('grafico-produtos'), {
      type: 'bar',
      data: {
        labels: [],
        datasets: [{
          data: [],
          backgroundColor: 'rgba(56, 189, 248, .55)',
          hoverBackgroundColor: 'rgba(56, 189, 248, .9)',
          borderRadius: 6,
          maxBarThickness: 15,
        }],
      },
      options: {
        indexAxis: 'y',
        maintainAspectRatio: false,
        plugins: {
          legend: { display: false },
          tooltip: {
            callbacks: {
              label: (c) => `${fmtBRL0.format(c.parsed.x)} · ${fmtDec.format(100 * (c.raw / c.dataset.data.reduce((s, v) => s + v, 0)))}% do top 10`,
            },
          },
        },
        scales: {
          x: {
            grid: { color: 'rgba(148, 163, 184, .07)' },
            ticks: { callback: (v) => compacto(v), maxTicksLimit: 5 },
          },
          y: { grid: { display: false }, ticks: { font: { size: 11 } } },
        },
      },
    });

    const categorias = new Chart($('grafico-categorias'), {
      type: 'bar',
      data: {
        labels: [],
        datasets: [{
          data: [],
          backgroundColor: cor.paleta.slice(0, 6).map((c) => c + 'cc'),
          hoverBackgroundColor: cor.paleta.slice(0, 6),
          borderRadius: 6,
          maxBarThickness: 18,
        }],
      },
      options: {
        indexAxis: 'y',
        maintainAspectRatio: false,
        plugins: {
          legend: { display: false },
          tooltip: {
            callbacks: { label: (c) => fmtBRL0.format(c.parsed.x) },
          },
        },
        scales: {
          x: {
            grid: { color: 'rgba(148, 163, 184, .07)' },
            ticks: { callback: (v) => compacto(v), maxTicksLimit: 5 },
          },
          y: { grid: { display: false }, ticks: { font: { size: 11 } } },
        },
      },
    });

    graficos = { serie, canal, produtos, categorias };
  }

  /* ------------------------------------------------------------------ */
  /* Render                                                             */
  /* ------------------------------------------------------------------ */

  function delta(id, valor, sufixo = '%') {
    const el = $(id);
    if (valor === null || valor === undefined) {
      el.textContent = '—';
      el.className = 'delta neutro';
      return;
    }

    const sinal = valor > 0 ? '▲' : valor < 0 ? '▼' : '•';
    el.textContent = `${sinal} ${fmtDec.format(Math.abs(valor))}${sufixo}`;
    el.className = 'delta ' + (valor > 0.05 ? 'pos' : valor < -0.05 ? 'neg' : 'neutro');
  }

  function renderKpis(dados) {
    const a = dados.atual;
    const v = dados.variacao || {};

    $('kpi-receita').textContent = fmtBRL0.format(a.receita);
    $('kpi-lucro').textContent = fmtBRL0.format(a.lucro);
    $('kpi-pedidos').textContent = fmtNum.format(a.pedidos);
    $('kpi-ticket').textContent = fmtBRL.format(a.ticket_medio);
    $('kpi-clientes').textContent = fmtNum.format(a.clientes);

    delta('delta-receita', v.receita);
    delta('delta-lucro', v.lucro);
    delta('delta-pedidos', v.pedidos);
    delta('delta-ticket', v.ticket_medio);
    delta('delta-clientes', v.clientes);

    $('nota-margem').textContent = `margem ${fmtDec.format(a.margem_pct)}%` +
      (v.margem_pp !== undefined && v.margem_pp !== null ? ` (${v.margem_pp >= 0 ? '+' : ''}${fmtDec.format(v.margem_pp)} p.p.)` : '');
    $('nota-itens').textContent = `${fmtDec.format(a.itens_por_pedido)} itens/pedido`;

    const meta = $('kpi-meta');
    const barra = $('barra-meta');
    const nota = $('nota-meta');

    if (a.pct_meta === null) {
      meta.textContent = '—';
      barra.style.width = '0%';
      nota.textContent = dados.meta_aplicavel === false
        ? 'Meta não se aplica a este filtro'
        : 'Meta não definida para o filtro';
    } else {
      meta.textContent = `${fmtDec.format(a.pct_meta)}%`;
      barra.style.width = `${Math.min(100, a.pct_meta)}%`;
      const falta = a.meta - a.receita;
      nota.innerHTML = `Meta ${compacto(a.meta)} · ` +
        (falta > 0
          ? `<span class="delta neg">faltam ${compacto(falta)}</span>`
          : `<span class="delta pos">${compacto(-falta)} acima</span>`);
    }
  }

  function renderSerie(dados) {
    if (!graficos) return;
    const serie = dados.serie || [];
    const raio = serie.length <= 2 ? 4 : 0;

    graficos.serie.data.labels = serie.map((l) => l.label);
    graficos.serie.data.datasets[0].data = serie.map((l) => l.receita);
    graficos.serie.data.datasets[0].pointRadius = raio;
    graficos.serie.data.datasets[1].data = serie.map((l) => l.meta);
    graficos.serie.data.datasets[1].pointRadius = raio;
    graficos.serie.data.datasets[1].hidden = serie.every((l) => l.meta === null);
    graficos.serie.update();
  }

  function renderCanais(dados) {
    if (!graficos) return;
    const linhas = dados.linhas || [];
    graficos.canal.data.labels = linhas.map((l) => l.rotulo);
    graficos.canal.data.datasets[0].data = linhas.map((l) => l.receita);
    graficos.canal.data.datasets[0].backgroundColor = cor.paleta.slice(0, Math.max(linhas.length, 1));
    graficos.canal.update();
  }

  function renderProdutos(dados) {
    if (!graficos) return;
    const linhas = dados.linhas || [];
    graficos.produtos.data.labels = linhas.map((l) =>
      l.rotulo.length > 27 ? l.rotulo.slice(0, 26) + '…' : l.rotulo);
    graficos.produtos.data.datasets[0].data = linhas.map((l) => l.receita);
    graficos.produtos.update();
  }

  function renderCategorias(dados) {
    if (!graficos) return;
    const linhas = dados.linhas || [];
    graficos.categorias.data.labels = linhas.map((l) => l.rotulo);
    graficos.categorias.data.datasets[0].data = linhas.map((l) => l.receita);
    graficos.categorias.update();
  }

  function renderUf(dados) {
    const alvo = $('tabela-uf');
    const linhas = (dados.linhas || []).slice(0, 8);
    const maior = Math.max(...linhas.map((l) => l.receita), 1);

    alvo.innerHTML = linhas.map((l) => `
      <div class="linha-uf" title="${esc(l.rotulo)} · ${fmtBRL.format(l.receita)}">
        <span class="uf-sigla">${esc(l.rotulo)}</span>
        <span class="uf-barra"><i style="width:${Math.max(4, 100 * l.receita / maior)}%"></i></span>
        <span class="uf-valor">${compacto(l.receita)}</span>
      </div>`).join('');
  }

  function renderInsights(kpis, canais, categorias, serie) {
    const a = kpis.atual;
    const v = kpis.variacao || {};
    const itens = [];

    if (v.receita !== null && v.receita !== undefined) {
      itens.push({
        classe: v.receita >= 0 ? 'pos' : 'neg',
        html: `A receita líquida ficou em <b>${fmtBRL0.format(a.receita)}</b>, ` +
          (v.receita >= 0 ? 'crescimento de ' : 'queda de ') +
          `<b>${fmtDec.format(Math.abs(v.receita))}%</b> frente ao período anterior.`,
      });
    } else {
      itens.push({
        classe: '',
        html: `Receita líquida de <b>${fmtBRL0.format(a.receita)}</b> em ${fmtNum.format(a.pedidos)} pedidos no período selecionado.`,
      });
    }

    if (a.pct_meta !== null) {
      const bateu = a.pct_meta >= 100;
      itens.push({
        classe: bateu ? 'pos' : 'neg',
        html: bateu
          ? `Meta superada: <b>${fmtDec.format(a.pct_meta)}%</b> do alvo de ${compacto(a.meta)}.`
          : `Meta em <b>${fmtDec.format(a.pct_meta)}%</b>; faltaram <b>${compacto(a.meta - a.receita)}</b> para o alvo de ${compacto(a.meta)}.`,
      });
    }

    const canalTop = (canais.linhas || [])[0];
    if (canalTop) {
      itens.push({
        classe: '',
        html: `<b>${esc(canalTop.rotulo)}</b> lidera o faturamento com <b>${fmtDec.format(canalTop.participacao_pct)}%</b> da receita (${compacto(canalTop.receita)}).`,
      });
    }

    const catMargem = [...(categorias.linhas || [])].sort((x, y) => y.margem_pct - x.margem_pct)[0];
    if (catMargem) {
      itens.push({
        classe: 'pos',
        html: `<b>${esc(catMargem.rotulo)}</b> concentra a maior margem do período: <b>${fmtDec.format(catMargem.margem_pct)}%</b> contra margem geral de ${fmtDec.format(a.margem_pct)}%.`,
      });
    }

    const melhorMes = [...(serie.serie || [])].sort((x, y) => y.receita - x.receita)[0];
    if (melhorMes) {
      itens.push({
        classe: '',
        html: `${esc(melhorMes.label)} foi o mês de maior receita (<b>${compacto(melhorMes.receita)}</b>)` +
          (melhorMes.pct_meta !== null && melhorMes.pct_meta !== undefined
            ? `, com ${fmtDec.format(melhorMes.pct_meta)}% da meta.`
            : '.'),
      });
    }

    if (v.ticket_medio !== null && v.ticket_medio !== undefined) {
      itens.push({
        classe: v.ticket_medio >= 0 ? 'pos' : 'neg',
        html: `Ticket médio de <b>${fmtBRL.format(a.ticket_medio)}</b> ` +
          (v.ticket_medio >= 0 ? 'subiu ' : 'caiu ') +
          `<b>${fmtDec.format(Math.abs(v.ticket_medio))}%</b> com ${fmtDec.format(a.itens_por_pedido)} itens por pedido.`,
      });
    }

    $('lista-insights').innerHTML = itens.slice(0, 6)
      .map((i) => `<li class="${i.classe}">${i.html}</li>`).join('');
  }

  /* ------------------------------------------------------------------ */
  /* Carga                                                              */
  /* ------------------------------------------------------------------ */

  async function carregar() {
    const meu = ++seq;
    const app = $('app');
    app.classList.add('carregando');

    try {
      const qs = queryString();
      const [kpis, serie, canais, produtos, categorias, ufs] = await Promise.all([
        get(`kpis.php?${qs}`),
        get(`serie_mensal.php?${qs}`),
        get(`rankings.php?tipo=canal&limite=4&${qs}`),
        get(`rankings.php?tipo=produto&limite=10&${qs}`),
        get(`rankings.php?tipo=categoria&limite=6&${qs}`),
        get(`rankings.php?tipo=uf&limite=8&${qs}`),
      ]);

      if (meu !== seq) return;

      renderKpis(kpis);
      renderSerie(serie);
      renderCanais(canais);
      renderProdutos(produtos);
      renderCategorias(categorias);
      renderUf(ufs);
      renderInsights(kpis, canais, categorias, serie);
    } catch (erro) {
      console.error(erro);
      alerta('Não foi possível carregar os dados. Verifique se o PHP e o MySQL estão rodando (XAMPP) e se a API respondeu.');
    } finally {
      if (meu === seq) app.classList.remove('carregando');
    }
  }

  function alerta(mensagem) {
    if (document.querySelector('.alerta')) return;
    const div = document.createElement('div');
    div.className = 'alerta';
    div.textContent = mensagem;
    $('app').prepend(div);
  }

  /* ------------------------------------------------------------------ */
  /* Filtros                                                            */
  /* ------------------------------------------------------------------ */

  const PRESETS = [
    { id: '30', rotulo: '30 dias', faixa: (max) => [somaDias(max, -29), max] },
    { id: '90', rotulo: '90 dias', faixa: (max) => [somaDias(max, -89), max] },
    { id: 'ano', rotulo: 'Este ano', faixa: (max) => [new Date(max.getFullYear(), 0, 1), max] },
    { id: '2025', rotulo: '2025', faixa: () => [new Date(2025, 0, 1), new Date(2025, 11, 31)] },
    { id: 'tudo', rotulo: 'Tudo', faixa: () => [null, null] },
  ];

  function montarPresets() {
    const alvo = $('presets');
    alvo.innerHTML = PRESETS
      .map((p) => `<button type="button" data-preset="${p.id}">${p.rotulo}</button>`)
      .join('');

    alvo.addEventListener('click', (ev) => {
      const btn = ev.target.closest('button[data-preset]');
      if (!btn) return;
      aplicarPreset(btn.dataset.preset);
      carregar();
    });
  }

  function aplicarPreset(id) {
    const preset = PRESETS.find((p) => p.id === id);
    if (!preset) return;

    const max = estado.dataMax ? paraData(estado.dataMax) : new Date();
    const [de, ate] = preset.faixa(max);

    estado.preset = id;
    estado.inicio = de ? paraISO(de) : null;
    estado.fim = ate ? paraISO(ate) : null;

    $('inicio').value = estado.inicio || '';
    $('fim').value = estado.fim || '';

    document.querySelectorAll('#presets button')
      .forEach((b) => b.classList.toggle('ativo', b.dataset.preset === id));
  }

  function ligarEventos() {
    const limparPreset = () => {
      estado.preset = null;
      document.querySelectorAll('#presets button').forEach((b) => b.classList.remove('ativo'));
    };

    const lerDatas = () => {
      let de = $('inicio').value || null;
      let ate = $('fim').value || null;
      if (de && ate && de > ate) [de, ate] = [ate, de];
      estado.inicio = de;
      estado.fim = ate;
      $('inicio').value = de || '';
      $('fim').value = ate || '';
    };

    let timer = null;
    const agendar = () => {
      clearTimeout(timer);
      timer = setTimeout(carregar, 250);
    };

    $('inicio').addEventListener('change', () => { limparPreset(); lerDatas(); agendar(); });
    $('fim').addEventListener('change', () => { limparPreset(); lerDatas(); agendar(); });

    ['canal', 'categoria', 'uf'].forEach((campo) => {
      $(campo).addEventListener('change', (ev) => {
        estado[campo] = ev.target.value;
        agendar();
      });
    });

    $('limpar').addEventListener('click', () => {
      $('canal').value = '';
      $('categoria').value = '';
      $('uf').value = '';
      estado.canal = estado.categoria = estado.uf = '';
      aplicarPreset('ano');
      carregar();
    });
  }

  function preencherSelects(dims) {
    const canal = $('canal');
    dims.canais.forEach((c) => canal.add(new Option(c, c)));

    const categoria = $('categoria');
    dims.categorias.forEach((c) => categoria.add(new Option(c, c)));

    const uf = $('uf');
    dims.ufs.forEach((u) => uf.add(new Option(`${u.uf} · ${u.regiao}`, u.uf)));

    if (dims.periodo.inicio) $('inicio').min = dims.periodo.inicio;
    if (dims.periodo.fim) $('fim').max = dims.periodo.fim;
  }

  /* ------------------------------------------------------------------ */
  /* Inicialização                                                      */
  /* ------------------------------------------------------------------ */

  (async function iniciar() {
    try {
      const dims = await get('dimensoes.php');
      estado.dataMax = dims.periodo.fim || paraISO(new Date());
      preencherSelects(dims);
      montarPresets();
      aplicarPreset('ano');
      ligarEventos();
      criarGraficos();
      await carregar();
    } catch (erro) {
      console.error(erro);
      alerta('Não foi possível conectar à API. Inicie o PHP/MySQL (XAMPP) e recarregue a página.');
    }
  })();
})();
