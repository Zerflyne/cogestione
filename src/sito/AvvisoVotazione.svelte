<script>
  // Pop-up in homepage che porta alla pagina delle votazioni.
  // Finché si vota: "si vota fino al…". Dopo la chiusura, per due settimane: "ecco i risultati".
  // Chiuso con la X torna il giorno dopo (durante il voto); quello dei risultati non torna più.
  import { onMount } from 'svelte';
  import { fly, fade } from 'svelte/transition';
  import { backOut } from 'svelte/easing';
  import Schizzo from '../componenti/Schizzo.svelte';
  import { votazioni } from './contenuti.js';

  const GIORNO = 86400000;
  const lento = typeof matchMedia !== 'undefined' && matchMedia('(prefers-reduced-motion: reduce)').matches;

  const v = votazioni?.[0];
  const chiusura = v ? new Date(v.chiusura) : null;
  const ora = Date.now();
  const stato = !chiusura ? null : ora < chiusura ? 'aperta' : ora < chiusura.getTime() + 14 * GIORNO ? 'risultati' : null;
  const chiave = v && stato ? `avviso-votazione:${v.id}:${stato}` : '';

  const giorno = chiusura ? new Date(chiusura.getTime() - 60000).toLocaleDateString('it-IT', { timeZone: 'Europe/Rome', day: 'numeric', month: 'long' }) : '';
  const giorniMancanti = chiusura ? Math.ceil((chiusura - ora) / GIORNO) : 0;

  let visibile = $state(false);

  onMount(() => {
    if (!stato) return;
    try {
      const chiuso = Number(localStorage.getItem(chiave) || 0);
      if (chiuso && (stato === 'risultati' || ora - chiuso < GIORNO)) return;
    } catch {}
    const t = setTimeout(() => (visibile = true), 1400);
    return () => clearTimeout(t);
  });

  function chiudi() {
    visibile = false;
    try { localStorage.setItem(chiave, String(Date.now())); } catch {}
  }
</script>

<svelte:window onkeydown={(e) => visibile && e.key === 'Escape' && chiudi()} />

