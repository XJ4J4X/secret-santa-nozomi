// Bruitages doux (Web Audio), volume bas, bouton/touche M pour couper.
import { CFG, store } from "./config.js";

let ctx = null, master = null;
export const audio = { muted: store("ss3_muted") === "1" };

export function initAudio() {
  if (ctx) return;
  try {
    ctx = new (window.AudioContext || window.webkitAudioContext)();
    master = ctx.createGain();
    master.gain.value = CFG.vol;
    const lp = ctx.createBiquadFilter();
    lp.type = "lowpass"; lp.frequency.value = 5000;
    master.connect(lp).connect(ctx.destination);
  } catch (e) { ctx = null; }
}
export function setMuted(m) { audio.muted = m; store("ss3_muted", m ? "1" : "0"); }

function bell(f, delay = 0, dur = 0.6, v = 0.16) {
  if (!ctx || audio.muted) return;
  const t = ctx.currentTime + delay;
  const o = ctx.createOscillator(), o2 = ctx.createOscillator(), g = ctx.createGain();
  o.type = "sine"; o.frequency.value = f;
  o2.type = "sine"; o2.frequency.value = f * 2.01;
  const g2 = ctx.createGain(); g2.gain.value = 0.15;
  g.gain.setValueAtTime(0, t);
  g.gain.linearRampToValueAtTime(v, t + 0.01);
  g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  o.connect(g); o2.connect(g2).connect(g); g.connect(master);
  o.start(t); o2.start(t); o.stop(t + dur + 0.05); o2.stop(t + dur + 0.05);
}
function whoosh(dur = 0.3, v = 0.08, f = 1800) {
  if (!ctx || audio.muted) return;
  const t = ctx.currentTime, n = Math.floor(ctx.sampleRate * dur);
  const b = ctx.createBuffer(1, n, ctx.sampleRate), d = b.getChannelData(0);
  for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
  const s = ctx.createBufferSource(); s.buffer = b;
  const fl = ctx.createBiquadFilter(); fl.type = "lowpass"; fl.frequency.setValueAtTime(f * 0.4, t); fl.frequency.linearRampToValueAtTime(f, t + dur * 0.5); fl.frequency.linearRampToValueAtTime(f * 0.3, t + dur);
  const g = ctx.createGain(); g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(v, t + dur * 0.4); g.gain.linearRampToValueAtTime(0, t + dur);
  s.connect(fl).connect(g).connect(master); s.start(t);
}

export const sfx = {
  click: () => bell(880, 0, 0.12, 0.07),
  tick: () => bell(1046, 0, 0.08, 0.04),
  capture: () => { bell(784); bell(1175, 0.07); },
  right: () => { bell(659); bell(784, 0.09); bell(1046, 0.18, 0.9); },
  wrong: () => { bell(392, 0, 0.6, 0.12); bell(349, 0.14, 0.7, 0.12); },
  pickup: () => { bell(1318, 0, 0.5, 0.1); bell(1975, 0.06, 0.5, 0.08); },
  banner: () => { bell(523, 0, 1.4, 0.06); bell(659, 0, 1.4, 0.06); bell(784, 0, 1.4, 0.06); },
  dash: () => whoosh(0.28, 0.06, 2400),
  launch: () => whoosh(1.3, 0.1, 1300),
  jump: () => whoosh(0.18, 0.025, 1200),
};
