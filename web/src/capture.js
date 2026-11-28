// Point de capture hexagonal (A/B/C/D) : socle métallique, liseré lumineux,
// remplissage progressif, faisceau de lumière et lettre flottante.
import * as THREE from "three";
import { cylGeo } from "./kit.js";

function letterTexture(letter, color) {
  const c = document.createElement("canvas");
  c.width = c.height = 256;
  const x = c.getContext("2d");
  x.translate(128, 128);
  x.beginPath();
  for (let k = 0; k < 6; k++) { const a = (k / 6) * Math.PI * 2 + Math.PI / 6; x[k ? "lineTo" : "moveTo"](Math.cos(a) * 110, Math.sin(a) * 110); }
  x.closePath();
  x.fillStyle = "rgba(14,20,32,0.82)"; x.fill();
  x.lineWidth = 12; x.strokeStyle = color; x.stroke();
  x.fillStyle = "#fff";
  x.font = "700 150px Teko, Rajdhani, sans-serif";
  x.textAlign = "center"; x.textBaseline = "middle";
  x.fillText(letter, 0, 14);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

const beamMat = (color) => new THREE.ShaderMaterial({
  transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending,
  uniforms: { uColor: { value: new THREE.Color(color) }, uTime: { value: 0 }, uA: { value: 1 } },
  vertexShader: "varying vec2 vUv; void main(){ vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.0); }",
  fragmentShader: `uniform vec3 uColor; uniform float uTime; uniform float uA; varying vec2 vUv;
    void main(){ float a = pow(1.0 - vUv.y, 2.2) * (0.55 + 0.15 * sin(vUv.y * 30.0 - uTime * 3.0)); gl_FragColor = vec4(uColor * 1.6, a * 0.16 * uA); }`,
});

export class CapturePoint {
  constructor(parent, M, x, z, y, letter, q, color) {
    this.letter = letter;
    this.q = q;
    this.color = new THREE.Color(color);
    this.done = false;
    this.progress = 0;
    const g = (this.g = new THREE.Group());
    g.position.set(x, y, z);
    parent.add(g);
    const base = new THREE.Mesh(cylGeo(3.0, 3.2, 0.32, 6), M.metal);
    base.position.y = 0.16; base.castShadow = base.receiveShadow = true; g.add(base);
    this.rimMat = new THREE.MeshStandardMaterial({ color: 0x111111, emissive: this.color, emissiveIntensity: 3.5 });
    const rim = new THREE.Mesh(new THREE.CylinderGeometry(2.85, 2.85, 0.05, 6, 1, true), this.rimMat);
    rim.position.y = 0.35; g.add(rim);
    const plate = new THREE.Mesh(new THREE.CylinderGeometry(2.6, 2.6, 0.06, 6), new THREE.MeshStandardMaterial({ color: 0x2b3240, roughness: 0.25, metalness: 0.8 }));
    plate.position.y = 0.33; plate.receiveShadow = true; g.add(plate);
    this.fillMat = new THREE.MeshStandardMaterial({ color: 0x000000, emissive: this.color, emissiveIntensity: 1.6, transparent: true, opacity: 0.75 });
    this.fill = new THREE.Mesh(new THREE.CylinderGeometry(2.5, 2.5, 0.02, 6), this.fillMat);
    this.fill.position.y = 0.37; this.fill.scale.set(0.01, 1, 0.01); g.add(this.fill);
    for (let k = 0; k < 6; k++) {
      const a = (k / 6) * Math.PI * 2;
      const post = new THREE.Mesh(new THREE.BoxGeometry(0.2, 0.8, 0.2), M.metal);
      post.position.set(Math.cos(a) * 2.95, 0.55, Math.sin(a) * 2.95); post.castShadow = true; g.add(post);
      const tip = new THREE.Mesh(new THREE.BoxGeometry(0.22, 0.14, 0.22), this.rimMat);
      tip.position.set(Math.cos(a) * 2.95, 1.0, Math.sin(a) * 2.95); g.add(tip);
    }
    this.beam = new THREE.Mesh(new THREE.CylinderGeometry(0.7, 1.6, 22, 6, 1, true), beamMat(color));
    this.beam.position.y = 11.3; g.add(this.beam);
    this.sprite = new THREE.Sprite(new THREE.SpriteMaterial({ map: letterTexture(letter, "#" + this.color.getHexString()), depthTest: true }));
    this.sprite.scale.set(1.8, 1.8, 1);
    this.sprite.position.y = 3.6; g.add(this.sprite);
    this.light = new THREE.PointLight(this.color, 5, 9, 2);
    this.light.position.y = 1.4; g.add(this.light);
  }

  get position() { return this.g.position; }

  setProgress(p) {
    this.progress = p;
    const s = Math.max(0.01, Math.min(1, p));
    this.fill.scale.set(s, 1, s);
  }

  setDone(ok) {
    this.done = true;
    const c = new THREE.Color(ok ? 0x3ddc97 : 0xff4d5e);
    this.rimMat.emissive.copy(c);
    this.fillMat.emissive.copy(c);
    this.fill.scale.set(1, 1, 1);
    this.light.color.copy(c);
    this.beam.material.uniforms.uColor.value.copy(c);
    this.beam.material.uniforms.uA.value = 0.35;
    this.sprite.material.map = letterTexture(ok ? "✓" : "✗", "#" + c.getHexString());
  }

  update(t) {
    this.sprite.position.y = 3.6 + Math.sin(t * 2 + this.g.position.x) * 0.12;
    this.beam.material.uniforms.uTime.value = t;
  }
}
