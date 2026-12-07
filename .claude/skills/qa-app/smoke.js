// Functional + design smoke test of a RUNNING STATS Studio (dev-only, not part of the package).
// Usage: node smoke.js --port 4321 --flows flows.json [--out DIR] [--chrome PATH] [--shots]
//   flows.json: [{id, roles:[{name, accepts, multiple, required}]}]  (dumped from analysis_registry())
// Exit code 1 if any finding. Findings are printed as JSON lines: {sev, where, what}.
const fs = require('fs');
const path = require('path');
const dir = path.resolve(__dirname, '../../../dev/screenshots');
const puppeteer = require(require.resolve('puppeteer-core', { paths: [dir] }));

const arg = (k, d) => { const i = process.argv.indexOf('--' + k); return i > 0 ? process.argv[i + 1] : d; };
const PORT = arg('port', '4321');
const OUT = path.resolve(arg('out', '.'));
const SHOTS = process.argv.includes('--shots');
const FLOWS = JSON.parse(fs.readFileSync(arg('flows'), 'utf8'));
const CHROME = arg('chrome', process.env.CHROME_PATH || [
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '/usr/bin/google-chrome',
  '/usr/bin/chromium', '/usr/bin/chromium-browser'].find(fs.existsSync));
if (!CHROME) { console.error('Chrome not found; pass --chrome'); process.exit(1); }

const sleep = ms => new Promise(r => setTimeout(r, ms));
const findings = [];
let where = '';
const seenKeys = new Set();
const add = (sev, what) => { const k = where.split(' / ')[0] + '|' + what; if (seenKeys.has(k)) return; seenKeys.add(k); const f = { sev, where, what }; findings.push(f); console.log(JSON.stringify(f)); };
const NUM = ['Sepal.Length', 'Sepal.Width', 'Petal.Length', 'Petal.Width'], CAT = ['Species'];

// Structural checks of whatever is currently on screen.
async function audit(p) {
  const r = await p.evaluate(() => {
    const vis = e => e.offsetParent !== null || getComputedStyle(e).position === 'fixed';
    const out = [];
    const W = document.documentElement.clientWidth;
    if (document.documentElement.scrollWidth > W + 2) out.push(['major', 'horizontal page overflow: ' + document.documentElement.scrollWidth + ' > ' + W]);
    document.querySelectorAll('.shiny-output-error').forEach(e => { if (vis(e)) out.push(['critical', 'shiny output error: ' + e.textContent.trim().slice(0, 160)]); });
    document.querySelectorAll('.shiny-notification-error, .alert-danger').forEach(e => { if (vis(e)) out.push(['critical', 'error message on screen: ' + e.textContent.trim().slice(0, 160)]); });
    document.querySelectorAll('img').forEach(i => { if (vis(i) && (!i.complete || i.naturalWidth === 0)) out.push(['major', 'broken image: ' + (i.getAttribute('src') || '').slice(0, 80)]); });
    const ids = {}; document.querySelectorAll('[id]').forEach(e => { ids[e.id] = (ids[e.id] || 0) + 1; });
    Object.keys(ids).filter(k => ids[k] > 1).forEach(k => out.push(['major', 'duplicate id: ' + k]));
    document.querySelectorAll('button, [role=button], a.btn').forEach(b => {
      if (vis(b) && !(b.textContent.trim() || b.getAttribute('aria-label') || b.title)) out.push(['minor', 'button without text/label: ' + (b.id || b.className)]);
    });
    document.querySelectorAll('input:not([type=hidden]):not([type=file]), select, textarea').forEach(i => {
      if (!vis(i) || i.closest('.selectize-input, .irs, .shiny-input-container') === null && !i.id) return;
      const has = i.getAttribute('aria-label') || i.title || (i.id && document.querySelector('label[for="' + i.id + '"]')) || i.closest('label') || i.placeholder;
      if (!has && !i.classList.contains('selectized')) out.push(['minor', 'input without label: ' + (i.id || i.name)]);
    });
    document.querySelectorAll('.plot-container img, .shiny-plot-output img').forEach(i => { if (vis(i) && i.naturalWidth && i.naturalWidth < 50) out.push(['major', 'plot image tiny/empty: ' + i.naturalWidth + 'px']); });
    // visible elements wider than the viewport (clipped content)
    document.querySelectorAll('main *, .view *').forEach(e => { if (!vis(e)) return; const b = e.getBoundingClientRect(); if (b.width > 0 && b.right > W + 8 && getComputedStyle(e).position !== 'fixed' && !e.closest('.table-wrap, .scroll-x, pre, table, .tab-strip, .code-box, [style*="overflow"]')) out.push(['major', 'content wider than viewport: ' + (e.id || e.className.toString().slice(0, 50))]); });
    return out;
  });
  const seen = new Set();
  for (const [sev, what] of r) if (!seen.has(what)) { seen.add(what); add(sev, what); }
}

