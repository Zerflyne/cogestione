<script>
  // /felpe/ è la votazione; /felpe/#risultati è la pagina dei rappresentanti.
  import Felpe from './Felpe.svelte';
  import Risultati from './Risultati.svelte';
  let hash = $state(location.hash);
</script>

<svelte:window onhashchange={() => (hash = location.hash)} />

{#if hash === '#risultati'}
  <Risultati />
{:else}
  <Felpe />
{/if}
