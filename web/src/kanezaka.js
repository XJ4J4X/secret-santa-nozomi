// Carte 1 : Kanezaka, village au sanctuaire, fin d'après-midi au printemps.
import * as THREE from "three";
import { mergeGeometries } from "three/examples/jsm/utils/BufferGeometryUtils.js";
import { mesh, boxGeo, cylGeo, roof, sized, roofGeo } from "./kit.js";
import { grass, cherryTree, cedarGeometry, cedarMaterial, bambooGrove, petals } from "./vegetation.js";
import { rng, fbm2, ridged2 } from "./noise.js";

export const KANEZAKA = {
  points: [[-10, 6], [10, 4], [-9, -8], [10, -9]],
  spawn: [0, 24],
  bound: 37.5,
  atmosphere: {
    elevation: 18, azimuth: 215, turbidity: 3.2, rayleigh: 1.25, mie: 0.004, mieG: 0.8,
    sunColor: 0xffd9a8, sunIntensity: 4.6, envIntensity: 0.45,
    hemiSky: 0xbcd0ff, hemiGround: 0x5d4b33, hemiIntensity: 0.12,
    fogColor: 0xc8d2dc, fogDensity: 0.0016, exposure: 0.95,
  },
};

const PATH_HALF = 1.7;
const smoothstep = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

/** Relief autour du village (plat dans l'enceinte). */
export function terrainHeight(x, z) {
  const r = Math.hypot(x, z);
  const k = smoothstep(70, 260, r);
  return k * (fbm2(x * 0.008, z * 0.008, 5, 3) * 70 - 12) + smoothstep(64, 90, r) * fbm2(x * 0.05, z * 0.05, 3, 4) * 3;
}