(async () => {
  fs.mkdirSync(OUT, { recursive: true });
  const b = await puppeteer.launch({ executablePath: CHROME, headless: 'new' });
  const SETUPS = [
    { name: 'desktop-light', w: 1400, h: 900, scheme: 'light' },
    { name: 'laptop-dark', w: 1024, h: 768, scheme: 'dark' },
    { name: 'mobile-light', w: 390, h: 844, scheme: 'light' }];
  for (const S of SETUPS) {
    const p = await b.newPage();
    await p.setViewport({ width: S.w, height: S.h });
    await p.emulateMediaFeatures([{ name: 'prefers-color-scheme', value: S.scheme }]);
    p.on('console', m => { if (m.type() === 'error') add('critical', 'console error: ' + m.text().slice(0, 200)); });
    p.on('pageerror', e => add('critical', 'JS exception: ' + String(e).slice(0, 200)));
    p.on('response', r => { if (r.status() >= 400) add('major', 'HTTP ' + r.status() + ' ' + r.url().replace(/^https?:\/\/[^/]+/, '')); });
    p.on('requestfailed', r => add('major', 'request failed ' + r.url().replace(/^https?:\/\/[^/]+/, '')));
    const settle = () => p.waitForFunction(() => !document.documentElement.classList.contains('shiny-busy') && ![...document.querySelectorAll('.recalculating')].some(e => e.offsetParent), { timeout: 30000 }).catch(() => add('major', 'app stayed busy > 30 s'));
    const nav = async v => { await p.evaluate(v => Shiny.setInputValue('studio_nav', v, { priority: 'event' }), v); await sleep(900); await settle(); };
    const vclick = async sel => {   // waits up to 6 s for a visible match (wizards render lazily)
      for (let t = 0; t < 30; t++) {
        const ok = await p.evaluate(s => { const e = [...document.querySelectorAll(s)].find(e => e.offsetParent && !e.disabled); if (!e) return false; e.click(); return true; }, sel);
        if (ok) return; await sleep(200);
      }
      throw new Error('no visible/enabled element: ' + sel + ' | visible buttons: ' + (await p.evaluate(() => [...document.querySelectorAll('button')].filter(e => e.offsetParent).map(e => (e.className + ':' + e.textContent.trim().slice(0, 15) + (e.disabled ? '(disabled)' : ''))).join(' ; ').slice(0, 300))));
    };
    const shot = async n => { if (SHOTS) await p.screenshot({ path: path.join(OUT, `${S.name}-${n}.png`), fullPage: true }); };
    const step = async (name, fn) => { where = `${S.name} / ${name}`; try { await fn(); await settle(); await audit(p); await shot(name.replace(/\W+/g, '-')); } catch (e) { add('critical', 'step failed: ' + String(e.message || e).slice(0, 200)); } };

    where = S.name;
    await p.goto(`http://127.0.0.1:${PORT}`, { waitUntil: 'networkidle0' });
    await step('landing', async () => { await nav('landing'); });
    await step('datasets', async () => { await nav('datasets'); });
    await step('new', async () => { await nav('new'); });
    await step('load-iris', async () => { await p.click('button[id$="sample_iris"]'); await sleep(3000); });
    await step('dataset', async () => { await nav('dataset'); });
    for (const f of FLOWS) {
      await step('wizard-' + f.id, async () => {
        await nav('wiz-' + f.id); await sleep(600);
        const used = new Set();
        for (const r of f.roles) {
          const pool = (r.accepts === 'categorical' ? CAT : r.accepts === 'numeric' ? NUM : NUM.concat(CAT)).filter(v => !used.has(v));
          const pick = pool.slice(0, r.multiple ? 2 : 1);   // fills optional roles too, so every code path of the analysis runs
          for (const v of pick) { used.add(v); await vclick(`.chip-list .chip[data-var="${v}"]`); await sleep(150); await vclick(`.role-slot[data-role="${r.name}"]`); await sleep(250); }
        }
        await audit(p);                                   // slots filled
        await vclick('.wiz-foot button[id$="-preview"]'); await sleep(2500);   // run (one-page wizard)
        await settle();
        const tabs = await p.evaluate(() => [...document.querySelectorAll('.tab-btn')].filter(e => e.offsetParent).length);
        if (!tabs) add('major', 'no result tabs after running');
        for (let i = 0; i < tabs; i++) { await p.evaluate(i => [...document.querySelectorAll('.tab-btn')].filter(e => e.offsetParent)[i].click(), i); await sleep(900); await settle(); await audit(p); }
        await vclick('.wiz-foot button[id$="-save"]'); await sleep(1500);   // save to project
      });
    }
    for (const v of ['project', 'report']) await step(v, async () => { await nav(v); await sleep(1200); });
    await step('back-to-landing', async () => { await nav('landing'); await sleep(1500); });
    await p.close();
  }
  await b.close();
  const n = k => findings.filter(f => f.sev === k).length;
  console.log(`\nSUMMARY critical=${n('critical')} major=${n('major')} minor=${n('minor')}`);
  process.exit(findings.some(f => f.sev !== 'minor') ? 1 : 0);
})().catch(e => { console.error(e); process.exit(2); });
