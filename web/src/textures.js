// Textures PBR générées au démarrage (couleur + relief + rugosité),
// pour ne dépendre d'aucun fichier image externe.
import * as THREE from "three";
import { fbm, voronoi, vnoise } from "./noise.js";

const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const mix = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };

let maxAniso = 8;
export function setAnisotropy(n) { maxAniso = n; }

/**
 * painter(u, v, o) remplit o.h (hauteur 0..1), o.r/g/b (0..1, sRGB), o.ro (rugosité).
 * Renvoie { map, normalMap, roughnessMap }.
 */
export function makePBR(size, painter, { normalStrength = 2.5, repeat = 1 } = {}) {
  const n = size * size;
  const H = new Float32Array(n);
  const col = document.createElement("canvas");
  col.width = col.height = size;
  const rough = document.createElement("canvas");
  rough.width = rough.height = size;
  const nor = document.createElement("canvas");
  nor.width = nor.height = size;
  const cc = col.getContext("2d"), rc = rough.getContext("2d"), nc = nor.getContext("2d");
  const ci = cc.createImageData(size, size), ri = rc.createImageData(size, size), ni = nc.createImageData(size, size);
  const o = { h: 0, r: 0, g: 0, b: 0, ro: 0.8 };
  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      o.h = 0.5; o.r = o.g = o.b = 0.5; o.ro = 0.8;
      painter(x / size, y / size, o);
      const i = y * size + x, k = i * 4;
      H[i] = o.h;
      ci.data[k] = clamp(o.r) * 255; ci.data[k + 1] = clamp(o.g) * 255; ci.data[k + 2] = clamp(o.b) * 255; ci.data[k + 3] = 255;
      const r8 = clamp(o.ro) * 255;
      ri.data[k] = r8; ri.data[k + 1] = r8; ri.data[k + 2] = 0; ri.data[k + 3] = 255;
    }
  }
  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      const l = H[y * size + ((x - 1 + size) % size)], r = H[y * size + ((x + 1) % size)];
      const u = H[((y - 1 + size) % size) * size + x], d = H[((y + 1) % size) * size + x];
      let nx = (l - r) * normalStrength * size / 256, ny = (u - d) * normalStrength * size / 256, nz = 1;
      const len = Math.hypot(nx, ny, nz);
      nx /= len; ny /= len; nz /= len;
      const k = (y * size + x) * 4;
      ni.data[k] = (nx * 0.5 + 0.5) * 255; ni.data[k + 1] = (-ny * 0.5 + 0.5) * 255; ni.data[k + 2] = (nz * 0.5 + 0.5) * 255; ni.data[k + 3] = 255;
    }
  }
  cc.putImageData(ci, 0, 0); rc.putImageData(ri, 0, 0); nc.putImageData(ni, 0, 0);
  const tex = (c, srgb) => {
    const t = new THREE.CanvasTexture(c);
    t.wrapS = t.wrapT = THREE.RepeatWrapping;
    t.repeat.set(repeat, repeat);
    t.anisotropy = maxAniso;
    t.colorSpace = srgb ? THREE.SRGBColorSpace : THREE.NoColorSpace;
    t.generateMipmaps = true;
    t.minFilter = THREE.LinearMipmapLinearFilter;
    return t;
  };
  return { map: tex(col, true), normalMap: tex(nor, false), roughnessMap: tex(rough, false) };
}

function rgb(o, hex, k = 1) {
  o.r = ((hex >> 16) & 255) / 255 * k;
  o.g = ((hex >> 8) & 255) / 255 * k;
  o.b = (hex & 255) / 255 * k;
}
function mixRGB(o, a, b, t) {
  o.r = mix(((a >> 16) & 255) / 255, ((b >> 16) & 255) / 255, t);
  o.g = mix(((a >> 8) & 255) / 255, ((b >> 8) & 255) / 255, t);
  o.b = mix((a & 255) / 255, (b & 255) / 255, t);
}
function tint(o, k) { o.r *= k; o.g *= k; o.b *= k; }

// ---------------------------------------------------------------- peintres

