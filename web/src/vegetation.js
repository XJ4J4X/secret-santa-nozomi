// Végétation : herbe animée par le vent (des dizaines de milliers de brins),
// cerisiers en fleurs, cèdres, bambous. Tout est généré par code.
import * as THREE from "three";
import { mergeGeometries } from "three/examples/jsm/utils/BufferGeometryUtils.js";
import { rng } from "./noise.js";

export const wind = { time: { value: 0 } };

function windShader(mat, strength = 0.25, key = "wind") {
  mat.onBeforeCompile = (sh) => {
    sh.uniforms.uTime = wind.time;
    sh.vertexShader = sh.vertexShader
      .replace("#include <common>", "#include <common>\nuniform float uTime;")
      .replace("#include <begin_vertex>", `#include <begin_vertex>
        #ifdef USE_INSTANCING
          vec3 wpos = (modelMatrix * instanceMatrix * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
        #else
          vec3 wpos = (modelMatrix * vec4(transformed, 1.0)).xyz;
        #endif
        float hh = clamp(position.y, 0.0, 1.5);
        float gust = sin(uTime * 0.6 + wpos.x * 0.05 + wpos.z * 0.03) * 0.5 + 0.5;
        float wv = sin(uTime * 1.8 + wpos.x * 0.45 + wpos.z * 0.3) * (0.6 + gust) + sin(uTime * 3.7 + wpos.z * 0.9) * 0.25;
        transformed.x += wv * hh * hh * ${strength.toFixed(3)};
        transformed.z += wv * hh * hh * ${(strength * 0.6).toFixed(3)};`);
  };
  mat.customProgramCacheKey = () => key + strength;
}

