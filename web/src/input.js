// Clavier (touches physiques : ZQSD sur AZERTY = WASD sur QWERTY) et souris.
export class Input {
  constructor(canvas) {
    this.keys = new Set();
    this.hits = new Set();
    this.canvas = canvas;
    this.onMouse = null;
    this.onWheel = null;
    this.onKey = null;
    addEventListener("keydown", (e) => {
      if (e.target && (e.target.tagName === "INPUT" || e.target.tagName === "TEXTAREA")) return;
      if (!this.keys.has(e.code)) this.hits.add(e.code);
      this.keys.add(e.code);
      if (["Space", "ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight"].includes(e.code)) e.preventDefault();
      if (this.onKey) this.onKey(e);
    });
    addEventListener("keyup", (e) => this.keys.delete(e.code));
    addEventListener("blur", () => this.keys.clear());
    addEventListener("mousemove", (e) => {
      if (document.pointerLockElement === canvas && this.onMouse) {
        // certains navigateurs envoient un énorme saut au moment de la capture : on l'ignore
        if (Math.abs(e.movementX) > 250 || Math.abs(e.movementY) > 250) return;
        this.onMouse(e.movementX, e.movementY);
      }
    });
    canvas.addEventListener("wheel", (e) => { if (this.onWheel) this.onWheel(e.deltaY); e.preventDefault(); }, { passive: false });
    canvas.addEventListener("click", () => { if (this.lockAllowed) this.lock(); });
    this.lockAllowed = false;
  }
  lock() { try { const p = this.canvas.requestPointerLock(); if (p && p.catch) p.catch(() => {}); } catch (e) { /* refusé */ } }
  unlock() { if (document.pointerLockElement) document.exitPointerLock(); }
  down(code) { return this.keys.has(code); }
  pressed(code) { return this.hits.has(code); }
  endFrame() { this.hits.clear(); }
}
