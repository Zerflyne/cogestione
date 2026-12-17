<script>
  // Risultati di una votazione, nello stile della grafica dei voti: miniatura, nome,
  // numero e percentuale, barra disegnata a matita. Il primo è in rosso, col numero cerchiato.
  import Schizzo from '../componenti/Schizzo.svelte';
  import BarraMatita from './BarraMatita.svelte';

  let { conteggi, miniatura = (codice) => `../felpe/grafiche/${codice}-320.webp` } = $props();

  const righe = $derived(
    [...(conteggi?.grafiche ?? [])].map((g) => ({ ...g, voti: g.voti ?? 0 })).sort((a, b) => b.voti - a.voti),
  );
  const totale = $derived(conteggi?.totale ?? 0);
  const massimo = $derived(Math.max(1, ...righe.map((r) => r.voti)));
  const pct = (n) => (totale ? Math.round((n / totale) * 100) : 0);
</script>

<ol class="classifica">
  {#each righe as r, i (r.codice)}
    {@const prima = i === 0 && r.voti > 0}
    <li class:prima style:--i={i}>
      <span class="tessera">
        <span class="posto">{i + 1}</span>
        <img src={miniatura(r.codice)} alt="" loading="lazy" decoding="async" />
      </span>
      <span class="voce-dati">
        <span class="voce-riga">
          <span class="nome">{r.nome}</span>
          <span class="numero">
            {r.voti}<small>{pct(r.voti)}%</small>
            {#if prima}<Schizzo nome="cerchio" class="cerchio" ritardo={900} durata={800} spessore={2.4} />{/if}
          </span>
        </span>
        <BarraMatita quota={r.voti / massimo} {prima} seme={i + 3} ritardo={200 + i * 110} />
      </span>
    </li>
  {/each}
</ol>

<style>
  .classifica { list-style: none; margin: 0; padding: 0; display: grid; gap: var(--s-4); }
  li {
    display: grid;
    grid-template-columns: 64px 1fr;
    gap: var(--s-4);
    align-items: center;
    animation: entra 600ms var(--ease-entra) both;
    animation-delay: calc(var(--i) * 90ms);
  }
  .tessera {
    position: relative;
    width: 64px;
    aspect-ratio: 1 / 1.04;
    border-radius: 14px;
    /* Fondo chiaro anche nel tema scuro: le grafiche sono disegni neri su trasparente. */
    background: #eeeeea;
    display: grid;
    place-items: center;
    overflow: hidden;
  }
  .tessera img { max-width: 90%; max-height: 90%; object-fit: contain; filter: drop-shadow(0 2px 3px rgb(0 0 0 / 0.12)); }
  .posto { position: absolute; left: 6px; top: 3px; font-family: var(--mono); font-size: 12px; color: #64645e; z-index: 1; }
  .prima .tessera { background: #f7e5e3; box-shadow: inset 0 0 0 2px var(--rosso); }
  .prima .posto { color: #9e0000; font-weight: 500; }

  .voce-dati { display: grid; gap: 6px; min-width: 0; }
  .voce-riga { display: flex; justify-content: space-between; align-items: baseline; gap: var(--s-3); }
  .nome { font-family: var(--serif); font-weight: 600; font-size: clamp(17px, 1.2vw + 13px, 22px); letter-spacing: -0.01em; min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .numero { position: relative; font-family: var(--serif); font-weight: 600; font-size: clamp(20px, 1.2vw + 16px, 26px); white-space: nowrap; }
  .numero small { font-family: var(--mono); font-weight: 400; font-size: 13px; color: var(--testo-2); margin-left: 6px; }
  .numero :global(.cerchio) {
    position: absolute;
    left: -16px;
    top: -10px;
    width: calc(100% + 30px);
    height: calc(100% + 20px);
    color: var(--rosso);
    overflow: visible;
    pointer-events: none;
  }

  @keyframes entra { from { opacity: 0; transform: translateY(10px); } }
  @media (prefers-reduced-motion: reduce) { li { animation: none; } }
  @media (min-width: 720px) {
    li { grid-template-columns: 84px 1fr; gap: var(--s-5); }
    .tessera { width: 84px; border-radius: 16px; }
  }
</style>
