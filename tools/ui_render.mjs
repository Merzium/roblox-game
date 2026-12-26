// Renders the real UI (run in tests/harness.luau) to PNG and checks its layout.
//   NODE_PATH=$(npm root -g) node tools/ui_render.mjs [filter] [--sizes 1366x768,844x390] [--lang es] [--quiet] [--svg docs/figma]
// out/ui/<scene>_<WxH>.png. Exit code 1 when a layout check fails.
// --svg: also writes each scene as an SVG with named layers, to drag into Figma.
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync, mkdirSync, existsSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
const here = dirname(fileURLToPath(import.meta.url)), root = resolve(here, '..');
const { chromium } = createRequire(import.meta.url)('playwright');
const args = process.argv.slice(2), opt = {}, pos = [];
for (let i = 0; i < args.length; i++) args[i] === '--quiet' ? (opt.quiet = 1) : args[i].startsWith('--') ? (opt[args[i].slice(2)] = args[++i]) : pos.push(args[i]);
const sizes = (opt.sizes ?? '1366x768,844x390').split(','), lang = opt.lang ?? 'es';
const T = '/home/user/tools', font = p => 'data:font/woff2;base64,' + readFileSync(`${T}/uifont/node_modules/@fontsource/${p}`).toString('base64');
const three = `${T}/three/node_modules/three/build/`;
const bg = existsSync(root + '/out/world/island_eye.png') ? `url(data:image/png;base64,${readFileSync(`${root}/out/world/island_eye.png`).toString('base64')}) center/cover` : 'linear-gradient(#58b7f5 0 45%, #a8e06a 45% 62%, #7cc94e)';
const html = `<!doctype html><style>${[['Grenze Gotisch', 'grenze-gotisch', 700], ['Titillium Web', 'titillium-web', 900], ['Titillium Web', 'titillium-web', 700]].map(([n, p, w]) => `@font-face{font-family:"${n}";font-weight:${w};src:url(${font(`${p}/files/${p}-latin-${w}-normal.woff2`)})}`).join('')}
html,body{height:100%}body{margin:0;overflow:hidden;background:${bg}}#ui{position:absolute;inset:0;overflow:hidden}.rb{position:absolute;top:7px;width:44px;height:44px;border-radius:22px;background:rgba(18,18,21,.85);z-index:9}</style><div id=ui></div><div class=rb style="left:12px"></div><div class=rb style="left:64px"></div><span style="opacity:0;font:700 20px 'Grenze Gotisch'">.</span><span style="opacity:0;font:900 20px 'Titillium Web'">.</span><span style="opacity:0;font:700 20px 'Titillium Web'">.</span>`;
mkdirSync(root + '/out/ui', { recursive: true });
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
let bad = 0, shots = 0;
for (const size of sizes) {
  const [w, h] = size.split('x').map(Number), touch = h < 500, top = 116;
  let dump;
  try { dump = execFileSync('lune', ['run', 'tools/ui_scenes', String(w), String(h), String(top), lang, pos[0] ?? ''], { cwd: root, maxBuffer: 1 << 30, stdio: ['ignore', 'pipe', 'inherit'] }).toString(); } catch { process.exit(1); }
  const page = await browser.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: touch ? 2 : 1 });
  page.on('pageerror', e => { console.error(e); bad++; });
  await page.route('http://r.local/**', r => { const u = new URL(r.request().url()).pathname; r.fulfill(u.endsWith('.js') ? { body: readFileSync(three + u.slice(1), 'utf8'), contentType: 'text/javascript' } : { body: html, contentType: 'text/html' }); });
  await page.goto('http://r.local/'); await page.addScriptTag({ path: here + '/ui_layout.js' }); if (opt.svg) { await page.addScriptTag({ path: here + '/ui_svg.js' }); await page.evaluate(() => { window.wantSvg = true; }); mkdirSync(resolve(root, opt.svg), { recursive: true }); } await page.evaluate(() => document.fonts.ready);
  for (const line of dump.split('\n').filter(l => l.startsWith('{'))) {
    shots++;
    const s = JSON.parse(line), out = `out/ui/${s.name}_${size}.png`;
    const issues = await page.evaluate(a => window.renderTree(a), { tree: s.tree, w, h, touch, top });
    writeFileSync(`${root}/${out}`, await page.screenshot());
    if (opt.svg) writeFileSync(resolve(root, opt.svg, `${s.name}_${size}.svg`), await page.evaluate(([w, h]) => window.toSvg(window.lastTree, w, h), [w, h]));
    if (!opt.quiet || issues.length) console.log(`${issues.length ? 'ISSUES' : 'ok    '} ${out}`);
    issues.forEach(i => console.log('    ' + i)); bad += issues.length;
  }
  await page.close();
}
await browser.close();
console.log(bad ? `${bad} layout issues` : `${shots} images, layout clean`);
process.exit(bad || !shots ? 1 : 0);
