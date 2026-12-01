// Generates lib/shared/widgets/brand_glyphs.dart: the official Instagram,
// Facebook and LinkedIn marks as Flutter path data, so the site draws them in
// code with no icon package or image asset.
//
//   npm pack simple-icons@13.21.0 && tar -xzf simple-icons-13.21.0.tgz
//   node generate.js <path to simple-icons package/icons>
//
// The outlines come from Simple Icons (https://simpleicons.org), released
// under CC0 1.0 and kept in step with each brand's official glyph. Every
// outline is on a 24 x 24 grid. Arcs are converted to cubic Béziers here, so
// the app only needs moveTo, lineTo, cubicTo and close.
const fs = require('fs');
const path = require('path');

const iconsDir = process.argv[2];
if (!iconsDir) {
  console.error('usage: node generate.js <simple-icons package/icons dir>');
  process.exit(1);
}
const out = path.join(__dirname, '../../lib/shared/widgets/brand_glyphs.dart');
const glyphs = ['instagram', 'facebook', 'linkedin'];

/// Splits SVG path data into commands with numeric arguments.
function tokenize(d) {
  const commands = [];
  const re = /([MmLlHhVvCcSsQqTtAaZz])|(-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)/g;
  let m;
  let current = null;
  // Arc flags may be written without separators ("a.5.5 0 01..."), so flags
  // are read one character at a time below; numbers are read greedily here.
  const raw = d.replace(/,/g, ' ');
  while ((m = re.exec(raw))) {
    if (m[1]) {
      current = { cmd: m[1], args: [] };
      commands.push(current);
    } else {
      current.args.push(m[2]);
    }
  }
  return commands;
}

/// Re-splits an arc's arguments, where the two flags can be glued to the
/// numbers around them (e.g. "0 01.5.5" → 0, 0, 1, .5, .5).
function arcArgs(tokens) {
  const flat = tokens.join(' ');
  const args = [];
  let i = 0;
  const s = flat;
  const num = /^\s*(-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)/;
  while (i < s.length) {
    const slot = args.length % 7;
    const rest = s.slice(i);
    if (/^\s*$/.test(rest)) break;
    if (slot === 3 || slot === 4) {
      const f = /^\s*([01])/.exec(rest);
      args.push(Number(f[1]));
      i += f[0].length;
    } else {
      const n = num.exec(rest);
      args.push(Number(n[1]));
      i += n[0].length;
    }
  }
  return args;
}

/// Converts an SVG elliptical arc to cubic Béziers (SVG spec, appendix F.6).
function arcToCubics(x1, y1, rx, ry, phiDeg, largeArc, sweep, x2, y2) {
  if (rx === 0 || ry === 0) return [[x1, y1, x2, y2, x2, y2]];
  const phi = (phiDeg * Math.PI) / 180;
  const cos = Math.cos(phi);
  const sin = Math.sin(phi);
  const dx = (x1 - x2) / 2;
  const dy = (y1 - y2) / 2;
  const x1p = cos * dx + sin * dy;
  const y1p = -sin * dx + cos * dy;
  rx = Math.abs(rx);
  ry = Math.abs(ry);
  const lambda = (x1p * x1p) / (rx * rx) + (y1p * y1p) / (ry * ry);
  if (lambda > 1) {
    rx *= Math.sqrt(lambda);
    ry *= Math.sqrt(lambda);
  }
  const num = rx * rx * ry * ry - rx * rx * y1p * y1p - ry * ry * x1p * x1p;
  const den = rx * rx * y1p * y1p + ry * ry * x1p * x1p;
  let coef = Math.sqrt(Math.max(0, num / den));
  if (largeArc === sweep) coef = -coef;
  const cxp = (coef * rx * y1p) / ry;
  const cyp = (-coef * ry * x1p) / rx;
  const cx = cos * cxp - sin * cyp + (x1 + x2) / 2;
  const cy = sin * cxp + cos * cyp + (y1 + y2) / 2;
  const angle = (ux, uy, vx, vy) => {
    const a = Math.atan2(ux * vy - uy * vx, ux * vx + uy * vy);
    return a;
  };
  const theta1 = angle(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry);
  let delta = angle((x1p - cxp) / rx, (y1p - cyp) / ry, (-x1p - cxp) / rx, (-y1p - cyp) / ry);
  if (!sweep && delta > 0) delta -= 2 * Math.PI;
  if (sweep && delta < 0) delta += 2 * Math.PI;
  const segments = Math.max(1, Math.ceil(Math.abs(delta) / (Math.PI / 2)));
  const step = delta / segments;
  const k = (4 / 3) * Math.tan(step / 4);
  const curves = [];
  let t = theta1;
  const point = (a) => [cx + rx * Math.cos(a) * cos - ry * Math.sin(a) * sin, cy + rx * Math.cos(a) * sin + ry * Math.sin(a) * cos];
  const deriv = (a) => [-rx * Math.sin(a) * cos - ry * Math.cos(a) * sin, -rx * Math.sin(a) * sin + ry * Math.cos(a) * cos];
  for (let i = 0; i < segments; i++) {
    const t2 = t + step;
    const [px1, py1] = point(t);
    const [px2, py2] = point(t2);
    const [dx1, dy1] = deriv(t);
    const [dx2, dy2] = deriv(t2);
    curves.push([px1 + k * dx1, py1 + k * dy1, px2 - k * dx2, py2 - k * dy2, px2, py2]);
    t = t2;
  }
  // Land exactly on the end point.
  const last = curves[curves.length - 1];
  last[4] = x2;
  last[5] = y2;
  return curves;
}

