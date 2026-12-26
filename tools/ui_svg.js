// Runs inside the page after ui_layout.js: the tree already laid out -> SVG with named layers and live text, for Figma.
const esc = s => String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
window.toSvg = (tree, w, h) => {
  let defs = '', id = 0;
  const r = v => Math.round(v * 100) / 100;
  const gradient = (g, base) => {
    const at = (list, t) => { let a = list[0]; for (const s of list) { if (s[0] >= t) { const k = s[0] === a[0] ? 0 : (t - a[0]) / (s[0] - a[0]); return s.slice(1).map((v, i) => a[i + 1] + (v - a[i + 1]) * k); } a = s; } return a.slice(1); };
    const stops = [...new Set([...g.Color, ...g.Transparency].map(s => s[0]))].sort((a, b) => a - b);
    const a = g.Rotation * Math.PI / 180, x = Math.cos(a) / 2, y = Math.sin(a) / 2;
    defs += `<linearGradient id="g${++id}" x1="${r(.5 - x)}" y1="${r(.5 - y)}" x2="${r(.5 + x)}" y2="${r(.5 + y)}">${stops.map(t => `<stop offset="${r(t)}" stop-color="${css(at(g.Color, t).map((v, i) => v * base[i]))}" stop-opacity="${r(1 - at(g.Transparency, t)[0])}"/>`).join('')}</linearGradient>`;
    return `url(#g${id})`;
  };
  const draw = n => {
    const corner = ui(n, 'UICorner'), g = ui(n, 'UIGradient'), k = Math.min(n.w, n.h);
    const rad = corner ? Math.min(corner.CornerRadius[0] * k + corner.CornerRadius[1] * n.k, k / 2) : 0;
    let out = '';
    if (n.BackgroundTransparency < 1) out += `<rect width="${r(n.w)}" height="${r(n.h)}" rx="${r(rad)}" fill="${g ? gradient(g, n.BackgroundColor3) : css(n.BackgroundColor3)}" fill-opacity="${r(1 - n.BackgroundTransparency)}"/>`;
    for (const s of n.kids.filter(c => c.class === 'UIStroke' && c.Enabled !== false && !(c.ApplyStrokeMode === 'Contextual' && n.Text !== undefined))) {
      const t = s.Thickness * n.k, sg = ui(s, 'UIGradient');
      out += `<rect x="${r(-t / 2)}" y="${r(-t / 2)}" width="${r(n.w + t)}" height="${r(n.h + t)}" rx="${r(rad && rad + t / 2)}" fill="none" stroke="${sg ? gradient(sg, s.Color) : css(s.Color)}" stroke-width="${r(t)}" stroke-opacity="${r(1 - s.Transparency)}"/>`;
    }
    if (n.png) out += `<image width="${r(n.w)}" height="${r(n.h)}" href="${n.png}"/>`;
    if (n.text && n.Text !== '' && n.TextTransparency < 1) {
      const T = n.text, P = n.pad, cw = n.w - P[0] - P[2], ch = n.h - P[1] - P[3], f = FONT(n.FontFace), s = n.kids.find(c => c.class === 'UIStroke' && c.Enabled !== false);
      let y = P[1] + (n.TextYAlignment === 'Top' ? 0 : n.TextYAlignment === 'Bottom' ? ch - T.h : (ch - T.h) / 2);
      const [ax, x] = n.TextXAlignment === 'Left' ? ['start', P[0]] : n.TextXAlignment === 'Right' ? ['end', P[0] + cw] : ['middle', P[0] + cw / 2];
      ctx.font = `${f[1]} ${em(f, T.size)}px "${f[0]}"`; const m = ctx.measureText('A');
      const base = (T.size - m.fontBoundingBoxAscent - m.fontBoundingBoxDescent) / 2 + m.fontBoundingBoxAscent;
      const face = `font-family="${f[0]}" font-weight="${f[1]}" font-size="${r(em(f, T.size))}" text-anchor="${ax}" x="${r(x)}"`;
      for (const [line] of T.rows) {
        const text = esc(line.replace(/\uE002/g, '\u2B22')), at = `${face} y="${r(y + base)}"`;
        if (s) out += `<text ${at} fill="none" stroke="${css(s.Color)}" stroke-width="${r(s.Thickness * n.k * 2)}" stroke-linejoin="round">${text}</text>`;
        out += `<text ${at} fill="${css(n.TextColor3)}" fill-opacity="${r(1 - n.TextTransparency)}">${text}</text>`; y += T.size;
      }
    }
    let inner = n.kids.filter(c => isGui(c) && c.Visible !== false).map((c, i) => [c, i]).sort((a, b) => (a[0].ZIndex ?? 1) - (b[0].ZIndex ?? 1) || a[1] - b[1]).map(([c]) => draw(c)).join('');
    if (inner && (n.ClipsDescendants || n.class === 'ScrollingFrame' || n.class === 'CanvasGroup')) { defs += `<clipPath id="c${++id}"><rect width="${r(n.w)}" height="${r(n.h)}"/></clipPath>`; inner = `<g clip-path="url(#c${id})">${inner}</g>`; }
    out += inner;
    return out && `<g id="${esc(n.name)}" transform="translate(${r(n.x)} ${r(n.y)})${n.Rotation ? ` rotate(${r(n.Rotation)} ${r(n.w / 2)} ${r(n.h / 2)})` : ''}"${n.GroupTransparency ? ` opacity="${r(1 - n.GroupTransparency)}"` : ''}>${out}</g>`;
  };
  const body = draw(tree);
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}"><defs>${defs}</defs>${body}</svg>`;
};
