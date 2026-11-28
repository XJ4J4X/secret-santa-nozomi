// Joueur en 3e personne : déplacements relatifs à la caméra, saut, dash avec
// recharge, caméra fluide (lissage, zoom molette) qui ne traverse pas les murs.
import * as THREE from "three";
import { GLTFLoader } from "three/examples/jsm/loaders/GLTFLoader.js";
import { CFG } from "./config.js";

const ROBOT_URL = "https://cdn.jsdelivr.net/gh/mrdoob/three.js@r128/examples/models/gltf/RobotExpressive/RobotExpressive.glb";
const LOOPS = new Set(["Idle", "Walking", "Running", "Dance"]);

export class Player {
  constructor(scene, camera, input) {
    this.scene = scene;
    this.camera = camera;
    this.input = input;
    this.pos = new THREE.Vector3(0, 0, 20);
    this.vel = new THREE.Vector3();
    this.onGround = true;
    this.facing = Math.PI;
    this.yaw = 0;                // yaw 0 : on regarde vers -Z
    this.pitch = 0.4;
    this.camDist = CFG.camDist;
    this.dashCd = 0;
    this.dashT = 0;
    this.boostT = 0;
    this.frozen = true;
    this.gravity = CFG.gravK;
    this.jump = CFG.jumpK;
    this.bound = 37;
    this.oneShot = 0;
    this.camPos = new THREE.Vector3();
    this.camLook = new THREE.Vector3();
    this.ray = new THREE.Raycaster();

    this.root = new THREE.Group();
    scene.add(this.root);
    this.model = new THREE.Group();
    this.root.add(this.model);
    this._fallback();
    this._loadRobot();

    input.onWheel = (d) => { this.camDist = THREE.MathUtils.clamp(this.camDist + d * 0.004, 2.6, 14); };
    input.onMouse = (dx, dy) => {
      if (this.frozen) return;
      const s = 0.0022 * CFG.camSens;
      this.yaw -= dx * s;
      this.pitch = THREE.MathUtils.clamp(this.pitch + dy * s, -0.45, 1.25);
    };
  }

  // ---------------------------------------------------------- modèle
  _fallback() {
    const g = (this.fallback = new THREE.Group());
    const white = new THREE.MeshPhysicalMaterial({ color: 0xeef1f5, roughness: 0.28, metalness: 0.1, clearcoat: 0.8, clearcoatRoughness: 0.2 });
    const dark = new THREE.MeshStandardMaterial({ color: 0x1d2330, roughness: 0.35, metalness: 0.85 });
    const visor = new THREE.MeshStandardMaterial({ color: 0x111111, emissive: 0xff9a1f, emissiveIntensity: 3, roughness: 0.2 });
    const part = (geo, m, x, y, z, parent = g) => { const o = new THREE.Mesh(geo, m); o.position.set(x, y, z); o.castShadow = o.receiveShadow = true; parent.add(o); return o; };
    part(new THREE.CapsuleGeometry(0.34, 0.42, 6, 16), white, 0, 1.12, 0);
    part(new THREE.SphereGeometry(0.31, 24, 18), white, 0, 1.78, 0);
    part(new THREE.CapsuleGeometry(0.07, 0.42, 4, 12), visor, 0, 1.8, 0.27).rotation.z = Math.PI / 2;
    part(new THREE.BoxGeometry(0.42, 0.5, 0.22), dark, 0, 1.18, -0.33);
    part(new THREE.CylinderGeometry(0.36, 0.3, 0.16, 20), dark, 0, 0.78, 0);
    this.limbs = {};
    for (const s of [-1, 1]) {
      const leg = new THREE.Group(); leg.position.set(s * 0.17, 0.76, 0); g.add(leg);
      part(new THREE.CapsuleGeometry(0.1, 0.42, 4, 10), dark, 0, -0.36, 0, leg);
      part(new THREE.BoxGeometry(0.2, 0.1, 0.32), white, 0, -0.72, 0.05, leg);
      const arm = new THREE.Group(); arm.position.set(s * 0.46, 1.42, 0); g.add(arm);
      part(new THREE.CapsuleGeometry(0.08, 0.42, 4, 10), white, 0, -0.3, 0, arm);
      part(new THREE.SphereGeometry(0.1, 12, 10), dark, 0, -0.6, 0, arm);
      this.limbs[s < 0 ? "legL" : "legR"] = leg;
      this.limbs[s < 0 ? "armL" : "armR"] = arm;
    }
    this.model.add(g);
  }

