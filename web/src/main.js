// Chef d'orchestre : chargement → menu → briefing → Kanezaka (4 points + quiz).
import "@fontsource/teko/500.css";
import "@fontsource/teko/600.css";
import "@fontsource/rajdhani/600.css";
import "@fontsource/rajdhani/700.css";
import * as THREE from "three";
import { Renderer, QUALITY } from "./render.js";
import { buildMaterials, Colliders } from "./kit.js";
import { buildKanezaka, KANEZAKA } from "./kanezaka.js";
import { wind } from "./vegetation.js";
import { Player } from "./player.js";
import { Input } from "./input.js";
import { CapturePoint } from "./capture.js";
import { pickQuestions, TAG, shuffle } from "./questions.js";
import { CFG, store } from "./config.js";
import { sfx, initAudio, audio, setMuted } from "./audio.js";

const $ = (id) => document.getElementById(id);
const nextFrame = () => new Promise((r) => requestAnimationFrame(() => setTimeout(r, 0)));
const norm = (s) => s.normalize("NFD").replace(/[̀-ͯ]/g, "").trim().toLowerCase();

const S = {
  mode: "loading", // loading, menu, intro, play, quiz, done
  name: "", g: "", special: false,
  results: [], ofuda: 0, time: 0, capT: 0, tickQ: 0,
};
const G = (f, m) => (S.g === "f" ? f : m);

let R, M, col, world, player, input, points = [], pickups = [], arrow, current = null;

async function load() {
  const setP = (p, t) => { $("loadBar").style.width = p + "%"; $("loadText").textContent = t; };
  let q = store("ss3_quality");
  if (!QUALITY[q]) q = devicePixelRatio > 1.5 && /Mac/.test(navigator.platform) ? "haute" : "haute";
  $("quality").value = q;
  setP(5, "Chargement des polices…");
  try { await document.fonts.ready; } catch (e) { /* tant pis */ }
  await nextFrame();
  R = new Renderer($("scene"), q);
  input = new Input($("scene"));
  setupKeys();
  setP(15, "Fabrication des matériaux (pierre, bois, tuiles, laque)…");
  await nextFrame();
  M = buildMaterials();
  setP(55, "Construction du sanctuaire et de la forêt…");
  await nextFrame();
  col = new Colliders();
  world = buildKanezaka({ M, col, quality: R.q });
  R.scene.add(world.root);
  R.setAtmosphere(KANEZAKA.atmosphere);
  setP(80, "Points de capture…");
  await nextFrame();
  buildPoints();
  buildOfuda();
  buildArrow();
  player = new Player(R.scene, R.camera, input);
  player.teleport(KANEZAKA.spawn[0], 0, KANEZAKA.spawn[1], 0);
  player.bound = KANEZAKA.bound;
  setP(95, "Premier rendu (compilation des shaders)…");
  await nextFrame();
  R.renderer.compile(R.scene, R.camera);
  R.render(0.016);
  setP(100, "Prêt !");
  $("loading").classList.add("hidden");
  $("menu").classList.remove("hidden");
  S.mode = "menu";
  const last = store("ss3_name");
  if (last) $("nameIn").value = last;
  const lg = store("ss3_g");
  if (lg) setGender(lg);
  checkMenu();
}

// ---------------------------------------------------------------- monde
function buildPoints() {
  const qs = pickQuestions("k");
  points = KANEZAKA.points.map(([x, z], i) => new CapturePoint(world.root, M, x, z, 0, "ABCD"[i], qs[i], TAG[qs[i].tag].hex));
}

