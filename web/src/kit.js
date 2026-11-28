// Petits outils de construction : matériaux PBR, formes, toits japonais,
// et collisions simples (cercles / boîtes / plateformes sur lesquelles on marche).
import * as THREE from "three";
import { mergeGeometries } from "three/examples/jsm/utils/BufferGeometryUtils.js";
import * as T from "./textures.js";

// ---------------------------------------------------------------- matériaux
const cache = {};
function pbr(name, size, painter, opts = {}) {
  if (!cache[name]) cache[name] = T.makePBR(size, painter, opts);
  return cache[name];
}

export function buildMaterials() {
  const M = {};
  const std = (set, o = {}) => new THREE.MeshStandardMaterial({ ...set, ...o });
  M.stone = std(pbr("stone", 512, T.stoneSlabs, { normalStrength: 3 }), { roughness: 1 });
  M.gravel = std(pbr("gravel", 1024, T.gravel, { normalStrength: 2.2 }), { roughness: 1 });
  M.ground = std(pbr("ground", 512, T.grassGround, { normalStrength: 2 }), { roughness: 1 });
  M.wood = std(pbr("wood", 512, T.wood, { normalStrength: 1.5 }), { roughness: 1 });
  M.woodDark = std(pbr("woodDark", 512, (u, v, o) => T.wood(u, v, o, true), { normalStrength: 1.5 }), { roughness: 1 });
  M.plaster = std(pbr("plaster", 512, T.plaster, { normalStrength: 1 }), { roughness: 1 });
  M.roof = std(pbr("roof", 512, T.roofTiles, { normalStrength: 4 }), { roughness: 1, side: THREE.DoubleSide });
  M.bark = std(pbr("bark", 256, T.bark, { normalStrength: 3 }), { roughness: 1 });
  M.granite = std(pbr("granite", 512, T.granite, { normalStrength: 2.5 }), { roughness: 1 });
  M.rock = std(pbr("rock", 512, T.rock, { normalStrength: 3 }), { roughness: 1 });
  M.metal = std(pbr("metal", 256, T.paintedMetal, { normalStrength: 1 }), { roughness: 1, metalness: 0.6 });
  const lac = pbr("lacquer", 512, T.lacquer, { normalStrength: 0.8 });
  M.red = new THREE.MeshPhysicalMaterial({ ...lac, roughness: 1, clearcoat: 0.6, clearcoatRoughness: 0.35 });
  M.black = new THREE.MeshPhysicalMaterial({ color: 0x141110, roughness: 0.45, clearcoat: 0.4, clearcoatRoughness: 0.4 });
  M.gold = new THREE.MeshStandardMaterial({ color: 0xd9a441, metalness: 1, roughness: 0.28 });
  M.bronze = new THREE.MeshStandardMaterial({ color: 0x5b6b55, metalness: 0.9, roughness: 0.5 });
  M.rope = new THREE.MeshStandardMaterial({ color: 0xc8b07a, roughness: 0.95 });
  M.paperWhite = new THREE.MeshStandardMaterial({ color: 0xf6f2e8, roughness: 0.9, side: THREE.DoubleSide });
  const pap = pbr("paper", 256, T.paper, { normalStrength: 0.5 });
  M.lantern = new THREE.MeshStandardMaterial({
    map: pap.map, color: 0xffffff, emissive: 0xff6a2a, emissiveIntensity: 2.4, emissiveMap: pap.map, roughness: 0.9,
  });
  M.lanternRed = new THREE.MeshStandardMaterial({ color: 0xb3160c, emissive: 0xff3a14, emissiveIntensity: 1.8, roughness: 0.8 });
  M.window = new THREE.MeshStandardMaterial({ color: 0xf3e6c8, emissive: 0xffb466, emissiveIntensity: 0.9, roughness: 0.9 });
  M.shoji = new THREE.MeshStandardMaterial({ map: pap.map, color: 0xf4ecda, emissive: 0xffc27a, emissiveIntensity: 0.25, roughness: 0.95 });
  M.mountain = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 1, ...pick(pbr("rock", 512, T.rock), "normalMap") });
  return M;
}
function pick(o, k) { return { [k]: o[k] }; }