  _loadRobot() {
    new GLTFLoader().load(ROBOT_URL, (gltf) => {
      const m = gltf.scene;
      m.scale.setScalar(0.42);
      m.traverse((o) => {
        if (!o.isMesh) return;
        o.castShadow = o.receiveShadow = true;
        const old = o.material;
        const pm = new THREE.MeshPhysicalMaterial({
          color: old.color, map: old.map, roughness: 0.3, metalness: 0.15, clearcoat: 0.7, clearcoatRoughness: 0.25,
        });
        if (old.emissive && old.emissive.getHex()) { pm.emissive = old.emissive; pm.emissiveIntensity = 2; }
        o.material = pm;
      });
      this.model.remove(this.fallback);
      this.model.add(m);
      this.mixer = new THREE.AnimationMixer(m);
      this.actions = {};
      for (const clip of gltf.animations) {
        const a = this.mixer.clipAction(clip);
        if (!LOOPS.has(clip.name)) { a.setLoop(THREE.LoopOnce); a.clampWhenFinished = true; }
        this.actions[clip.name] = a;
      }
      this.current = null;
      this.play("Idle");
    }, undefined, () => { /* hors ligne : robot construit par code */ });
  }

  play(name, fade = 0.2) {
    if (!this.actions || !this.actions[name] || this.current === name) return;
    const next = this.actions[name];
    next.reset().fadeIn(fade).play();
    if (this.current) this.actions[this.current].fadeOut(fade);
    this.current = name;
  }

  emote(name, dur = 2) {
    this.oneShot = dur;
    this.emoteName = name;
    if (this.actions) { this.current = null; this.play(name, 0.15); }
  }

  // ---------------------------------------------------------- placement
  teleport(x, y, z, yaw = 0) {
    this.pos.set(x, y, z);
    this.vel.set(0, 0, 0);
    this.yaw = yaw;
    this.facing = yaw + Math.PI;
    this.root.position.copy(this.pos);
    this._placeCamera(1, true);
  }

  // ---------------------------------------------------------- simulation
  update(dt, col, blockers) {
    const inp = this.input;
    this.dashCd = Math.max(0, this.dashCd - dt);
    this.dashT = Math.max(0, this.dashT - dt);
    this.boostT = Math.max(0, this.boostT - dt);
    this.oneShot = Math.max(0, this.oneShot - dt);

    let ix = 0, iz = 0;
    if (!this.frozen) {
      if (inp.down("KeyW") || inp.down("ArrowUp")) iz -= 1;
      if (inp.down("KeyS") || inp.down("ArrowDown")) iz += 1;
      if (inp.down("KeyA") || inp.down("ArrowLeft")) ix -= 1;
      if (inp.down("KeyD") || inp.down("ArrowRight")) ix += 1;
    }
    const len = Math.hypot(ix, iz);
    if (len > 1) { ix /= len; iz /= len; }
    // direction relative à la caméra
    const s = Math.sin(this.yaw), c = Math.cos(this.yaw);
    const dx = ix * c + iz * s, dz = -ix * s + iz * c;
    const moving = len > 0.01;

    if (!this.frozen && inp.pressed("Space") && this.onGround) { this.vel.y = this.jump; this.onGround = false; this.jumped = true; }
    if (!this.frozen && (inp.pressed("ShiftLeft") || inp.pressed("ShiftRight")) && this.dashCd <= 0) {
      const fx = moving ? dx : Math.sin(this.facing), fz = moving ? dz : Math.cos(this.facing);
      const n = Math.hypot(fx, fz) || 1;
      this.vel.x = (fx / n) * CFG.dashPower;
      this.vel.z = (fz / n) * CFG.dashPower;
      this.dashT = 0.2;
      this.dashCd = CFG.dashCd;
      this.dashed = true;
    }
    const speed = CFG.speed * (this.boostT > 0 ? CFG.boostMul : 1);
    if (this.dashT <= 0) {
      const a = 1 - Math.exp(-(this.onGround ? 14 : 3.5) * dt);
      this.vel.x += (dx * speed - this.vel.x) * a;
      this.vel.z += (dz * speed - this.vel.z) * a;
    }
    this.vel.y -= this.gravity * dt;
    const p = this.pos;
    p.x += this.vel.x * dt;
    p.z += this.vel.z * dt;
    p.y += this.vel.y * dt;
    col.resolve(p, 0.42);
    const fr = Math.hypot(p.x, p.z);
    if (fr > this.bound) { p.x *= this.bound / fr; p.z *= this.bound / fr; }
    const g = col.groundAt(p.x, p.z, p.y);
    const wasAir = !this.onGround;
    if (p.y <= g) {
      p.y = g;
      if (this.vel.y < 0) this.vel.y = 0;
      this.onGround = true;
      if (wasAir) this.landed = true;
    } else if (p.y > g + 0.05) this.onGround = false;
    // petite marche (escaliers) : on « colle » au sol
    if (this.onGround && this.vel.y <= 0 && p.y - g < 0.5) p.y = g;

    if (moving) this.facing = angLerp(this.facing, Math.atan2(dx, dz), 1 - Math.exp(-14 * dt));
    this.root.position.copy(p);
    this.model.rotation.y = this.facing;
    this._animate(dt, Math.hypot(this.vel.x, this.vel.z));
    this._placeCamera(dt, false, blockers);
  }

