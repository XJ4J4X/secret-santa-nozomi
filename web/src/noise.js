// Bruits procéduraux « tuilables » (les textures se répètent sans couture).

export function rng(seed) {
  let s = seed >>> 0 || 1;
  return () => {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = s;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function hash2(x, y, seed) {
  let h = (x * 374761393 + y * 668265263 + seed * 2147483647) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  h ^= h >>> 16;
  return (h >>> 0) / 4294967296;
}

const fade = (t) => t * t * t * (t * (t * 6 - 15) + 10);
const mod = (a, p) => ((a % p) + p) % p;

/** Bruit de valeur périodique (période p cellules), u,v dans [0,1). */
export function vnoise(u, v, p, seed = 0) {
  const x = u * p, y = v * p;
  const xi = Math.floor(x), yi = Math.floor(y);
  const xf = fade(x - xi), yf = fade(y - yi);
  const x0 = mod(xi, p), x1 = mod(xi + 1, p), y0 = mod(yi, p), y1 = mod(yi + 1, p);
  const a = hash2(x0, y0, seed), b = hash2(x1, y0, seed), c = hash2(x0, y1, seed), d = hash2(x1, y1, seed);
  return a + (b - a) * xf + (c - a) * yf + (a - b - c + d) * xf * yf;
}

/** Somme d'octaves (fbm), résultat ~[0,1]. */
export function fbm(u, v, p, oct = 5, seed = 0, gain = 0.5) {
  let s = 0, a = 1, n = 0, f = p;
  for (let i = 0; i < oct; i++) {
    s += vnoise(u, v, f, seed + i * 17) * a;
    n += a;
    a *= gain;
    f *= 2;
  }
  return s / n;
}

/** Voronoï périodique : distances F1, F2 et identifiant de cellule. */
export function voronoi(u, v, p, seed = 0, jitter = 0.9) {
  const x = u * p, y = v * p;
  const xi = Math.floor(x), yi = Math.floor(y);
  let f1 = 9, f2 = 9, id = 0;
  for (let j = -1; j <= 1; j++) {
    for (let i = -1; i <= 1; i++) {
      const cx = xi + i, cy = yi + j;
      const hx = mod(cx, p), hy = mod(cy, p);
      const px = cx + 0.5 + (hash2(hx, hy, seed) - 0.5) * jitter;
      const py = cy + 0.5 + (hash2(hx, hy, seed + 7) - 0.5) * jitter;
      const d = Math.hypot(px - x, py - y);
      if (d < f1) { f2 = f1; f1 = d; id = hash2(hx, hy, seed + 13); }
      else if (d < f2) f2 = d;
    }
  }
  return { f1, f2, id };
}

/** Bruit 2D non périodique (terrain, montagnes). */
export function noise2(x, y, seed = 0) {
  const xi = Math.floor(x), yi = Math.floor(y);
  const xf = fade(x - xi), yf = fade(y - yi);
  const a = hash2(xi, yi, seed), b = hash2(xi + 1, yi, seed), c = hash2(xi, yi + 1, seed), d = hash2(xi + 1, yi + 1, seed);
  return a + (b - a) * xf + (c - a) * yf + (a - b - c + d) * xf * yf;
}

export function fbm2(x, y, oct = 5, seed = 0) {
  let s = 0, a = 1, n = 0, f = 1;
  for (let i = 0; i < oct; i++) {
    s += noise2(x * f, y * f, seed + i * 31) * a;
    n += a;
    a *= 0.5;
    f *= 2.03;
  }
  return s / n;
}

/** Bruit « en crêtes » pour des montagnes réalistes. */
export function ridged2(x, y, oct = 6, seed = 0) {
  let s = 0, a = 0.5, f = 1, w = 1;
  for (let i = 0; i < oct; i++) {
    let n = 1 - Math.abs(noise2(x * f, y * f, seed + i * 29) * 2 - 1);
    n *= n * w;
    w = Math.min(1, Math.max(0, n * 2));
    s += n * a;
    a *= 0.5;
    f *= 2.1;
  }
  return s;
}
