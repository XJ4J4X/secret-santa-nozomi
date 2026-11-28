// Réglages du jeu (le panneau admin « J4X » les modifiera plus tard).
export const CFG_DEF = {
  speed: 9.5, boostMul: 1.8, jumpK: 9.2, gravK: 25, jumpM: 9.5, gravM: 9,
  dashPower: 26, dashCd: 2.2, capT: 0.8,
  camDist: 7.5, camSmooth: 7, camSens: 1, camFov: 60,
  vol: 0.35,
};
export const CFG = { ...CFG_DEF };
try { Object.assign(CFG, JSON.parse(localStorage.getItem("ss3_cfg") || "{}")); } catch (e) { /* stockage indisponible */ }
export function saveCfg() { try { localStorage.setItem("ss3_cfg", JSON.stringify(CFG)); } catch (e) { /* idem */ } }

export function store(key, val) {
  try {
    if (val === undefined) return localStorage.getItem(key);
    localStorage.setItem(key, val);
  } catch (e) { return null; }
  return val;
}
