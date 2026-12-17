<script>
  // Le votazioni degli studenti. Finché una votazione è aperta si vede quanto manca e si va a votare;
  // quando si chiude (da sola, alla data stabilita) compaiono i risultati.
  import { onMount } from 'svelte';
  import Schizzo from '../componenti/Schizzo.svelte';
  import Classifica from './Classifica.svelte';
  import BarraMatita from './BarraMatita.svelte';
  import { votazioni } from '../sito/contenuti.js';
  import { stato as statoFelpe } from '../felpe/api.js';

  // Per ogni votazione: { fase: carico | aperta | risultati | chiusa | errore, ... }
  let schede = $state(votazioni.map((v) => ({ ...v, fase: 'carico' })));
  let adesso = $state(Date.now());

  async function carica(i) {
    const v = schede[i];
    v.fase = 'carico';
    try {
      if (v.tipo !== 'felpe') throw new Error('tipo sconosciuto');
      let dispositivo = null;
      try { dispositivo = localStorage.getItem('felpe-dispositivo'); } catch {}
      const s = await statoFelpe(dispositivo, null);
      v.grafiche = s.grafiche ?? [];
      v.chiusuraVera = s.chiusura ?? v.chiusura;
      v.mioVoto = s.mio_voto;
      v.risultati = s.risultati;
      v.fase = s.aperta ? 'aperta' : s.risultati ? 'risultati' : 'chiusa';
    } catch (e) {
      v.errore = e.message || 'Qualcosa è andato storto.';
      v.fase = 'errore';
    }
  }

  onMount(() => {
    schede.forEach((_, i) => carica(i));
    const t = setInterval(() => {
      adesso = Date.now();
      // Alla scadenza ricarica: la votazione si è appena chiusa e arrivano i risultati.
      schede.forEach((v, i) => {
        if (v.fase === 'aperta' && v.chiusuraVera && new Date(v.chiusuraVera).getTime() <= adesso) carica(i);
      });
    }, 1000);
    return () => clearInterval(t);
  });

  // "fine del 7 gennaio" se si chiude a mezzanotte, altrimenti giorno e ora.
  function quando(iso) {
    const d = new Date(iso);
    const it = (x, o) => x.toLocaleString('it-IT', { timeZone: 'Europe/Rome', ...o });
    if (it(d, { hour: '2-digit', minute: '2-digit' }) === '00:00') {
      return { breve: it(new Date(d.getTime() - 60000), { day: 'numeric', month: 'long' }), ora: 'compreso' };
    }
    return { breve: it(d, { day: 'numeric', month: 'long' }), ora: 'alle ' + it(d, { hour: '2-digit', minute: '2-digit' }) };
  }

  function mancano(iso) {
    const ms = Math.max(0, new Date(iso).getTime() - adesso);
    const g = Math.floor(ms / 86400000);
    const o = Math.floor((ms % 86400000) / 3600000);
    const m = Math.floor((ms % 3600000) / 60000);
    const s = Math.floor((ms % 60000) / 1000);
    return { g, o, m, s };
  }
  const due = (n) => String(n).padStart(2, '0');

  const nomeDi = (v, codice) => v.grafiche?.find((g) => g.codice === codice)?.nome ?? codice;
  const vincitore = (v) => {
    const g = [...(v.risultati?.grafiche ?? [])].sort((a, b) => b.voti - a.voti);
    return g[0]?.voti ? g[0] : null;
  };
</script>