export function buildKanezaka(ctx) {
  const { M, col, quality } = ctx;
  const root = new THREE.Group();
  const blockers = [];
  const lights = [];
  const add = (o) => { root.add(o); return o; };
  const block = (o) => { blockers.push(o); return o; };

  // ---------------------------------------------------------- sol et relief
  const tg = new THREE.PlaneGeometry(1400, 1400, 220, 220);
  tg.rotateX(-Math.PI / 2);
  const tp = tg.attributes.position;
  for (let i = 0; i < tp.count; i++) tp.setY(i, terrainHeight(tp.getX(i), tp.getZ(i)));
  tg.computeVertexNormals();
  const tuv = tg.attributes.uv;
  for (let i = 0; i < tuv.count; i++) tuv.setXY(i, tp.getX(i) / 5, tp.getZ(i) / 5);
  const terrain = mesh(tg, M.ground, root, 0, 0, 0, false);
  terrain.receiveShadow = true;

  const gravelDisc = new THREE.CircleGeometry(35, 96);
  gravelDisc.rotateX(-Math.PI / 2);
  const guv = gravelDisc.attributes.uv, gp = gravelDisc.attributes.position;
  for (let i = 0; i < guv.count; i++) guv.setXY(i, gp.getX(i) / 2.2, gp.getZ(i) / 2.2);
  mesh(gravelDisc, M.gravel, root, 0, 0.015, 0, false);

  // allée de dalles (vraies dalles posées, légèrement irrégulières)
  const r = rng(5);
  const slabs = [];
  for (let z = 40; z > -12; z -= 1.05) {
    for (let x = -PATH_HALF + 0.5; x < PATH_HALF; x += 1.12) {
      const w = 1.0 + r() * 0.1, d = 0.95 + r() * 0.08;
      const g = boxGeo(w, 0.12, d, 2.5);
      g.rotateY((r() - 0.5) * 0.06);
      g.translate(x + (r() - 0.5) * 0.05, 0.04 + r() * 0.025, z + (r() - 0.5) * 0.05);
      slabs.push(g);
    }
  }
  mesh(mergeGeometries(slabs), M.stone, root, 0, 0, 0, false);

  // ---------------------------------------------------------- enceinte
  const wallR = 39.5, segN = 64;
  const wallParts = { plaster: [], wood: [], roof: [], stone: [] };
  for (let i = 0; i < segN; i++) {
    const a = (i + 0.5) / segN * Math.PI * 2;
    if (Math.abs(a - Math.PI / 2) < 0.07) continue; // porte au sud (+Z)
    const len = (2 * Math.PI * wallR) / segN + 0.05;
    const x = Math.cos(a) * wallR, z = Math.sin(a) * wallR, rot = -a + Math.PI / 2;
    const place = (g, y) => { g.rotateY(rot); g.translate(x, y, z); return g; };
    wallParts.stone.push(place(boxGeo(len, 0.6, 0.9), 0.3));
    wallParts.plaster.push(place(boxGeo(len, 1.9, 0.6), 1.55));
    wallParts.wood.push(place(boxGeo(len, 0.16, 0.66), 0.66));
    wallParts.wood.push(place(boxGeo(0.18, 1.9, 0.66), 1.55));
    wallParts.roof.push(place(boxGeo(len, 0.18, 1.3), 2.55));
    wallParts.roof.push(place(boxGeo(len, 0.22, 0.5), 2.72));
    col.box(x, z, len, 0.9, 99, rot);
  }
  block(mesh(mergeGeometries(wallParts.stone), M.granite, root));
  block(mesh(mergeGeometries(wallParts.plaster), M.plaster, root));
  mesh(mergeGeometries(wallParts.wood), M.woodDark, root);
  mesh(mergeGeometries(wallParts.roof), M.roof, root);

  gate(root, M, col, blockers, 0, wallR);
  for (const z of [13, 6.5, 0]) blockers.push(torii(root, M, col, z, 1.2 - (13 - z) * 0.018));
  shrine(root, M, col, blockers, lights, -17);
  pagoda(root, M, col, blockers, -24, -20);
  for (const [x, z] of [[-3.4, 9.8], [3.4, 9.8], [-3.4, 3.2], [3.4, 3.2], [-3.6, -5], [3.6, -5], [-3.6, -9.5], [3.6, -9.5]]) {
    blockers.push(stoneLantern(root, M, col, x, z));
  }
  for (const z of [16.5, 9.75, -2.6]) lanternString(root, M, col, lights, z);
  houses(root, M, blockers);

  // ---------------------------------------------------------- végétation
  const pts = KANEZAKA.points;
  const treeSpots = [];
  let tries = 0;
  while (treeSpots.length < 16 && tries < 600) {
    tries++;
    const a = r() * Math.PI * 2, d = 15 + r() * 19;
    const x = Math.cos(a) * d, z = Math.sin(a) * d;
    if (Math.abs(x) < 6.5) continue;
    if (Math.hypot(x + 24, z + 20) < 8 || Math.hypot(x, z + 17) < 9) continue;
    if (pts.some(([px, pz]) => Math.hypot(x - px, z - pz) < 6)) continue;
    if (treeSpots.some(([tx, tz]) => Math.hypot(x - tx, z - tz) < 5.5)) continue;
    treeSpots.push([x, z]);
  }
  treeSpots.forEach(([x, z], i) => {
    const t = cherryTree(M, 100 + i, 0.95 + r() * 0.35);
    t.position.set(x, 0, z);
    t.rotation.y = r() * Math.PI * 2;
    add(t);
    blockers.push(t.children[0]);
    col.circle(x, z, 0.45);
  });
  for (let k = 0; k < 6; k++) {
    const a = (k / 6) * Math.PI * 2 + 0.35;
    if (Math.abs(a - Math.PI / 2) < 0.4) continue;
    add(bambooGrove(M, Math.cos(a) * 35.5, Math.sin(a) * 35.5, 16, 300 + k));
  }

  // forêt de cèdres sur les collines
  const cedar = cedarGeometry(3);
  const cm = cedarMaterial();
  const nCedar = 900;
  const trunkIM = new THREE.InstancedMesh(cedar.trunk, M.bark, nCedar);
  const crownIM = new THREE.InstancedMesh(cedar.crown, cm, nCedar);
  crownIM.castShadow = true;
  const mm = new THREE.Matrix4(), q = new THREE.Quaternion(), s = new THREE.Vector3(), p = new THREE.Vector3();
  let nc = 0;
  for (let i = 0; i < nCedar * 3 && nc < nCedar; i++) {
    const a = r() * Math.PI * 2, d = 44 + Math.pow(r(), 0.7) * 230;
    const x = Math.cos(a) * d, z = Math.sin(a) * d;
    if (Math.abs(a - Math.PI / 2) < 0.12 && d < 120) continue; // garder la vue de la porte
    if (fbm2(x * 0.02, z * 0.02, 3, 8) < 0.42) continue;      // clairières
    p.set(x, terrainHeight(x, z) - 0.3, z);
    q.setFromAxisAngle(new THREE.Vector3(0, 1, 0), r() * Math.PI * 2);
    const sc = 0.7 + r() * 0.6;
    s.set(sc, sc * (0.85 + r() * 0.3), sc);
    mm.compose(p, q, s);
    trunkIM.setMatrixAt(nc, mm);
    crownIM.setMatrixAt(nc, mm);
    nc++;
  }
  trunkIM.count = crownIM.count = nc;
  add(trunkIM); add(crownIM);

  // herbe : bordure intérieure de l'enceinte + dehors
  const yardGrass = (x, z) => {
    const rr = Math.hypot(x, z);
    if (rr < 33.2) return 0;
    if (rr > 38.7 && rr < 40.6) return 0;
    if (Math.abs(x) < 2.2 && z > 0) return 0;
    if (rr > 90) return 0;
    return rr < 39 ? 1 : 0.6 * (1 - smoothstep(60, 90, rr));
  };
  const blades = Math.floor(90000 * quality.grass);
  add(grass(root, blades, { x0: -90, x1: 90, z0: -90, z1: 90 }, yardGrass, 2));
  // touffes autour des arbres de la cour
  const tuft = (x, z) => {
    for (const [tx, tz] of treeSpots) { const d = Math.hypot(x - tx, z - tz); if (d < 3.2 && d > 0.5) return 1 - d / 3.2; }
    return 0;
  };
  add(grass(root, Math.floor(14000 * quality.grass), { x0: -36, x1: 36, z0: -36, z1: 36 }, tuft, 4));

  mountains(root, M);
  add(petals(root, quality.grass > 0.5 ? 1100 : 500, 42));

  return { root, blockers, lights, treeSpots };
}

