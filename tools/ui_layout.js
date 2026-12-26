// Runs inside the page: Roblox GUI layout + painting (UDim2, anchors, lists, grids, padding, scale,
// automatic size, strokes, gradients) and the automatic layout checks. Used by ui_render.mjs.
const FONT = f => /Grenze/.test(f?.[0] ?? '') ? ['Grenze Gotisch', 700] : ['Titillium Web', /Heavy|900/.test(String(f?.[1])) ? 900 : 700];
const LINE = {}; // TextSize is the line height, so the em size is TextSize / LINE
const em = (f, size) => { const k = f.join(); if (!LINE[k]) { ctx.font = `${f[1]} 100px "${f[0]}"`; const m = ctx.measureText('A'); LINE[k] = (m.fontBoundingBoxAscent + m.fontBoundingBoxDescent) / 100; } return size / LINE[k]; };
const css = c => `rgb(${c.map(v => Math.round(v * 255)).join(',')})`;
const ctx = document.createElement('canvas').getContext('2d');
const norm = n => { if (!Array.isArray(n.kids)) n.kids = []; if (n.viewport && !Array.isArray(n.viewport.parts)) n.viewport.parts = []; n.kids.forEach(norm); }; // Lua encodes an empty table as {}
const ui = (n, cls) => n.kids.find(k => k.class === cls);
const isGui = n => !/^UI/.test(n.class);
function lines(n, text, size, width, wrap) {
  const face = FONT(n.FontFace), px = em(face, size); ctx.font = `${face[1]} ${px}px "${face[0]}"`;
  const w = s => ctx.measureText(s).width, out = [];
  for (const para of text.split('\n')) {
    if (!wrap) { out.push([para, w(para)]); continue; }
    let cur = '';
    for (const word of para.split(' ')) { const t = cur ? cur + ' ' + word : word; if (cur && w(t) > width + .5) { out.push([cur, w(cur)]); cur = word; } else cur = t; }
    out.push([cur, w(cur)]);
  }
  return { rows: out, w: Math.max(...out.map(o => o[1])), h: out.length * size };
}
function fitText(n, w, h, k) {
  const text = n.Text ?? '';
  if (!n.TextScaled) return { size: n.TextSize * k, ...lines(n, text, n.TextSize * k, w, n.TextWrapped) };
  let size = Math.min(100, h);
  for (; size > 4; size -= .5) { const l = lines(n, text, size, w, true); if (l.w <= w + .5 && l.h <= h + .5) return { size, ...l }; }
  return { size, ...lines(n, text, size, w, true) };
}
const U = (u, p, k) => u[0] * p + u[1] * k;
// Lays out n for a parent content box pw x ph; sets n.w n.h and children n.x n.y (relative to n).
function measure(n, pw, ph, k, forced) {
  const s = ui(n, 'UIScale')?.Scale ?? 1;
  let w = forced ? forced[0] : U(n.Size.slice(0, 2), pw, k) * s, h = forced ? forced[1] : U(n.Size.slice(2), ph, k) * s;
  const ks = k * s, max = ui(n, 'UISizeConstraint');
  if (max) { w = Math.min(Math.max(w, max.MinSize[0] * k), max.MaxSize[0] * k); h = Math.min(Math.max(h, max.MinSize[1] * k), max.MaxSize[1] * k); }
  const ar = ui(n, 'UIAspectRatioConstraint'); if (ar) { if (w / h > ar.AspectRatio) w = h * ar.AspectRatio; else h = w / ar.AspectRatio; }
  n.k = ks;
  const p = ui(n, 'UIPadding'), auto = n.AutomaticSize ?? 'None';
  const go = () => {
    const P = p ? [U(p.PaddingLeft, w, ks), U(p.PaddingTop, h, ks), U(p.PaddingRight, w, ks), U(p.PaddingBottom, h, ks)] : [0, 0, 0, 0];
    const cw = Math.max(0, w - P[0] - P[2]), ch = Math.max(0, h - P[1] - P[3]);
    const kids = n.kids.filter(c => isGui(c) && c.Visible !== false);
    const list = ui(n, 'UIListLayout'), grid = ui(n, 'UIGridLayout');
    const sorted = (list || grid) ? kids.map((c, i) => [c, i]).sort((a, b) => a[0].LayoutOrder - b[0].LayoutOrder || a[1] - b[1]).map(a => a[0]) : kids;
    let ex = 0, ey = 0;
    if (grid) {
      const gw = U(grid.CellSize.slice(0, 2), cw, ks), gh = U(grid.CellSize.slice(2), ch, ks), px = U(grid.CellPadding.slice(0, 2), cw, ks), py = U(grid.CellPadding.slice(2), ch, ks);
      const per = Math.max(1, Math.floor((cw + px + .5) / (gw + px))), used = Math.min(per, sorted.length) * (gw + px) - px;
      const off = grid.HorizontalAlignment === 'Center' ? (cw - used) / 2 : grid.HorizontalAlignment === 'Right' ? cw - used : 0;
      sorted.forEach((c, i) => { measure(c, cw, ch, ks, [gw, gh]); c.x = P[0] + off + (i % per) * (gw + px); c.y = P[1] + Math.floor(i / per) * (gh + py); ex = Math.max(ex, c.x + c.w - P[0]); ey = Math.max(ey, c.y + c.h - P[1]); });
    } else if (list) {
      const H = list.FillDirection === 'Horizontal', gap = U(list.Padding, H ? cw : ch, ks);
      sorted.forEach(c => measure(c, cw, ch, ks));
      const total = sorted.reduce((a, c) => a + (H ? c.w : c.h), 0) + gap * Math.max(0, sorted.length - 1);
      const al = (v, room) => /Center/.test(v) ? room / 2 : /Right|Bottom/.test(v) ? room : 0;
      let t = H ? al(list.HorizontalAlignment, cw - total) : al(list.VerticalAlignment, ch - total);
      sorted.forEach(c => { if (H) { c.x = P[0] + t; c.y = P[1] + al(list.VerticalAlignment, ch - c.h); t += c.w + gap; } else { c.y = P[1] + t; c.x = P[0] + al(list.HorizontalAlignment, cw - c.w); t += c.h + gap; } ex = Math.max(ex, c.x + c.w - P[0]); ey = Math.max(ey, c.y + c.h - P[1]); });
      if (H) ex = Math.max(ex, total); else ey = Math.max(ey, total);
    } else kids.forEach(c => { measure(c, cw, ch, ks); c.x = P[0] + U(c.Position.slice(0, 2), cw, ks) - c.AnchorPoint[0] * c.w; c.y = P[1] + U(c.Position.slice(2), ch, ks) - c.AnchorPoint[1] * c.h; ex = Math.max(ex, c.x + c.w - P[0]); ey = Math.max(ey, c.y + c.h - P[1]); });
    if (n.Text !== undefined) { n.text = fitText(n, cw, ch, ks); ex = Math.max(ex, n.text.w); ey = Math.max(ey, n.text.h); n.pad = P; }
    n.canvas = ey + P[1] + P[3];
    return [ex + P[0] + P[2], ey + P[1] + P[3]];
  };
  const [ex, ey] = go();
  if (auto !== 'None') { if (/X/.test(auto)) w = Math.max(forced ? forced[0] : U(n.Size.slice(0, 2), pw, k) * s, ex); if (/Y/.test(auto)) h = Math.max(U(n.Size.slice(2), ph, k) * s, ey); go(); }
  n.w = w; n.h = h;
}
const grad = (g, alpha) => {
  const stops = [];
  if (alpha) g.Transparency.forEach(([t, v]) => stops.push(`rgba(0,0,0,${1 - v}) ${t * 100}%`)); else g.Color.forEach(([t, ...c]) => stops.push(`${css(c)} ${t * 100}%`));
  return `linear-gradient(${g.Rotation + 90}deg, ${stops.join(',')})`;
};
const jobs = [];
function paint(n, host, ax, ay, info) {
  const d = document.createElement('div');
  d.style.cssText = `position:absolute;left:${n.x}px;top:${n.y}px;width:${n.w}px;height:${n.h}px;${n.Rotation ? `transform:rotate(${n.Rotation}deg);` : ''}${n.GroupTransparency ? `opacity:${1 - n.GroupTransparency};` : ''}`;
  host.append(d);
  const corner = ui(n, 'UICorner'), g = ui(n, 'UIGradient');
  const rad = corner ? Math.min(corner.CornerRadius[0] * Math.min(n.w, n.h) + corner.CornerRadius[1] * n.k, Math.min(n.w, n.h) / 2) : 0;
  const radius = corner && corner.CornerRadius[0] >= .5 && n.w !== n.h ? '50%' : rad + 'px';
  if (n.BackgroundTransparency < 1) {
    const b = document.createElement('div');
    b.style.cssText = `position:absolute;inset:0;border-radius:${corner ? (radius === '50%' ? Math.min(n.w, n.h) / 2 + 'px' : radius) : 0};background:${css(n.BackgroundColor3)};opacity:${1 - n.BackgroundTransparency};`;
    if (g) {
      if (g.Color.some(c => c.slice(1).some(v => v < 1))) { b.style.background = grad(g); b.style.backgroundBlendMode = 'normal'; if (n.BackgroundColor3.some(v => v < 1)) { b.style.background = `${grad(g)}, ${css(n.BackgroundColor3)}`; b.style.backgroundBlendMode = 'multiply'; } }
      if (g.Transparency.some(t => t[1] > 0)) b.style.maskImage = grad(g, true);
    }
    d.append(b);
  }
  for (const st of n.kids.filter(c => c.class === 'UIStroke' && c.Enabled !== false)) {
    if (st.ApplyStrokeMode === 'Contextual' && n.Text !== undefined) continue;
    const t = st.Thickness * n.k, e = document.createElement('div'), sg = ui(st, 'UIGradient');
    e.style.cssText = `position:absolute;inset:${-t}px;border:${t + 0.6}px solid ${css(st.Color)};border-radius:${corner ? (radius === '50%' ? Math.min(n.w, n.h) / 2 + t + 'px' : rad + t + 'px') : 0};opacity:${1 - st.Transparency};`;
    if (sg && sg.Transparency.some(x => x[1] > 0)) e.style.maskImage = grad(sg, true);
    d.append(e);
  }
  if (n.text && n.Text !== '' && n.TextTransparency < 1) {
    const T = n.text, P = n.pad, cw = n.w - P[0] - P[2], ch = n.h - P[1] - P[3];
    const st = n.kids.find(c => c.class === 'UIStroke' && c.Enabled !== false);
    let y = P[1] + (n.TextYAlignment === 'Top' ? 0 : n.TextYAlignment === 'Bottom' ? ch - T.h : (ch - T.h) / 2);
    T.rows.forEach(([s, w]) => {
      const x = P[0] + (n.TextXAlignment === 'Left' ? 0 : n.TextXAlignment === 'Right' ? cw - w : (cw - w) / 2), e = document.createElement('div'), f = FONT(n.FontFace);
      e.style.cssText = `position:absolute;white-space:pre;left:${x}px;top:${y}px;height:${T.size}px;line-height:${T.size}px;font:${f[1]} ${em(f, T.size)}px/${T.size}px "${f[0]}",sans-serif;color:${css(n.TextColor3)};opacity:${1 - n.TextTransparency};`;
      if (st) { e.style.webkitTextStroke = `${st.Thickness * n.k * 2}px ${css(st.Color)}`; e.style.paintOrder = 'stroke fill'; }
      e.textContent = s.replace(/\uE002/g, '\u2B22'); d.append(e); y += T.size;
    });
    const inkY = ay + n.y + P[1] + (n.TextYAlignment === 'Top' ? 0 : n.TextYAlignment === 'Bottom' ? ch - T.h : (ch - T.h) / 2);
    const inkX = ax + n.x + P[0] + (n.TextXAlignment === 'Left' ? 0 : n.TextXAlignment === 'Right' ? cw - T.w : (cw - T.w) / 2);
    if (info.icon === 0) info.texts.push({ path: info.path + '/' + n.name, s: n.Text, x: inkX, y: inkY, w: T.w, h: T.h, size: T.size, want: n.TextSize * n.k, scaled: n.TextScaled, over: Math.max(T.w - cw, n.AutomaticSize && n.AutomaticSize !== 'None' ? 0 : T.h - ch), clip: info.clip, z: info.layer });
  }
  if (n.viewport) { const c = document.createElement('canvas'); c.width = Math.round(n.w * 2); c.height = Math.round(n.h * 2); c.style.cssText = 'position:absolute;inset:0;width:100%;height:100%'; d.append(c); jobs.push([n, c]); }
  let inner = d, clip = info.clip, sy = 0;
  if (n.ClipsDescendants || n.class === 'ScrollingFrame' || n.class === 'CanvasGroup') {
    inner = document.createElement('div'); inner.style.cssText = 'position:absolute;inset:0;overflow:hidden'; d.append(inner);
    const r = [ax + n.x, ay + n.y, ax + n.x + n.w, ay + n.y + n.h]; clip = clip ? [Math.max(clip[0], r[0]), Math.max(clip[1], r[1]), Math.min(clip[2], r[2]), Math.min(clip[3], r[3])] : r;
    if (n.class === 'ScrollingFrame') {
      sy = Math.min(n.CanvasPosition?.[1] * n.k || 0, Math.max(0, n.canvas - n.h));
      if (n.canvas > n.h + 1) { const b = document.createElement('div'); const bh = n.h * n.h / n.canvas; b.style.cssText = `position:absolute;right:0;top:${sy / n.canvas * n.h}px;width:${n.ScrollBarThickness * n.k}px;height:${bh}px;border-radius:9px;background:${css(n.ScrollBarImageColor3)}`; d.append(b); }
    }
  }
  const here = { path: info.path + '/' + n.name, icon: info.icon + (n.name === 'Icon' ? 1 : 0), clip, layer: info.layer, texts: info.texts, buttons: info.buttons, groups: info.groups, scroll: info.scroll || n.class === 'ScrollingFrame' };
  const X = ax + n.x, Y = ay + n.y;
  if (n.class === 'TextButton' && n.w > 0) info.buttons.push({ path: here.path, x: X, y: Y, w: n.w, h: n.h, clip: info.clip, scroll: info.scroll });
  if (info.path.endsWith('/HUD')) info.groups.push({ path: here.path, x: X, y: Y, w: n.w, h: n.h });
  n.kids.filter(c => isGui(c) && c.Visible !== false).map((c, i) => [c, i]).sort((a, b) => (a[0].ZIndex ?? 1) - (b[0].ZIndex ?? 1) || a[1] - b[1]).forEach(([c]) => { c.y -= sy; paint(c, inner, X, Y, here); });
}
async function viewports() {
  if (!jobs.length) return;
  const T = await import('http://r.local/three.module.js');
  const r = new T.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
  const tri = (V, t) => { const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(t.flatMap(q => [...q].flatMap(c => V[c])), 3)); g.computeVertexNormals(); return g; }, a = -.5, b = .5;
  const cyl = new T.CylinderGeometry(.5, .5, 1, 20); cyl.rotateZ(Math.PI / 2);
  const geo = { Block: new T.BoxGeometry(), Ball: new T.SphereGeometry(.5, 18, 12), Cylinder: cyl,
    Wedge: tri({ A: [a, a, a], B: [b, a, a], C: [b, a, b], D: [a, a, b], E: [a, b, b], F: [b, b, b] }, ['ABC', 'ACD', 'DCF', 'DFE', 'AFB', 'AEF', 'ADE', 'BFC']),
    Corner: tri({ A: [a, a, a], B: [b, a, a], C: [b, a, b], D: [a, a, b], P: [b, b, a] }, ['ABC', 'ACD', 'APB', 'BPC', 'DCP', 'ADP']) };
  const mats = {};
  for (const [n, c] of jobs) {
    const s = new T.Scene(); s.add(new T.HemisphereLight(0xffffff, 0x9088a0, 2)); const sun = new T.DirectionalLight(0xffffff, 1.7); s.add(sun);
    const M = f => new T.Matrix4().set(f[3], f[4], f[5], f[0], f[6], f[7], f[8], f[1], f[9], f[10], f[11], f[2], 0, 0, 0, 1);
    for (const p of n.viewport.parts) {
      const rgb = p.rgb.map((v, i) => v * n.ImageColor3[i]), key = rgb.map(v => v.toFixed(2)) + '|' + p.t + p.n;
      const mat = mats[key] ??= new (p.n ? T.MeshBasicMaterial : T.MeshLambertMaterial)({ color: new T.Color().setRGB(...rgb, T.SRGBColorSpace), side: T.DoubleSide, transparent: p.t > 0, opacity: 1 - p.t });
      let [x, y, z] = p.s; if (p.k === 'Ball') x = y = z = Math.min(x, y, z); if (p.k === 'Cylinder') y = z = Math.min(y, z);
      const m = new T.Mesh(geo[p.k] ?? geo.Block, mat); m.matrixAutoUpdate = false; m.matrix = M(p.c).multiply(new T.Matrix4().makeScale(x, y, z)); s.add(m);
    }
    const cam = new T.PerspectiveCamera(n.viewport.fov, n.w / n.h, .1, 500); cam.matrixAutoUpdate = false; cam.matrix = M(n.viewport.cam); cam.matrixWorld.copy(cam.matrix); cam.matrixWorldInverse.copy(cam.matrix).invert(); cam.matrixWorldAutoUpdate = false;
    sun.position.setFromMatrixPosition(cam.matrix).add(new T.Vector3(3, 8, 0));
    r.setSize(c.width, c.height, false); r.render(s, cam); c.getContext('2d').drawImage(r.domElement, 0, 0); if (window.wantSvg) n.png = c.toDataURL();
  }
  r.dispose(); r.forceContextLoss();
}
window.renderTree = async ({ tree, w, h, touch, top }) => {
  norm(tree); jobs.length = 0; document.querySelector('#ui').innerHTML = '';
  const info = { path: '', icon: 0, clip: null, layer: '', texts: [], buttons: [], groups: [], scroll: false }, issues = [];
  tree.Size = [0, w, 0, h]; tree.Position = [0, 0, 0, 0]; tree.AnchorPoint = [0, 0]; tree.BackgroundTransparency = 1; tree.ZIndex = 1; tree.x = tree.y = 0;
  measure(tree, w, h, 1); paint(tree, document.querySelector('#ui'), 0, 0, info); await viewports();
  const seen = r => !r.clip || (r.x + r.w / 2 > r.clip[0] && r.x + r.w / 2 < r.clip[2] && r.y + r.h / 2 > r.clip[1] && r.y + r.h / 2 < r.clip[3]);
  const hit = (a, b, m) => a.x + m < b.x + b.w && b.x + m < a.x + a.w && a.y + m < b.y + b.h && b.y + m < a.y + a.h;
  for (const t of info.texts) {
    if (t.over > 1.5) issues.push(`overflow ${t.over.toFixed(0)}px  ${t.path} "${t.s}"`);
    if (t.scaled && t.size < t.want * .66) issues.push(`shrunk to ${(t.size / t.want * 100).toFixed(0)}%  ${t.path} "${t.s}"`);
    if (seen(t) && t.size < 11.95) issues.push(`tiny text ${t.size.toFixed(1)}px  ${t.path} "${t.s}"`);
    if (seen(t) && (t.x < -1 || t.y < -1 || t.x + t.w > w + 1 || t.y + t.h > h + 1)) issues.push(`off-screen  ${t.path} "${t.s}"`);
  }
  const vis = info.texts.filter(t => seen(t) && !t.path.includes('/Cartoon/')), top2 = p => p.split('/').slice(0, 4).join('/');
  for (let i = 0; i < vis.length; i++) for (let j = i + 1; j < vis.length; j++) if (top2(vis[i].path) === top2(vis[j].path) && hit(vis[i], vis[j], 4)) issues.push(`text overlap  ${vis[i].path} "${vis[i].s}" x ${vis[j].path} "${vis[j].s}"`);
  for (const b of info.buttons) {
    if (/Scrim/.test(b.path)) continue;
    if (touch && Math.min(b.w, b.h) < 43.5) issues.push(`small target ${b.w.toFixed(0)}x${b.h.toFixed(0)}  ${b.path}`);
    if (!b.scroll && (b.x < 0 || b.y < 0 || b.x + b.w > w || b.y + b.h > h)) issues.push(`button off-screen  ${b.path}`);
  }
  const bs = info.buttons.filter(b => seen(b) && !/Scrim/.test(b.path));
  for (let i = 0; i < bs.length; i++) for (let j = i + 1; j < bs.length; j++) if (top2(bs[i].path) === top2(bs[j].path) && !bs[j].path.startsWith(bs[i].path) && hit(bs[i], bs[j], 1)) issues.push(`button overlap  ${bs[i].path} x ${bs[j].path}`);
  const zones = [{ path: 'Roblox topbar', x: 0, y: 0, w: top, h: 58 }];
  if (touch) zones.push({ path: 'jump button', x: w - 95, y: h - 90, w: 70, h: 70 }, { path: 'thumbstick', x: 0, y: h - 130, w: 150, h: 130 });
  const g = [...info.groups, ...zones];
  if (info.groups.length) for (let i = 0; i < g.length; i++) for (let j = i + 1; j < g.length; j++) if (hit(g[i], g[j], 1) && !(zones.includes(g[i]) && zones.includes(g[j]))) issues.push(`HUD overlap  ${g[i].path} x ${g[j].path}`);
  window.lastTree = tree;
  return [...new Set(issues)];
};
