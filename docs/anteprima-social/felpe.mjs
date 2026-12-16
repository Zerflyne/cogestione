// Genera public/felpe/anteprima.jpg (anteprima del link su WhatsApp) da felpe.html. Serve Playwright.
//   node docs/anteprima-social/felpe.mjs
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
const { chromium } = createRequire(import.meta.url)('playwright');

const browser = await chromium.launch();
const pagina = await browser.newPage({ viewport: { width: 1200, height: 630 } });
await pagina.goto(new URL('./felpe.html', import.meta.url).href, { waitUntil: 'networkidle' });
await pagina.evaluate(() => document.fonts.ready);
await pagina.screenshot({ path: fileURLToPath(new URL('../../public/felpe/anteprima.jpg', import.meta.url)), type: 'jpeg', quality: 86 });
await browser.close();