// ---------------------------------------------------------- bâtiments
function torii(root, M, col, z, s) {
  const g = new THREE.Group();
  g.position.set(0, 0, z);
  g.scale.setScalar(s);
  root.add(g);
  for (const x of [-2.5, 2.5]) {
    mesh(cylGeo(0.3, 0.36, 6.4, 28), M.red, g, x, 3.2, 0);
    mesh(cylGeo(0.42, 0.46, 0.55, 28), M.black, g, x, 0.27, 0);
    col.circle(x * s, z, 0.4 * s);
  }
  mesh(boxGeo(6.0, 0.36, 0.42), M.red, g, 0, 5.15, 0);       // nuki
  mesh(boxGeo(6.8, 0.42, 0.62), M.red, g, 0, 6.15, 0);       // shimaki
  const kasagi = new THREE.Mesh(roofGeo(7.6, 0.5, 0.18, 0.15, 0.6, 0.38, 10), M.black);
  kasagi.position.y = 6.36;
  kasagi.castShadow = true;
  g.add(kasagi);
  mesh(boxGeo(8.0, 0.22, 0.78), M.black, g, 0, 6.42, 0);
  mesh(boxGeo(0.7, 1.0, 0.24), M.black, g, 0, 5.65, 0);      // gakuzuka
  mesh(boxGeo(0.56, 0.78, 0.26), M.gold, g, 0, 5.65, 0.03);
  return g;
}

function gate(root, M, col, blockers, x, z) {
  const g = new THREE.Group();
  g.position.set(x, 0, z);
  root.add(g);
  for (const px of [-2.7, 2.7]) for (const pz of [-0.8, 0.8]) {
    mesh(cylGeo(0.26, 0.28, 4.4, 20), M.red, g, px, 2.2, pz);
    col.circle(x + px, z + pz, 0.32);
  }
  mesh(boxGeo(6.2, 0.4, 2.2), M.woodDark, g, 0, 4.4, 0);
  roof(g, 6.6, 2.6, 1.5, 1.0, M, 4.6);
  for (const s of [-1, 1]) {
    const side = mesh(boxGeo(1.6, 3.2, 1.8), M.plaster, g, s * 4.2, 1.6, 0);
    blockers.push(side);
    col.box(x + s * 4.2, z, 1.6, 1.8);
  }
}

