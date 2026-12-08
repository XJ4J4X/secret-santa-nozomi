// Bac à étoiles : simulation faite par le serveur (une seule vérité pour tous les joueurs).
// Chaque case = 1 octet : type (4 bits bas) + teinte (4 bits hauts).
"use strict";
const W = 240, H = 150, N = W * H;
const E = { EMPTY: 0, DUST: 1, WATER: 2, WALL: 3, FIRE: 4, FLOWER: 5, SNOW: 6, STEAM: 7, WISH: 8 };
const POWDERS = new Set([E.DUST, E.SNOW, E.WATER, E.WISH, E.FIRE]);

// police pixel 5x7 pour écrire NOZOMI en cristal
const GLYPH = {
  N: ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
  O: ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
  Z: ["11111", "00001", "00010", "00100", "01000", "10000", "11111"],
  M: ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
  I: ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
};

function hash(x, y, s) { return (((x * 73856093) ^ (y * 19349663) ^ (s * 83492791)) >>> 0) % 100; }

class Sand {
  constructor() {
    this.t = new Uint8Array(N); this.tint = new Uint8Array(N); this.life = new Uint16Array(N);
    this.stamp = new Uint8Array(N); this.dirty = new Uint8Array(N); this.dl = []; this.frame = 1;
    this.writeName();
  }
  mark(i) { if (!this.dirty[i]) { this.dirty[i] = 1; this.dl.push(i); } }
  set(i, ty) {
    this.t[i] = ty; this.tint[i] = (Math.random() * 16) | 0;
    this.life[i] = ty === E.FIRE ? 40 + Math.random() * 50 : ty === E.STEAM ? 150 + Math.random() * 150 : ty === E.WISH ? 220 + Math.random() * 200 : 0;
    this.mark(i);
  }
  swap(i, j) {
    const a = this.t, b = this.tint, l = this.life;
    let v = a[i]; a[i] = a[j]; a[j] = v; v = b[i]; b[i] = b[j]; b[j] = v; v = l[i]; l[i] = l[j]; l[j] = v;
    this.stamp[j] = this.frame; this.mark(i); this.mark(j);
  }
  writeName() {
    const word = "NOZOMI", sc = 5, gw = 5 * sc, gap = 6, total = word.length * gw + (word.length - 1) * gap;
    let x0 = Math.floor((W - total) / 2); const y0 = Math.floor(H * 0.55 - 3.5 * sc);
    for (const ch of word) {
      const g = GLYPH[ch];
      for (let gy = 0; gy < 7; gy++) for (let gx = 0; gx < 5; gx++) if (g[gy][gx] === "1")
        for (let dy = 0; dy < sc; dy++) for (let dx = 0; dx < sc; dx++) { const X = x0 + gx * sc + dx, Y = y0 + gy * sc + dy; if (X >= 0 && Y >= 0 && X < W && Y < H) this.set(Y * W + X, E.WALL); }
      x0 += gw + gap;
    }
  }
  clear() { this.t.fill(0); this.tint.fill(0); this.life.fill(0); }
  nb(x, y, ty) {
    for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) {
      if (!dx && !dy) continue; const X = x + dx, Y = y + dy;
      if (X < 0 || Y < 0 || X >= W || Y >= H) continue; const j = Y * W + X; if (this.t[j] === ty) return j;
    }
    return -1;
  }
  free(X, Y, ok) { if (X < 0 || Y < 0 || X >= W || Y >= H) return -1; const j = Y * W + X; return ok(this.t[j]) ? j : -1; }
  step() {
    this.frame = this.frame % 250 + 1; const T = this.t;
    for (let y = H - 1; y >= 0; y--) {
      const ltr = Math.random() < 0.5;
      for (let k = 0; k < W; k++) {
        const x = ltr ? k : W - 1 - k, i = y * W + x, ty = T[i];
        if (!ty || this.stamp[i] === this.frame) continue;
        const dir = Math.random() < 0.5 ? -1 : 1;
        if (ty === E.DUST) {
          let j = this.free(x, y + 1, g => g === 0 || g === E.WATER || g === E.STEAM);
          if (j < 0) j = this.free(x + dir, y + 1, g => g === 0 || g === E.WATER);
          if (j < 0) j = this.free(x - dir, y + 1, g => g === 0 || g === E.WATER);
          if (j >= 0) this.swap(i, j);
        } else if (ty === E.WATER) {
          let j = this.free(x, y + 1, g => g === 0 || g === E.STEAM);
          if (j < 0) j = this.free(x + dir, y + 1, g => g === 0);
          if (j < 0) j = this.free(x + dir, y, g => g === 0);
          if (j < 0) j = this.free(x - dir, y, g => g === 0);
          if (j >= 0) this.swap(i, j);
        } else if (ty === E.SNOW) {
          if (this.nb(x, y, E.FIRE) >= 0) { this.set(i, E.WATER); continue; }
          if (Math.random() < 0.45) continue;
          let j = this.free(x, y + 1, g => g === 0); if (j < 0) j = this.free(x + dir, y + 1, g => g === 0);
          if (j >= 0) this.swap(i, j);
        } else if (ty === E.FIRE) {
          if (this.life[i]-- <= 0) { this.set(i, Math.random() < 0.15 ? E.STEAM : E.EMPTY); continue; }
          let f = this.nb(x, y, E.FLOWER); if (f >= 0 && Math.random() < 0.3) this.set(f, E.FIRE);
          f = this.nb(x, y, E.SNOW); if (f >= 0) this.set(f, E.WATER);
          f = this.nb(x, y, E.WATER); if (f >= 0) { this.set(f, E.STEAM); this.set(i, E.EMPTY); continue; }
          if (Math.random() < 0.55) { const j = this.free(x + (Math.random() < 0.5 ? -1 : Math.random() < 0.5 ? 0 : 1), y - 1, g => g === 0); if (j >= 0) this.swap(i, j); }
        } else if (ty === E.FLOWER) {
          if (Math.random() < 0.04) { const w = this.nb(x, y, E.WATER); if (w >= 0) this.set(w, E.FLOWER); }
        } else if (ty === E.STEAM) {
          if (this.life[i]-- <= 0) { this.set(i, Math.random() < 0.35 ? E.WATER : E.EMPTY); continue; }
          let j = this.free(x, y - 1, g => g === 0); if (j < 0) j = this.free(x + dir, y - 1, g => g === 0);
          if (j < 0 && Math.random() < 0.5) j = this.free(x + dir, y, g => g === 0);
          if (j >= 0) this.swap(i, j);
        } else if (ty === E.WISH) {
          if (this.life[i]-- <= 0) { this.set(i, E.EMPTY); continue; }
          if (Math.random() < 0.5) { const j = this.free(x + dir * (Math.random() < 0.4 ? 1 : 0), y - 1, g => g === 0); if (j >= 0) this.swap(i, j); }
        }
      }
    }
  }
  paint(pts, tool, brush, seed) {
    const r = Math.max(1, Math.min(8, brush | 0));
    const dot = (cx, cy) => {
      for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) {
        if (dx * dx + dy * dy > r * r) continue; const X = cx + dx, Y = cy + dy;
        if (X < 0 || Y < 0 || X >= W || Y >= H) continue; const i = Y * W + X;
        if (tool === 0) { if (this.t[i]) this.set(i, E.EMPTY); continue; }
        if (this.t[i]) continue; if (POWDERS.has(tool) && hash(X, Y, seed) >= 45) continue; this.set(i, tool);
      }
    };
    if (pts.length === 2) { dot(pts[0], pts[1]); return; }
    for (let k = 0; k + 3 < pts.length; k += 2) {
      const x0 = pts[k], y0 = pts[k + 1], x1 = pts[k + 2], y1 = pts[k + 3], n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0), 1);
      for (let s = 0; s <= n; s++) dot(Math.round(x0 + (x1 - x0) * s / n), Math.round(y0 + (y1 - y0) * s / n));
    }
  }
  byte(i) { return this.t[i] | (this.tint[i] << 4); }
  keyframe() {
    const out = Buffer.alloc(5 + N * 2); out[0] = 1; out.writeUInt16LE(W, 1); out.writeUInt16LE(H, 3);
    let o = 5, prev = this.byte(0), n = 0;
    for (let i = 0; i < N; i++) { const v = this.byte(i); if (v === prev && n < 255) n++; else { out[o++] = prev; out[o++] = n; prev = v; n = 1; } }
    out[o++] = prev; out[o++] = n;
    this.dirty.fill(0); this.dl.length = 0;
    return out.subarray(0, o);
  }
  diff() {
    const n = this.dl.length; if (!n) return null;
    const out = Buffer.alloc(5 + n * 3); out[0] = 2; out.writeUInt32LE(n, 1); let o = 5;
    for (const i of this.dl) { out.writeUInt16LE(i, o); out[o + 2] = this.byte(i); o += 3; this.dirty[i] = 0; }
    this.dl.length = 0; return out;
  }
}
module.exports = { Sand, W, H };
