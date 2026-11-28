// Moteur de rendu : ciel physique, soleil et ombres douces, éclairage par
// l'environnement (IBL), brouillard, occlusion ambiante (N8AO), lueur (bloom),
// tone mapping AgX, anti-crénelage SMAA, vignettage.
import * as THREE from "three";
import { Sky } from "three/examples/jsm/objects/Sky.js";
import {
  EffectComposer, RenderPass, EffectPass, BloomEffect, SMAAEffect, SMAAPreset,
  ToneMappingEffect, ToneMappingMode, VignetteEffect, BrightnessContrastEffect, HueSaturationEffect,
} from "postprocessing";
import { N8AOPostPass } from "n8ao";
import { setAnisotropy } from "./textures.js";

export const QUALITY = {
  ultra: { dpr: 2, shadow: 4096, ao: true, aoHalf: false, grass: 1, bloom: true },
  haute: { dpr: 1.5, shadow: 4096, ao: true, aoHalf: true, grass: 0.7, bloom: true },
  normale: { dpr: 1, shadow: 2048, ao: false, aoHalf: true, grass: 0.4, bloom: true },
};

export class Renderer {
  constructor(canvas, qualityName = "haute") {
    this.qName = qualityName;
    this.q = QUALITY[qualityName];
    const r = (this.renderer = new THREE.WebGLRenderer({
      canvas, antialias: false, stencil: false, depth: true, powerPreference: "high-performance",
    }));
    r.setPixelRatio(Math.min(devicePixelRatio, this.q.dpr));
    r.setSize(innerWidth, innerHeight, false);
    r.outputColorSpace = THREE.SRGBColorSpace;
    r.toneMapping = THREE.NoToneMapping;
    r.shadowMap.enabled = true;
    r.shadowMap.type = THREE.PCFShadowMap;
    setAnisotropy(Math.min(16, r.capabilities.getMaxAnisotropy()));

    this.scene = new THREE.Scene();
    this.camera = new THREE.PerspectiveCamera(60, innerWidth / innerHeight, 0.1, 3000);

    // ciel
    this.sky = new Sky();
    this.sky.scale.setScalar(10000);
    this.scene.add(this.sky);
    this.sunDir = new THREE.Vector3();
    this.pmrem = new THREE.PMREMGenerator(r);
    this.envScene = new THREE.Scene();
    this.envSky = new Sky();
    this.envSky.scale.setScalar(1000);
    this.envScene.add(this.envSky);

    // soleil
    const sun = (this.sun = new THREE.DirectionalLight(0xfff1dc, 3.2));
    sun.castShadow = true;
    sun.shadow.mapSize.set(this.q.shadow, this.q.shadow);
    const sc = sun.shadow.camera;
    sc.left = -42; sc.right = 42; sc.top = 42; sc.bottom = -42; sc.near = 1; sc.far = 260;
    sun.shadow.bias = -0.00025;
    sun.shadow.normalBias = 0.035;
    sun.shadow.radius = 3;
    this.scene.add(sun, sun.target);
    this.hemi = new THREE.HemisphereLight(0xbcd4ff, 0x5a4a32, 0.25);
    this.scene.add(this.hemi);
    this.scene.fog = new THREE.FogExp2(0xc9d6e2, 0.0042);

    this._buildComposer();
    addEventListener("resize", () => this.resize());
  }

  _buildComposer() {
    const r = this.renderer;
    const w = innerWidth, h = innerHeight;
    this.composer = new EffectComposer(r, { frameBufferType: THREE.HalfFloatType });
    this.composer.addPass(new RenderPass(this.scene, this.camera));
    if (this.q.ao) {
      const ao = (this.aoPass = new N8AOPostPass(this.scene, this.camera, w, h));
      ao.configuration.aoRadius = 1.6;
      ao.configuration.distanceFalloff = 0.8;
      ao.configuration.intensity = 2.6;
      ao.configuration.gammaCorrection = false;
      ao.configuration.halfRes = this.q.aoHalf;
      ao.setQualityMode(this.q.aoHalf ? "Medium" : "High");
      this.composer.addPass(ao);
    }
    this.bloom = new BloomEffect({ mipmapBlur: true, luminanceThreshold: 1.15, luminanceSmoothing: 0.3, intensity: 0.7, radius: 0.75 });
    this.tone = new ToneMappingEffect({ mode: ToneMappingMode.AGX });
    this.grade = new HueSaturationEffect({ saturation: 0.12 });
    this.contrast = new BrightnessContrastEffect({ contrast: 0.06 });
    this.vignette = new VignetteEffect({ darkness: 0.38, offset: 0.32 });
    this.composer.addPass(new EffectPass(this.camera, this.bloom, this.tone, this.grade, this.contrast, this.vignette));
    this.composer.addPass(new EffectPass(this.camera, new SMAAEffect({ preset: SMAAPreset.HIGH })));
  }

  /** Ambiance d'une carte : hauteur du soleil, ciel, brouillard. */
  setAtmosphere(a) {
    const u = this.sky.material.uniforms, eu = this.envSky.material.uniforms;
    for (const uu of [u, eu]) {
      uu.turbidity.value = a.turbidity;
      uu.rayleigh.value = a.rayleigh;
      uu.mieCoefficient.value = a.mie;
      uu.mieDirectionalG.value = a.mieG;
    }
    const phi = THREE.MathUtils.degToRad(90 - a.elevation);
    const theta = THREE.MathUtils.degToRad(a.azimuth);
    this.sunDir.setFromSphericalCoords(1, phi, theta);
    u.sunPosition.value.copy(this.sunDir);
    eu.sunPosition.value.copy(this.sunDir);
    if (this.envRT) this.envRT.dispose();
    this.envRT = this.pmrem.fromScene(this.envScene, 0.02);
    this.scene.environment = this.envRT.texture;
    this.scene.environmentIntensity = a.envIntensity;
    this.sun.color.set(a.sunColor);
    this.sun.intensity = a.sunIntensity;
    this.hemi.color.set(a.hemiSky);
    this.hemi.groundColor.set(a.hemiGround);
    this.hemi.intensity = a.hemiIntensity;
    this.scene.fog.color.set(a.fogColor);
    this.scene.fog.density = a.fogDensity;
    this.tone.exposure = a.exposure ?? 1;
  }

  /** Les ombres suivent le joueur (alignées sur les texels : pas de scintillement). */
  followShadow(target) {
    const sc = this.sun.shadow.camera;
    const texel = (sc.right - sc.left) / this.sun.shadow.mapSize.x;
    const lightM = new THREE.Matrix4().lookAt(new THREE.Vector3(), this.sunDir.clone().negate(), new THREE.Vector3(0, 1, 0));
    const inv = lightM.clone().invert();
    const p = target.clone().applyMatrix4(inv);
    p.x = Math.round(p.x / texel) * texel;
    p.y = Math.round(p.y / texel) * texel;
    p.applyMatrix4(lightM);
    this.sun.target.position.copy(p);
    this.sun.position.copy(p).addScaledVector(this.sunDir, 120);
  }

  resize() {
    this.renderer.setPixelRatio(Math.min(devicePixelRatio, this.q.dpr));
    this.renderer.setSize(innerWidth, innerHeight, false);
    this.camera.aspect = innerWidth / innerHeight;
    this.camera.updateProjectionMatrix();
    this.composer.setSize(innerWidth, innerHeight);
  }

  render(dt) {
    this.composer.render(dt);
  }
}