// ---------------------------------------------------------------- herbe
function bladeGeometry() {
  const segs = 4, pos = [], col = [], nor = [], uv = [], idx = [];
  for (let i = 0; i <= segs; i++) {
    const t = i / segs, w = 0.055 * (1 - t * 0.85), bend = t * t * 0.12;
    pos.push(-w, t, bend, w, t, bend);
    const c0 = [0.10, 0.22, 0.05], c1 = [0.45, 0.62, 0.22];
    const c = c0.map((a, k) => a + (c1[k] - a) * Math.pow(t, 0.8));
    col.push(...c, ...c);
    nor.push(0, 0.8, 0.6, 0, 0.8, 0.6);
    uv.push(0, t, 1, t);
  }
  for (let i = 0; i < segs; i++) { const a = i * 2; idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); }
  const g = new THREE.BufferGeometry();
  g.setAttribute("position", new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute("color", new THREE.Float32BufferAttribute(col, 3));
  g.setAttribute("normal", new THREE.Float32BufferAttribute(nor, 3));
  g.setAttribute("uv", new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex(idx);
  return g;
}

/** Herbe : `allowed(x, z)` renvoie la densité (0..1) à cet endroit. */
export function grass(parent, count, area, allowed, seed = 1) {
  const r = rng(seed);
  const mat = new THREE.MeshStandardMaterial({ vertexColors: true, side: THREE.DoubleSide, roughness: 0.85 });
  windShader(mat, 0.22, "grass");
  const im = new THREE.InstancedMesh(bladeGeometry(), mat, count);
  im.receiveShadow = true;
  im.castShadow = false;
  const m = new THREE.Matrix4(), q = new THREE.Quaternion(), s = new THREE.Vector3(), p = new THREE.Vector3(), e = new THREE.Euler();
  const c = new THREE.Color();
  let n = 0, tries = 0;
  while (n < count && tries < count * 6) {
    tries++;
    const x = area.x0 + r() * (area.x1 - area.x0), z = area.z0 + r() * (area.z1 - area.z0);
    const d = allowed(x, z);
    if (d <= 0 || r() > d) continue;
    p.set(x, 0, z);
    e.set((r() - 0.5) * 0.35, r() * Math.PI * 2, (r() - 0.5) * 0.35);
    q.setFromEuler(e);
    const h = 0.25 + r() * 0.45 * (0.6 + d * 0.6);
    s.set(0.8 + r() * 0.6, h, 1);
    m.compose(p, q, s);
    im.setMatrixAt(n, m);
    c.setHSL(0.2 + r() * 0.06, 0.45 + r() * 0.25, 0.4 + r() * 0.25);
    im.setColorAt(n, c);
    n++;
  }
  im.count = n;
  im.instanceMatrix.needsUpdate = true;
  im.frustumCulled = false;
  parent.add(im);
  return im;
}

// ---------------------------------------------------------------- textures de feuillage
function blossomTexture() {
  const S = 512, c = document.createElement("canvas");
  c.width = c.height = S;
  const x = c.getContext("2d");
  const r = rng(7);
  // petites branches sombres
  x.strokeStyle = "rgba(60,40,35,0.9)";
  for (let i = 0; i < 10; i++) {
    x.lineWidth = 2 + r() * 3;
    x.beginPath();
    const a = r() * Math.PI * 2;
    x.moveTo(S / 2, S / 2);
    x.quadraticCurveTo(S / 2 + Math.cos(a + 0.4) * 120, S / 2 + Math.sin(a + 0.4) * 120, S / 2 + Math.cos(a) * 220, S / 2 + Math.sin(a) * 220);
    x.stroke();
  }
  // grappes de fleurs à 5 pétales
  for (let i = 0; i < 900; i++) {
    const rad = Math.sqrt(r()) * 225, a = r() * Math.PI * 2;
    const fx = S / 2 + Math.cos(a) * rad, fy = S / 2 + Math.sin(a) * rad;
    const size = 7 + r() * 9;
    const light = 82 + r() * 14, hue = 340 + r() * 16;
    for (let k = 0; k < 5; k++) {
      const pa = (k / 5) * Math.PI * 2 + r();
      x.fillStyle = `hsl(${hue},${55 + r() * 30}%,${light - k}%)`;
      x.beginPath();
      x.ellipse(fx + Math.cos(pa) * size * 0.55, fy + Math.sin(pa) * size * 0.55, size * 0.55, size * 0.38, pa, 0, Math.PI * 2);
      x.fill();
    }
    x.fillStyle = `hsl(${330 + r() * 20},70%,${45 + r() * 15}%)`;
    x.beginPath(); x.arc(fx, fy, size * 0.2, 0, Math.PI * 2); x.fill();
  }
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 4;
  return t;
}

function needleTexture() {
  const S = 256, c = document.createElement("canvas");
  c.width = c.height = S;
  const x = c.getContext("2d");
  const r = rng(11);
  for (let i = 0; i < 2600; i++) {
    const px = r() * S, py = r() * S;
    const dx = px - S / 2, dy = py - S / 2;
    if (dx * dx + dy * dy > (S / 2) * (S / 2) * (0.6 + r() * 0.4)) continue;
    x.strokeStyle = `hsl(${105 + r() * 30},${35 + r() * 25}%,${12 + r() * 18}%)`;
    x.lineWidth = 1 + r();
    const a = r() * Math.PI * 2, l = 6 + r() * 10;
    x.beginPath(); x.moveTo(px, py); x.lineTo(px + Math.cos(a) * l, py + Math.sin(a) * l); x.stroke();
  }
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

function leafTexture() {
  const S = 256, c = document.createElement("canvas");
  c.width = c.height = S;
  const x = c.getContext("2d");
  const r = rng(13);
  for (let i = 0; i < 60; i++) {
    const px = S / 2 + (r() - 0.5) * S * 0.8, py = S / 2 + (r() - 0.5) * S * 0.8;
    const a = r() * Math.PI * 2, l = 30 + r() * 30;
    x.save(); x.translate(px, py); x.rotate(a);
    x.fillStyle = `hsl(${85 + r() * 25},${40 + r() * 20}%,${25 + r() * 20}%)`;
    x.beginPath(); x.ellipse(0, 0, l, l * 0.16, 0, 0, Math.PI * 2); x.fill();
    x.restore();
  }
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

let _tex = null;
function tex() {
  if (!_tex) _tex = { blossom: blossomTexture(), needle: needleTexture(), leaf: leafTexture() };
  return _tex;
}

// ---------------------------------------------------------------- arbres
function branch(geos, tips, start, dir, len, rad, depth, r) {
  const end = start.clone().addScaledVector(dir, len);
  const g = new THREE.CylinderGeometry(rad * 0.7, rad, len, 7, 1);
  g.translate(0, len / 2, 0);
  g.applyQuaternion(new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), dir));
  g.translate(start.x, start.y, start.z);
  geos.push(g);
  if (depth === 0) { tips.push(end); return; }
  const n = depth >= 2 ? 3 : 2;
  for (let i = 0; i < n; i++) {
    const nd = dir.clone();
    nd.x += (r() - 0.5) * 1.3; nd.z += (r() - 0.5) * 1.3; nd.y += 0.15 + r() * 0.25;
    nd.normalize();
    branch(geos, tips, end, nd, len * (0.62 + r() * 0.2), rad * 0.62, depth - 1, r);
  }
  if (depth <= 1) tips.push(end);
}

/** Cerisier en fleurs. Renvoie un groupe (tronc + floraison). */
export function cherryTree(M, seed, scale = 1) {
  const r = rng(seed);
  const group = new THREE.Group();
  const geos = [], tips = [];
  const lean = new THREE.Vector3((r() - 0.5) * 0.3, 1, (r() - 0.5) * 0.3).normalize();
  branch(geos, tips, new THREE.Vector3(), lean, 2.2 * scale, 0.32 * scale, 3, r);
  const trunk = new THREE.Mesh(mergeGeometries(geos), M.bark);
  trunk.castShadow = trunk.receiveShadow = true;
  group.add(trunk);
  const cards = [];
  const center = new THREE.Vector3();
  tips.forEach((t) => center.add(t));
  center.divideScalar(tips.length);
  center.y -= 0.6 * scale;
  for (const t of tips) {
    const k = 11 + Math.floor(r() * 5);
    for (let i = 0; i < k; i++) {
      const s = (0.7 + r() * 0.6) * scale;
      const pg = new THREE.PlaneGeometry(s, s);
      pg.rotateX(r() * Math.PI); pg.rotateY(r() * Math.PI * 2); pg.rotateZ(r() * Math.PI);
      const a = r() * Math.PI * 2, rr = Math.sqrt(r()) * 1.1 * scale;
      pg.translate(t.x + Math.cos(a) * rr, t.y + (r() - 0.35) * 0.9 * scale, t.z + Math.sin(a) * rr);
      // normales « sphériques » : la couronne s'éclaire comme un volume doux, pas comme des cartes
      const pp = pg.attributes.position, nn = pg.attributes.normal;
      for (let j = 0; j < pp.count; j++) {
        const nx = pp.getX(j) - center.x, ny = (pp.getY(j) - center.y) * 0.8 + 0.4, nz = pp.getZ(j) - center.z;
        const l = Math.hypot(nx, ny, nz) || 1;
        nn.setXYZ(j, nx / l, ny / l, nz / l);
      }
      cards.push(pg);
    }
  }
  const mat = new THREE.MeshStandardMaterial({
    map: tex().blossom, alphaTest: 0.45, side: THREE.DoubleSide, roughness: 0.8,
    emissive: 0x6a2a3a, emissiveIntensity: 0.25,
  });
  windShader(mat, 0.035, "blossom");
  const crown = new THREE.Mesh(mergeGeometries(cards), mat);
  crown.castShadow = crown.receiveShadow = true;
  group.add(crown);
  return group;
}

/** Cèdre du Japon (sugi) : grand conifère pour la forêt autour du village. */
export function cedarGeometry(seed) {
  const r = rng(seed);
  const geos = [];
  const h = 14 + r() * 8;
  const trunk = new THREE.CylinderGeometry(0.18, 0.45, h, 7);
  trunk.translate(0, h / 2, 0);
  const cards = [];
  const layers = 9;
  for (let i = 0; i < layers; i++) {
    const t = i / (layers - 1);
    const y = h * (0.3 + t * 0.68);
    const rad = (1 - t) * 3.2 + 0.5;
    for (let k = 0; k < 4; k++) {
      const pg = new THREE.PlaneGeometry(rad * 2.2, rad * 1.4);
      pg.rotateX(-Math.PI / 2 + (r() - 0.5) * 0.6);
      pg.rotateY((k / 4) * Math.PI + r());
      pg.translate((r() - 0.5) * 0.4, y, (r() - 0.5) * 0.4);
      cards.push(pg);
      const vg = new THREE.PlaneGeometry(rad * 2, rad * 1.6);
      vg.rotateY((k / 4) * Math.PI + r());
      vg.translate(0, y + 0.3, 0);
      cards.push(vg);
    }
  }
  geos.push(trunk);
  return { trunk: mergeGeometries(geos), crown: mergeGeometries(cards) };
}

export function cedarMaterial() {
  const m = new THREE.MeshStandardMaterial({ map: tex().needle, alphaTest: 0.4, side: THREE.DoubleSide, roughness: 0.9, color: 0xa8b8a0 });
  windShader(m, 0.012, "cedar");
  return m;
}

/** Bosquet de bambous (tiges à nœuds + feuilles). */
export function bambooGrove(M, cx, cz, n, seed) {
  const r = rng(seed);
  const stems = [], leaves = [];
  for (let i = 0; i < n; i++) {
    const x = cx + (r() - 0.5) * 4, z = cz + (r() - 0.5) * 4;
    const h = 6 + r() * 5, rad = 0.05 + r() * 0.05;
    const lx = (r() - 0.5) * 0.25, lz = (r() - 0.5) * 0.25;
    const segs = Math.floor(h / 0.45);
    for (let s = 0; s < segs; s++) {
      const y0 = s * 0.45;
      const c = new THREE.CylinderGeometry(rad, rad * 1.03, 0.44, 8);
      c.translate(x + lx * y0, y0 + 0.22, z + lz * y0);
      stems.push(c);
      const ring = new THREE.CylinderGeometry(rad * 1.12, rad * 1.12, 0.03, 8);
      ring.translate(x + lx * y0, y0 + 0.44, z + lz * y0);
      stems.push(ring);
    }
    for (let k = 0; k < 7; k++) {
      const y = h * (0.55 + r() * 0.45);
      const s = 1.2 + r() * 0.8;
      const pg = new THREE.PlaneGeometry(s, s);
      pg.rotateX(r() * Math.PI); pg.rotateY(r() * Math.PI * 2);
      pg.translate(x + lx * y + (r() - 0.5), y, z + lz * y + (r() - 0.5));
      leaves.push(pg);
    }
  }
  const g = new THREE.Group();
  const stemMat = new THREE.MeshStandardMaterial({ color: 0x7a9a3a, roughness: 0.45 });
  const sm = new THREE.Mesh(mergeGeometries(stems), stemMat);
  sm.castShadow = sm.receiveShadow = true;
  const lm = new THREE.MeshStandardMaterial({ map: tex().leaf, alphaTest: 0.4, side: THREE.DoubleSide, roughness: 0.7 });
  windShader(lm, 0.06, "bamboo");
  const lf = new THREE.Mesh(mergeGeometries(leaves), lm);
  lf.castShadow = lf.receiveShadow = true;
  g.add(sm, lf);
  return g;
}

/** Pétales de cerisier qui tombent doucement (particules). */
export function petals(parent, n = 900, radius = 40) {
  const geo = new THREE.BufferGeometry();
  const pos = new Float32Array(n * 3), seed = new Float32Array(n);
  const r = rng(99);
  for (let i = 0; i < n; i++) {
    pos[i * 3] = (r() - 0.5) * radius * 2;
    pos[i * 3 + 1] = r() * 14;
    pos[i * 3 + 2] = (r() - 0.5) * radius * 2;
    seed[i] = r() * 100;
  }
  geo.setAttribute("position", new THREE.BufferAttribute(pos, 3));
  geo.setAttribute("seed", new THREE.BufferAttribute(seed, 1));
  const mat = new THREE.ShaderMaterial({
    transparent: true, depthWrite: false,
    uniforms: { uTime: wind.time, uR: { value: radius } },
    vertexShader: `
      attribute float seed; uniform float uTime; uniform float uR; varying float vS;
      void main(){
        vec3 p = position;
        float t = uTime + seed;
        p.y = mod(position.y - uTime * 0.6, 14.0);
        p.x += sin(t * 0.7) * 1.5 + uTime * 0.4; p.z += cos(t * 0.5) * 1.2;
        p.x = mod(p.x + uR, uR * 2.0) - uR;
        vS = seed;
        vec4 mv = modelViewMatrix * vec4(p, 1.0);
        gl_PointSize = 90.0 / -mv.z;
        gl_Position = projectionMatrix * mv;
      }`,
    fragmentShader: `
      varying float vS;
      void main(){
        vec2 c = gl_PointCoord - 0.5;
        float a = sin(vS) * 3.14;
        c = mat2(cos(a), -sin(a), sin(a), cos(a)) * c;
        float d = length(c * vec2(1.0, 1.8));
        if (d > 0.45) discard;
        gl_FragColor = vec4(1.0, 0.78, 0.86, 0.9);
      }`,
  });
  const pts = new THREE.Points(geo, mat);
  pts.frustumCulled = false;
  parent.add(pts);
  return pts;
}