/** Répétition de texture adaptée à la taille de l'objet (1 répétition ≈ `unit` m). */
export function sized(mat, w, h, unit = 2) {
  const m = mat.clone();
  for (const k of ["map", "normalMap", "roughnessMap", "emissiveMap"]) {
    if (m[k]) { m[k] = m[k].clone(); m[k].repeat.set(Math.max(0.25, w / unit), Math.max(0.25, h / unit)); m[k].needsUpdate = true; }
  }
  return m;
}

// ---------------------------------------------------------------- formes
export function mesh(geo, mat, parent, x = 0, y = 0, z = 0, shadow = true) {
  const m = new THREE.Mesh(geo, mat);
  m.position.set(x, y, z);
  m.castShadow = shadow;
  m.receiveShadow = true;
  if (parent) parent.add(m);
  return m;
}

/** Boîte avec UV en mètres (les textures ne s'étirent pas). */
export function boxGeo(w, h, d, unit = 2) {
  const g = new THREE.BoxGeometry(w, h, d);
  const uv = g.attributes.uv, pos = g.attributes.position, nor = g.attributes.normal;
  for (let i = 0; i < uv.count; i++) {
    const nx = Math.abs(nor.getX(i)), ny = Math.abs(nor.getY(i));
    const x = pos.getX(i), y = pos.getY(i), z = pos.getZ(i);
    let a, b;
    if (nx > 0.5) { a = z; b = y; } else if (ny > 0.5) { a = x; b = z; } else { a = x; b = y; }
    uv.setXY(i, a / unit, b / unit);
  }
  return g;
}

export function cylGeo(rt, rb, h, seg = 20, unit = 2) {
  const g = new THREE.CylinderGeometry(rt, rb, h, seg, 1);
  const uv = g.attributes.uv;
  const circ = Math.PI * 2 * Math.max(rt, rb);
  for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * circ / unit, uv.getY(i) * h / unit);
  return g;
}

/**
 * Toit japonais (irimoya simplifié) : deux pans incurvés qui se relèvent aux bords,
 * avec épaisseur, et deux croupes latérales.
 */
