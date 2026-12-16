<script>
  // Classifica delle grafiche: una barra per grafica, divisa tra felpa bianca e nera.
  import Felpa from './Felpa.svelte';
  let { conteggi } = $props();

  const righe = $derived(
    [...(conteggi?.grafiche ?? [])]
      .map((g) => ({ ...g, tot: g.bianco + g.nero }))
      .sort((a, b) => b.tot - a.tot),
  );
  const massimo = $derived(Math.max(1, ...righe.map((r) => r.tot)));
  const totale = $derived(conteggi?.totale ?? 0);
  const bianche = $derived(righe.reduce((s, r) => s + r.bianco, 0));
  const pct = (n) => (totale ? Math.round((n / totale) * 100) : 0);
</script>

<div class="classifica">
  <p class="riassunto">
    <strong>{totale}</strong> {totale === 1 ? 'voto' : 'voti'}
    {#if totale}
      <span class="attenuato">· felpa bianca {pct(bianche)}%, nera {pct(totale - bianche)}%</span>
    {/if}
  </p>
  <ol>
    {#each righe as r, i (r.codice)}
      <li style:--ritardo="{i * 70}ms">
        <div class="mini"><Felpa grafica={r.codice} colore={r.nero > r.bianco ? 'nero' : 'bianco'} /></div>
        <div class="dati">
          <div class="nome">
            <span>{r.nome}</span>
            <span class="numero">{r.tot} <span class="attenuato">· {pct(r.tot)}%</span></span>
          </div>
          <div class="barra" aria-hidden="true">
            <span class="parte nero" style:width="{(r.nero / massimo) * 100}%"></span>
            <span class="parte bianco" style:width="{(r.bianco / massimo) * 100}%"></span>
          </div>
          <div class="colori attenuato">nera {r.nero} · bianca {r.bianco}</div>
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
  .parte.nero { background: var(--testo); }
  .parte.bianco { background: color-mix(in oklab, var(--testo) 28%, var(--superficie)); }
  .colori { font-size: 12px; }
  @keyframes cresce { from { transform: scaleX(0); } }
  @keyframes entra { from { opacity: 0; transform: translateY(8px); } }
  @media (prefers-reduced-motion: reduce) {
    li, .parte { animation: none; }
  }
</style>