/** Dalles de pierre irrégulières avec joints (allée du sanctuaire). */
export function stoneSlabs(u, v, o) {
  const c = voronoi(u, v, 6, 3, 0.8);
  const edge = c.f2 - c.f1;
  const grout = 1 - smooth(0.03, 0.12, edge);
  const d = fbm(u, v, 16, 5, 4);
  const fine = vnoise(u, v, 128, 9);
  const base = 0.5 + c.id * 0.25;
  mixRGB(o, 0x8c877d, 0xb5ad9d, c.id);
  tint(o, 0.82 + d * 0.3 + fine * 0.06);
  if (c.id < 0.18) { o.r *= 0.92; o.g *= 0.97; o.b *= 0.9; } // dalles moussues
  const moss = smooth(0.62, 0.8, fbm(u, v, 8, 4, 21)) * grout;
  o.r = mix(o.r, 0.24, moss * 0.8); o.g = mix(o.g, 0.3, moss * 0.8); o.b = mix(o.b, 0.12, moss * 0.8);
  tint(o, 1 - grout * 0.55);
  o.h = (1 - grout) * (0.75 + d * 0.25) * base + fine * 0.03;
  o.ro = 0.78 + grout * 0.2 - d * 0.08;
}

/** Gravier ratissé (cours du sanctuaire). */
export function gravel(u, v, o) {
  const c = voronoi(u, v, 72, 5, 1);
  const c2 = voronoi(u, v, 150, 6, 1);
  const pebble = Math.sqrt(Math.max(0, 1 - c.f1 * 1.6));
  const small = Math.sqrt(Math.max(0, 1 - c2.f1 * 1.8));
  const rake = 0.5 + 0.5 * Math.sin(v * Math.PI * 2 * 10 + fbm(u, v, 4, 2, 2) * 1.5);
  const big = fbm(u, v, 3, 3, 3);
  if (c.id < 0.33) mixRGB(o, 0x6d6860, 0x8a837a, c2.id);
  else if (c.id < 0.66) mixRGB(o, 0x8e877c, 0xaaa294, c2.id);
  else mixRGB(o, 0x5a5650, 0x77716a, c2.id);
  tint(o, (0.72 + pebble * 0.22 + small * 0.08) * (0.9 + big * 0.2));
  o.h = pebble * 0.55 + small * 0.25 + rake * 0.2;
  o.ro = 0.86 - pebble * 0.12;
}

/** Terre et herbe rase (sous les brins d'herbe). */
export function grassGround(u, v, o) {
  const a = fbm(u, v, 6, 5, 11), b = vnoise(u, v, 96, 12);
  const dirt = smooth(0.55, 0.72, a);
  mixRGB(o, 0x3c5a22, 0x6b5a3e, dirt);
  tint(o, 0.8 + b * 0.35);
  o.h = 0.4 + b * 0.4 - dirt * 0.2;
  o.ro = 0.95;
}

/** Bois à fibres verticales, en planches. */
export function wood(u, v, o, dark = false) {
  const plank = Math.floor(u * 4);
  const pu = u * 4 - plank;
  const warp = fbm(u, v, 4, 4, 30 + plank) * 3;
  const grain = 0.5 + 0.5 * Math.sin((pu * 18 + warp * 6 + v * 2) * Math.PI);
  const fine = vnoise(u * 2, v * 0.1, 256, 40);
  const seam = 1 - smooth(0.0, 0.03, Math.min(pu, 1 - pu));
  if (dark) mixRGB(o, 0x2b1a10, 0x4a2f1c, grain * 0.7 + fine * 0.3);
  else mixRGB(o, 0x6e4426, 0x9c6a3e, grain * 0.7 + fine * 0.3);
  tint(o, (0.85 + (plank % 2) * 0.08) * (1 - seam * 0.6));
  o.h = grain * 0.3 + fine * 0.2 + (1 - seam) * 0.5;
  o.ro = 0.62 + fine * 0.2;
}

/** Laque vermillon des torii (légèrement usée). */
export function lacquer(u, v, o) {
  const w = fbm(u, v, 8, 5, 50), s = vnoise(u, v * 0.2, 128, 51);
  mixRGB(o, 0xa5180c, 0xc72a14, w);
  const wear = smooth(0.72, 0.85, fbm(u, v, 5, 4, 52));
  o.r = mix(o.r, 0.33, wear * 0.6); o.g = mix(o.g, 0.16, wear * 0.6); o.b = mix(o.b, 0.1, wear * 0.6);
  o.h = 0.5 + s * 0.08 - wear * 0.1;
  o.ro = 0.32 + wear * 0.4 + s * 0.06;
}