{#if visibile}
  <div class="velo" transition:fade={{ duration: 200 }} onclick={chiudi} aria-hidden="true"></div>
  <div
    class="avviso carta"
    role="dialog"
    aria-modal="true"
    aria-labelledby="avviso-titolo"
    in:fly={{ y: 60, duration: lento ? 0 : 650, easing: backOut }}
    out:fly={{ y: 40, duration: lento ? 0 : 200 }}
  >
    <button class="x" onclick={chiudi} aria-label="Chiudi">
      <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18" /></svg>
    </button>

    <div class="felpe" aria-hidden="true">
      <img class="f1" src="./felpe/mockup/sirena-bianco-retro.webp" alt="" />
      <img class="f2" src="./felpe/mockup/atlante-vitruviano-nero-retro.webp" alt="" />
      <img class="f3" src="./felpe/mockup/torricelli-urlo-bianco-retro.webp" alt="" />
      <span class="scintille"><Schizzo nome="scintille" ritardo={500} /></span>
    </div>

    <p class="occhiello"><span class="pallino" class:vivo={stato === 'aperta'}></span> Votazioni · {v.titolo}</p>
    {#if stato === 'aperta'}
      <h2 id="avviso-titolo">Hai già scelto la <span class="segnato">felpa<Schizzo nome="sottolinea" class="sotto-segno" ritardo={700} durata={600} spessore={2.2} /></span>?</h2>
      <p class="attenuato">
        Si vota fino al <strong>{giorno}</strong>{giorniMancanti > 1 ? `, mancano ${giorniMancanti} giorni` : ', ultimo giorno'}. Poi nella
        pagina delle votazioni escono i risultati.
      </p>
    {:else}
      <h2 id="avviso-titolo">Sono usciti i <span class="segnato">risultati<Schizzo nome="sottolinea" class="sotto-segno" ritardo={700} durata={600} spessore={2.2} /></span>!</h2>
      <p class="attenuato">La votazione della felpa si è chiusa il {giorno}. Scopri quale grafica ha vinto.</p>
    {/if}

    <div class="azioni">
      <a class="btn btn-primario btn-pieno" href="./votazioni/" onclick={chiudi}>
        {stato === 'aperta' ? 'Vai alle votazioni' : 'Guarda i risultati'}
        <svg class="freccia" viewBox="0 0 16 16" aria-hidden="true"><path d="M3 8h10M9 4l4 4-4 4" /></svg>
      </a>
      <button class="btn btn-tenue btn-pieno" onclick={chiudi}>Più tardi</button>
    </div>
  </div>
{/if}

<style>
  .velo {
    position: fixed;
    inset: 0;
    z-index: 40;
    background: color-mix(in oklab, var(--testo) 22%, transparent);
    -webkit-backdrop-filter: blur(6px);
    backdrop-filter: blur(6px);
  }
  .avviso {
    position: fixed;
    z-index: 41;
    left: var(--s-3);
    right: var(--s-3);
    bottom: calc(var(--s-3) + env(safe-area-inset-bottom));
    max-width: 420px;
    margin: 0 auto;
    padding: var(--s-5);
    padding-top: 0;
    display: grid;
    gap: var(--s-3);
    box-shadow: 0 30px 60px -24px color-mix(in oklab, var(--testo) 45%, transparent);
    overflow: visible;
  }
  .x {
    position: absolute;
    top: var(--s-3);
    right: var(--s-3);
    z-index: 2;
    width: 36px;
    height: 36px;
    border-radius: 50%;
    border: none;
    background: var(--superficie-2);
    color: var(--testo);
    display: grid;
    place-items: center;
    cursor: pointer;
  }
  .x svg { width: 16px; height: 16px; fill: none; stroke: currentColor; stroke-width: 2; stroke-linecap: round; }

  .felpe { position: relative; height: 128px; margin-top: -56px; }
  .felpe img { position: absolute; bottom: 0; width: 120px; filter: drop-shadow(0 12px 16px rgb(0 0 0 / 0.18)); }
  .f1 { left: 2%; rotate: -12deg; animation: dondola 4s ease-in-out infinite; }
  .f2 { left: 50%; translate: -50% 0; width: 140px !important; z-index: 1; animation: dondola 4s ease-in-out infinite -1.3s; }
  .f3 { right: 2%; rotate: 12deg; animation: dondola 4s ease-in-out infinite -2.6s; }
  @keyframes dondola { 50% { transform: translateY(-6px); } }
  .scintille { position: absolute; right: 22%; top: 10px; width: 34px; color: var(--rosso); z-index: 2; }
  .scintille :global(svg) { width: 100%; height: auto; }

  .occhiello { display: flex; gap: 8px; align-items: center; margin: var(--s-2) 0 0; font-family: var(--mono); font-size: 12px; letter-spacing: 0.08em; text-transform: uppercase; color: var(--testo-2); }
  .pallino { width: 8px; height: 8px; border-radius: 50%; background: var(--rosso); flex: none; }
  .pallino.vivo { animation: pulsa 1.8s ease-in-out infinite; }
  @keyframes pulsa { 0%, 100% { box-shadow: 0 0 0 0 color-mix(in oklab, var(--rosso) 40%, transparent); } 70% { box-shadow: 0 0 0 8px transparent; } }
  h2 { margin: 0; font-size: clamp(26px, 2vw + 18px, 32px); line-height: 1.05; letter-spacing: -0.02em; }
  .segnato { position: relative; display: inline-block; }
  .segnato :global(.sotto-segno) { position: absolute; left: -3px; bottom: -0.22em; width: calc(100% + 6px); height: 0.3em; color: var(--rosso); }
  p { margin: 0; }
  .attenuato strong { color: var(--testo); }
  .azioni { display: grid; gap: var(--s-2); margin-top: var(--s-2); }

  @media (min-width: 720px) {
    .avviso { left: auto; right: var(--s-6); bottom: var(--s-6); width: 400px; }
  }
  @media (prefers-reduced-motion: reduce) {
    .felpe img, .pallino.vivo { animation: none; }
  }
</style>
