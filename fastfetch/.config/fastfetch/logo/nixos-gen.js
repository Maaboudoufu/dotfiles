#!/usr/bin/env node
// One-shot: bakes the spinning 3D NixOS logo of github.com/areofyl/fetch into frames for anim.js.
// Port of fetch.c's renderer (build_points + the main loop, ascii shading mode, default settings):
// char density -> heightmap -> extruded point cloud -> X+Y rotation, perspective, z-buffer, Blinn-Phong.
// Writes nixos.raw (static face-on frame, shown by fastfetch) and nixos.json (one seamless loop).
// Re-run after tweaking: node nixos-gen.js
const { execFileSync } = require("child_process");
const fs = require("fs");

// fetch spins A += 0.04 (x) and B += 0.06 (y) every 50ms; anim.js plays at 30ms, so scale the steps.
// 0.04:0.06 = 2:3, so 2 x-turns + 3 y-turns line up into a loop: N = 4π / (0.04 * 30/50) ≈ 524.
const N = Math.round(4 * Math.PI / (0.04 * 30 / 50));
const RAMP = [...".,-~:;=!*#$@"];
const K1 = 37, K2 = 5.5, SX = 0.07, SY = 0.14; // logo_height 36 -> K1 = 37
const LIGHT = [0.4082, 0.8165, -0.4082];
const BW = { 34: 97, 36: 37 }; // black & white: blue -> bright white, cyan -> grey
const COLOR = c => `\x1b[1;${BW[c] ?? 97}m`;

