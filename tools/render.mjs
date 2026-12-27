// Renders .rbxm/.rbxl geometry to PNG without Studio (three.js in headless Chromium).
//   node tools/render.mjs <model.rbxm> <out.png> [--cam x,y,z] [--at x,y,z] [--fov 50] [--size 1600x900]
//        [--shots shots.json]   [{out, cam:[x,y,z], at:[x,y,z], fov}] = many shots, one load
//        [--filter A.B.C]       only descendants of that path      [--sky #8fd0ff] [--fog 0.0006]
// Without --cam the model is framed from the front-right. Approximation: no Roblox lighting or studs.
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync, mkdirSync, existsSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
const here = dirname(fileURLToPath(import.meta.url));
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const args = process.argv.slice(2), opt = {}, pos = [];
for (let i = 0; i < args.length; i++) args[i].startsWith('--') ? (opt[args[i].slice(2)] = args[++i]) : pos.push(args[i]);
const [model, out] = pos;
const v3 = s => s && s.split(',').map(Number);
const json = execFileSync('lune', ['run', resolve(here, 'dump_parts'), model, opt.filter ?? ''], { maxBuffer: 1 << 30 }).toString();
const three = ['/home/user/tools/three/node_modules/three/build/three.module.js', resolve(here, '../node_modules/three/build/three.module.js')].find(existsSync);
if (!three) throw new Error('three not found: npm i three');
const core = readFileSync(dirname(three) + '/three.core.js', 'utf8');
const [w, h] = (opt.size ?? '1600x900').split('x').map(Number);
const shots = opt.shots ? JSON.parse(readFileSync(opt.shots)) : [{ out, cam: v3(opt.cam), at: v3(opt.at), fov: +(opt.fov ?? 50) }];
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await browser.newPage({ viewport: { width: w, height: h } });
page.on('console', m => m.type() === 'error' && console.error(m.text()));
page.on('pageerror', e => console.error(e));
await page.route('http://r.local/**', r => {
  const u = new URL(r.request().url()).pathname;
  const body = u.startsWith('/mesh/') ? readFileSync(resolve(here, '../assets/meshes', u.slice(6)), 'utf8') : u === '/three.module.js' ? readFileSync(three, 'utf8') : u === '/three.core.js' ? core : u === '/parts.json' ? json : '<body style="margin:0"></body>';
  r.fulfill({ body, contentType: u.endsWith('.js') ? 'text/javascript' : u.endsWith('.json') ? 'application/json' : 'text/html' });
});
await page.goto('http://r.local/');
const stats = await page.evaluate(async ({ w, h, sky, fog }) => {
  const T = await import('http://r.local/three.module.js');
  const all = await (await fetch('http://r.local/parts.json')).json();
  const parts = all.filter(p => !p.mesh), props = {};
  for (const p of all) if (p.mesh) (props[p.mesh] ??= []).push(p);
  const scene = new T.Scene(); scene.background = new T.Color(sky); if (fog > 0) scene.fog = new T.FogExp2(sky, fog);
  scene.add(new T.HemisphereLight(0xdfefff, 0x8a7f9a, 1.7));
  const sun = new T.DirectionalLight(0xfff2d8, 2.6); scene.add(sun, sun.target);
  sun.castShadow = true; sun.shadow.mapSize.set(4096, 4096); sun.shadow.bias = -0.0004; sun.shadow.normalBias = 0.05;
  const wedge = () => { const g = new T.BufferGeometry(); const a = -.5, b = .5; // slope rises toward +Z like Roblox
    const V = { A: [a, a, a], B: [b, a, a], C: [b, a, b], D: [a, a, b], E: [a, b, b], F: [b, b, b] };
    const tri = [['A','B','C'],['A','C','D'],['D','C','F'],['D','F','E'],['A','F','B'],['A','E','F'],['A','D','E'],['B','F','C']];
    g.setAttribute('position', new T.Float32BufferAttribute(tri.flatMap(t => t.flatMap(k => V[k])), 3)); g.computeVertexNormals(); return g; };
  const corner = () => { const g = new T.BufferGeometry(); const a = -.5, b = .5; // peak at +X,-Z
    const V = { A: [a, a, a], B: [b, a, a], C: [b, a, b], D: [a, a, b], P: [b, b, a] };
    const tri = [['A','B','C'],['A','C','D'],['A','P','B'],['B','P','C'],['D','C','P'],['A','D','P']];
    g.setAttribute('position', new T.Float32BufferAttribute(tri.flatMap(t => t.flatMap(k => V[k])), 3)); g.computeVertexNormals(); return g; };
  const cyl = new T.CylinderGeometry(.5, .5, 1, 20); cyl.rotateZ(Math.PI / 2);
  const geo = { Block: new T.BoxGeometry(1, 1, 1), Ball: new T.SphereGeometry(.5, 20, 14), Cylinder: cyl, Wedge: wedge(), Corner: corner() };
  const groups = {}; const box = new T.Box3();
  for (const p of parts) { const k = `${p.k}|${p.n ? 1 : 0}|${p.t.toFixed(1)}`; (groups[k] ??= []).push(p); }
  const m = new T.Matrix4(), s = new T.Matrix4(), c = new T.Color();
  for (const [k, list] of Object.entries(groups)) {
    const [shape, neon, t] = k.split('|'); const op = { side: T.DoubleSide, transparent: +t > 0, opacity: 1 - +t, depthWrite: +t < .3 };
    const mesh = new T.InstancedMesh(geo[shape], neon === '1' ? new T.MeshBasicMaterial(op) : new T.MeshLambertMaterial(op), list.length);
    list.forEach((p, i) => { const f = p.c; m.set(f[3], f[4], f[5], f[0], f[6], f[7], f[8], f[1], f[9], f[10], f[11], f[2], 0, 0, 0, 1);
      let [x, y, z] = p.s; if (shape === 'Ball') x = y = z = Math.min(x, y, z); if (shape === 'Cylinder') y = z = Math.min(y, z);
      m.multiply(s.makeScale(x, y, z)); mesh.setMatrixAt(i, m); mesh.setColorAt(i, c.setRGB(...p.rgb, T.SRGBColorSpace)); box.expandByPoint(new T.Vector3(f[0], f[1], f[2])); });
    mesh.castShadow = +t < .5 && neon !== '1'; mesh.receiveShadow = true; mesh.frustumCulled = false; scene.add(mesh);
  }
  for (const [name, list] of Object.entries(props)) { // sculpted meshes, same layout as MeshLibrary.luau
    const doc = await (await fetch(`http://r.local/mesh/${name}.json`)).json();
    for (const p of doc.pieces) {
      const raw = Uint8Array.from(atob(p.data), ch => ch.charCodeAt(0)), d = new DataView(raw.buffer), nv = d.getUint16(0, true), nt = d.getUint16(2, true);
      const at = new Float32Array(nv * 3), col = new Float32Array(nv * 3), idx = new Uint16Array(nt * 3); let o = 4;
      for (let i = 0; i < nv * 3; i++, o += 2) at[i] = p.pos[i % 3] + (d.getUint16(o, true) / 65535 - .5) * p.size[i % 3];
      const base = new T.Color('#' + p.color), cc = new T.Color();
      for (let i = 0; i < nv; i++, o += 3) { cc.setRGB(raw[o] / 255, raw[o + 1] / 255, raw[o + 2] / 255, T.SRGBColorSpace).multiply(base); col.set([cc.r, cc.g, cc.b], i * 3); }
      for (let i = 0; i < nt * 3; i++, o += 2) idx[i] = d.getUint16(o, true);
      const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(at, 3)); g.setAttribute('color', new T.BufferAttribute(col, 3)); g.setIndex(new T.BufferAttribute(idx, 1)); g.computeVertexNormals();
      const op = { vertexColors: true, transparent: p.alpha > 0, opacity: 1 - p.alpha };
      const mesh = new T.InstancedMesh(g, p.neon ? new T.MeshBasicMaterial(op) : new T.MeshLambertMaterial(op), list.length);
      list.forEach((q, i) => { const f = q.c; m.set(f[3], f[4], f[5], f[0], f[6], f[7], f[8], f[1], f[9], f[10], f[11], f[2], 0, 0, 0, 1); m.multiply(s.makeScale(q.z, q.z, q.z)); mesh.setMatrixAt(i, m); box.expandByPoint(new T.Vector3(f[0], f[1], f[2])); });
      mesh.castShadow = !p.neon; mesh.receiveShadow = true; mesh.frustumCulled = false; scene.add(mesh);
    }
  }
  const r = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); r.setSize(w, h); r.shadowMap.enabled = true; r.shadowMap.type = T.PCFShadowMap;
  document.body.append(r.domElement);
  window.shot = ({ cam, at, fov }) => {
    const mid = box.getCenter(new T.Vector3()), size = box.getSize(new T.Vector3()).length() || 5;
    const A = at ? new T.Vector3(...at) : mid, C = cam ? new T.Vector3(...cam) : mid.clone().add(new T.Vector3(.55, .4, -.75).normalize().multiplyScalar(size * 1.25 + 3));
    const d = Math.min(Math.max(C.distanceTo(A) * 1.6, 20), 900);
    sun.target.position.copy(A); sun.position.copy(A).add(new T.Vector3(.5, .9, -.45).multiplyScalar(d * 1.2));
    Object.assign(sun.shadow.camera, { left: -d, right: d, top: d, bottom: -d, near: 1, far: d * 4 }); sun.shadow.camera.updateProjectionMatrix(); r.shadowMap.needsUpdate = true;
    const camera = new T.PerspectiveCamera(fov ?? 50, w / h, .1, 8000); camera.position.copy(C); camera.lookAt(A); r.render(scene, camera);
  };
  const q = parts.length; return { parts: q, meshes: all.length - q, min: box.min.toArray(), max: box.max.toArray() };
}, { w, h, sky: opt.sky ?? '#8fd0ff', fog: +(opt.fog ?? 0) });
console.log(JSON.stringify(stats));
for (const s of shots) {
  await page.evaluate(s => window.shot(s), s);
  mkdirSync(dirname(resolve(s.out)), { recursive: true });
  writeFileSync(s.out, await page.screenshot({ type: s.out.endsWith('.jpg') ? 'jpeg' : 'png' }));
  console.log(s.out);
}
await browser.close();