<div class="pagina">
  <header class="testa">
    <a class="marchio" href="../" aria-label="Studenti Torricelli, torna al sito">
      <svg viewBox="0 0 64 64" width="26" height="26" aria-hidden="true">
        <rect width="64" height="64" rx="14" class="marchio-fondo" />
        <path d="M18 20h28M32 20v26" class="marchio-t" />
      </svg>
      <span>Studenti Torricelli</span>
    </a>
    <a class="btn btn-secondario btn-s" href="../">
      <svg class="freccia indietro" viewBox="0 0 16 16" aria-hidden="true"><path d="M13 8H3M7 4L3 8l4 4" /></svg>
      Sito
    </a>
  </header>

  <section class="intro">
    <div class="doodle" aria-hidden="true">
      <span class="d atomo"><Schizzo nome="atomo" ritardo={300} /></span>
      <span class="d beuta"><Schizzo nome="beuta" ritardo={700} /></span>
      <span class="d compasso"><Schizzo nome="compasso" ritardo={1000} /></span>
      <span class="formula">p = ρgh</span>
    </div>
    <p class="occhiello"><span class="pallino"></span> Votazioni degli studenti</p>
    <h1>
      Qui si decide <span class="segnato">insieme<Schizzo nome="sottolinea" class="sotto-segno" ritardo={500} durata={700} spessore={2.4} /></span>.
    </h1>
    <p class="lead attenuato">
      Le votazioni aperte dai rappresentanti. Si vota dal telefono, un voto a testa. I risultati compaiono qui appena la
      votazione si chiude.
    </p>
  </section>

  {#each schede as v, i (v.id)}
    {@const fine = quando(v.chiusuraVera ?? v.chiusura)}
    <article class="carta votazione" aria-labelledby="titolo-{v.id}">
      <div class="testa-votazione">
        <p class="occhiello piccolo">
          {#if v.fase === 'aperta'}
            <span class="pallino vivo"></span> {v.titolo} · aperta
          {:else if v.fase === 'risultati'}
            <span class="pallino"></span> {v.titolo} · risultati finali
          {:else}
            <span class="pallino spento"></span> {v.titolo}
          {/if}
        </p>
        {#if v.fase === 'risultati' && vincitore(v)}
          <h2 id="titolo-{v.id}">Ha vinto <span class="segnato rosso">{vincitore(v).nome}<Schizzo nome="sottolinea" class="sotto-segno" ritardo={1300} durata={700} spessore={2.2} /></span></h2>
          <p class="attenuato"><strong class="grosso">{v.risultati.totale}</strong> voti in tutto. {v.testoRisultati ?? ''}</p>
        {:else}
          <h2 id="titolo-{v.id}">{v.domanda}</h2>
          <p class="attenuato">{v.testo}</p>
        {/if}
      </div>

      {#if v.fase === 'carico'}
        <div class="segnaposto" aria-busy="true">
          {#each [0.8, 0.6, 0.45] as q, k (k)}<div class="riga-finta"><span class="tessera-finta"></span><BarraMatita quota={q} seme={k + 9} ritardo={k * 120} /></div>{/each}
        </div>
      {:else if v.fase === 'errore'}
        <p class="attenuato">{v.errore}</p>
        <button class="btn btn-secondario" onclick={() => carica(i)}>Riprova</button>
      {:else if v.fase === 'aperta'}
        {@const t = mancano(v.chiusuraVera)}
        <div class="conto" aria-label="Si vota fino al {fine.breve} {fine.ora}">
          <span class="etichetta-conto">si vota fino al <strong>{fine.breve}</strong> {fine.ora} · mancano</span>
          <div class="cifre" aria-hidden="true">
            <span><b>{t.g}</b><small>{t.g === 1 ? 'giorno' : 'giorni'}</small></span>
            <span><b>{due(t.o)}</b><small>ore</small></span>
            <span><b>{due(t.m)}</b><small>min</small></span>
            <span><b class="secondi">{due(t.s)}</b><small>sec</small></span>
          </div>
        </div>

        <div class="nascosti">
          <ul class="anteprima" aria-label="Le grafiche in gara">
            {#each v.grafiche as g, k (g.codice)}
              <li style:--k={k}>
                <img src="../felpe/grafiche/{g.codice}-320.webp" alt="" loading="lazy" decoding="async" />
                <span>{g.nome}</span>
              </li>
            {/each}
          </ul>
          <div class="sigillo">
            <span class="lucchetto"><Schizzo nome="lucchetto" ritardo={400} /></span>
            <p><strong>Risultati segreti fino alla chiusura.</strong> Il {fine.breve} compaiono qui, con la classifica completa.</p>
          </div>
        </div>

        <div class="azioni">
          {#if v.mioVoto}
            <p class="votato"><Schizzo nome="spunta" class="spunta" spessore={2.4} /> Hai già votato <strong>{nomeDi(v, v.mioVoto.grafica)}</strong>.</p>
            <a class="btn btn-secondario btn-pieno-telefono" href={v.href}>Rivedi le grafiche</a>
          {:else}
            <a class="btn btn-primario btn-pieno-telefono" href={v.href}>
              Vai a votare
              <svg class="freccia" viewBox="0 0 16 16" aria-hidden="true"><path d="M3 8h10M9 4l4 4-4 4" /></svg>
            </a>
          {/if}
        </div>
      {:else if v.fase === 'risultati'}
        <Classifica conteggi={v.risultati} />
        <p class="piede-votazione">chiusa il {fine.breve} · {v.risultati.totale} voti, uno a testa</p>
      {:else}
        <p class="attenuato">La votazione è chiusa. I risultati arrivano presto.</p>
      {/if}
    </article>
  {/each}

  <footer class="piede">
    <a href="../"><b>studentitorricelli.org</b></a>
    <a href="../privacy.html">Privacy</a>
  </footer>
</div>

<style>
  .pagina {
    max-width: 760px;
    margin: 0 auto;
    padding: calc(var(--s-4) + env(safe-area-inset-top)) var(--s-4) calc(var(--s-7) + env(safe-area-inset-bottom));
  }
  .testa { display: flex; align-items: center; justify-content: space-between; gap: var(--s-3); min-height: 44px; }
  .marchio { display: inline-flex; align-items: center; gap: 10px; color: var(--testo); text-decoration: none; font-family: var(--serif); font-weight: 600; font-size: 17px; }
  .marchio-fondo { fill: var(--testo); }
  .marchio-t { fill: none; stroke: var(--bg); stroke-width: 7; stroke-linecap: round; }
  .freccia.indietro { transition: transform var(--m-out) var(--ease); }
  .btn:hover .freccia.indietro { transform: translateX(-2px); }

  /* ── Intro con i disegnini ── */
  .intro { position: relative; padding: var(--s-7) 0 var(--s-6); }
  .doodle { position: absolute; inset: 0; pointer-events: none; color: var(--testo); }
  .d { position: absolute; display: block; }
  .d :global(svg) { width: 100%; height: auto; }
  .atomo { right: 0; top: 18px; width: 92px; animation: gira 40s linear infinite; }
  .beuta { right: 92px; top: 104px; width: 58px; transform: rotate(10deg); }
  .compasso { right: 140px; top: 8px; width: 48px; transform: rotate(-14deg); }
  .formula { position: absolute; right: 66px; top: 4px; font-family: var(--mono); color: var(--testo-3); font-size: 14px; transform: rotate(-6deg); }
  @keyframes gira { to { rotate: 360deg; } }

  .occhiello { display: flex; gap: 10px; align-items: center; margin: 0; font-family: var(--mono); font-size: 13px; letter-spacing: 0.08em; text-transform: uppercase; color: var(--testo-2); }
  .occhiello.piccolo { font-size: 12px; }
  .pallino { width: 8px; height: 8px; border-radius: 50%; background: var(--rosso); box-shadow: 0 0 0 4px color-mix(in oklab, var(--rosso) 18%, transparent); flex: none; }
  .pallino.vivo { animation: pulsa 1.8s ease-in-out infinite; }
  .pallino.spento { background: var(--testo-3); box-shadow: none; }
  @keyframes pulsa { 50% { box-shadow: 0 0 0 8px color-mix(in oklab, var(--rosso) 0%, transparent); } }

  h1 { font-size: var(--t-h1); line-height: 1; letter-spacing: -0.025em; margin: var(--s-4) 0 0; max-width: 11ch; position: relative; }
  .segnato { position: relative; display: inline-block; }
  .segnato :global(.sotto-segno) { position: absolute; left: -4px; right: -4px; bottom: -0.2em; width: calc(100% + 8px); height: 0.28em; color: var(--rosso); }
  .lead { font-size: var(--t-lead); max-width: 34ch; margin: var(--s-5) 0 0; position: relative; }

  /* ── Scheda della votazione ── */
  .votazione { display: grid; gap: var(--s-5); padding: var(--s-6) var(--s-5); animation: sale 700ms var(--ease-entra) both 150ms; }
  @keyframes sale { from { opacity: 0; transform: translateY(16px); } }
  .testa-votazione { display: grid; gap: var(--s-3); }
  h2 { margin: 0; font-size: var(--t-h2); line-height: 1.05; letter-spacing: -0.02em; }
  .segnato.rosso { color: var(--testo); }
  .testa-votazione p { margin: 0; }
  .grosso { font-family: var(--serif); font-size: 24px; color: var(--testo); }

  .conto { display: grid; gap: var(--s-3); }
  .etichetta-conto { font-family: var(--mono); font-size: 13px; color: var(--testo-2); }
  .etichetta-conto strong { color: var(--testo); font-weight: 500; }
  .cifre { display: grid; grid-template-columns: repeat(4, 1fr); gap: var(--s-2); }
  .cifre span { display: grid; justify-items: center; padding: var(--s-3) 0 var(--s-2); border-radius: var(--raggio); background: var(--superficie-2); }
  .cifre b { font-family: var(--serif); font-weight: 600; font-size: clamp(28px, 3vw + 18px, 40px); line-height: 1; font-variant-numeric: tabular-nums; }
  .cifre .secondi { color: var(--rosso); }
  .cifre small { font-family: var(--mono); font-size: 11px; color: var(--testo-2); margin-top: 4px; }

  .nascosti { position: relative; border: 1.5px dashed var(--linea-forte); border-radius: var(--raggio-l); padding: var(--s-4); overflow: hidden; }
  .anteprima { list-style: none; margin: 0; padding: 0; display: grid; grid-template-columns: repeat(3, 1fr); gap: var(--s-3); }
  .anteprima li { display: grid; gap: 6px; justify-items: center; text-align: center; font-size: 12px; color: var(--testo-2); animation: sale 600ms var(--ease-entra) both; animation-delay: calc(300ms + var(--k) * 70ms); }
  .anteprima img { width: 100%; aspect-ratio: 1; object-fit: contain; padding: 8%; box-sizing: border-box; background: #eeeeea; border-radius: 14px; transition: transform 300ms var(--ease); }
  .anteprima li:hover img { transform: rotate(-2deg) scale(1.03); }
  .sigillo { display: flex; gap: var(--s-3); align-items: center; margin-top: var(--s-4); padding-top: var(--s-4); border-top: 1.5px dashed var(--linea); }
  .sigillo p { margin: 0; font-size: var(--t-small); color: var(--testo-2); }
  .sigillo strong { color: var(--testo); }
  .lucchetto { width: 40px; flex: none; color: var(--rosso); }
  .lucchetto :global(svg) { width: 100%; height: auto; }

  .azioni { display: flex; flex-wrap: wrap; gap: var(--s-3); align-items: center; }
  .votato { display: flex; align-items: center; gap: var(--s-2); margin: 0; flex: 1 1 100%; }
  .votato :global(.spunta) { width: 26px; height: 26px; color: var(--ok); flex: none; }

  .segnaposto { display: grid; gap: var(--s-4); opacity: 0.45; }
  .riga-finta { display: grid; grid-template-columns: 64px 1fr; gap: var(--s-4); align-items: center; }
  .tessera-finta { width: 64px; height: 66px; border-radius: 14px; background: var(--superficie-2); }

  .piede-votazione { margin: 0; padding-top: var(--s-4); border-top: 1.5px dashed var(--linea-forte); font-family: var(--mono); font-size: 13px; color: var(--testo-2); }

  .piede { display: flex; justify-content: space-between; margin-top: var(--s-6); font-family: var(--mono); font-size: 13px; }
  .piede a { color: var(--testo-2); text-decoration: none; }
  .piede b { font-family: var(--serif); color: var(--testo); font-weight: 600; }

  @media (min-width: 720px) {
    .pagina { padding-top: var(--s-5); }
    .votazione { padding: var(--s-7) var(--s-7); }
    .anteprima { grid-template-columns: repeat(6, 1fr); }
    .atomo { width: 130px; }
    .beuta { right: 150px; top: 130px; width: 70px; }
    .compasso { right: 220px; top: 20px; width: 56px; }
    .formula { right: 120px; top: 10px; }
  }
  @media (max-width: 420px) {
    .compasso, .formula { display: none; }
    .atomo { width: 76px; top: 30px; }
    .beuta { right: 0; top: 140px; width: 46px; }
  }
  @media (prefers-reduced-motion: reduce) {
    .atomo, .pallino.vivo, .votazione, .anteprima li { animation: none; }
  }
</style>
