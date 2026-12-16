// Come riconosciamo un telefono senza chiedere di accedere.
//
// 1. Il codice del dispositivo: un numero casuale salvato in tre posti diversi
//    (localStorage, cookie, IndexedDB). Se ne sopravvive anche uno solo, torna in tutti.
// 2. L'impronta: un riassunto (SHA-256) di caratteristiche del telefono che non cambiano
//    tra un browser e l'altro né in navigazione privata: sistema e versione, schermo,
//    densità dei pixel, fuso orario, lingua, processori, tocco, scheda grafica.
//    Niente canvas o audio: Safari in navigazione privata li "sporca" apposta e l'impronta
//    cambierebbe. Il server la usa insieme alla rete da cui arriva il voto.

const CHIAVE = 'felpe-dispositivo';
const COOKIE = 'felpe_dispositivo';
const valido = (v) => typeof v === 'string' && /^[0-9a-f-]{36}$/i.test(v);

function leggiCookie() {
  const m = document.cookie.match(new RegExp('(?:^|; )' + COOKIE + '=([^;]+)'));
  return m ? decodeURIComponent(m[1]) : null;
}
function scriviCookie(v) {
  document.cookie = `${COOKIE}=${v}; Max-Age=${60 * 60 * 24 * 400}; Path=/; SameSite=Lax; Secure`;
}

function apriDb() {
  return new Promise((ok, no) => {
    if (!('indexedDB' in window)) return no(new Error('niente IndexedDB'));
    const r = indexedDB.open('felpe', 1);
    r.onupgradeneeded = () => r.result.createObjectStore('chiavi');
    r.onsuccess = () => ok(r.result);
    r.onerror = () => no(r.error);
  });
}
async function idb(modo, valore) {
  try {
    const db = await apriDb();
    return await new Promise((ok) => {
      const tx = db.transaction('chiavi', modo === 'leggi' ? 'readonly' : 'readwrite');
      const st = tx.objectStore('chiavi');
      const r = modo === 'leggi' ? st.get(CHIAVE) : st.put(valore, CHIAVE);
      r.onsuccess = () => ok(modo === 'leggi' ? r.result : true);
      r.onerror = () => ok(null);
    });
  } catch {
    return null;
  }
}

export async function codiceDispositivo() {
  let ls = null;
  try { ls = localStorage.getItem(CHIAVE); } catch {}
  const ck = leggiCookie();
  const db = await idb('leggi');
  const codice = [ls, ck, db].find(valido) ?? crypto.randomUUID();
  try { localStorage.setItem(CHIAVE, codice); } catch {}
  try { scriviCookie(codice); } catch {}
  idb('scrivi', codice);
  return codice;
}

function schedaGrafica() {
  try {
    const gl = document.createElement('canvas').getContext('webgl');
    if (!gl) return '';
    const ext = gl.getExtension('WEBGL_debug_renderer_info');
    return ext ? `${gl.getParameter(ext.UNMASKED_VENDOR_WEBGL)}|${gl.getParameter(ext.UNMASKED_RENDERER_WEBGL)}` : '';
  } catch {
    return '';
  }
}

// Solo la parte del sistema dello user agent ("iPhone; CPU iPhone OS 17_5 like Mac OS X"),
// non il browser: Safari e Chrome sullo stesso telefono danno lo stesso risultato.
function sistema() {
  const m = navigator.userAgent.match(/\(([^)]+)\)/);
  return (m ? m[1] : navigator.platform || '').replace(/;\s*wv\b/, '');
}

export async function impronta() {
  const s = screen;
  const lati = [s.width, s.height].sort((a, b) => a - b).join('x'); // uguale in verticale e in orizzontale
  const parti = [
    sistema(),
    lati,
    Math.round((devicePixelRatio || 1) * 100),
    s.colorDepth,
    Intl.DateTimeFormat().resolvedOptions().timeZone || '',
    (navigator.language || '').slice(0, 2).toLowerCase(),
    navigator.hardwareConcurrency || 0,
    navigator.maxTouchPoints || 0,
    schedaGrafica(),
  ].join('§');
  const dati = new TextEncoder().encode('felpe-torricelli§' + parti);
  const hash = await crypto.subtle.digest('SHA-256', dati);
  return [...new Uint8Array(hash)].map((b) => b.toString(16).padStart(2, '0')).join('');
}
