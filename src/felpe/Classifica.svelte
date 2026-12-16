<script>
  // Classifica delle grafiche: una barra per grafica, divisa tra felpa bianca e nera.
  import Felpa from './Felpa.svelte';
  let { conteggi } = $props();

  const righe = $derived(
    [...(conteggi?.grafiche ?? [])]
      .map((g) => ({ ...g, tot: g.voti ?? 0 }))
      .sort((a, b) => b.tot - a.tot),
  );
  const massimo = $derived(Math.max(1, ...righe.map((r) => r.tot)));
  const totale = $derived(conteggi?.totale ?? 0);
  const pct = (n) => (totale ? Math.round((n / totale) * 100) : 0);
</script>

<div class="classifica">
  <p class="riassunto">
    <strong>{totale}</strong> {totale === 1 ? 'voto' : 'voti'}
  </p>
  <ol>
    {#each righe as r, i (r.codice)}
      <li style:--ritardo="{i * 70}ms">
        <div class="mini"><Felpa grafica={r.codice} colore={i % 2 ? 'bianco' : 'nero'} /></div>
        <div class="dati">
          <div class="nome">
            <span>{r.nome}</span>
            <span class="numero">{r.tot} <span class="attenuato">· {pct(r.tot)}%</span></span>
          </div>
          <div class="barra" aria-hidden="true">
            <span class="parte" class:prima={i === 0 && r.tot > 0} style:width="{(r.tot / massimo) * 100}%"></span>
          </div>
        </div>
      </li>
    {/each}
  </ol>
</div>

<style>
  .riassunto { margin: 0 0 var(--s-4); font-size: var(--t-small); }
  .riassunto strong { font-family: var(--serif); font-size: 22px; font-weight: 600; }
  ol { list-style: none; margin: 0; padding: 0; display: grid; gap: var(--s-3); }
  li {
    display: grid;
    grid-template-columns: 56px 1fr;
    gap: var(--s-3);
    align-items: center;
    animation: entra 500ms var(--ease-entra) both;
    animation-delay: var(--ritardo);
  }
  .mini { width: 56px; }
  .nome { display: flex; justify-content: space-between; gap: var(--s-2); font-weight: 500; }
  .numero { font-family: var(--mono); font-size: 14px; white-space: nowrap; }
  .barra {
    display: flex;
    height: 10px;
    margin: 6px 0 4px;
    border-radius: 99px;
    background: var(--superficie-2);
    overflow: hidden;
  }
  .parte { display: block; height: 100%; transform-origin: left; animation: cresce 900ms var(--ease-entra) both; animation-delay: calc(var(--ritardo) + 150ms); }
  .parte { background: var(--testo); }
  .parte.prima { background: var(--rosso); }
  @keyframes cresce { from { transform: scaleX(0); } }
  @keyframes entra { from { opacity: 0; transform: translateY(8px); } }
  @media (prefers-reduced-motion: reduce) {
    li, .parte { animation: none; }
  }
</style>