function shrine(root, M, col, blockers, lights, z) {
  const g = new THREE.Group();
  g.position.set(0, 0, z);
  root.add(g);
  // socle de pierre + marches
  mesh(boxGeo(12, 1, 9.5), M.granite, g, 0, 0.5, 0);
  col.box(0, z, 12, 9.5, 1.0);
  for (let i = 0; i < 3; i++) {
    const h = 0.33 * (i + 1);
    const sz = 5.05 + (2 - i) * 0.6;
    mesh(boxGeo(4.5, h, 0.6), M.granite, g, 0, h / 2, sz);
    col.box(0, z + sz, 4.5, 0.6, h);
  }
  // bâtiment
  const body = mesh(boxGeo(8, 3.8, 6), M.wood, g, 0, 2.9, -0.6);
  blockers.push(body);
  col.box(0, z - 0.6, 8, 6);
  // façade en shoji lumineux
  for (let i = 0; i < 4; i++) mesh(boxGeo(1.6, 2.6, 0.06), M.shoji, g, -2.7 + i * 1.8, 2.4, 2.42);
  for (let i = 0; i <= 4; i++) mesh(boxGeo(0.12, 2.8, 0.1), M.woodDark, g, -3.6 + i * 1.8, 2.4, 2.45);
  mesh(boxGeo(8.2, 0.3, 6.2), M.woodDark, g, 0, 4.85, -0.6);
  // véranda et poteaux rouges
  mesh(boxGeo(9.6, 0.08, 2.0), M.woodDark, g, 0, 1.04, 3.2);
  for (const x of [-4.4, -1.5, 1.5, 4.4]) {
    mesh(cylGeo(0.2, 0.22, 4.0, 20), M.red, g, x, 3.0, 4.0);
    col.circle(x, z + 4.0, 0.25, 99);
  }
  roof(g, 9.4, 8.6, 3.0, 1.6, M, 5.0);
  roof(g, 4.6, 4.2, 1.7, 0.8, M, 7.6);
  mesh(cylGeo(0.12, 0.16, 1.2, 10), M.gold, g, 0, 9.9, -0.6);
  // corde sacrée (shimenawa) et papiers (shide)
  const rope = new THREE.Mesh(new THREE.TorusGeometry(4.6, 0.16, 10, 48, Math.PI), M.rope);
  rope.position.set(0, 4.6, 4.05);
  rope.rotation.set(0, 0, Math.PI);
  rope.scale.set(1, 0.18, 1);
  rope.castShadow = true;
  g.add(rope);
  for (let i = -2; i <= 2; i++) {
    const shide = mesh(new THREE.PlaneGeometry(0.22, 0.6), M.paperWhite, g, i * 1.6, 3.9 + Math.abs(i) * 0.12, 4.08);
    shide.rotation.y = 0.1 * i;
  }
  // tronc d'offrandes
  mesh(boxGeo(1.6, 0.8, 0.8), M.woodDark, g, 0, 1.4, 3.4);
  mesh(boxGeo(1.4, 0.06, 0.6), M.gold, g, 0, 1.82, 3.4);
  const l = new THREE.PointLight(0xffa35a, 6, 14, 2);
  l.position.set(0, 2.6, 3.6);
  g.add(l);
  lights.push(l);
}

function pagoda(root, M, col, blockers, x, z) {
  const g = new THREE.Group();
  g.position.set(x, 0, z);
  root.add(g);
  mesh(boxGeo(7, 0.9, 7), M.granite, g, 0, 0.45, 0);
  col.box(x, z, 7, 7, 0.9);
  let y = 0.9;
  for (let i = 0; i < 5; i++) {
    const w = 4.6 - i * 0.55, h = 2.1 - i * 0.12;
    const b = mesh(boxGeo(w, h, w), i % 2 ? M.plaster : M.wood, g, 0, y + h / 2, 0);
    if (i === 0) { blockers.push(b); col.box(x, z, w, w); }
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) mesh(boxGeo(0.2, h, 0.2), M.red, g, sx * w / 2, y + h / 2, sz * w / 2, false);
    roof(g, w + 0.2, w + 0.2, 0.9, 1.2, M, y + h, false);
    const r2 = roof(g, w + 0.2, w + 0.2, 0.9, 1.2, M, y + h, false);
    r2.rotation.y = Math.PI / 2;
    y += h + 0.75;
  }
  mesh(cylGeo(0.07, 0.14, 4.2, 10), M.bronze, g, 0, y + 1.6, 0);
  for (let i = 0; i < 6; i++) mesh(cylGeo(0.32 - i * 0.03, 0.32 - i * 0.03, 0.06, 16), M.bronze, g, 0, y + 0.6 + i * 0.45, 0);
}

function stoneLantern(root, M, col, x, z) {
  const g = new THREE.Group();
  g.position.set(x, 0, z);
  root.add(g);
  mesh(boxGeo(1.0, 0.3, 1.0), M.granite, g, 0, 0.15, 0);
  mesh(cylGeo(0.18, 0.24, 1.3, 12), M.granite, g, 0, 0.95, 0);
  mesh(cylGeo(0.5, 0.42, 0.25, 6), M.granite, g, 0, 1.72, 0);
  mesh(boxGeo(0.62, 0.55, 0.62), M.granite, g, 0, 2.12, 0);
  mesh(boxGeo(0.44, 0.36, 0.64), M.window, g, 0, 2.12, 0, false);
  const cap = new THREE.Mesh(new THREE.ConeGeometry(0.75, 0.5, 6), M.granite);
  cap.position.y = 2.65;
  cap.castShadow = true;
  g.add(cap);
  mesh(new THREE.SphereGeometry(0.12, 10, 8), M.granite, g, 0, 3.0, 0);
  col.circle(x, z, 0.5);
  return g;
}