export function roofGeo(w, d, h, over, curve = 0.55, lift = 0.35, segs = 14) {
  const parts = [];
  const hw = w / 2 + over, hd = d / 2 + over;
  const prof = [];
  for (let i = 0; i <= segs; i++) {
    const t = i / segs;
    prof.push([t * hd, h * (1 - Math.pow(t, curve)) + lift * Math.pow(t, 6)]);
  }
  for (const side of [-1, 1]) {
    const pos = [], uvs = [], idx = [];
    for (let i = 0; i <= segs; i++) {
      const [z, y] = prof[i];
      for (const x of [-hw, hw]) {
        const tip = Math.pow(i / segs, 4) * lift * 0.6; // coins relevés
        pos.push(x * (1 + (i / segs) * 0.04), y + tip, z * side);
        uvs.push(x / 2, (i / segs) * hd / 2);
      }
    }
    for (let i = 0; i < segs; i++) {
      const a = i * 2, b = a + 1, c = a + 2, e = a + 3;
      if (side > 0) idx.push(a, c, b, b, c, e); else idx.push(a, b, c, b, e, c);
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute("position", new THREE.Float32BufferAttribute(pos, 3));
    g.setAttribute("uv", new THREE.Float32BufferAttribute(uvs, 2));
    g.setIndex(idx);
    g.computeVertexNormals();
    parts.push(g);
  }
  // pignons triangulaires (plâtre/bois) sous le faîte
  return mergeGeometries(parts);
}

export function roof(parent, w, d, h, over, M, y, withGable = true) {
  const g = new THREE.Group();
  g.position.y = y;
  parent.add(g);
  mesh(roofGeo(w, d, h, over), M.roof, g);
  const thick = mesh(roofGeo(w, d, h, over), M.woodDark, g);
  thick.position.y = -0.12;
  thick.scale.set(0.995, 1, 0.995);
  // faîtage
  mesh(boxGeo(w + over * 2.1, 0.32, 0.42), M.roof, g, 0, h + 0.12, 0);
  for (const s of [-1, 1]) mesh(boxGeo(0.4, 0.5, 0.5), M.roof, g, s * (w / 2 + over), h + 0.22, 0);
  if (withGable) {
    const shape = new THREE.Shape();
    shape.moveTo(-d / 2, 0); shape.lineTo(d / 2, 0); shape.lineTo(0, h * 0.9); shape.closePath();
    const gg = new THREE.ShapeGeometry(shape);
    for (const s of [-1, 1]) {
      const m = mesh(gg, M.woodDark, g, s * (w / 2 - 0.05), 0, 0);
      m.rotation.y = Math.PI / 2;
      m.material = M.woodDark.clone();
      m.material.side = THREE.DoubleSide;
    }
  }
  return g;
}

// ---------------------------------------------------------------- collisions
/**
 * Monde physique très simple :
 *  - circles : {x, z, r, top}   (poteaux, arbres, lanternes)
 *  - boxes   : {x, z, hw, hd, rot, top}  (murs, bâtiments, plateformes)
 * Si les pieds du joueur sont au-dessus de `top - step`, on peut marcher dessus.
 */
export class Colliders {
  constructor() { this.circles = []; this.boxes = []; this.blockers = []; }
  clear() { this.circles.length = 0; this.boxes.length = 0; this.blockers.length = 0; }
  circle(x, z, r, top = 99) { this.circles.push({ x, z, r, top }); }
  box(x, z, w, d, top = 99, rot = 0) { this.boxes.push({ x, z, hw: w / 2, hd: d / 2, rot, top, c: Math.cos(rot), s: Math.sin(rot) }); }

  /** Hauteur du sol sous (x, z) pour des pieds à la hauteur y. */
  groundAt(x, z, y, step = 0.45) {
    let g = 0;
    for (const b of this.boxes) {
      const dx = x - b.x, dz = z - b.z;
      const lx = dx * b.c - dz * b.s, lz = dx * b.s + dz * b.c;
      if (Math.abs(lx) <= b.hw && Math.abs(lz) <= b.hd && y >= b.top - step && b.top > g) g = b.top;
    }
    for (const c of this.circles) {
      if (Math.hypot(x - c.x, z - c.z) <= c.r && y >= c.top - step && c.top > g) g = c.top;
    }
    return g;
  }

  /** Repousse le joueur (rayon r) hors des obstacles plus hauts que ses pieds. */
  resolve(p, r, step = 0.45) {
    for (const c of this.circles) {
      if (p.y >= c.top - step) continue;
      const dx = p.x - c.x, dz = p.z - c.z, d = Math.hypot(dx, dz), m = c.r + r;
      if (d < m && d > 1e-5) { p.x = c.x + (dx / d) * m; p.z = c.z + (dz / d) * m; }
    }
    for (const b of this.boxes) {
      if (p.y >= b.top - step) continue;
      const dx = p.x - b.x, dz = p.z - b.z;
      let lx = dx * b.c - dz * b.s, lz = dx * b.s + dz * b.c;
      const ex = b.hw + r, ez = b.hd + r;
      if (Math.abs(lx) < ex && Math.abs(lz) < ez) {
        const px = ex - Math.abs(lx), pz = ez - Math.abs(lz);
        if (px < pz) lx = Math.sign(lx || 1) * ex; else lz = Math.sign(lz || 1) * ez;
        p.x = b.x + lx * b.c + lz * b.s;
        p.z = b.z - lx * b.s + lz * b.c;
      }
    }
  }
}
