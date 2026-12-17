<script>
  // Barra disegnata a matita: contorno che trema un po' e tratteggio obliquo dentro.
  // Il tremolio dipende da `seme`, quindi resta uguale a ogni caricamento.
  // `quota` è la lunghezza da 0 a 1; `prima` la colora di rosso.
  let { quota = 0, prima = false, seme = 1, ritardo = 0 } = $props();

  const W = 600;
  const H = 34;

  const barra = $derived.by(() => {
    let s = (seme * 7919) % 2147483647 || 7;
    const r = () => ((s = (s * 16807) % 2147483647) - 1) / 2147483646;
    const j = (a) => (r() - 0.5) * 2 * a;
    const w = Math.max(18, quota * (W - 8));

    const contorno = [
      `M${2 + j(1)} ${4 + j(1.5)}`,
      `C ${w * 0.33} ${2 + j(2)}, ${w * 0.66} ${5 + j(2)}, ${w + j(1)} ${3 + j(1.5)}`,
      `C ${w + 2 + j(1)} 12, ${w - 1 + j(1)} 22, ${w + j(1)} ${H - 3 + j(1)}`,
      `C ${w * 0.66} ${H - 1 + j(2)}, ${w * 0.33} ${H - 4 + j(2)}, ${3 + j(1)} ${H - 2 + j(1)}`,
      `C ${1 + j(1)} 22, ${3 + j(1)} 12, ${2 + j(1)} 6`,
    ].join(' ');

    const tratti = [];
    for (let x = -H; x < w; x += prima ? 7 : 9) {
      const x0 = Math.max(4, x + 3);
      const x1 = Math.min(w - 3, x + H - 5);
      if (x1 <= x0 + 1) continue;
      const y0 = H - 4 - (x0 - (x + 3));
      const y1 = H - 4 - (x1 - (x + 3));
      tratti.push(`M${(x0 + j(0.6)).toFixed(1)} ${(y0 + j(0.6)).toFixed(1)} L${(x1 + j(0.6)).toFixed(1)} ${(y1 + j(0.6)).toFixed(1)}`);
    }
    return { contorno, tratti: tratti.join(' '), w };
  });

  const id = `barra-${Math.random().toString(36).slice(2, 8)}`;
</script>

<div class="barra-matita" class:prima style:--ritardo="{ritardo}ms" aria-hidden="true">
  <svg viewBox="0 0 {W} {H}" preserveAspectRatio="none">
    <path class="traccia" d="M2 {H / 2 + 2} C {W * 0.3} {H / 2}, {W * 0.7} {H / 2 + 3}, {W - 2} {H / 2 + 1}" />
  </svg>
  <svg class="disegno" viewBox="0 0 {W} {H}" preserveAspectRatio="none">
    <clipPath id={id}><path d={barra.contorno} /></clipPath>
    <path class="fondo" d={barra.contorno} />
    <path class="tratteggio" d={barra.tratti} clip-path="url(#{id})" />
    <path class="contorno" d={barra.contorno} />
  </svg>
</div>

<style>
  .barra-matita { position: relative; width: 100%; height: 30px; color: var(--testo); }
  svg { position: absolute; inset: 0; width: 100%; height: 100%; overflow: visible; }
  .barra-matita.prima { color: var(--rosso); }
  path { fill: none; stroke: currentColor; stroke-linecap: round; stroke-linejoin: round; vector-effect: non-scaling-stroke; }
  .traccia { stroke: var(--testo); stroke-width: 1.3; stroke-dasharray: 2 7; opacity: 0.28; }
  .fondo { fill: color-mix(in oklab, currentColor 7%, transparent); stroke: none; }
  .prima .fondo { fill: color-mix(in oklab, currentColor 11%, transparent); }
  .tratteggio { stroke-width: 1.8; opacity: 0.5; }
  .prima .tratteggio { stroke-width: 2.1; opacity: 0.85; }
  .contorno { stroke-width: 2.1; }
  .prima .contorno { stroke-width: 2.6; }

  /* La barra si disegna da sinistra a destra. */
  .disegno { animation: scopri 1100ms var(--ease-entra) both; animation-delay: var(--ritardo); }
  @keyframes scopri {
    from { clip-path: inset(-10% 100% -10% -2%); }
    to { clip-path: inset(-10% -2% -10% -2%); }
  }
  @media (prefers-reduced-motion: reduce) {
    .disegno { animation: none; }
  }
</style>
