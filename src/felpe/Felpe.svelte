<script>
  // Votazione delle grafiche delle felpe d'istituto. Si apre il link e si vota:
  // scorri le grafiche, scegli bianca o nera, conferma. Un voto per telefono.
  import { onMount, tick } from 'svelte';
  import { fade, fly, scale } from 'svelte/transition';
  import { cubicOut, backOut } from 'svelte/easing';
  import Felpa from './Felpa.svelte';
  import Classifica from './Classifica.svelte';
  import { codiceDispositivo, impronta } from './identita.js';
  import { stato as leggiStato, vota as inviaVoto } from './api.js';

  const lento = typeof matchMedia !== 'undefined' && matchMedia('(prefers-reduced-motion: reduce)').matches;
  const NOMI_COLORE = { bianco: 'bianca', nero: 'nera' };

  // carico | vota | votato | gia-qui | chiusa | errore
  let fase = $state('carico');
  let errore = $state('');
  let grafiche = $state([]);
  let chiusura = $state(null);
  let risultati = $state(null);
  let mioVoto = $state(null);
  let appenaVotato = $state(false);
  // Dopo il voto (o a votazione chiusa) le grafiche si possono ancora sfogliare, senza votare.
  let sfoglia = $state(false);
  const galleria = $derived(fase === 'vota' || sfoglia);

  let attiva = $state(0);
  // Il colore serve solo a guardare: il voto vale per la grafica, bianca e nera insieme.
  let colore = $state('nero');
  const coloreVisto = $derived(colore);
  let conferma = $state(false);
  let invio = $state(false);
  let erroreVoto = $state('');
  let zoom = $state(null);
  function chiediConferma() {
    erroreVoto = '';
    conferma = true;
  }
  let lato = $state('retro'); // retro: la grafica; fronte: il logo sul petto

  let dispositivo = '';
  let miaImpronta = '';
  let giostra = $state();

  async function carica() {
    fase = 'carico';
    errore = '';
    try {
      [dispositivo, miaImpronta] = await Promise.all([codiceDispositivo(), impronta()]);
      const s = await leggiStato(dispositivo, miaImpronta);
      grafiche = s.grafiche ?? [];
      chiusura = s.chiusura;
      risultati = s.risultati;
      if (s.mio_voto) {
        mioVoto = s.mio_voto;
        fase = 'votato';
      } else if (!s.aperta) fase = 'chiusa';
      else if (s.votato_da_qui) fase = 'gia-qui';
      else fase = 'vota';
    } catch (e) {
      errore = e.message || 'Qualcosa è andato storto.';
      fase = 'errore';
    }
  }
  onMount(carica);

  // La giostra: la felpa al centro è quella attiva, le altre rimpiccioliscono.
  let richiesta = 0;
  function suScorri() {
    if (richiesta) return;
    richiesta = requestAnimationFrame(() => {
      richiesta = 0;
      if (!giostra) return;
      const centro = giostra.scrollLeft + giostra.clientWidth / 2;
      let migliore = 0;
      let distanzaMin = Infinity;
      [...giostra.children].forEach((el, i) => {
        const c = el.offsetLeft + el.offsetWidth / 2;
        const d = Math.abs(c - centro) / el.offsetWidth;
        el.style.setProperty('--lontano', Math.min(1, d).toFixed(3));
        if (d < distanzaMin) {
          distanzaMin = d;
          migliore = i;
        }
      });
      attiva = migliore;
    });
  }
  function vaiA(i) {
    const el = giostra?.children[i];
    if (!el) return;
    giostra.scrollTo({ left: el.offsetLeft - (giostra.clientWidth - el.offsetWidth) / 2, behavior: lento ? 'auto' : 'smooth' });
  }
  $effect(() => {
    if (galleria && giostra) tick().then(suScorri);
  });

  async function apriSfoglia() {
    sfoglia = true;
    scrollTo({ top: 0, behavior: 'auto' });
    await tick();
    // Si parte dalla grafica votata, se c'è.
    const i = grafiche.findIndex((g) => g.codice === mioVoto?.grafica);
    const el = giostra?.children[i];
    if (el) giostra.scrollTo({ left: el.offsetLeft - (giostra.clientWidth - el.offsetWidth) / 2, behavior: 'auto' });
    suScorri();
  }
  function chiudiSfoglia() {
    sfoglia = false;
    zoom = null;
    lato = 'retro';
    scrollTo({ top: 0, behavior: 'auto' });
  }

  function tasti(e) {
    if (!galleria || conferma || zoom) return;
    if (e.key === 'ArrowRight') vaiA(Math.min(grafiche.length - 1, attiva + 1));
    if (e.key === 'ArrowLeft') vaiA(Math.max(0, attiva - 1));
  }

  async function confermaVoto() {
    invio = true;
    erroreVoto = '';
    const g = grafiche[attiva];
    try {
      mioVoto = await inviaVoto(dispositivo, miaImpronta, g.codice);
      conferma = false;
      appenaVotato = true;
      sfoglia = false;
      fase = 'votato';
      scrollTo({ top: 0, behavior: lento ? 'auto' : 'smooth' });
    } catch (e) {
      if (e.codice === 'gia_votato') {
        conferma = false;
        await carica();
      } else if (e.codice === 'gia_votato_da_qui') {
        conferma = false;
        fase = 'gia-qui';
      } else if (e.codice === 'chiusa') {
        conferma = false;
        fase = 'chiusa';
      } else erroreVoto = e.message;
    } finally {
      invio = false;
    }
  }

  const nomeDi = (codice) => grafiche.find((g) => g.codice === codice)?.nome ?? codice;

  let condiviso = $state(false);
  async function condividi() {
    const url = location.origin + location.pathname;
    const dati = { title: 'Felpe del Torricelli', text: 'Vota la grafica della felpa d’istituto!', url };
    try {
      if (navigator.share) await navigator.share(dati);
      else {
        await navigator.clipboard.writeText(url);
        condiviso = true;
        setTimeout(() => (condiviso = false), 2200);
      }
    } catch {}
  }

  // Coriandoli "da scientifico" quando il voto va a buon fine.
  const SEGNI = ['+', '×', 'π', '∑', 'Δ', '∞', '√', 'λ', '°', '=', 'μ', '∫'];
  const coriandoli = Array.from({ length: 22 }, (_, i) => ({
    segno: SEGNI[i % SEGNI.length],
    x: (Math.random() * 2 - 1) * 160,
    y: -60 - Math.random() * 180,
    giro: (Math.random() * 2 - 1) * 200,
    ritardo: Math.random() * 180,
    rosso: i % 3 === 0,
  }));

  const dataChiusura = $derived(
    chiusura ? new Date(chiusura).toLocaleString('it-IT', { weekday: 'short', day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' }) : null,
  );
</script>

<svelte:window onkeydown={tasti} />

<div class="pagina-felpe" class:con-barra={galleria}>
  <header class="testa">
    <a class="marchio" href="../" aria-label="Studenti Torricelli, sito dei rappresentanti">
      <svg viewBox="0 0 64 64" width="26" height="26" aria-hidden="true">
        <rect width="64" height="64" rx="14" class="marchio-fondo" />
        <path d="M18 20h28M32 20v26" class="marchio-t" />
      </svg>
      <span>Studenti Torricelli</span>
    </a>
    {#if dataChiusura && !sfoglia && (fase === 'vota' || fase === 'carico')}
      <span class="scadenza">si vota fino a<br /><strong>{dataChiusura}</strong></span>
    {/if}
  </header>

  {#if fase === 'carico'}
    <section class="centro" in:fade>
      <div class="caricamento"><Felpa grafica="torricelli-urlo" colore="nero" /></div>
      <p class="attenuato">Carico le grafiche…</p>
    </section>
  {:else if fase === 'errore'}
    <section class="centro" in:fade>
      <h1>Ops.</h1>
      <p class="attenuato">{errore}</p>
      <button class="btn btn-primario" onclick={carica}>Riprova</button>
    </section>
  {:else if galleria}
    {#if sfoglia}
      <section class="intro">
        <p class="sopratitolo" in:fly={{ y: 10, duration: lento ? 0 : 500 }}>Felpa d’istituto {new Date().getFullYear()}/{(new Date().getFullYear() + 1) % 100}</p>
        <h1 in:fly={{ y: 16, duration: lento ? 0 : 600, delay: 80 }}>
          Le <span class="segnato">grafiche<svg viewBox="0 0 300 24" preserveAspectRatio="none" aria-hidden="true"><path d="M4 15 C 60 9, 140 8, 210 10 S 280 12, 296 9" /></svg></span>
        </h1>
        <p class="sottotitolo attenuato" in:fly={{ y: 16, duration: lento ? 0 : 600, delay: 160 }}>
          {#if mioVoto}Hai già votato <strong>{nomeDi(mioVoto.grafica)}</strong>: qui puoi riguardare tutte le {grafiche.length} proposte, bianche o nere.
          {:else}Riguarda tutte le {grafiche.length} proposte, bianche o nere.{/if}
        </p>
      </section>
    {:else}
    <section class="intro">
      <p class="sopratitolo" in:fly={{ y: 10, duration: lento ? 0 : 500 }}>Felpa d’istituto {new Date().getFullYear()}/{(new Date().getFullYear() + 1) % 100}</p>
      <h1 in:fly={{ y: 16, duration: lento ? 0 : 600, delay: 80 }}>
        Scegli la <span class="segnato">grafica<svg viewBox="0 0 300 24" preserveAspectRatio="none" aria-hidden="true"><path d="M4 15 C 60 9, 140 8, 210 10 S 280 12, 296 9" /></svg></span>
      </h1>
      <p class="sottotitolo attenuato" in:fly={{ y: 16, duration: lento ? 0 : 600, delay: 160 }}>
        Scorri le {grafiche.length} proposte e vota la tua preferita. Guardala bianca o nera: il voto vale per tutte e due.
      </p>
    </section>
    {/if}

    <section class="palco" aria-label="Grafiche proposte">
      <div class="giostra" bind:this={giostra} onscroll={suScorri}>
        {#each grafiche as g, i (g.codice)}
          <figure class="vetrina" class:attiva={i === attiva} style:--i={i}>
            <button
              class="tocca"
              onclick={() => (i !== attiva ? vaiA(i) : lato === 'fronte' ? (lato = 'retro') : (zoom = g.codice))}
              aria-label={i === attiva ? `Guarda da vicino ${g.nome}` : `Vai a ${g.nome}`}
            >
              <Felpa grafica={g.codice} colore={coloreVisto} {lato} carica={i < 2 ? 'eager' : 'lazy'} />
            </button>
            {#if i === attiva}
              <div class="comandi" transition:fade={{ duration: 150 }}>
                <button class="chip" onclick={() => (lato = lato === 'retro' ? 'fronte' : 'retro')} aria-pressed={lato === 'fronte'}>
                  <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 12a8 8 0 0 1 13.7-5.6L20 8.7M20 4v4.7h-4.7M20 12a8 8 0 0 1-13.7 5.6L4 15.3M4 20v-4.7h4.7" /></svg>
                  {lato === 'retro' ? 'Davanti' : 'Dietro'}
                </button>
                {#if lato === 'retro'}
                  <button class="chip" onclick={() => (zoom = g.codice)} transition:fade={{ duration: 150 }}>
                    <svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="10.5" cy="10.5" r="6" /><path d="M15 15l5 5M10.5 8v5M8 10.5h5" /></svg>
                    Da vicino
                  </button>
                {/if}
              </div>
            {/if}
            <figcaption>
              <span class="numero">{String(i + 1).padStart(2, '0')}</span>
              {g.nome}
              {#if sfoglia && mioVoto?.grafica === g.codice}<span class="tuo-voto">Il tuo voto</span>{/if}
            </figcaption>
          </figure>
        {/each}
      </div>
      <button class="freccia-giostra sx" onclick={() => vaiA(attiva - 1)} disabled={attiva === 0} aria-label="Grafica precedente">
        <svg viewBox="0 0 16 16" aria-hidden="true"><path d="M10 3L5 8l5 5" /></svg>
      </button>
      <button class="freccia-giostra dx" onclick={() => vaiA(attiva + 1)} disabled={attiva === grafiche.length - 1} aria-label="Grafica successiva">
        <svg viewBox="0 0 16 16" aria-hidden="true"><path d="M6 3l5 5-5 5" /></svg>
      </button>
      <div class="pallini" role="tablist" aria-label="Vai alla grafica">
        {#each grafiche as g, i (g.codice)}
          <button role="tab" aria-selected={i === attiva} aria-label={g.nome} class:attivo={i === attiva} onclick={() => vaiA(i)}></button>
        {/each}
      </div>
    </section>

    <div class="barra-voto">
      <div class="barra-dentro">
        <div class="interruttore" role="radiogroup" aria-label="Guarda la felpa in" data-scelto={colore}>
          <span class="cursore" aria-hidden="true"></span>
          {#each ['bianco', 'nero'] as c (c)}
            <button role="radio" aria-checked={colore === c} class="opzione" class:scelta={colore === c} onclick={() => (colore = c)}>
              <span class="campione {c}"></span>
              {NOMI_COLORE[c].replace(/^./, (l) => l.toUpperCase())}
            </button>
          {/each}
        </div>
        {#if sfoglia}
          <button class="btn btn-secondario vota" onclick={chiudiSfoglia}>
            <svg class="freccia indietro" viewBox="0 0 16 16" aria-hidden="true"><path d="M13 8H3M7 4L3 8l4 4" /></svg>
            Indietro
          </button>
        {:else}
          <button class="btn btn-primario vota" onclick={chiediConferma}>
            Vota
            <svg class="freccia" viewBox="0 0 16 16" aria-hidden="true"><path d="M3 8h10M9 4l4 4-4 4" /></svg>
          </button>
        {/if}
      </div>
    </div>
  {:else if fase === 'votato'}
    <section class="fatto">
      <div class="felpa-fatta" in:scale={{ start: 0.85, duration: lento ? 0 : 600, easing: backOut }}>
        <div class="coppia">
          <Felpa grafica={mioVoto.grafica} colore="bianco" class="dietro" />
          <Felpa grafica={mioVoto.grafica} colore="nero" class="davanti" />
        </div>
        {#if appenaVotato && !lento}
          <div class="coriandoli" aria-hidden="true">
            {#each coriandoli as c, i (i)}
              <span class:rosso={c.rosso} style:--x="{c.x}px" style:--y="{c.y}px" style:--giro="{c.giro}deg" style:--ritardo="{c.ritardo}ms">{c.segno}</span>
            {/each}
          </div>
        {/if}
        <svg class="spunta" viewBox="0 0 80 80" aria-hidden="true">
          <circle cx="40" cy="40" r="34" />
          <path d="M24 41 L 35 52 L 57 28" />
        </svg>
      </div>
      <h1 in:fly={{ y: 14, duration: lento ? 0 : 500, delay: 200 }}>{appenaVotato ? 'Voto registrato!' : 'Hai già votato'}</h1>
      <p class="attenuato" in:fly={{ y: 14, duration: lento ? 0 : 500, delay: 280 }}>
        Hai votato <strong>{nomeDi(mioVoto.grafica)}</strong>, nella versione bianca e in quella nera.
        {#if appenaVotato}Grazie! Ora dillo agli altri.{:else}Il voto non si può cambiare.{/if}
      </p>
      <div class="azioni" in:fly={{ y: 14, duration: lento ? 0 : 500, delay: 360 }}>
        <button class="btn btn-primario" onclick={condividi}>
          {condiviso ? 'Link copiato' : 'Manda il link a un amico'}
        </button>
        <button class="btn btn-secondario" onclick={apriSfoglia}>Rivedi le grafiche</button>
      </div>
      <a class="link-sito" href="../" in:fly={{ y: 14, duration: lento ? 0 : 500, delay: 400 }}>Sito dei rappresentanti</a>
      {#if risultati}
        <div class="carta risultati" in:fade={{ delay: 400 }}>
          <h2>Come sta andando</h2>
          <Classifica conteggi={risultati} />
        </div>
      {/if}
    </section>
  {:else if fase === 'gia-qui'}
    <section class="centro" in:fade>
      <h1>Da qui si è già votato</h1>
      <p class="attenuato">
        Da questo telefono, collegato a questa rete, risulta già un voto. Il voto è uno a testa e non si può cambiare.
      </p>
      <div class="carta nota">
        <strong>Non sei stato tu?</strong>
        Capita quando due amici hanno lo stesso modello di telefono e sono sulla stessa Wi‑Fi. Spegni la Wi‑Fi, usa i dati
        mobili e ricarica la pagina.
      </div>
      <div class="azioni">
        <button class="btn btn-secondario" onclick={carica}>Ricarica</button>
        <button class="btn btn-secondario" onclick={apriSfoglia}>Rivedi le grafiche</button>
      </div>
    </section>
  {:else if fase === 'chiusa'}
    <section class="centro" in:fade>
      <h1>Votazione chiusa</h1>
      {#if risultati}
        <p class="attenuato">Ecco com’è andata.</p>
        <div class="carta risultati"><Classifica conteggi={risultati} /></div>
      {:else}
        <p class="attenuato">Grazie a chi ha votato. I risultati arrivano presto dai rappresentanti.</p>
      {/if}
      <div class="azioni">
        <button class="btn btn-secondario" onclick={apriSfoglia}>Rivedi le grafiche</button>
        <a class="btn btn-secondario" href="../">Sito dei rappresentanti</a>
      </div>
    </section>
  {/if}
</div>

{#if conferma}
  <div class="velo" transition:fade={{ duration: 180 }} onclick={() => !invio && (conferma = false)} aria-hidden="true"></div>
  <div class="foglio" role="dialog" aria-modal="true" aria-labelledby="titolo-conferma" transition:fly={{ y: 400, duration: lento ? 0 : 340, easing: cubicOut }}>
    <span class="maniglia" aria-hidden="true"></span>
    <div class="anteprima coppia">
      <Felpa grafica={grafiche[attiva].codice} colore="bianco" class="dietro" />
      <Felpa grafica={grafiche[attiva].codice} colore="nero" class="davanti" />
    </div>
    <div class="testo-conferma">
      <h2 id="titolo-conferma">Confermi il voto?</h2>
      <p class="attenuato">
        Voti <strong>{grafiche[attiva].nome}</strong>: vale per la felpa bianca e per quella nera. Dopo non si può cambiare.
      </p>
    </div>
    {#if erroreVoto}
      <p class="errore" in:fade>{erroreVoto}</p>
    {/if}
    <div class="azioni">
      <button class="btn btn-primario btn-pieno" onclick={confermaVoto} disabled={invio}>
        {#if invio}<span class="rotella" aria-hidden="true"></span> Invio…{:else}Sì, voto questa{/if}
      </button>
      <button class="btn btn-tenue btn-pieno" onclick={() => (conferma = false)} disabled={invio}>Ci ripenso</button>
    </div>
  </div>
{/if}

{#if zoom}
  <div class="zoom" data-colore={coloreVisto} role="dialog" aria-modal="true" aria-label="Grafica da vicino" transition:fade={{ duration: 200 }}>
    <button class="chiudi" onclick={() => (zoom = null)} aria-label="Chiudi">
      <svg viewBox="0 0 16 16" aria-hidden="true"><path d="M4 4l8 8M12 4l-8 8" /></svg>
    </button>
    <div class="zoom-scorri">
      <div class="zoom-grafica" style:--grafica="url('{new URL(`./grafiche/${zoom}-1600.webp`, location.href).href}')" in:scale={{ start: 0.92, duration: lento ? 0 : 300 }}></div>
    </div>
    <div class="zoom-piede">
      <span>{nomeDi(zoom)}</span>
      <div class="mini-interruttore">
        {#each ['bianco', 'nero'] as c (c)}
          <button class:scelta={coloreVisto === c} onclick={() => (colore = c)}><span class="campione {c}"></span>{NOMI_COLORE[c]}</button>
        {/each}
      </div>
    </div>
  </div>
{/if}

<style>
  :global(body) {
    background:
      radial-gradient(var(--puntini) 1px, transparent 1.2px) 0 0 / 22px 22px,
      var(--bg);
  }
  .pagina-felpe {
    max-width: 640px;
    margin: 0 auto;
    padding: calc(env(safe-area-inset-top) + var(--s-4)) var(--s-4) var(--s-7);
    min-height: 100dvh;
  }
  .pagina-felpe.con-barra { padding-bottom: calc(110px + env(safe-area-inset-bottom)); }

  .testa { display: flex; align-items: center; justify-content: space-between; gap: var(--s-3); min-height: 40px; }
  .marchio { white-space: nowrap; display: inline-flex; align-items: center; gap: var(--s-2); color: var(--testo); font-family: var(--serif); font-weight: 600; text-decoration: none; }
  .marchio-fondo { fill: var(--testo); }
  .marchio-t { stroke: var(--bg); stroke-width: 7; stroke-linecap: round; fill: none; }
  .scadenza { font-size: 12px; line-height: 1.3; color: var(--testo-2); text-align: right; }
  .scadenza strong { color: var(--testo); font-weight: 500; }

  .intro { padding: var(--s-5) 0 0; text-align: center; }
  .sopratitolo { margin: 0 0 var(--s-2); font-family: var(--mono); font-size: 13px; letter-spacing: 0.04em; color: var(--rosso); text-transform: uppercase; }
  h1 { margin: 0; font-size: clamp(34px, 7vw + 8px, 52px); letter-spacing: -0.035em; line-height: 1.02; }
  .segnato { position: relative; white-space: nowrap; }
  .segnato svg { position: absolute; left: -2%; width: 104%; bottom: -0.12em; height: 0.3em; overflow: visible; }
  .segnato path {
    fill: none; stroke: var(--rosso); stroke-width: 5; stroke-linecap: round;
    stroke-dasharray: 320; stroke-dashoffset: 320;
    animation: traccia 800ms 500ms var(--ease-entra) forwards;
  }
  @keyframes traccia { to { stroke-dashoffset: 0; } }
  .sottotitolo { margin: var(--s-3) auto 0; max-width: 34ch; font-size: 17px; line-height: 1.45; }

  /* Giostra */
  .palco { position: relative; margin: var(--s-2) calc(-1 * var(--s-4)) 0; isolation: isolate; }
  /* Un faro dietro le felpe: sul fondo scuro la felpa nera altrimenti sparisce. */
  .palco::before {
    content: '';
    position: absolute; z-index: -1;
    left: 50%; top: 4%;
    width: min(110vw, 560px); aspect-ratio: 1;
    transform: translateX(-50%);
    background: radial-gradient(closest-side, color-mix(in oklab, var(--testo) 9%, transparent), transparent);
    pointer-events: none;
  }
  .giostra {
    display: flex;
    gap: 0;
    overflow-x: auto;
    scroll-snap-type: x mandatory;
    overscroll-behavior-x: contain;
    scrollbar-width: none;
    padding: var(--s-3) calc(50% - min(33vw, 165px)) var(--s-2);
  }
  .giostra::-webkit-scrollbar { display: none; }
  .vetrina {
    --lontano: 1;
    flex: 0 0 min(66vw, 330px);
    margin: 0;
    scroll-snap-align: center;
    display: grid;
    justify-items: center;
    gap: var(--s-2);
    position: relative;
    padding-top: 40px;
    transform: scale(calc(1 - var(--lontano) * 0.16)) rotate(calc(var(--lontano) * var(--verso, 1) * 3deg));
    opacity: calc(1 - var(--lontano) * 0.55);
    transition: transform 80ms linear, opacity 80ms linear;
    will-change: transform;
  }
  .vetrina:nth-child(odd) { --verso: -1; }
  .tocca {
    position: relative;
    display: block;
    width: 100%;
    padding: 0;
    border: 0;
    background: none;
    cursor: pointer;
    -webkit-tap-highlight-color: transparent;
  }
  .vetrina.attiva .tocca { animation: galleggia 5s ease-in-out infinite; }
  @keyframes galleggia { 50% { transform: translateY(-6px); } }
  .comandi {
    position: absolute; top: 0; left: 4%; right: 4%;
    display: flex; justify-content: space-between; gap: var(--s-2);
    pointer-events: none;
  }
  .chip {
    pointer-events: auto;
    display: inline-flex; align-items: center; gap: 5px;
    min-height: 34px; padding: 0 12px 0 9px;
    border-radius: 99px;
    font: inherit; font-size: 13px; font-weight: 500;
    color: var(--testo);
    background: var(--vetro);
    border: 1px solid var(--vetro-bordo);
    backdrop-filter: blur(10px);
    -webkit-backdrop-filter: blur(10px);
    cursor: pointer;
  }
  .chip:only-child { margin-left: 0; }
  .chip svg { width: 16px; height: 16px; fill: none; stroke: currentColor; stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; transition: transform 500ms var(--ease); }
  .chip[aria-pressed='true'] svg { transform: rotate(180deg); }
  figcaption { font-family: var(--serif); font-weight: 600; font-size: 20px; letter-spacing: -0.01em; text-align: center; }
  .tuo-voto {
    display: block; width: fit-content; margin: 6px auto 0; padding: 2px 10px; border-radius: 99px;
    font-family: var(--mono); font-weight: 400; font-size: 11px; letter-spacing: 0.04em; text-transform: uppercase;
    color: var(--rosso); border: 1px solid currentColor;
  }
  .link-sito { display: inline-block; margin-top: var(--s-3); font-size: 14px; color: var(--testo-2); text-decoration: underline; text-underline-offset: 3px; }
  figcaption .numero { display: block; font-family: var(--mono); font-weight: 400; font-size: 12px; color: var(--testo-3); }

  .freccia-giostra {
    display: none;
    position: absolute; top: 42%;
    width: 44px; height: 44px; border-radius: 50%;
    border: 1px solid var(--linea-forte);
    background: var(--vetro);
    backdrop-filter: blur(10px);
    color: var(--testo);
    place-items: center;
    cursor: pointer;
  }
  .freccia-giostra:disabled { opacity: 0.3; cursor: default; }
  .freccia-giostra svg { width: 16px; height: 16px; fill: none; stroke: currentColor; stroke-width: 2; stroke-linecap: round; stroke-linejoin: round; }
  .freccia-giostra.sx { left: var(--s-2); }
  .freccia-giostra.dx { right: var(--s-2); }
  @media (hover: hover) and (min-width: 640px) { .freccia-giostra { display: grid; } }

  .pallini { display: flex; justify-content: center; gap: 6px; margin-top: var(--s-2); }
  .pallini button {
    width: 8px; height: 8px; padding: 0; border: 0; border-radius: 99px;
    background: var(--linea-forte);
    transition: width 250ms var(--ease), background 250ms var(--ease);
    cursor: pointer;
  }
  .pallini button.attivo { width: 24px; background: var(--testo); }

  /* Barra in basso: colore e voto, sempre a portata di pollice. */
  .barra-voto {
    position: fixed; left: 0; right: 0; bottom: 0; z-index: 10;
    padding: var(--s-3) var(--s-4) calc(var(--s-3) + env(safe-area-inset-bottom));
    background: var(--vetro);
    border-top: 1px solid var(--vetro-bordo);
    backdrop-filter: blur(18px) saturate(1.4);
    -webkit-backdrop-filter: blur(18px) saturate(1.4);
    animation: sale 500ms 300ms var(--ease-entra) both;
  }
  @keyframes sale { from { transform: translateY(100%); } }
  .barra-dentro { max-width: 608px; margin: 0 auto; display: flex; align-items: center; gap: var(--s-3); }
  .interruttore {
    position: relative;
    flex: 1;
    display: grid;
    grid-template-columns: 1fr 1fr;
    padding: 4px;
    border-radius: 99px;
    background: var(--superficie-2);
    border: 1px solid var(--linea);
  }
  .cursore {
    position: absolute; top: 4px; bottom: 4px; left: 4px;
    width: calc(50% - 4px);
    border-radius: 99px;
    background: var(--superficie);
    box-shadow: 0 2px 10px -2px color-mix(in oklab, var(--testo) 30%, transparent);
    opacity: 0;
    transform: scale(0.9);
    transition: transform 380ms cubic-bezier(0.34, 1.4, 0.5, 1), opacity 200ms;
  }
  .interruttore[data-scelto='bianco'] .cursore { opacity: 1; transform: none; }
  .interruttore[data-scelto='nero'] .cursore { opacity: 1; transform: translateX(100%); }
  .opzione {
    position: relative;
    display: inline-flex; align-items: center; justify-content: center; gap: 6px;
    min-height: 42px;
    border: 0; background: none;
    font: inherit; font-weight: 500; font-size: 15px;
    color: var(--testo-2);
    cursor: pointer;
    -webkit-tap-highlight-color: transparent;
  }
  .opzione.scelta { color: var(--testo); }
  .campione { width: 18px; height: 18px; border-radius: 50%; flex: none; border: 1.5px solid var(--linea-forte); }
  .campione.bianco { background: #f3f2ee; }
  .campione.nero { background: #1b1b1a; }
  .opzione.scelta .campione { animation: pop 380ms var(--ease-entra); }
  @keyframes pop { 40% { transform: scale(1.3); } }
  .btn:hover:not(:disabled) .freccia.indietro { transform: translateX(-3px); }
  .vota { flex: none; min-height: 50px; border-radius: 99px; padding: 0 22px; }
  /* Bianca e nera insieme: il voto vale per tutte e due. */
  .coppia { position: relative; display: grid; }
  .coppia :global(.felpa) { grid-area: 1 / 1; }
  .coppia :global(.dietro) { transform: translateX(-16%) rotate(-6deg) scale(0.9); }
  .coppia :global(.davanti) { transform: translateX(16%) rotate(4deg); }

  /* Foglio di conferma */
  .velo { position: fixed; inset: 0; z-index: 20; background: rgb(0 0 0 / 0.4); backdrop-filter: blur(3px); -webkit-backdrop-filter: blur(3px); }
  .foglio {
    position: fixed; z-index: 21; left: 0; right: 0; bottom: 0;
    max-width: 520px; margin: 0 auto;
    padding: var(--s-3) var(--s-5) calc(var(--s-5) + env(safe-area-inset-bottom));
    background: var(--superficie);
    border-radius: 24px 24px 0 0;
    box-shadow: 0 -20px 50px -20px rgb(0 0 0 / 0.4);
    display: grid; gap: var(--s-3);
  }
  .maniglia { justify-self: center; width: 40px; height: 5px; border-radius: 9px; background: var(--linea-forte); }
  .anteprima { width: 140px; justify-self: center; }
  .testo-conferma { text-align: center; }
  .testo-conferma h2 { margin: 0 0 var(--s-1); font-size: 22px; }
  .testo-conferma p { margin: 0; }
  .foglio .azioni { display: grid; gap: var(--s-2); }
  .errore { margin: 0; padding: var(--s-3); border-radius: var(--raggio); background: var(--errore-tinta); color: var(--errore); font-size: var(--t-small); text-align: center; }
  .rotella { width: 16px; height: 16px; border-radius: 50%; border: 2px solid currentColor; border-right-color: transparent; animation: gira 700ms linear infinite; }
  @keyframes gira { to { transform: rotate(1turn); } }

  /* Fatto */
  .fatto { text-align: center; padding-top: var(--s-6); display: grid; gap: var(--s-3); justify-items: center; }
  .fatto p { max-width: 36ch; margin: 0; }
  .felpa-fatta { position: relative; width: min(64vw, 260px); }
  .spunta { position: absolute; right: -6%; bottom: 6%; width: 30%; }
  .spunta circle { fill: var(--superficie); stroke: var(--rosso); stroke-width: 3; }
  .spunta path { fill: none; stroke: var(--rosso); stroke-width: 5; stroke-linecap: round; stroke-linejoin: round; stroke-dasharray: 60; stroke-dashoffset: 60; animation: traccia 500ms 450ms var(--ease-entra) forwards; }
  .spunta { animation: entra-spunta 450ms 300ms cubic-bezier(0.34, 1.5, 0.5, 1) both; }
  @keyframes entra-spunta { from { transform: scale(0) rotate(-30deg); } }
  .coriandoli { position: absolute; left: 50%; top: 45%; pointer-events: none; }
  .coriandoli span {
    position: absolute;
    font-family: var(--mono); font-size: 18px; font-weight: 500;
    color: var(--testo);
    opacity: 0;
    animation: scoppia 1400ms var(--ritardo) cubic-bezier(0.15, 0.7, 0.3, 1) forwards;
  }
  .coriandoli span.rosso { color: var(--rosso); }
  @keyframes scoppia {
    0% { opacity: 1; transform: translate(0, 0) scale(0.4); }
    70% { opacity: 1; }
    100% { opacity: 0; transform: translate(var(--x), calc(var(--y) + 120px)) rotate(var(--giro)) scale(1); }
  }
  .fatto .azioni a.btn-secondario { color: var(--testo); }
  .centro .azioni, .fatto .azioni { display: flex; flex-wrap: wrap; justify-content: center; gap: var(--s-2); margin-top: var(--s-2); }
  .risultati { width: 100%; text-align: left; margin-top: var(--s-5); }
  .risultati h2 { margin: 0 0 var(--s-3); }

  .centro { min-height: 70dvh; display: grid; align-content: center; justify-items: center; gap: var(--s-4); text-align: center; }
  .centro p { margin: 0; max-width: 38ch; }
  .nota { text-align: left; font-size: var(--t-small); line-height: 1.5; max-width: 420px; }
  .nota strong { display: block; margin-bottom: 2px; }
  .caricamento { width: 140px; animation: respira 1.4s ease-in-out infinite; }
  @keyframes respira { 50% { opacity: 0.45; transform: scale(0.97); } }

  /* Zoom */
  .zoom {
    position: fixed; inset: 0; z-index: 30;
    display: grid; grid-template-rows: 1fr auto;
    background: #f3f2ee; color: #121211;
    transition: background 400ms var(--ease), color 400ms var(--ease);
    --inchiostro: #121211;
  }
  .zoom[data-colore='nero'] { background: #1b1b1a; color: #f4f3ef; --inchiostro: #f4f3ef; }
  .zoom-scorri { overflow: auto; display: grid; place-items: center; padding: calc(env(safe-area-inset-top) + 64px) var(--s-4) var(--s-4); touch-action: pan-x pan-y pinch-zoom; }
  .zoom-grafica {
    width: min(100%, 560px, calc((100dvh - 180px) * 0.78));
    aspect-ratio: 0.78;
    background-color: var(--inchiostro);
    transition: background-color 400ms var(--ease);
    -webkit-mask: var(--grafica) center / contain no-repeat;
    mask: var(--grafica) center / contain no-repeat;
  }
  .chiudi {
    position: absolute; z-index: 1; top: calc(env(safe-area-inset-top) + var(--s-3)); right: var(--s-3);
    width: 44px; height: 44px; border-radius: 50%;
    border: 1px solid color-mix(in oklab, currentColor 20%, transparent);
    background: color-mix(in oklab, currentColor 8%, transparent);
    color: inherit; display: grid; place-items: center; cursor: pointer;
  }
  .chiudi svg { width: 16px; height: 16px; stroke: currentColor; stroke-width: 2; stroke-linecap: round; }
  .zoom-piede {
    display: flex; align-items: center; justify-content: space-between; gap: var(--s-3);
    padding: var(--s-3) var(--s-4) calc(var(--s-3) + env(safe-area-inset-bottom));
    font-family: var(--serif); font-weight: 600; font-size: 18px;
  }
  .mini-interruttore { display: flex; gap: 4px; }
  .mini-interruttore button {
    display: inline-flex; align-items: center; gap: 6px;
    min-height: 40px; padding: 0 12px; border-radius: 99px;
    border: 1px solid color-mix(in oklab, currentColor 18%, transparent);
    background: none; color: inherit; font: inherit; font-family: var(--sans); font-size: 14px; font-weight: 500;
    opacity: 0.6; cursor: pointer;
  }
  .mini-interruttore button.scelta { opacity: 1; background: color-mix(in oklab, currentColor 10%, transparent); }
  .mini-interruttore .campione { width: 14px; height: 14px; }

  @media (prefers-reduced-motion: reduce) {
    .vetrina.attiva .tocca, .caricamento, .barra-voto, .spunta { animation: none; }
    .segnato path, .spunta path { animation: none; stroke-dashoffset: 0; }
    .vetrina { transition: none; }
  }
</style>