  _animate(dt, hs) {
    if (this.mixer) {
      if (this.oneShot <= 0) {
        if (!this.onGround) this.play("Jump", 0.1);
        else if (hs > 7) this.play("Running");
        else if (hs > 0.6) this.play("Walking");
        else this.play("Idle", 0.3);
      }
      this.mixer.update(dt);
      return;
    }
    // animation simple du robot de secours
    this.walkT = (this.walkT || 0) + dt * (hs > 0.5 ? hs * 1.1 : 0);
    const sw = hs > 0.5 ? Math.sin(this.walkT) * Math.min(1, hs / 8) * 0.8 : 0;
    const L = this.limbs;
    L.legL.rotation.x = sw; L.legR.rotation.x = -sw;
    L.armL.rotation.x = -sw * 0.8; L.armR.rotation.x = sw * 0.8;
    L.armL.rotation.z = 0; L.armR.rotation.z = 0;
    if (this.oneShot > 0) {
      const t = performance.now() * 0.01;
      if (this.emoteName === "Wave") L.armR.rotation.z = 2.6 + Math.sin(t) * 0.4;
      if (this.emoteName === "Dance") { L.armL.rotation.z = -2.4 + Math.sin(t) * 0.5; L.armR.rotation.z = 2.4 + Math.cos(t) * 0.5; this.fallback.position.y = Math.abs(Math.sin(t * 0.8)) * 0.15; }
      if (this.emoteName === "ThumbsUp") L.armR.rotation.x = -1.6;
    } else this.fallback.position.y = 0;
  }

  _placeCamera(dt, snap, blockers = []) {
    const head = new THREE.Vector3(this.pos.x, this.pos.y + 1.55, this.pos.z);
    this.camLook.lerp(head, snap ? 1 : 1 - Math.exp(-CFG.camSmooth * 1.6 * dt));
    // la caméra se place derrière le joueur (opposé de la direction de marche « avant »)
    const cp = Math.cos(this.pitch);
    const back = new THREE.Vector3(Math.sin(this.yaw) * cp, Math.sin(this.pitch), Math.cos(this.yaw) * cp);
    let dist = this.camDist;
    if (blockers.length) {
      this.ray.set(this.camLook, back);
      this.ray.far = dist + 0.3;
      const hit = this.ray.intersectObjects(blockers, true)[0];
      if (hit) dist = Math.max(1.2, hit.distance - 0.35);
    }
    // on se rapproche tout de suite d'un mur, on recule en douceur
    if (snap || this._dist === undefined || dist < this._dist) this._dist = dist;
    else this._dist += (dist - this._dist) * (1 - Math.exp(-4 * dt));
    const target = this.camLook.clone().addScaledVector(back, this._dist);
    target.y = Math.max(target.y, this.pos.y + 0.3);
    if (snap) this.camPos.copy(target);
    else this.camPos.lerp(target, 1 - Math.exp(-CFG.camSmooth * 2.5 * dt));
    this.camera.position.copy(this.camPos);
    this.camera.lookAt(this.camLook);
    const fov = CFG.camFov + (this.dashT > 0 ? 8 : 0) + (this.boostT > 0 ? 6 : 0);
    this.camera.fov += (fov - this.camera.fov) * (snap ? 1 : 1 - Math.exp(-8 * dt));
    this.camera.updateProjectionMatrix();
  }

  dashReady() { return 1 - Math.min(1, this.dashCd / CFG.dashCd); }
}

function angLerp(a, b, t) {
  const d = ((b - a + Math.PI) % (Math.PI * 2) + Math.PI * 2) % (Math.PI * 2) - Math.PI;
  return a + d * t;
}