function ofudaTexture() {
  const c = document.createElement("canvas");
  c.width = 128; c.height = 256;
  const x = c.getContext("2d");
  x.fillStyle = "#f4ead2"; x.fillRect(0, 0, 128, 256);
  x.strokeStyle = "#b5161b"; x.lineWidth = 6; x.strokeRect(10, 10, 108, 236);
  x.fillStyle = "#b5161b"; x.font = "700 56px serif"; x.textAlign = "center";
  ["御", "守", "符"].forEach((ch, i) => x.fillText(ch, 64, 80 + i * 62));
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

const OFUDA = [[-16, 1.2, 14], [16, 1.2, 12], [-4.5, 2.3, -14.6], [-21.2, 2.2, -20], [20, 1.2, -20], [-20, 1.2, 2], [0, 3.1, 6.5], [8, 1.2, 22]];
function buildOfuda() {
  const mat = new THREE.MeshStandardMaterial({ map: ofudaTexture(), side: THREE.DoubleSide, emissive: 0xffd9a0, emissiveIntensity: 0.55, emissiveMap: null, roughness: 0.8 });
  const geo = new THREE.PlaneGeometry(0.36, 0.72);
  pickups = OFUDA.map(([x, y, z], i) => {
    const m = new THREE.Mesh(geo, mat);
    m.position.set(x, y, z);
    m.castShadow = true;
    const l = new THREE.PointLight(0xffc47a, 1.5, 3.5, 2);
    m.add(l);
    world.root.add(m);
    return { m, base: y, t: i * 1.3, taken: false };
  });
}

function buildArrow() {
  const mat = new THREE.MeshStandardMaterial({ color: 0xf99e1a, emissive: 0xf99e1a, emissiveIntensity: 1.6, roughness: 0.4 });
  const cone = new THREE.Mesh(new THREE.ConeGeometry(0.2, 0.55, 4), mat);
  cone.rotation.x = Math.PI / 2;
  arrow = new THREE.Group();
  arrow.add(cone);
  arrow.visible = false;
  R.scene.add(arrow);
}

// ---------------------------------------------------------------- interface
function banner(text, color = "var(--or)") {
  sfx.banner();
  const b = $("banner");
  b.textContent = text; b.style.color = color;
  b.classList.remove("go"); void b.offsetWidth; b.classList.add("go");
}
let toastT = 0;
function toast(text, color = "#fff") {
  const t = $("toast");
  t.textContent = text; t.style.color = color; t.classList.add("on");
  clearTimeout(toastT);
  toastT = setTimeout(() => t.classList.remove("on"), 2600);
}
function setGender(g) {
  S.g = g;
  document.querySelectorAll("[data-g]").forEach((b) => b.classList.toggle("on", b.dataset.g === g));
  checkMenu();
}
function checkMenu() { $("playBtn").disabled = !($("nameIn").value.trim() && S.g); }
function refreshMute() { $("muteBtn").textContent = audio.muted ? "SON : COUPÉ (M)" : "SON : ACTIVÉ (M)"; }

function updateObjective() {
  const done = points.filter((p) => p.done).length;
  $("objective").textContent = done < points.length ? `Capture les points ${done}/${points.length}` : "Kanezaka sécurisée !";
}

$("nameIn").addEventListener("input", checkMenu);
document.querySelectorAll("[data-g]").forEach((b) => b.addEventListener("click", () => { sfx.click(); setGender(b.dataset.g); }));
$("quality").addEventListener("change", (e) => { store("ss3_quality", e.target.value); location.reload(); });
$("muteBtn").addEventListener("click", () => { setMuted(!audio.muted); refreshMute(); });
refreshMute();

$("playBtn").addEventListener("click", () => {
  initAudio(); sfx.click();
  S.name = $("nameIn").value.trim();
  S.special = norm(S.name) === "nozomi";
  store("ss3_name", S.name); store("ss3_g", S.g);
  $("menu").classList.add("hidden");
  if (S.special) {
    $("introTitle").textContent = `Joyeux Secret Santa, ${S.name} !`;
    $("introText").textContent = "Ton Secret Santa t'a préparé une mission rien que pour toi : sécurise le sanctuaire de Kanezaka, puis décolle vers Mars sur les traces de tes deux héroïnes préférées. Une récompense légendaire t'attend à la fin.";
    $("introMission").textContent = "Mission du jour : GAGNER";
    $("introMission").classList.remove("hidden");
  } else {
    $("introTitle").textContent = G("Bienvenue, agente ", "Bienvenue, agent ") + S.name;
    $("introText").textContent = `Sécurise Kanezaka puis Mars en capturant 4 points sur chaque carte. Réponds juste pour décrocher le meilleur rang. Prêt${G("e", "")} ?`;
    $("introMission").classList.add("hidden");
  }
  $("intro").classList.remove("hidden");
  S.mode = "intro";
  player.teleport(KANEZAKA.spawn[0], 0, KANEZAKA.spawn[1], 0);
});

$("goBtn").addEventListener("click", () => {
  sfx.click();
  $("intro").classList.add("hidden");
  $("hud").classList.remove("hidden");
  S.mode = "play";
  player.frozen = false;
  input.lockAllowed = true;
  input.lock();
  updateObjective();
  banner("KANEZAKA");
  setTimeout(() => toast("Capture les 4 points A, B, C, D !"), 1300);
});

document.addEventListener("pointerlockchange", () => {
  $("lockHint").classList.toggle("hidden", !!document.pointerLockElement || S.mode !== "play");
});

function setupKeys() {
  input.onKey = (e) => {
  if (e.code === "KeyM" || e.key === "m" || e.key === "M") { setMuted(!audio.muted); refreshMute(); }
  if (S.mode !== "play") return;
  if (e.code === "KeyE") player.emote("Wave", 1.8);
  if (e.code === "KeyR") player.emote("Dance", 3.5);
  };
}

// ---------------------------------------------------------------- quiz
function openQuiz(p) {
  current = p;
  S.mode = "quiz";
  player.frozen = true;
  input.lockAllowed = false;
  input.unlock();
  const q = p.q, tag = TAG[q.tag];
  $("qTag").textContent = `${tag.name} · POINT ${p.letter}`;
  $("qTag").style.color = tag.color;
  $("qText").textContent = q.q;
  const box = $("qAnswers");
  box.innerHTML = "";
  shuffle(q.a.map((txt, i) => ({ txt, ok: i === 0 }))).forEach((a, i) => {
    const b = document.createElement("button");
    b.innerHTML = `<b>${"ABCD"[i]}</b>`;
    b.appendChild(document.createTextNode(a.txt));
    b.addEventListener("click", () => answer(b, a.ok));
    b.dataset.ok = a.ok ? "1" : "";
    box.appendChild(b);
  });
  $("qFeedback").textContent = "";
  $("qNext").classList.add("hidden");
  $("quiz").classList.remove("hidden");
}

function answer(btn, ok) {
  const yes = ["Point capturé ! ", "Bien joué ! ", "Exactement ! ", "Imparable ! ", G("Comme une pro ! ", "Comme un pro ! ")];
  const no = ["Raté de peu ! ", "Pas tout à fait… ", "Presque ! ", "Oups ! "];
  document.querySelectorAll("#qAnswers button").forEach((b) => {
    b.disabled = true;
    if (b.dataset.ok) b.classList.add("ok");
  });
  if (!ok) btn.classList.add("ko");
  ok ? sfx.right() : sfx.wrong();
  const fb = $("qFeedback");
  fb.textContent = (ok ? yes : no)[Math.floor(Math.random() * (ok ? yes : no).length)] + current.q.e;
  fb.style.color = ok ? "#8ff0c4" : "#ffb0b8";
  S.results.push({ tag: current.q.tag, ok });
  current.setDone(ok);
  player.emote(ok ? "ThumbsUp" : "No", 1.4);
  updateObjective();
  $("qNext").classList.remove("hidden");
}

$("qNext").addEventListener("click", () => {
  sfx.click();
  $("quiz").classList.add("hidden");
  current = null;
  S.mode = "play";
  player.frozen = false;
  input.lockAllowed = true;
  input.lock();
  if (points.every((p) => p.done)) {
    const score = S.results.filter((r) => r.ok).length;
    banner("KANEZAKA SÉCURISÉE !");
    setTimeout(() => toast(`${score}/4 bonnes réponses · La suite (Mars) arrive à la prochaine étape`, "#ffd9a8"), 1500);
    player.emote("Dance", 4);
  }
});

// ---------------------------------------------------------------- boucle
const clock = new THREE.Timer();
clock.connect(document);
const MANUAL = new URLSearchParams(location.search).has("manuel"); // tests automatiques
let manualT = 0;
function frame(fixedDt) {
  if (!MANUAL) requestAnimationFrame(() => frame());
  if (S.mode === "loading") return;
  clock.update();
  let dt = Math.min(0.05, clock.getDelta());
  if (MANUAL) { dt = fixedDt || 0.033; manualT += dt; }
  const t = MANUAL ? manualT : clock.getElapsed();
  wind.time.value = t;

  if (S.mode === "menu") {
    // caméra cinématique autour du sanctuaire
    const a = t * 0.04;
    R.camera.position.set(Math.sin(a) * 30, 9 + Math.sin(t * 0.1) * 1.5, Math.cos(a) * 30 + 2);
    R.camera.lookAt(0, 3.5, -6);
    R.followShadow(new THREE.Vector3(0, 0, -4));
  } else {
    player.update(dt, col, world.blockers);
    R.followShadow(player.pos);
    if (S.mode === "play") gameplay(dt);
  }
  for (const p of points) p.update(t);
  for (const k of pickups) {
    if (k.taken) continue;
    k.t += dt;
    k.m.position.y = k.base + Math.sin(k.t * 2) * 0.12;
    k.m.rotation.y += dt * 1.5;
  }
  if (player && S.mode !== "menu") {
    if (player.dashed) { sfx.dash(); player.dashed = false; }
    if (player.jumped) { sfx.jump(); player.jumped = false; }
  }
  input.endFrame();
  R.render(dt);
}

function gameplay(dt) {
  S.time += dt;
  // capture
  let near = null;
  for (const p of points) {
    if (!p.done && player.onGround && Math.hypot(player.pos.x - p.position.x, player.pos.z - p.position.z) < 2.75) { near = p; break; }
  }
  if (near) {
    S.capT += dt;
    const pr = S.capT / CFG.capT;
    const qq = Math.floor(pr * 4);
    if (qq !== S.tickQ) { S.tickQ = qq; sfx.tick(); }
    near.setProgress(pr);
    $("capRing").classList.remove("hidden");
    $("capLetter").textContent = near.letter;
    const arc = $("capArc");
    arc.style.strokeDashoffset = 251.3 * (1 - Math.min(1, pr));
    arc.style.stroke = "#" + near.color.getHexString();
    if (S.capT >= CFG.capT) {
      S.capT = 0; S.tickQ = 0;
      $("capRing").classList.add("hidden");
      sfx.capture();
      openQuiz(near);
    }
  } else {
    if (S.capT > 0) points.forEach((p) => { if (!p.done) p.setProgress(0); });
    S.capT = 0; S.tickQ = 0;
    $("capRing").classList.add("hidden");
  }
  // ofuda
  const cx = player.pos.x, cy = player.pos.y + 1, cz = player.pos.z;
  for (const k of pickups) {
    if (k.taken) continue;
    if (Math.hypot(cx - k.m.position.x, cy - k.m.position.y, cz - k.m.position.z) < 1.5) {
      k.taken = true;
      world.root.remove(k.m);
      S.ofuda++;
      sfx.pickup();
      toast(`+1 Ofuda (${S.ofuda}/${pickups.length})`, "#ffe9c8");
    }
  }
  // flèche d'objectif
  let best = null, bd = 1e9;
  for (const p of points) {
    if (p.done) continue;
    const d = Math.hypot(player.pos.x - p.position.x, player.pos.z - p.position.z);
    if (d < bd) { bd = d; best = p; }
  }
  arrow.visible = !!best && bd > 3;
  if (best) {
    arrow.position.set(player.pos.x, player.pos.y + 2.55 + Math.sin(S.time * 4) * 0.06, player.pos.z);
    arrow.lookAt(best.position.x, arrow.position.y, best.position.z);
  }
  // HUD
  const s = Math.floor(S.time);
  $("timeLbl").textContent = `TEMPS ${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
  $("bonusLbl").textContent = `OFUDA ${S.ofuda}/${pickups.length}`;
  $("dashBar").style.width = player.dashReady() * 100 + "%";
}

frame();
load().catch((e) => {
  console.error(e);
  $("loadText").textContent = "Erreur au chargement : " + e.message;
});

// Accès pour les tests automatiques
window.__game = {
  S, get player() { return player; }, get points() { return points; }, get R() { return R; },
  /** Avance de n images (mode ?manuel). */
  step(n = 1, dt = 0.033) { for (let i = 0; i < n; i++) frame(dt); },
};
