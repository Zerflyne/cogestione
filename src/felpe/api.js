// Chiamate a Supabase per la votazione: fetch semplice, senza caricare tutta la libreria.
const url = import.meta.env.VITE_SUPABASE_URL;
const chiave = import.meta.env.VITE_SUPABASE_ANON_KEY;

const MESSAGGI = {
  chiusa: 'La votazione è chiusa.',
  gia_votato: 'Hai già votato da questo telefono.',
  gia_votato_da_qui: 'Da questo telefono, su questa rete, si è già votato.',
  troppi: 'Troppi voti da questa rete in pochi minuti. Riprova tra un po’.',
  scelta: 'Scelta non valida: ricarica la pagina.',
  richiesta: 'Qualcosa non va con questo browser: ricarica la pagina.',
};

export class ErroreVoto extends Error {
  constructor(codice, messaggio) {
    super(messaggio);
    this.codice = codice;
  }
}

async function rpc(nome, corpo) {
  if (!url || !chiave) throw new ErroreVoto('config', 'Il sito non è collegato al database.');
  let r;
  try {
    r = await fetch(`${url}/rest/v1/rpc/${nome}`, {
      method: 'POST',
      headers: { apikey: chiave, Authorization: `Bearer ${chiave}`, 'Content-Type': 'application/json' },
      body: JSON.stringify(corpo),
      signal: AbortSignal.timeout(10000),
    });
  } catch {
    throw new ErroreVoto('rete', 'Il database non risponde. Controlla la connessione e riprova.');
  }
  const dati = await r.json().catch(() => null);
  if (!r.ok) {
    const codice = dati?.message ?? 'errore';
    throw new ErroreVoto(codice, MESSAGGI[codice] ?? dati?.hint ?? 'Qualcosa è andato storto. Riprova.');
  }
  return dati;
}

export const stato = (dispositivo, impronta) => rpc('felpe_stato', { p_dispositivo: dispositivo, p_impronta: impronta });
export const vota = (dispositivo, impronta, grafica, colore) =>
  rpc('felpe_vota', { p_dispositivo: dispositivo, p_impronta: impronta, p_grafica: grafica, p_colore: colore });
