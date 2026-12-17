import { defineConfig } from 'vite';
import { svelte } from '@sveltejs/vite-plugin-svelte';
import { resolve } from 'node:path';

// Tre pagine nello stesso build:
//   /             il sito dei rappresentanti (src/sito)
//   /cogestione/  l'app della cogestione (src/pagine, src/lib), anche dentro l'app Tauri.
//   /felpe/       votazione delle grafiche delle felpe, senza accesso (src/felpe).
//   /votazioni/   elenco delle votazioni, con i risultati quando si chiudono (src/votazioni).
// base './' fa funzionare gli stessi file con qualsiasi dominio e dentro Tauri.
export default defineConfig({
  base: './',
  plugins: [svelte()],
  clearScreen: false,
  server: { port: 5173, strictPort: true },
  envPrefix: ['VITE_', 'TAURI_ENV_'],
  build: {
    target: 'es2022',
    rollupOptions: {
      input: {
        sito: resolve(import.meta.dirname, 'index.html'),
        cogestione: resolve(import.meta.dirname, 'cogestione/index.html'),
        felpe: resolve(import.meta.dirname, 'felpe/index.html'),
        votazioni: resolve(import.meta.dirname, 'votazioni/index.html'),
      },
    },
  },
});
