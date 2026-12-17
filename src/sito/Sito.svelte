<script>
  // Il sito dei rappresentanti degli studenti: una pagina sola.
  import Schizzo from '../componenti/Schizzo.svelte';
  import { appare, siAccende, conta, segue } from '../lib/azioni.js';
  import AvvisoVotazione from './AvvisoVotazione.svelte';
  import { contatti, attivita, numeri, formule, prossimaAssemblea, felpa, votazioni } from './contenuti.js';

  // Dopo la chiusura della votazione i pulsanti della felpa portano ai risultati.
  const felpaChiusa = !!votazioni?.[0] && Date.now() >= new Date(votazioni[0].chiusura).getTime();
  const vaiFelpa = felpaChiusa
    ? { href: './votazioni/', breve: 'Risultati felpa', lungo: 'Guarda chi ha vinto', titolo: 'Ecco i risultati', vai: 'Risultati' }
    : { href: felpa?.href, breve: 'Vota la felpa', lungo: 'Vota la tua preferita', titolo: 'Vota la grafica', vai: 'Vota ora' };

  // L'assemblea resta in evidenza fino alla fine del suo giorno.
  const assemblea = (() => {
    if (!prossimaAssemblea?.data) return null;
    const giorno = new Date(prossimaAssemblea.data + 'T23:59:59');
    if (Number.isNaN(giorno.getTime()) || giorno < new Date()) return null;
    const fmt = (o) => giorno.toLocaleDateString('it-IT', o);
    const oggi = new Date();
    const mancano = Math.round((new Date(prossimaAssemblea.data + 'T00:00:00') - new Date(oggi.getFullYear(), oggi.getMonth(), oggi.getDate())) / 86400000);
    return {
      giorno: fmt({ day: 'numeric' }),
      mese: fmt({ month: 'short' }).replace('.', ''),
      esteso: fmt({ weekday: 'long', day: 'numeric', month: 'long' }),
      quando: mancano === 0 ? 'oggi' : mancano === 1 ? 'domani' : `tra ${mancano} giorni`,
      nota: prossimaAssemblea.nota,
    };
  })();

  // Pezzi della scena dell'eroe: dove stanno, quanto sono grandi e quanto seguono il puntatore.
  const pezzi = [
    { nome: 'atomo', x: 0, y: 0, w: 44, p: 18, ritardo: 400, gira: true },
    { nome: 'grafico', x: 58, y: 0, w: 36, p: 10, ritardo: 700 },
    { nome: 'molecola', x: 44, y: 32, w: 20, p: 30, ritardo: 1300 },
    { nome: 'beuta', x: 4, y: 48, w: 30, p: 26, ritardo: 900 },
    { nome: 'compasso', x: 70, y: 44, w: 24, p: 14, ritardo: 1100 },
  ];
  const scritte = [
    { testo: 'H₂O', x: 46, y: 4, p: 34, rosso: true },
    { testo: '∫ f(x) dx', x: 38, y: 64, p: 12 },
    { testo: 'E = mc²', x: 40, y: 80, p: 22, rosso: true },
    { testo: 'a² + b² = c²', x: 58, y: 86, p: 20 },
  ];

  const voci = [
    ...(votazioni?.length ? [{ href: './votazioni/', testo: 'Votazioni' }] : []),
    ...(felpa ? [{ href: '#felpa', testo: 'Felpa' }] : []),
    { href: '#cosa', testo: 'Cosa facciamo' },
    { href: '#chi', testo: 'Chi siamo' },
    { href: '#contatti', testo: 'Contatti' },
  ];
</script>

