<script>
  // Risultati della votazione per i rappresentanti d'istituto. L'accesso è quello della
  // cogestione (Google): stessa origine, stessa sessione, niente da rifare.
  import { onMount } from 'svelte';
  import Classifica from './Classifica.svelte';

  let supabase = null;
  let fase = $state('carico'); // carico | fuori | ok | errore
  let errore = $state('');
  let dati = $state(null);
  let salvo = $state(false);
  let chiusuraLocale = $state('');
  let confermaChiudi = $state(false);

  const aLocale = (iso) => {
    if (!iso) return '';
    const d = new Date(iso);
    return new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 16);
  };

  async function carica() {
    try {
      if (!supabase) ({ supabase } = await import('../lib/supabase.js'));
      const { data: sessione } = await supabase.auth.getSession();
      if (!sessione.session) return (fase = 'fuori');
      const { data, error } = await supabase.rpc('felpe_risultati');
      if (error) throw error;
      dati = data;
      chiusuraLocale = aLocale(data.chiusura);
      fase = 'ok';
    } catch (e) {
      errore = e.message ?? String(e);
      fase = 'errore';
    }
  }
  onMount(() => {
    carica();
    const t = setInterval(() => fase === 'ok' && carica(), 15000);
    return () => clearInterval(t);
  });

  async function imposta(cambi) {
    salvo = true;
    const v = { aperta: dati.aperta, risultati_pubblici: dati.risultati_pubblici, chiusura: chiusuraLocale ? new Date(chiusuraLocale).toISOString() : null, ...cambi };
    const { error } = await supabase.rpc('felpe_imposta', { p_aperta: v.aperta, p_risultati_pubblici: v.risultati_pubblici, p_chiusura: v.chiusura });
    salvo = false;
    if (error) return alert(error.message);
    await carica();
  }
  async function chiudiPerSempre() {
    salvo = true;
    const { error } = await supabase.rpc('felpe_chiudi');
    salvo = false;
    confermaChiudi = false;
    if (error) return alert(error.message);
    await carica();
  }
</script>

<main class="risultati-rapp">
  <a class="indietro" href="./">← Votazione</a>
  <h1>Risultati felpe</h1>

  {#if fase === 'carico'}
    <p class="attenuato">Carico…</p>
  {:else if fase === 'fuori'}
    <div class="carta pila">
      <p>Questa pagina è per i rappresentanti d’istituto. Accedi alla cogestione con l’account della scuola, poi torna qui.</p>
      <a class="btn btn-primario" href="../cogestione/">Accedi</a>
    </div>
  {:else if fase === 'errore'}
    <div class="carta pila">
      <p class="errore">{errore}</p>
      <button class="btn btn-secondario" onclick={carica}>Riprova</button>
    </div>
  {:else}
    <div class="stato">
      <span class="pallino" class:aperta={dati.aperta}></span>
      {dati.chiusa_per_sempre ? 'Chiusa per sempre' : dati.aperta ? 'Aperta' : 'Chiusa'}
      <span class="attenuato">· {dati.ultime_24_ore} voti nelle ultime 24 ore · si aggiorna da sola</span>
    </div>

    <div class="carta"><Classifica conteggi={dati.conteggi} /></div>

    {#if dati.stessa_impronta_altre_reti > 0}
      <p class="piccolo attenuato">
        {dati.stessa_impronta_altre_reti} voti vengono da telefoni con la stessa impronta di altri ma da reti diverse:
        possono essere doppi voti (Wi‑Fi e poi dati mobili) oppure semplicemente telefoni uguali.
      </p>
    {/if}

    {#if !dati.chiusa_per_sempre}
      <div class="carta pila">
        <h2>Impostazioni</h2>
        <label class="interruttore-riga">
          <input type="checkbox" checked={dati.aperta} disabled={salvo} onchange={(e) => imposta({ aperta: e.currentTarget.checked })} />
          Votazione aperta
        </label>
        <label class="interruttore-riga">
          <input type="checkbox" checked={dati.risultati_pubblici} disabled={salvo} onchange={(e) => imposta({ risultati_pubblici: e.currentTarget.checked })} />
          Mostra i risultati a tutti (dopo il voto e a votazione chiusa)
        </label>
        <div class="campo">
          <label for="chiusura">Chiusura automatica <span class="facoltativo">(facoltativa)</span></label>
          <div class="riga">
            <input id="chiusura" type="datetime-local" bind:value={chiusuraLocale} />
            <button class="btn btn-secondario btn-s" disabled={salvo} onclick={() => imposta({})}>Salva</button>
          </div>
        </div>
        <hr />
        {#if !confermaChiudi}
          <button class="btn btn-pericolo" onclick={() => (confermaChiudi = true)}>Chiudi per sempre e anonimizza</button>
          <p class="aiuto attenuato">Ferma la votazione e cancella il dato che lega i voti alle reti. Non si torna indietro.</p>
        {:else}
          <p>Sicuro? La votazione non si potrà più riaprire.</p>
          <div class="riga">
            <button class="btn btn-pericolo" disabled={salvo} onclick={chiudiPerSempre}>Sì, chiudi per sempre</button>
            <button class="btn btn-tenue" onclick={() => (confermaChiudi = false)}>Annulla</button>
          </div>
        {/if}
      </div>
    {/if}
  {/if}
</main>

<style>
  .risultati-rapp { max-width: 640px; margin: 0 auto; padding: calc(env(safe-area-inset-top) + var(--s-5)) var(--s-4) var(--s-8); display: grid; gap: var(--s-4); }
  .indietro { font-size: var(--t-small); color: var(--testo-2); }
  h1 { margin: 0; }
  h2 { margin: 0; }
  .stato { display: flex; flex-wrap: wrap; align-items: center; gap: 6px; font-weight: 500; }
  .stato .attenuato { font-weight: 400; font-size: var(--t-small); }
  .pallino { width: 10px; height: 10px; border-radius: 50%; background: var(--testo-3); }
  .pallino.aperta { background: var(--ok); box-shadow: 0 0 0 4px var(--ok-tinta); }
  .interruttore-riga { display: flex; gap: var(--s-3); align-items: center; min-height: 44px; }
  .interruttore-riga input { width: 20px; height: 20px; accent-color: var(--testo); }
  hr { border: 0; border-top: 1px solid var(--linea); width: 100%; margin: var(--s-2) 0; }
  .errore { color: var(--errore); margin: 0; }
  #chiusura { flex: 1; min-width: 0; }
</style>
