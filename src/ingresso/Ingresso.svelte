<script>
  // Registro degli ingressi a una festa. Pagina nascosta: niente account, un PIN sblocca
  // la postazione e il gettone resta nel dispositivo. Tutto passa dalle funzioni festa_*
  // del database, che controllano il gettone. Più postazioni restano allineate rileggendo
  // l'elenco ogni pochi secondi.
  import { onMount } from 'svelte';
  import { supabase, configurato } from '../lib/supabase.js';

  const CHIAVE = 'festa-gettone';
  const leggi = () => { try { return localStorage.getItem(CHIAVE); } catch { return null; } };
  const salva = (v) => { try { v ? localStorage.setItem(CHIAVE, v) : localStorage.removeItem(CHIAVE); } catch {} };

  let gettone = $state(leggi());
  let pin = $state('');
  let erroreAccesso = $state('');
  let sblocco = $state(false);

  let persone = $state([]);
  let caricato = $state(false);
  let collegamento = $state(true);

  let nome = $state('');
  let cognome = $state('');
  let anno = $state('');
  let sezione = $state('');
  const classe = $derived(anno && sezione ? anno + sezione : '');
  let invio = $state(false);
  let errore = $state('');
  let avviso = $state('');

  let ospiteDi = $state(null); // id dell'interno a cui si sta aggiungendo l'ospite
  let ospNome = $state('');
  let ospCognome = $state('');

  let cerca = $state('');
  let conferma = $state(null); // 'svuota' o id da eliminare, per il doppio tocco
  let campoNome;

  const interni = $derived(persone.filter((p) => p.tipo === 'interno'));
  const ospiti = $derived(new Map(persone.filter((p) => p.tipo === 'esterno').map((p) => [p.accompagna, p])));
  const dentro = $derived(persone.filter((p) => !p.uscito).length);
  const dentroInterni = $derived(interni.filter((p) => !p.uscito).length);
  const dentroEsterni = $derived(dentro - dentroInterni);

  const norm = (s) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();
  const filtrati = $derived.by(() => {
    const q = norm(cerca.trim());
    if (!q) return interni;
    return interni.filter((p) => {
      const o = ospiti.get(p.id);
      const testo = norm(`${p.nome} ${p.cognome} ${p.cognome} ${p.nome} ${p.classe} ${o ? `${o.nome} ${o.cognome} ${o.cognome} ${o.nome}` : ''}`);
      return q.split(/\s+/).every((w) => testo.includes(w));
    });
  });

  const ora = (t) => (t ? new Date(t).toLocaleTimeString('it-IT', { hour: '2-digit', minute: '2-digit' }) : '');

  function gestisci(e) {
    const msg = e?.message || String(e);
    if (msg.includes('PIN_SCADUTO')) {
      gettone = null;
      salva(null);
      erroreAccesso = 'La postazione è stata bloccata: inserisci di nuovo il PIN.';
      return '';
    }
    if (/fetch|network|abort|timeout/i.test(msg)) return 'Connessione assente: riprova tra un attimo.';
    return msg;
  }

  async function accedi(e) {
    e.preventDefault();
    if (!/^\d{6}$/.test(pin)) { erroreAccesso = 'Il PIN è di 6 cifre.'; return; }
    sblocco = true;
    erroreAccesso = '';
    const { data, error } = await supabase.rpc('festa_sblocca', { p: pin });
    sblocco = false;
    if (error) { erroreAccesso = gestisci(error); return; }
    if (!data) { erroreAccesso = 'PIN sbagliato.'; pin = ''; return; }
    gettone = data;
    salva(data);
    pin = '';
    aggiorna();
  }

  async function aggiorna() {
    if (!gettone) return;
    const { data, error } = await supabase.rpc('festa_elenco', { g: gettone });
    if (error) { collegamento = false; gestisci(error); return; }
    collegamento = true;
    persone = data ?? [];
    caricato = true;
  }

  onMount(() => {
    aggiorna();
    const t = setInterval(() => { if (!document.hidden) aggiorna(); }, 3000);
    const v = () => { if (!document.hidden) aggiorna(); };
    document.addEventListener('visibilitychange', v);
    return () => { clearInterval(t); document.removeEventListener('visibilitychange', v); };
  });

  async function registra(e) {
    e.preventDefault();
    errore = '';
    if (!nome.trim() || !cognome.trim()) { errore = 'Servono nome e cognome.'; return; }
    if (!classe) { errore = 'Scegli anno e sezione della classe.'; return; }
    invio = true;
    const { data, error } = await supabase.rpc('festa_aggiungi', {
      g: gettone, p_nome: nome, p_cognome: cognome, p_classe: classe, p_accompagna: null,
    });
    invio = false;
    if (error) { errore = gestisci(error); return; }
    persone = [data, ...persone];
    avviso = `${data.nome} ${data.cognome} è dentro.`;
    nome = ''; cognome = ''; anno = ''; sezione = '';
    apriOspite(data.id);
  }

  function apriOspite(id) {
    ospiteDi = id; ospNome = ''; ospCognome = ''; errore = '';
    setTimeout(() => document.getElementById('osp-nome')?.focus(), 30);
  }

  async function registraOspite(e) {
    e.preventDefault();
    errore = '';
    if (!ospNome.trim() || !ospCognome.trim()) { errore = "Servono nome e cognome dell'ospite."; return; }
    invio = true;
    const { data, error } = await supabase.rpc('festa_aggiungi', {
      g: gettone, p_nome: ospNome, p_cognome: ospCognome, p_classe: '', p_accompagna: ospiteDi,
    });
    invio = false;
    if (error) { errore = gestisci(error); return; }
    persone = [data, ...persone];
    avviso = `Ospite ${data.nome} ${data.cognome} è dentro.`;
    ospiteDi = null;
    campoNome?.focus();
  }

  async function segna(p, entra) {
    const prima = p.uscito;
    p.uscito = entra ? null : new Date().toISOString();
    persone = [...persone];
    const { error } = await supabase.rpc('festa_segna', { g: gettone, p_id: p.id, dentro: entra });
    if (error) { p.uscito = prima; persone = [...persone]; errore = gestisci(error); }
  }

  async function elimina(id) {
    if (conferma !== id) { conferma = id; return; }
    conferma = null;
    const { error } = await supabase.rpc('festa_elimina', { g: gettone, p_id: id });
    if (error) { errore = gestisci(error); return; }
    persone = persone.filter((p) => p.id !== id && p.accompagna !== id);
  }

  async function svuota() {
    if (conferma !== 'svuota') { conferma = 'svuota'; return; }
    conferma = null;
    const { error } = await supabase.rpc('festa_svuota', { g: gettone });
    if (error) { errore = gestisci(error); return; }
    persone = [];
    avviso = 'Elenco cancellato.';
  }

  function esporta() {
    const c = (v) => `"${String(v ?? '').replaceAll('"', '""')}"`;
    const righe = [['Tipo', 'Cognome', 'Nome', 'Classe', 'Ospite di', 'Entrato', 'Uscito']];
    const perId = new Map(persone.map((p) => [p.id, p]));
    for (const p of [...persone].sort((a, b) => a.entrato.localeCompare(b.entrato))) {
      const di = p.accompagna ? perId.get(p.accompagna) : null;
      righe.push([p.tipo, p.cognome, p.nome, p.classe, di ? `${di.cognome} ${di.nome} (${di.classe})` : '', ora(p.entrato), ora(p.uscito)]);
    }
    const blob = new Blob(['﻿' + righe.map((r) => r.map(c).join(';')).join('\r\n')], { type: 'text/csv;charset=utf-8' });
    const a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = `ingressi-${new Date().toISOString().slice(0, 10)}.csv`;
    a.click();
    setTimeout(() => URL.revokeObjectURL(a.href), 1000);
  }

  function blocca() {
    gettone = null; salva(null); persone = []; caricato = false;
  }

  $effect(() => {
    if (!avviso) return;
    const t = setTimeout(() => (avviso = ''), 3500);
    return () => clearTimeout(t);
  });
  $effect(() => {
    if (!conferma) return;
    const t = setTimeout(() => (conferma = null), 4000);
    return () => clearTimeout(t);
  });