/** Tuiles de toit japonaises (kawara) gris-bleu. */
export function roofTiles(u, v, o) {
  const cols = 14, rows = 18;
  const cu = u * cols, cv = v * rows;
  const fu = cu - Math.floor(cu), fv = cv - Math.floor(cv);
  const ridge = Math.sin(fu * Math.PI);           // tuile ronde
  const step = 1 - fv;                            // recouvrement
  const id = vnoise(Math.floor(cu) / cols, Math.floor(cv) / rows, 64, 60);
  const d = fbm(u, v, 8, 4, 61);
  mixRGB(o, 0x2c3440, 0x4a5462, id * 0.6 + d * 0.4);
  tint(o, 0.7 + ridge * 0.35 + step * 0.1);
  const lichen = smooth(0.7, 0.85, fbm(u, v, 6, 4, 62));
  o.r = mix(o.r, 0.45, lichen * 0.4); o.g = mix(o.g, 0.48, lichen * 0.4); o.b = mix(o.b, 0.36, lichen * 0.4);
  o.h = ridge * 0.6 + step * 0.4;
  o.ro = 0.55 + d * 0.2 + lichen * 0.2;
}

/** Enduit blanc légèrement taché. */
export function plaster(u, v, o) {
  const a = fbm(u, v, 6, 6, 70), b = vnoise(u, v, 200, 71);
  mixRGB(o, 0xd8d2c4, 0xeee9dd, a);
  const stain = smooth(0.6, 0.9, fbm(u, v * 0.4, 4, 4, 72)) * (1 - v * 0.3);
  tint(o, 1 - stain * 0.18);
  o.h = 0.5 + b * 0.15 + a * 0.1;
  o.ro = 0.92;
}

/** Écorce de cerisier (bandes horizontales, lenticelles). */
export function bark(u, v, o) {
  const a = fbm(u * 0.5, v, 8, 6, 80);
  const bands = 0.5 + 0.5 * Math.sin(v * Math.PI * 2 * 30 + a * 4);
  const cracks = smooth(0.0, 0.25, Math.abs(fbm(u, v * 0.25, 10, 4, 81) - 0.5) * 4);
  mixRGB(o, 0x2a1f1a, 0x5a4538, a * 0.6 + bands * 0.25);
  tint(o, 0.6 + cracks * 0.5);
  o.h = cracks * 0.7 + bands * 0.15;
  o.ro = 0.95;
}

/** Granit (lanternes de pierre, socles). */
export function granite(u, v, o) {
  const a = fbm(u, v, 8, 6, 90), s = vnoise(u, v, 220, 91), s2 = vnoise(u, v, 90, 92);
  mixRGB(o, 0x6f6c66, 0xa19d94, a);
  if (s > 0.82) tint(o, 0.6);
  if (s2 < 0.12) tint(o, 1.15);
  const moss = smooth(0.66, 0.82, fbm(u, v, 5, 4, 93));
  o.r = mix(o.r, 0.25, moss * 0.6); o.g = mix(o.g, 0.32, moss * 0.6); o.b = mix(o.b, 0.14, moss * 0.6);
  o.h = a * 0.6 + s * 0.2 + s2 * 0.2;
  o.ro = 0.85 - s * 0.1;
}

/** Roche de montagne. */
export function rock(u, v, o) {
  const a = fbm(u, v, 6, 6, 100), c = voronoi(u, v, 10, 101, 1);
  mixRGB(o, 0x4f4a45, 0x857c72, a);
  tint(o, 0.75 + (c.f2 - c.f1) * 0.6);
  o.h = a * 0.5 + (c.f2 - c.f1) * 0.5;
  o.ro = 0.9;
}

/** Métal peint (points de capture, plateforme). */
export function paintedMetal(u, v, o) {
  const a = fbm(u, v, 10, 5, 110), sc = vnoise(u * 0.1, v * 4, 128, 111);
  rgb(o, 0x2a3140);
  tint(o, 0.9 + a * 0.2);
  const scratch = sc > 0.93 ? 1 : 0;
  if (scratch) { o.r = o.g = o.b = 0.5; }
  o.h = 0.5 + a * 0.1 - scratch * 0.1;
  o.ro = 0.45 + a * 0.2 - scratch * 0.3;
}

/** Papier de lampion (fibres) — utilisé comme carte lumineuse. */
export function paper(u, v, o) {
  const f = vnoise(u * 0.3, v * 3, 128, 120), g = fbm(u, v, 8, 4, 121);
  rgb(o, 0xf2e6cf);
  tint(o, 0.9 + f * 0.1 + g * 0.05);
  o.h = 0.5 + f * 0.1;
  o.ro = 0.9;
}
