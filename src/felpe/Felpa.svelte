<script>
  // La felpa vera (mockup fotografico), davanti e dietro, bianca e nera.
  // Le due versioni di colore stanno una sopra l'altra e si passa dall'una all'altra in
  // dissolvenza; davanti e dietro sono le due facce di una carta che si gira.
  let { grafica, colore = 'nero', lato = 'retro', class: classe = '', carica = 'lazy' } = $props();
  const COLORI = ['bianco', 'nero'];
</script>

<div class="felpa {classe}" class:girata={lato === 'fronte'}>
  <div class="carta-felpa">
    <div class="faccia retro">
      {#each COLORI as c (c)}
        <img
          src="./mockup/{grafica}-{c}-retro.webp"
          alt=""
          class:visibile={colore === c}
          loading={carica}
          decoding="async"
          draggable="false"
        />
      {/each}
    </div>
    <div class="faccia fronte">
      {#each COLORI as c (c)}
        <img src="./mockup/fronte-{c}.webp" alt="" class:visibile={colore === c} loading="lazy" decoding="async" draggable="false" />
      {/each}
    </div>
  </div>
</div>

<style>
  .felpa {
    position: relative;
    width: 100%;
    aspect-ratio: 900 / 944;
    perspective: 1400px;
  }
  .carta-felpa {
    position: absolute;
    inset: 0;
    transform-style: preserve-3d;
    transition: transform 700ms cubic-bezier(0.3, 1.25, 0.4, 1);
  }
  .girata .carta-felpa { transform: rotateY(180deg); }
  .faccia {
    position: absolute;
    inset: 0;
    backface-visibility: hidden;
    -webkit-backface-visibility: hidden;
  }
  .fronte { transform: rotateY(180deg); }
  img {
    position: absolute;
    inset: 0;
    width: 100%;
    height: 100%;
    object-fit: contain;
    opacity: 0;
    transition: opacity 380ms var(--ease);
    user-select: none;
    -webkit-user-drag: none;
    filter: drop-shadow(0 18px 22px rgb(0 0 0 / 0.16));
  }
  img.visibile { opacity: 1; }
  @media (prefers-reduced-motion: reduce) {
    .carta-felpa, img { transition: none; }
  }
</style>