/// SVG path data → [op, ...args] with absolute coordinates, where op is
/// 0 moveTo(x, y), 1 lineTo(x, y), 2 cubicTo(x1, y1, x2, y2, x, y), 3 close.
function toOps(d) {
  const ops = [];
  let x = 0;
  let y = 0;
  let startX = 0;
  let startY = 0;
  let lastCtrl = null; // reflected control point for S
  for (const { cmd, args: rawArgs } of tokenize(d)) {
    const rel = cmd === cmd.toLowerCase();
    const c = cmd.toUpperCase();
    if (c === 'Z') {
      ops.push([3]);
      x = startX;
      y = startY;
      lastCtrl = null;
      continue;
    }
    const args = c === 'A' ? arcArgs(rawArgs) : rawArgs.map(Number);
    const arity = { M: 2, L: 2, H: 1, V: 1, C: 6, S: 4, Q: 4, T: 2, A: 7 }[c];
    for (let i = 0; i < args.length; i += arity) {
      const a = args.slice(i, i + arity);
      const ox = rel ? x : 0;
      const oy = rel ? y : 0;
      let cmdNow = c;
      if (c === 'M' && i > 0) cmdNow = 'L'; // implicit lineTo after moveTo
      switch (cmdNow) {
        case 'M':
          x = a[0] + ox;
          y = a[1] + oy;
          startX = x;
          startY = y;
          ops.push([0, x, y]);
          lastCtrl = null;
          break;
        case 'L':
          x = a[0] + ox;
          y = a[1] + oy;
          ops.push([1, x, y]);
          lastCtrl = null;
          break;
        case 'H':
          x = a[0] + ox;
          ops.push([1, x, y]);
          lastCtrl = null;
          break;
        case 'V':
          y = a[0] + oy;
          ops.push([1, x, y]);
          lastCtrl = null;
          break;
        case 'C': {
          const p = [a[0] + ox, a[1] + oy, a[2] + ox, a[3] + oy, a[4] + ox, a[5] + oy];
          ops.push([2, ...p]);
          lastCtrl = [p[2], p[3]];
          x = p[4];
          y = p[5];
          break;
        }
        case 'S': {
          const c1 = lastCtrl ? [2 * x - lastCtrl[0], 2 * y - lastCtrl[1]] : [x, y];
          const p = [c1[0], c1[1], a[0] + ox, a[1] + oy, a[2] + ox, a[3] + oy];
          ops.push([2, ...p]);
          lastCtrl = [p[2], p[3]];
          x = p[4];
          y = p[5];
          break;
        }
        case 'A': {
          const ex = a[5] + ox;
          const ey = a[6] + oy;
          for (const curve of arcToCubics(x, y, a[0], a[1], a[2], a[3], a[4], ex, ey)) ops.push([2, ...curve]);
          x = ex;
          y = ey;
          lastCtrl = null;
          break;
        }
        default:
          throw new Error(`unsupported path command ${cmd}`);
      }
    }
  }
  return ops;
}

const round = (v) => Number(v.toFixed(3));
let dart = `// GENERATED by tool/brand_glyphs/generate.js — do not edit by hand.
//
// The official Instagram, Facebook and LinkedIn glyphs from Simple Icons
// 13.21.0 (https://simpleicons.org, CC0 1.0), on a 24 x 24 grid. Each list is
// a run of commands: 0 moveTo(x, y), 1 lineTo(x, y),
// 2 cubicTo(x1, y1, x2, y2, x, y), 3 close.
`;
for (const name of glyphs) {
  const svg = fs.readFileSync(path.join(iconsDir, `${name}.svg`), 'utf8');
  const d = /<path d="([^"]+)"/.exec(svg)[1];
  const ops = toOps(d);
  const flat = ops.flatMap((op) => [op[0], ...op.slice(1).map(round)]);
  const lines = [];
  for (let i = 0; i < flat.length; i += 12) lines.push('  ' + flat.slice(i, i + 12).join(', ') + ',');
  dart += `\nconst List<double> ${name}Glyph = [\n${lines.join('\n')}\n];\n`;
  console.log(`${name}: ${ops.length} commands`);
}
fs.writeFileSync(out, dart);
console.log(`wrote ${out}`);