// --- logo: same fastfetch call fetch makes, split into cells with their colors ---
// Like load_logo_ff_colored: cut at the first cursor move, keep the trailing "\e[m" line as an empty row
// (it shifts the vertical center half a row, and fetch's look depends on that).
const raw = execFileSync("fastfetch", ["-c", "none", "-l", "nixos", "-s", "break", "--pipe", "false"], { encoding: "utf8" });
const lines = raw.split("\n").map(l => {
  l = l.replace(/\r/g, "");
  const mv = l.search(/\x1b\[[0-9;]*[A-Za-ln-z]/); // first cursor move: cut after the last color code before it
  if (mv < 0) return l;
  const sgr = [...l.slice(0, mv).matchAll(/\x1b\[[0-9;]*m/g)].at(-1);
  return l.slice(0, sgr ? sgr.index + sgr[0].length : mv);
});
while (lines.length && !lines[0]) lines.shift();
while (lines.length && !lines.at(-1)) lines.pop();
const cells = lines.map(l => {
  let color = 0; const row = [];
  for (const tok of l.match(/\x1b\[[0-9;]*m|./gu)) {
    const m = tok.match(/^\x1b\[([0-9;]*)m$/);
    if (m) { for (const n of m[1].split(";").map(Number)) if ((n >= 30 && n <= 37) || (n >= 90 && n <= 97)) color = n; else if (n === 0) color = 0; continue; }
    row.push({ ch: tok, color });
  }
  return row;
});
const R = cells.length, C = Math.max(...cells.map(r => r.length));

// char_weight_utf8, block elements only (all the nixos logo uses)
const WEIGHT = { "█": 1, "▓": 0.75, "▒": 0.5, "░": 0.25, "▀": 0.5, "▄": 0.5, "▌": 0.5, "▐": 0.5,
  "▛": 0.75, "▜": 0.75, "▙": 0.75, "▟": 0.75, "▖": 0.25, "▗": 0.25, "▘": 0.25, "▝": 0.25, " ": 0 };
const h = Array.from({ length: R }, (_, r) => Array.from({ length: C }, (_, c) => {
  const ch = cells[r][c]?.ch ?? " ";
  return ch in WEIGHT ? WEIGHT[ch] : 0.3;
}));
const H = (r, c) => (r >= 0 && r < R && c >= 0 && c < C ? h[r][c] : 0);

// --- build_points ---
const filled = h.flat().filter(v => v > 0);
const mean = filled.reduce((a, b) => a + b, 0) / filled.length;
const sd = Math.sqrt(Math.max(0, filled.reduce((a, b) => a + b * b, 0) / filled.length - mean * mean));
const zmax = 0.18 * (sd < 0.25 ? 1 + 2 * (0.25 - sd) / 0.25 : 1); // auto depth boost for flat logos
const cx = (C - 1) / 2, cy = (R - 1) / 2;
const pts = [];
for (let r = 0; r < R; r++) for (let c = 0; c < C; c++) {
  const v = h[r][c]; if (v <= 0) continue;
  // heightmap normal by finite differences
  const dx = (c > 0 && c < C - 1 ? (h[r][c + 1] - h[r][c - 1]) / 2 : c === 0 ? H(r, 1) - v : v - h[r][c - 1]) / SX;
  const dy = (r > 0 && r < R - 1 ? (h[r + 1][c] - h[r - 1][c]) / 2 : r === 0 ? H(1, c) - v : v - h[r - 1][c]) / SY;
  const l = Math.hypot(dx, dy, 1), gn = [-dx / l, dy / l, 1 / l];
  let edge = false, ex = 0, ey = 0;
  for (let dr = -1; dr <= 1; dr++) for (let dc = -1; dc <= 1; dc++) {
    if (!dr && !dc) continue;
    const nh = H(r + dr, c + dc);
    if (nh <= 0) edge = true;
    if (nh < v) { ex += dc; ey -= dr; }
  }
  const el = Math.hypot(ex, ey) || 1; ex /= el; ey /= el;
  const layers = edge || v < 0.15 ? 2 : 6, zr = v * zmax;
  for (let k = 0; k < layers; k++) {
    const tn = k / (layers - 1) * 2 - 1, side = Math.sqrt(1 - tn * tn);
    const n = k === 0 ? [gn[0], gn[1], -gn[2]] : k === layers - 1 ? gn : [ex * side, ey * side, tn];
    pts.push({ x: (c - cx) * SX, y: (cy - r) * SY, z: tn * zr, n, color: cells[r][c].color });
  }
}

// --- main loop render: rotate x (A) then y (B), project, z-buffer, light ---
const hl = (() => { const v = [LIGHT[0], LIGHT[1], LIGHT[2] - 1], l = Math.hypot(...v); return v.map(x => x / l); })();
// fetch puts the face-on top at row 1 (y_center = face_up + 1); keep that fraction, it decides row binning.
const faceUp = Math.max(...pts.map(p => K1 * p.y / (p.z + K2)));
const CW = 120, CH = 60, HX = CW / 2, YC = faceUp + 1 + 15; // oversized canvas (+15 rows headroom), cropped below
const render = (i, A = i * 4 * Math.PI / N, B = i * 6 * Math.PI / N) => {
  const cA = Math.cos(A), sA = Math.sin(A), cB = Math.cos(B), sB = Math.sin(B);
  const z = new Float32Array(CW * CH), lum = new Float32Array(CW * CH), col = new Int32Array(CW * CH);
  for (const p of pts) {
    const y1 = p.y * cA - p.z * sA, z1 = p.y * sA + p.z * cA;
    const x2 = p.x * cB + z1 * sB, z2 = -p.x * sB + z1 * cB;
    const ny1 = p.n[1] * cA - p.n[2] * sA, nz1 = p.n[1] * sA + p.n[2] * cA;
    const nx2 = p.n[0] * cB + nz1 * sB, nz2 = -p.n[0] * sB + nz1 * cB;
    const zc = z2 + K2; if (zc < 0.1) continue;
    const ooz = 1 / zc;
    const xs = Math.trunc(HX + 2 * K1 * x2 * ooz), ys = Math.trunc(YC - K1 * y1 * ooz);
    if (xs < 0 || xs >= CW || ys < 0 || ys >= CH) continue;
    const j = ys * CW + xs;
    if (ooz > z[j]) {
      const diff = Math.max(0, nx2 * LIGHT[0] + ny1 * LIGHT[1] + nz2 * LIGHT[2]);
      const spec = Math.max(0, nx2 * hl[0] + ny1 * hl[1] + nz2 * hl[2]) ** 8;
      z[j] = ooz; lum[j] = Math.min(1, 0.08 + 0.62 * diff + 0.30 * spec); col[j] = p.color;
    }
  }
  return { z, lum, col };
};
const bufs = Array.from({ length: N }, (_, i) => render(i));

// Crop to the union of every frame's ink so the logo width fastfetch reserves stays fixed.
let x0 = CW, x1 = -1, y0 = CH, y1 = -1;
for (const { z } of bufs) for (let j = 0; j < z.length; j++) if (z[j] > 0) {
  const x = j % CW, y = (j / CW) | 0;
  x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y);
}
const toLines = ({ z, lum, col }) => {
  const out = [];
  for (let y = y0; y <= y1; y++) {
    let s = "", cur = -1;
    for (let x = x0; x <= x1; x++) {
      const j = y * CW + x;
      if (z[j] <= 0) { if (cur !== -1) { s += "\x1b[0m"; cur = -1; } s += " "; continue; }
      if (col[j] !== cur) { s += COLOR(col[j]); cur = col[j]; }
      s += RAMP[Math.min(RAMP.length - 1, Math.round(lum[j] * (RAMP.length - 1)))];
    }
    out.push(s + "\x1b[0m");
  }
  return out;
};
const frames = bufs.map(toLines);
fs.writeFileSync(__dirname + "/nixos.raw", frames[0].join("\n") + "\n");
fs.writeFileSync(__dirname + "/nixos.json", JSON.stringify(frames));
console.log(`${N} frames, ${x1 - x0 + 1}x${y1 - y0 + 1}, ${pts.length} points`);