function lanternString(root, M, col, lights, z) {
  for (const x of [-4.5, 4.5]) {
    mesh(cylGeo(0.1, 0.13, 4.8, 10), M.woodDark, root, x, 2.4, z);
    col.circle(x, z, 0.2);
  }
  const pts = [];
  for (let i = 0; i <= 20; i++) { const t = i / 20; pts.push(new THREE.Vector3(-4.5 + 9 * t, 4.7 - Math.sin(t * Math.PI) * 0.6, z)); }
  const wire = new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 40, 0.015, 4), M.black);
  root.add(wire);
  const lg = new THREE.SphereGeometry(0.28, 20, 14);
  lg.scale(1, 1.3, 1);
  for (let i = 1; i < 6; i++) {
    const t = i / 6, x = -4.5 + 9 * t, y = 4.7 - Math.sin(t * Math.PI) * 0.6 - 0.5;
    mesh(lg, i % 2 ? M.lanternRed : M.lantern, root, x, y, z, false);
    mesh(cylGeo(0.17, 0.17, 0.08, 12), M.black, root, x, y + 0.37, z, false);
    mesh(cylGeo(0.17, 0.17, 0.08, 12), M.black, root, x, y - 0.37, z, false);
  }
  const l = new THREE.PointLight(0xff8a45, 3, 9, 2);
  l.position.set(0, 3.6, z);
  root.add(l);
  lights.push(l);
}

function houses(root, M, blockers) {
  const r = rng(42);
  for (let i = 0; i < 26; i++) {
    const a = (i / 26) * Math.PI * 2 + 0.06;
    if (Math.abs(a - Math.PI / 2) < 0.22) continue;
    const d = 47 + r() * 14;
    const g = new THREE.Group();
    g.position.set(Math.cos(a) * d, 0, Math.sin(a) * d);
    g.rotation.y = -a - Math.PI / 2;
    root.add(g);
    const w = 6 + r() * 4, dp = 5 + r() * 2, h = 3.4 + r() * 2.4;
    mesh(boxGeo(w + 0.3, 0.6, dp + 0.3), M.granite, g, 0, 0.3, 0);
    mesh(boxGeo(w, h, dp), r() < 0.5 ? M.plaster : M.wood, g, 0, h / 2 + 0.3, 0);
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) mesh(boxGeo(0.25, h, 0.25), M.woodDark, g, sx * w / 2, h / 2 + 0.3, sz * dp / 2, false);
    mesh(boxGeo(w + 0.1, 0.25, dp + 0.1), M.woodDark, g, 0, h * 0.55, 0, false);
    const nw = Math.max(1, Math.floor(w / 2.2));
    for (let k = 0; k < nw; k++) mesh(boxGeo(1.2, 1.0, 0.06), M.shoji, g, -w / 2 + (k + 0.5) * (w / nw), h * 0.78, dp / 2 + 0.04, false);
    roof(g, w, dp, h * 0.45, 1.0, M, h + 0.3);
  }
}

function mountains(root, M) {
  const g = new THREE.RingGeometry(330, 1100, 320, 110);
  g.rotateX(-Math.PI / 2);
  const p = g.attributes.position;
  const colors = new Float32Array(p.count * 3);
  const c = new THREE.Color();
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), z = p.getZ(i), d = Math.hypot(x, z);
    const k = smoothstep(330, 520, d) * (1 - smoothstep(900, 1100, d) * 0.6);
    const h = ridged2(x * 0.0035, z * 0.0035, 6, 9) * 330 * k + fbm2(x * 0.01, z * 0.01, 4, 10) * 30 - 10;
    p.setY(i, h);
    const snow = smoothstep(235, 285, h + fbm2(x * 0.02, z * 0.02, 3, 11) * 40), rockK = smoothstep(110, 190, h);
    c.setRGB(0.09, 0.15, 0.08).lerp(new THREE.Color(0.36, 0.35, 0.34), rockK).lerp(new THREE.Color(0.92, 0.94, 0.98), snow);
    colors.set([c.r, c.g, c.b], i * 3);
  }
  g.setAttribute("color", new THREE.BufferAttribute(colors, 3));
  const uv = g.attributes.uv;
  for (let i = 0; i < uv.count; i++) uv.setXY(i, p.getX(i) / 60, p.getZ(i) / 60);
  g.computeVertexNormals();
  const m = new THREE.Mesh(g, M.mountain);
  m.receiveShadow = false;
  root.add(m);
}