</script>

<main class="festa">
  {#if !configurato}
    <p class="carta">Il sito non è collegato al database.</p>
  {:else if !gettone}
    <form class="carta accesso" onsubmit={accedi}>
      <h1>Ingressi</h1>
      <p class="attenuato">Inserisci il PIN per sbloccare questa postazione.</p>
      <input
        class="pin"
        type="password"
        inputmode="numeric"
        autocomplete="off"
        maxlength="6"
        placeholder="••••••"
        aria-label="PIN"
        bind:value={pin}
        oninput={() => (pin = pin.replace(/\D/g, ''))}
      />
      {#if erroreAccesso}<p class="errore" role="alert">{erroreAccesso}</p>{/if}
      <button class="btn btn-primario btn-pieno" disabled={sblocco}>{sblocco ? 'Controllo…' : 'Sblocca'}</button>
    </form>
  {:else}
    <header class="testa">
      <div class="conta" aria-live="polite">
        <span class="numero">{dentro}</span>
        <span class="dida">dentro ora</span>
      </div>
      <div class="dettagli piccolo">
        <span>{dentroInterni} interni · {dentroEsterni} ospiti</span>
        <span class="attenuato">{persone.length} ingressi in tutto</span>
        {#if !collegamento}<span class="errore">Connessione persa, riprovo…</span>{/if}
      </div>
    </header>

    <section class="carta">
      {#if ospiteDi}
        {@const di = persone.find((p) => p.id === ospiteDi)}
        <form class="pila" onsubmit={registraOspite}>
          <h2>Ospite di {di?.nome} {di?.cognome}</h2>
          <div class="due">
            <input id="osp-nome" type="text" placeholder="Nome ospite" autocomplete="off" autocapitalize="words" bind:value={ospNome} />
            <input type="text" placeholder="Cognome ospite" autocomplete="off" autocapitalize="words" bind:value={ospCognome} />
          </div>
          <div class="riga">
            <button class="btn btn-primario" disabled={invio}>Registra ospite</button>
            <button type="button" class="btn btn-tenue" onclick={() => { ospiteDi = null; campoNome?.focus(); }}>Senza ospite</button>
          </div>
        </form>
      {:else}
        <form class="pila" onsubmit={registra}>
          <h2>Nuovo ingresso</h2>
          <div class="due">
            <input bind:this={campoNome} type="text" placeholder="Nome" autocomplete="off" autocapitalize="words" bind:value={nome} />
            <input type="text" placeholder="Cognome" autocomplete="off" autocapitalize="words" bind:value={cognome} />
          </div>
          <div class="classi" role="group" aria-label="Classe">
            <span class="piccolo attenuato">Classe</span>
            <div class="scelte">
              {#each ['1', '2', '3', '4', '5'] as a}
                <button type="button" class="scelta" class:attiva={anno === a} aria-pressed={anno === a} onclick={() => (anno = a)}>{a}</button>
              {/each}
            </div>
            <div class="scelte">
              {#each ['A', 'B', 'C', 'D', 'E'] as z}
                <button type="button" class="scelta" class:attiva={sezione === z} aria-pressed={sezione === z} onclick={() => (sezione = z)}>{z}</button>
              {/each}
            </div>
          </div>
          <button class="btn btn-primario" disabled={invio}>{invio ? 'Registro…' : classe ? `Registra interno · ${classe}` : 'Registra interno'}</button>
        </form>
      {/if}
      {#if errore}<p class="errore" role="alert">{errore}</p>{/if}
      {#if avviso}<p class="ok" role="status">{avviso}</p>{/if}
    </section>

    <section class="pila">
      <input type="search" placeholder="Cerca nome, cognome, classe o ospite" bind:value={cerca} />
      {#if !caricato}
        <p class="attenuato">Carico l'elenco…</p>
      {:else if filtrati.length === 0}
        <p class="attenuato">{cerca ? 'Nessuno trovato.' : 'Ancora nessun ingresso.'}</p>
      {/if}
      <ul class="elenco">
        {#each filtrati as p (p.id)}
          {@const o = ospiti.get(p.id)}
          <li class="carta voce">
            <div class="persona" class:fuori={p.uscito}>
              <div class="chi">
                <strong>{p.cognome} {p.nome}</strong>
                <span class="piccolo attenuato">{p.classe || 'senza classe'} · entrato {ora(p.entrato)}{p.uscito ? ` · uscito ${ora(p.uscito)}` : ''}</span>
              </div>
              {#if p.uscito}
                <button class="btn btn-s btn-tenue" onclick={() => segna(p, true)}>Rientra</button>
              {:else}
                <button class="btn btn-s btn-secondario" onclick={() => segna(p, false)}>Uscito</button>
              {/if}
              <button class="btn btn-s btn-pericolo x" onclick={() => elimina(p.id)} aria-label="Elimina {p.nome} {p.cognome}">{conferma === p.id ? 'Sicuro?' : '×'}</button>
            </div>
            {#if o}
              <div class="persona ospite" class:fuori={o.uscito}>
                <div class="chi">
                  <span><span class="tag">ospite</span> {o.cognome} {o.nome}</span>
                  <span class="piccolo attenuato">entrato {ora(o.entrato)}{o.uscito ? ` · uscito ${ora(o.uscito)}` : ''}</span>
                </div>
                {#if o.uscito}
                  <button class="btn btn-s btn-tenue" onclick={() => segna(o, true)}>Rientra</button>
                {:else}
                  <button class="btn btn-s btn-secondario" onclick={() => segna(o, false)}>Uscito</button>
                {/if}
                <button class="btn btn-s btn-pericolo x" onclick={() => elimina(o.id)} aria-label="Elimina ospite {o.nome} {o.cognome}">{conferma === o.id ? 'Sicuro?' : '×'}</button>
              </div>
            {:else}
              <button class="aggiungi piccolo" onclick={() => { apriOspite(p.id); window.scrollTo({ top: 0, behavior: 'smooth' }); }}>+ Ospite</button>
            {/if}
          </li>
        {/each}
      </ul>
    </section>

    <footer class="riga fondo">
      <button class="btn btn-s btn-secondario" onclick={esporta} disabled={!persone.length}>Esporta CSV</button>
      <button class="btn btn-s btn-pericolo" onclick={svuota} disabled={!persone.length}>{conferma === 'svuota' ? 'Tocca ancora per cancellare tutto' : 'Cancella tutto'}</button>
      <button class="btn btn-s btn-tenue spinge" onclick={blocca}>Blocca postazione</button>
    </footer>
    <p class="piccolo attenuato nota">L'elenco si cancella da solo domattina alle 6.</p>
  {/if}
</main>

<style>
  .festa {
    max-width: 720px;
    margin: 0 auto;
    padding: calc(var(--s-5) + env(safe-area-inset-top)) var(--s-4) calc(var(--s-7) + env(safe-area-inset-bottom));
    display: grid;
    gap: var(--s-4);
  }
  .accesso { display: grid; gap: var(--s-3); max-width: 380px; width: 100%; margin: 12vh auto 0; text-align: center; }
  .accesso h1 { margin: 0; }
  .accesso p { margin: 0; }
  .pin { text-align: center; font-family: var(--mono); font-size: 28px; letter-spacing: 0.4em; }
  .testa {
    position: sticky; top: 0; z-index: 5;
    display: flex; align-items: center; gap: var(--s-4);
    padding: var(--s-3) var(--s-4);
    margin: 0 calc(-1 * var(--s-4));
    background: var(--vetro);
    backdrop-filter: blur(14px);
    -webkit-backdrop-filter: blur(14px);
    border-bottom: 1px solid var(--vetro-bordo);
  }
  .conta { display: flex; align-items: baseline; gap: var(--s-2); }
  .numero { font-family: var(--serif); font-size: 48px; line-height: 1; font-weight: 600; color: var(--rosso); font-variant-numeric: tabular-nums; }
  .dida { font-weight: 500; }
  .dettagli { display: grid; margin-left: auto; text-align: right; }
  h2 { margin: 0; }
  .due, .tre { display: grid; gap: var(--s-2); grid-template-columns: 1fr 1fr; }
  .classi { display: grid; gap: var(--s-2); }
  .scelte { display: grid; grid-template-columns: repeat(5, 1fr); gap: var(--s-2); }
  .scelta {
    min-height: 44px; border-radius: var(--raggio-s); border: 1px solid var(--linea-forte);
    background: var(--superficie); color: var(--testo); font: inherit; font-weight: 500; font-size: 18px; cursor: pointer;
    transition: background var(--m-in) var(--ease), color var(--m-in) var(--ease);
  }
  .scelta.attiva { background: var(--azione); color: var(--azione-su); border-color: var(--azione); }
  .errore { color: var(--errore); margin: var(--s-2) 0 0; }
  .ok { color: var(--ok); margin: var(--s-2) 0 0; }
  .elenco { list-style: none; margin: 0; padding: 0; display: grid; gap: var(--s-2); }
  .voce { display: grid; gap: var(--s-2); padding: var(--s-3) var(--s-4); }
  .persona { display: flex; align-items: center; gap: var(--s-2); }
  .persona.fuori .chi { opacity: 0.5; }
  .chi { display: grid; min-width: 0; margin-right: auto; }
  .chi strong { overflow-wrap: anywhere; }
  .ospite { padding-left: var(--s-4); border-left: 2px solid var(--linea-forte); }
  .tag { font-family: var(--mono); font-size: 12px; color: var(--accento); }
  .x { min-width: 44px; padding: 0 var(--s-3); }
  .aggiungi {
    justify-self: start; background: none; border: 1px dashed var(--linea-forte); color: var(--testo-2);
    border-radius: var(--raggio-s); padding: var(--s-1) var(--s-3); cursor: pointer; font: inherit; min-height: 36px;
  }
  .fondo { padding-top: var(--s-3); border-top: 1px solid var(--linea); }
  .nota { margin: 0; }
</style>
