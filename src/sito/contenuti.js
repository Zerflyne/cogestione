// Testi del sito dei rappresentanti. Per cambiare contatti, numeri o attività basta modificare qui.

// Come raggiungerci. Le voci senza valore non compaiono sul sito.
// DA COMPLETARE: email e profilo Instagram, se ci sono.
export const contatti = {
  email: '',
  instagram: '', // solo il nome utente, senza @
};

// La prossima assemblea d'istituto, in evidenza in cima alla pagina. Il giorno dopo sparisce da sola.
// data: AAAA-MM-GG. nota: una riga facoltativa (orari, ordine del giorno...).
export const prossimaAssemblea = {
  data: '2026-12-22',
  nota: 'Orari e ordine del giorno in arrivo.',
};

// La votazione della felpa d'istituto. Con null la sezione sparisce dalla pagina.
export const felpa = {
  aperta: true,
  titolo: 'Scegli la felpa d’istituto',
  testo: 'Sei grafiche in gara. Guardale bianche o nere, vota la tua preferita: un voto a testa, senza registrarsi.',
  href: './felpe/',
  // Le felpe che scorrono nella sezione: codice della grafica e colore.
  vetrina: [
    ['atlante-astronave', 'nero'],
    ['sirena', 'bianco'],
    ['lumaca-barometro', 'nero'],
    ['torricelli-urlo', 'bianco'],
    ['atlante-vitruviano', 'nero'],
    ['ricchi-e-morti', 'bianco'],
  ],
};

// Le votazioni della pagina /votazioni/ e del pop-up in homepage, dalla più recente.
// chiusura: quando si chiude da sola (deve coincidere con felpe_config.chiusura nel database).
// I risultati compaiono sulla pagina solo dopo la chiusura.
export const votazioni = [
  {
    id: 'felpe-2027',
    tipo: 'felpe',
    titolo: 'La felpa d’istituto',
    domanda: 'Quale grafica sulla felpa?',
    testo: 'Sei grafiche in gara, un voto a testa. Vale la grafica: bianca o nera fa lo stesso.',
    testoRisultati: 'La grafica vincente va sulla felpa, bianca e nera.',
    href: '../felpe/',
    chiusura: '2027-01-08T00:00:00+01:00', // fine del 7 gennaio
  },
];

// I numeri di "Chi siamo". Niente nomi sul sito.
export const numeri = [
  { valore: 4, testo: 'rappresentanti d’istituto, eletti dagli studenti ogni anno' },
  { valore: 500, testo: 'studenti circa, da ascoltare e rappresentare' },
  { valore: 6, testo: 'grafiche in gara per la felpa d’istituto' },
];

// Formule che scorrono nel nastro: siamo pur sempre uno scientifico.
export const formule = ['E = mc²', 'F = ma', 'a² + b² = c²', 'PV = nRT', '∫ f(x) dx', 'e^iπ + 1 = 0', 'H₂O', 'Δx · Δp ≥ ħ/2', 'sin²x + cos²x = 1', 'C₆H₁₂O₆', 'v = λf', 'lim x→0 sin x / x = 1'];

// Cosa fanno i rappresentanti. `disegno` è uno dei disegnini di Schizzo.svelte.
export const attivita = [
  {
    disegno: 'megafono',
    titolo: 'Assemblee d’istituto',
    testo: 'Le organizziamo insieme a voi: temi, ospiti, spazi. E portiamo al Consiglio quello che ne esce.',
  },
  {
    disegno: 'compasso',
    titolo: 'Consiglio d’istituto',
    testo: 'Sediamo nel Consiglio con docenti, genitori e preside, e votiamo per conto degli studenti.',
  },
  {
    disegno: 'lampadina',
    titolo: 'Idee e segnalazioni',
    testo: 'Un problema in un’aula, un’idea per un evento, una proposta per la scuola: diccelo.',
    href: '#contatti',
  },
];