<header class="barra">
  <div class="wrap">
    <a class="logo" href="./" aria-label="Studenti Torricelli, inizio">
      <svg viewBox="0 0 64 64" width="28" height="28" aria-hidden="true">
        <rect width="64" height="64" rx="14" class="logo-fondo" />
        <path d="M18 20h28M32 20v26" class="logo-t" />
      </svg>
      <span>Studenti Torricelli</span>
    </a>
    <nav class="parole" aria-label="Sezioni della pagina">
      <ul>
        {#each voci as v (v.href)}
          <li><a href={v.href}>{v.testo}</a></li>
        {/each}
      </ul>
    </nav>
    <a class="btn btn-primario btn-s spinge azione-barra" href={felpa ? vaiFelpa.href : '#contatti'}>
      {felpa ? vaiFelpa.breve : 'Scrivici'}
      <svg class="freccia" viewBox="0 0 16 16" aria-hidden="true"><path d="M3 8h10M9 4l4 4-4 4" /></svg>
    </a>
  </div>
</header>

<main class="sito">
  <section class="eroe" aria-labelledby="eroe-titolo">
    <div class="parole-eroe">
      <p class="sopra dopo" style="--i: 0">Rappresentanti d'istituto · IIS Evangelista Torricelli</p>
      <h1 id="eroe-titolo">
        <span class="riga-h" style="--i: 0"><span>La scuola la facciamo</span></span>
        <span class="riga-h" style="--i: 1"><span><span class="segnato">anche noi<Schizzo nome="sottolinea" class="sotto-segno" ritardo={900} durata={700} spessore={2.4} /></span>.</span></span>
      </h1>
      <p class="lead dopo" style="--i: 1">
        Siamo i rappresentanti degli studenti. Portiamo le vostre idee al Consiglio d'istituto, organizziamo le assemblee
        e qui mettiamo tutto quello che serve sapere.
      </p>
      <div class="pulsanti dopo" style="--i: 2">
        {#if felpa}
          <a class="btn btn-primario btn-pieno-telefono" href={vaiFelpa.href}>
            {vaiFelpa.breve}
            <svg class="freccia" viewBox="0 0 16 16" aria-hidden="true"><path d="M3 8h10M9 4l4 4-4 4" /></svg>
          </a>
        {/if}
        <a class="btn btn-secondario btn-pieno-telefono" href="#contatti">Scrivici</a>
      </div>
    </div>

    <div class="scena">
      <div class="laboratorio" use:segue aria-hidden="true">
        {#each pezzi as pz, i (pz.nome)}
          <div class="pezzo" class:gira={pz.gira} style="--x: {pz.x}%; --y: {pz.y}%; --w: {pz.w}%; --p: {pz.p}px; --i: {i}">
            <div class="fluttua"><Schizzo nome={pz.nome} ritardo={pz.ritardo} /></div>
          </div>
        {/each}
        {#each scritte as sc, i (sc.testo)}
          <span class="scritta" class:rosso={sc.rosso} style="--x: {sc.x}%; --y: {sc.y}%; --p: {sc.p}px; --i: {i + 2}">{sc.testo}</span>
        {/each}
      </div>
      <div class="bacheca">
        {#if assemblea}
          <a class="pannello carta assemblea" href="#contatti" aria-label="Prossima assemblea: {assemblea.esteso}">
            <span class="foglio-calendario" aria-hidden="true">
              <span class="mese">{assemblea.mese}</span>
              <span class="giorno">{assemblea.giorno}</span>
            </span>
            <span class="assemblea-testo">
              <span class="pannello-testa">
                <span class="etichetta">Prossima assemblea</span>
                <span class="badge badge-in_revisione">{assemblea.quando}</span>
              </span>
              <span class="pannello-titolo">{assemblea.esteso.replace(/^./, (l) => l.toUpperCase())}</span>
              {#if assemblea.nota}<span class="pannello-testo">{assemblea.nota}</span>{/if}
            </span>
          </a>
        {/if}
        {#if felpa}
          <a class="pannello carta felpa-pannello" href={vaiFelpa.href}>
            <span class="felpa-mini" aria-hidden="true">
              <img src="./felpe/mockup/sirena-bianco-retro.webp" alt="" class="m1" />
              <img src="./felpe/mockup/atlante-astronave-nero-retro.webp" alt="" class="m2" />
            </span>
            <span class="assemblea-testo">
              <span class="pannello-testa">
                <span class="etichetta">Felpa d’istituto</span>
                {#if felpa.aperta && !felpaChiusa}<span class="badge badge-approvata">Votazione aperta</span>{:else if felpaChiusa}<span class="badge badge-in_revisione">Votazione chiusa</span>{/if}
              </span>
              <span class="pannello-titolo">{vaiFelpa.titolo}</span>
              <span class="pannello-vai">
                {vaiFelpa.vai}
                <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12h13M13 6l6 6-6 6" /></svg>
              </span>
            </span>
          </a>
        {/if}
      </div>
    </div>
  </section>

  <div class="nastro" aria-hidden="true">
    <div class="nastro-scorre">
      {#each [0, 1] as copia (copia)}
        <ul>
          {#each formule as f (f)}<li>{f}</li>{/each}
        </ul>
      {/each}
    </div>
  </div>

  {#if felpa}
    <section class="sezione felpa-sezione" id="felpa" aria-labelledby="felpa-titolo">
      <div class="testa-sezione">
        <h2 id="felpa-titolo" use:appare>{felpa.titolo}</h2>
        <p class="attenuato" use:appare>{felpa.testo}</p>
      </div>
      <a class="vetrina-felpe" href={vaiFelpa.href} aria-label="Vai alla votazione della felpa">
        <div class="vetrina-scorre">
          {#each [0, 1] as copia (copia)}
            <ul aria-hidden={copia === 1}>
              {#each felpa.vetrina as [grafica, colore] (grafica)}
                <li><img src="./felpe/mockup/{grafica}-{colore}-retro.webp" alt="" loading="lazy" decoding="async" /></li>
              {/each}
            </ul>
          {/each}
        </div>
      </a>
      <a class="btn btn-primario btn-pieno-telefono" href={vaiFelpa.href} use:appare>
        {vaiFelpa.lungo}
        <svg class="freccia" viewBox="0 0 16 16" aria-hidden="true"><path d="M3 8h10M9 4l4 4-4 4" /></svg>
      </a>
    </section>
  {/if}

  <section class="sezione" id="cosa" aria-labelledby="cosa-titolo">
    <h2 id="cosa-titolo" use:appare>Cosa facciamo</h2>
    <ul class="attivita">
      {#each attivita as a, i (a.titolo)}
        <li use:appare={{ ritardo: i * 90 }}>
          <svelte:element this={a.href ? 'a' : 'div'} class="voce" class:carta-viva={a.href} href={a.href}>
            <span class="icona"><Schizzo nome={a.disegno} ritardo={i * 80} /></span>
            <h3>{a.titolo}</h3>
            <p>{a.testo}</p>
            {#if a.href}
              <span class="vai">{a.href.startsWith('#') ? 'Scrivici' : 'Apri'} <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12h13M13 6l6 6-6 6" /></svg></span>
            {/if}
          </svelte:element>
        </li>
      {/each}
    </ul>
  </section>

  <section class="sezione frase" aria-label="Il nostro motto">
    <p use:siAccende>
      <em>Ad meliorem scholam</em>: verso una scuola migliore, costruita <strong class="cerchiato">insieme<Schizzo nome="cerchio" class="cerchio" durata={900} spessore={2.4} /></strong>, una proposta alla volta.
    </p>
  </section>

  <section class="sezione" id="chi" aria-labelledby="chi-titolo">
    <div class="testa-sezione">
      <div class="titolo-con-disegno">
        <h2 id="chi-titolo" use:appare>Chi siamo</h2>
        <span class="disegno-titolo"><Schizzo nome="molecola" ritardo={200} /></span>
      </div>
      <p class="attenuato" use:appare>
        I rappresentanti d'istituto: sediamo nel Consiglio d'istituto e nel Comitato studentesco, e restiamo in carica un
        anno. Fermaci quando vuoi, in corridoio o tramite il rappresentante della tua classe.
      </p>
    </div>
    <ul class="numeri">
      {#each numeri as n, i (n.testo)}
        <li class="carta numero" use:appare={{ ritardo: i * 90 }}>
          <strong use:conta={n.valore}>{n.valore}</strong>
          <span>{n.testo}</span>
        </li>
      {/each}
    </ul>
  </section>

  <section class="sezione" id="contatti" aria-labelledby="contatti-titolo">
    <div class="contatti">
      <div class="contatti-parole">
        <h2 id="contatti-titolo" use:appare>Scrivici</h2>
        <p class="lead-piccolo" use:appare>
          Idee, problemi, proposte per un'assemblea: leggiamo tutto. Puoi anche passare dal rappresentante della tua classe,
          che ce lo fa arrivare.
        </p>
        <div class="contatti-vie" use:appare>
          {#if contatti.email}
            <a class="btn btn-primario btn-pieno-telefono" href="mailto:{contatti.email}">{contatti.email}</a>
          {/if}
          {#if contatti.instagram}
            <a class="btn btn-secondario btn-pieno-telefono" href="https://www.instagram.com/{contatti.instagram}/" rel="noopener">@{contatti.instagram}</a>
          {/if}
          {#if !contatti.email && !contatti.instagram}
            <p class="attenuato piccolo">Email e Instagram arrivano presto qui.</p>
          {/if}
        </div>
      </div>
      <div class="contatti-disegno"><Schizzo nome="busta" ritardo={150} /></div>
    </div>
  </section>

  <AvvisoVotazione />

  <footer class="piede">
    <span>Rappresentanti degli studenti · IIS Evangelista Torricelli</span>
    <span class="piede-link">
      <a href="./votazioni/">Votazioni</a>
      <a href="./felpe/">Felpa</a>
      <a href="./privacy.html">Privacy</a>
    </span>
  </footer>
</main>

<style>
  /* ── Barra in alto: come quella della cogestione, senza dock sul telefono ── */
  .barra {
    position: fixed;
    inset: 0 0 auto;
    z-index: 10;
    height: var(--nav-h);
    background: color-mix(in oklab, var(--bg) 72%, transparent);
    -webkit-backdrop-filter: blur(18px) saturate(1.4);
    backdrop-filter: blur(18px) saturate(1.4);
    border-bottom: 1px solid var(--vetro-bordo);
  }
  .wrap {
    height: 100%;
    max-width: var(--larga);
    margin: 0 auto;
    padding: 0 var(--s-4);
    display: flex;
    align-items: center;
    gap: var(--s-6);
  }
  /* Sul telefono il pulsante in alto è una pillola compatta, centrata nella barra,
     e non spinge mai la pagina oltre il bordo dello schermo. */
  .azione-barra { flex: none; }
  @media (max-width: 639px) {
    .azione-barra { min-height: 38px; padding: 0 14px; border-radius: 99px; font-size: 14px; gap: 6px; }
    .azione-barra .freccia { width: 14px; height: 14px; }
    .logo { font-size: 17px; gap: 8px; min-width: 0; }
    .logo svg { width: 26px; height: 26px; flex: none; }
  }
  @media (max-width: 359px) {
    .logo span { display: none; }
  }
  .logo {
    display: inline-flex;
    align-items: center;
    gap: 10px;
    min-height: 44px;
    color: var(--testo);
    font: 500 20px/1 var(--serif);
    letter-spacing: -0.02em;
    white-space: nowrap;
  }
  .logo-fondo { fill: var(--accento); }
  .logo-t { stroke: var(--accento-su); stroke-width: 7; stroke-linecap: round; fill: none; }
  .parole { display: none; }
  .parole ul { display: flex; gap: var(--s-5); margin: 0; padding: 0; list-style: none; }
  .parole a {
    position: relative;
    display: inline-flex;
    align-items: center;
    min-height: 44px;
    color: var(--testo-2);
    font: 500 15px/1 var(--sans);
    white-space: nowrap;
    transition: color var(--m-out) var(--ease);
  }
  .parole a::after {
    content: '';
    position: absolute;
    left: 0;
    right: 0;
    bottom: 8px;
    height: 1px;
    background: currentColor;
    transform: scaleX(0);
    transform-origin: right;
    transition: transform var(--m-out) var(--ease);
  }
  .parole a:hover { color: var(--testo); }
  .parole a:hover::after { transform: scaleX(1); transform-origin: left; }
  @media (min-width: 720px) {
    .parole { display: block; }
  }
  @media (min-width: 640px) {
    .wrap { padding: 0 var(--s-5); }
  }

  /* ── Pagina ── */
  .sito {
    max-width: var(--larga);
    margin: 0 auto;
    padding: calc(var(--nav-h) + var(--s-6)) var(--s-4) var(--s-6);
  }
  @media (min-width: 640px) {
    .sito { padding-left: var(--s-5); padding-right: var(--s-5); }
  }
  /* La barra fissa non deve coprire il titolo quando si salta a una sezione. */
  .sezione { scroll-margin-top: calc(var(--nav-h) + var(--s-4)); }

  /* ── Eroe ── */
  .eroe {
    display: grid;
    gap: var(--s-6);
    align-items: center;
    padding-bottom: var(--s-7);
  }
  @media (min-width: 900px) {
    .eroe {
      grid-template-columns: minmax(0, 7fr) minmax(0, 5fr);
      gap: var(--s-8);
      min-height: calc(100svh - var(--nav-h) - var(--s-9));
      padding-bottom: var(--s-8);
    }
  }
  .sopra { margin: 0 0 var(--s-4); font-size: var(--t-small); font-weight: 500; color: var(--testo-2); }
  h1 { font-size: var(--t-h1); line-height: 1.02; letter-spacing: -0.04em; margin: 0 0 var(--s-5); }
  .riga-h { display: block; overflow: hidden; padding-bottom: 0.3em; margin-bottom: -0.3em; }
  .riga-h > span { display: block; }
  .lead { max-width: 34em; margin: 0 0 var(--s-6); font-size: var(--t-lead); line-height: 1.55; color: var(--testo-2); }
  .pulsanti { display: flex; flex-wrap: wrap; gap: var(--s-3); }

  .riga-h > span { animation: sale-riga 700ms var(--ease-entra) both; animation-delay: calc(var(--i) * 80ms); }
  .dopo { animation: sale-dopo 520ms var(--ease-entra) both; animation-delay: calc(350ms + var(--i) * 60ms); }
  .sopra { animation-delay: 0ms; }
  .pannello { animation: si-posa 900ms var(--ease-entra) both 120ms; }
  @keyframes sale-riga { from { transform: translateY(105%); } }
  @keyframes sale-dopo { from { opacity: 0; transform: translateY(12px); } }
  @keyframes si-posa { from { opacity: 0; transform: scale(0.98); } }
  @media (prefers-reduced-motion: reduce) {
    .riga-h > span, .dopo, .pannello, .fluttua, .scritta, .nastro-scorre, .disegno-titolo, .voce:hover .icona { animation: none; }
  }

  .segnato { position: relative; white-space: nowrap; }
  .segnato :global(.sotto-segno) {
    position: absolute;
    left: -2%;
    width: 104%;
    bottom: -0.2em;
    height: 0.3em;
    color: var(--rosso);
  }

  .scena { position: relative; display: grid; }
  .laboratorio {
    position: relative;
    width: 100%;
    max-width: 460px;
    aspect-ratio: 1 / 0.82;
    justify-self: end;
    --mx: 0;
    --my: 0;
  }
  .pezzo {
    position: absolute;
    left: var(--x);
    top: var(--y);
    width: var(--w);
    aspect-ratio: 1;
    color: var(--testo);
    transform: translate(calc(var(--mx) * var(--p) * -1), calc(var(--my) * var(--p) * -1));
    transition: transform 600ms var(--ease-entra);
  }
  .fluttua { width: 100%; height: 100%; animation: fluttua 6s ease-in-out infinite alternate; animation-delay: calc(var(--i) * -1.3s); }
  .fluttua :global(svg) { width: 100%; height: 100%; }
  .gira .fluttua { animation: gira 40s linear infinite; }
  .scritta {
    position: absolute;
    left: var(--x);
    top: var(--y);
    font: 500 clamp(14px, 0.6vw + 12px, 18px) / 1 var(--mono);
    color: var(--testo-3);
    white-space: nowrap;
    transform: translate(calc(var(--mx) * var(--p) * -1), calc(var(--my) * var(--p) * -1)) rotate(-4deg);
    transition: transform 600ms var(--ease-entra);
    animation: compare 700ms var(--ease-entra) both;
    animation-delay: calc(1200ms + var(--i) * 180ms);
  }
  .scritta.rosso { color: var(--rosso); }
  @keyframes fluttua { from { translate: 0 -6px; rotate: -2deg; } to { translate: 0 8px; rotate: 2deg; } }
  @keyframes gira { to { rotate: 360deg; } }
  @keyframes oscilla { 0%, 100% { rotate: -8deg; } 50% { rotate: 8deg; } }
  @keyframes compare { from { opacity: 0; translate: 0 10px; } }
  .pannello {
    position: relative;
    margin-top: -2%;
    margin-right: 8%;
    display: grid;
    gap: var(--s-2);
    padding: var(--s-5);
    color: var(--testo);
    box-shadow: var(--ombra-su);
    background: var(--vetro);
    -webkit-backdrop-filter: blur(14px) saturate(1.3);
    backdrop-filter: blur(14px) saturate(1.3);
    transition: transform var(--m-out) var(--ease), border-color var(--m-out) var(--ease);
  }
  @media (hover: hover) and (pointer: fine) {
    .pannello:hover { transform: translateY(-2px); border-color: var(--linea-forte); }
    .pannello:hover .pannello-vai svg { transform: translateX(3px); }
  }
  @media (max-width: 899px) {
    .laboratorio { max-width: 380px; justify-self: center; }
    .pannello { margin: 0; }
  }
  .pannello-testa { display: flex; align-items: center; justify-content: space-between; gap: var(--s-2); margin-bottom: var(--s-1); }
  .etichetta { font-size: var(--t-label); font-weight: 500; color: var(--testo-3); }
  .pannello-titolo { font: 500 var(--t-h3) / 1.2 var(--serif); letter-spacing: -0.02em; }
  .pannello-testo { font-size: var(--t-small); color: var(--testo-2); line-height: 1.5; }
  .pannello-vai {
    display: inline-flex;
    align-items: center;
    gap: var(--s-2);
    margin-top: var(--s-2);
    padding-top: var(--s-3);
    border-top: 1px solid var(--linea);
    font-weight: 500;
    font-size: 15px;
    color: var(--accento);
  }
  .pannello-vai svg,
  .vai svg { width: 18px; height: 18px; transition: transform var(--m-out) var(--ease); }
  .pannello-vai path,
  .vai path { fill: none; stroke: currentColor; stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; }

  /* ── Bacheca: assemblea e felpa ── */
  .bacheca { position: relative; display: grid; gap: var(--s-3); margin-top: -2%; margin-right: 8%; }
  .bacheca .pannello { margin: 0; }
  .bacheca .pannello:nth-child(2) { animation-delay: 260ms; }
  /* Sul telefono la bacheca viene prima dei disegni: è la cosa da vedere subito. */
  @media (max-width: 899px) {
    .bacheca { margin: 0; order: -1; }
    .scena { gap: var(--s-5); }
  }
  .assemblea,
  .felpa-pannello { grid-template-columns: auto minmax(0, 1fr); align-items: center; gap: var(--s-4); }
  .assemblea-testo { display: grid; gap: var(--s-1); min-width: 0; }
  .foglio-calendario {
    display: grid;
    width: 64px;
    border-radius: var(--raggio);
    overflow: hidden;
    text-align: center;
    background: var(--superficie);
    border: 1.5px solid var(--testo);
    box-shadow: 3px 3px 0 var(--rosso);
    rotate: -4deg;
  }
  .foglio-calendario .mese { padding: 3px 0; background: var(--rosso); color: #fff; font: 600 12px/1.2 var(--mono); text-transform: uppercase; letter-spacing: 0.06em; }
  .foglio-calendario .giorno { padding: 4px 0 6px; font: 600 30px/1 var(--serif); letter-spacing: -0.03em; }
  .assemblea .badge { text-transform: none; }
  .felpa-mini { position: relative; width: 64px; height: 64px; }
  .felpa-mini img { position: absolute; width: 52px; filter: drop-shadow(0 6px 8px rgb(0 0 0 / 0.18)); }
  .felpa-mini .m1 { left: -2px; top: 2px; rotate: -10deg; }
  .felpa-mini .m2 { left: 16px; top: 8px; rotate: 8deg; }
  .felpa-pannello .pannello-vai { margin-top: 0; padding-top: var(--s-1); border-top: 0; }

  /* ── Felpa: le grafiche che scorrono ── */
  .felpa-sezione { display: grid; justify-items: start; }
  .felpa-sezione .testa-sezione { margin-bottom: var(--s-4); }
  .felpa-sezione .testa-sezione p { max-width: 34em; }
  .vetrina-felpe {
    display: block;
    background-image: none;
    width: calc(100% + 2 * var(--s-4));
    margin: 0 calc(var(--s-4) * -1) var(--s-5);
    overflow: hidden;
    -webkit-mask-image: linear-gradient(90deg, transparent, #000 8%, #000 92%, transparent);
    mask-image: linear-gradient(90deg, transparent, #000 8%, #000 92%, transparent);
  }
  .vetrina-scorre { display: flex; width: max-content; animation: scorri 40s linear infinite; }
  .vetrina-felpe:hover .vetrina-scorre { animation-play-state: paused; }
  .vetrina-felpe ul { display: flex; margin: 0; padding: var(--s-4) 0 var(--s-6); list-style: none; }
  .vetrina-felpe li { width: clamp(180px, 22vw, 260px); padding: 0 var(--s-2); }
  .vetrina-felpe li:nth-child(odd) { rotate: -3deg; }
  .vetrina-felpe li:nth-child(even) { rotate: 3deg; translate: 0 10px; }
  .vetrina-felpe img { display: block; width: 100%; height: auto; filter: drop-shadow(0 14px 16px rgb(0 0 0 / 0.16)); }
  @media (min-width: 640px) {
    .vetrina-felpe { width: calc(100% + 2 * var(--s-5)); margin-left: calc(var(--s-5) * -1); margin-right: calc(var(--s-5) * -1); }
  }
  @media (prefers-reduced-motion: reduce) {
    .vetrina-scorre { animation: none; }
    .vetrina-felpe { overflow-x: auto; }
  }

  /* ── Sezioni ── */
  .sezione { padding: var(--s-8) 0; border-top: 1px solid var(--linea); }
  .sezione h2 { font-size: var(--t-h2); letter-spacing: -0.03em; margin: 0 0 var(--s-6); }
  @media (min-width: 640px) {
    .sezione { padding: var(--s-9) 0; }
    .sezione h2 { margin-bottom: var(--s-7); }
  }
  .testa-sezione { display: grid; gap: var(--s-2); margin-bottom: var(--s-6); }
  .testa-sezione h2 { margin: 0; }
  .testa-sezione p { margin: 0; font-size: var(--t-lead); }

  .attivita { display: grid; gap: var(--s-3); margin: 0; padding: 0; list-style: none; }
  @media (min-width: 640px) {
    .attivita { grid-template-columns: repeat(2, 1fr); gap: var(--s-4); }
  }
  @media (min-width: 1000px) {
    .attivita { grid-template-columns: repeat(3, 1fr); }
  }
  .attivita li { display: grid; }
  .voce {
    display: grid;
    align-content: start;
    gap: var(--s-2);
    padding: var(--s-5);
    border-radius: var(--raggio-l);
    border: 1px solid transparent;
    color: var(--testo);
  }
  .voce {
    background: color-mix(in oklab, var(--superficie) 88%, transparent);
    border-color: var(--vetro-bordo);
  }
  .icona { width: 56px; height: 56px; margin-bottom: var(--s-2); }
  .icona :global(svg) { width: 100%; height: 100%; }
  .voce h3 { margin: 0; font-size: 20px; }
  .voce p { margin: 0; color: var(--testo-2); }
  .vai { display: inline-flex; align-items: center; gap: var(--s-2); margin-top: var(--s-2); font-weight: 500; font-size: 15px; color: var(--accento); }
  .voce:hover .vai svg { transform: translateX(3px); }
  @media (hover: hover) and (pointer: fine) {
    .voce:hover .icona { animation: scuoti 600ms var(--ease-entra); }
  }
  @keyframes scuoti { 25% { rotate: -10deg; scale: 1.08; } 60% { rotate: 6deg; } }

  /* Carta a quadretti, come un quaderno di matematica. Solo su questa pagina. */
  :global(body) {
    background-image:
      linear-gradient(color-mix(in oklab, var(--puntini) 60%, transparent) 1px, transparent 1px),
      linear-gradient(90deg, color-mix(in oklab, var(--puntini) 60%, transparent) 1px, transparent 1px);
    background-size: 24px 24px;
  }

  /* La frase che si accende scorrendo. */
  .frase p { margin: 0; max-width: 22em; font: 500 var(--t-h2) / 1.16 var(--serif); letter-spacing: -0.03em; text-wrap: pretty; }
  .frase em { font-style: normal; }
  .frase strong { font-weight: inherit; }
  .frase :global(.si-accende .parola) { color: color-mix(in oklab, var(--testo) 45%, var(--bg)); transition: color 160ms ease; }
  .frase :global(.si-accende .parola.accesa) { color: var(--testo); }
  .frase :global(.si-accende strong .parola.accesa) { color: var(--rosso); }
  .cerchiato { position: relative; white-space: nowrap; color: var(--rosso); margin: 0 0.12em; }
  .cerchiato :global(.cerchio) {
    position: absolute;
    left: -14%;
    top: -22%;
    width: 128%;
    height: 144%;
    color: var(--rosso);
    pointer-events: none;
  }
  @media (min-width: 640px) {
    .frase { padding: var(--s-9) 0; }
    .frase p { font-size: clamp(40px, 3vw + 20px, 56px); }
  }

  /* ── Chi siamo ── */
  .titolo-con-disegno { display: flex; align-items: center; gap: var(--s-3); }
  .disegno-titolo { width: 56px; height: 56px; animation: oscilla 7s ease-in-out infinite; }
  .disegno-titolo :global(svg) { width: 100%; height: 100%; }
  .numeri { display: grid; gap: var(--s-3); margin: 0; padding: 0; list-style: none; }
  @media (min-width: 720px) {
    .numeri { grid-template-columns: repeat(3, 1fr); gap: var(--s-4); }
  }
  .numero { display: grid; gap: var(--s-2); align-content: start; }
  .numero strong {
    font: 500 clamp(48px, 3vw + 36px, 72px) / 1 var(--serif);
    letter-spacing: -0.04em;
    font-variant-numeric: tabular-nums;
  }
  .numero:first-child strong { color: var(--rosso); }
  .numero span { color: var(--testo-2); }

  /* ── Nastro di formule ── */
  .nastro {
    overflow: hidden;
    margin: 0 calc(var(--s-4) * -1);
    padding: var(--s-4) 0;
    border-top: 1px solid var(--linea);
    -webkit-mask-image: linear-gradient(90deg, transparent, #000 12%, #000 88%, transparent);
    mask-image: linear-gradient(90deg, transparent, #000 12%, #000 88%, transparent);
  }
  .nastro-scorre { display: flex; width: max-content; animation: scorri 48s linear infinite; }
  .nastro:hover .nastro-scorre { animation-play-state: paused; }
  .nastro ul { display: flex; margin: 0; padding: 0; list-style: none; }
  .nastro li {
    display: flex;
    align-items: center;
    gap: var(--s-6);
    padding-right: var(--s-6);
    font: 400 clamp(18px, 1vw + 14px, 24px) / 1 var(--mono);
    color: var(--testo-2);
    white-space: nowrap;
  }
  .nastro li::after { content: ''; width: 6px; height: 6px; border-radius: 50%; background: var(--rosso); }
  .nastro li:nth-child(3n) { color: var(--testo); }
  @keyframes scorri { to { transform: translateX(-50%); } }
  .nastro + .sezione { border-top-color: var(--linea); }

  /* ── Contatti ── */
  .contatti { display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: var(--s-5); align-items: start; }
  .contatti-parole h2 { margin-bottom: var(--s-4); }
  .lead-piccolo { max-width: 34em; margin: 0 0 var(--s-5); font-size: var(--t-lead); line-height: 1.55; color: var(--testo-2); }
  .contatti-vie { display: flex; flex-wrap: wrap; gap: var(--s-3); }
  .contatti-vie p { margin: 0; }
  .contatti-disegno { width: 84px; height: 84px; }
  .contatti-disegno :global(svg) { width: 100%; height: 100%; }
  @media (min-width: 640px) {
    .contatti-disegno { width: 160px; height: 160px; }
  }

  .piede {
    display: flex;
    flex-wrap: wrap;
    justify-content: space-between;
    gap: var(--s-2) var(--s-5);
    padding: var(--s-6) 0 env(safe-area-inset-bottom);
    border-top: 1px solid var(--linea);
    font-size: var(--t-small);
    color: var(--testo-2);
  }
  .piede-link { display: flex; gap: var(--s-5); }
</style>
