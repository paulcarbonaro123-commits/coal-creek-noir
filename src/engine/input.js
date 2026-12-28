// Keyboard and mouse, with pointer lock. Falls back to drag-to-look where lock is refused.

const SWALLOW = new Set(['Tab', 'Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight']);

export class Input {
  constructor(element) {
    this.element = element;
    this.down = new Set();
    this.hits = new Set();
    this.dx = 0;
    this.dy = 0;
    this.sensitivity = 1; // both set from the settings menu
    this.invertY = false;
    this.active = false; // true while the player is in control
    this.fallback = false;
    this.dragging = false;
    this.relock = false; // the next click takes the pointer back, and does nothing else
    this.onLockLost = () => {};
  }

  attach() {
    const doc = this.element.ownerDocument;
    const win = doc.defaultView;
    win.addEventListener('keydown', (e) => {
      if (!this.active) return;
      // Ctrl is crouch, so stop browser shortcuts (Ctrl+S, Ctrl+D...) from firing mid-sneak.
      if (e.ctrlKey || SWALLOW.has(e.code)) e.preventDefault();
      if (!e.repeat) this.hits.add(e.code);
      this.down.add(e.code);
    });
    win.addEventListener('keyup', (e) => this.down.delete(e.code));
    win.addEventListener('blur', () => this.down.clear());
    // Browsers do not let a page cancel Ctrl+W. At least ask before closing on a crouch-walk.
    win.addEventListener('beforeunload', (e) => {
      if (this.active && (this.down.has('ControlLeft') || this.down.has('ControlRight'))) e.preventDefault();
    });
    this.element.addEventListener('contextmenu', (e) => e.preventDefault());
    this.element.addEventListener('mousedown', (e) => {
      if (!this.active) return;
      if (this.relock) {
        this.capture();
        return;
      }
      if (this.fallback) this.dragging = true;
      this.hits.add(`Mouse${e.button}`);
    });
    win.addEventListener('mouseup', () => (this.dragging = false));
    win.addEventListener('mousemove', (e) => {
      if (!this.active || (this.fallback && !this.dragging)) return;
      this.dx += e.movementX;
      this.dy += e.movementY;
    });
    doc.addEventListener('pointerlockchange', () => {
      const locked = doc.pointerLockElement === this.element;
      if (locked) this.fallback = false;
      else if (this.active && !this.fallback) this.onLockLost();
    });
  }

  /** Resolves once the player has control, locked or not. */
  async capture() {
    this.relock = false;
    this.down.clear();
    this.hits.clear();
    try {
      await this.element.requestPointerLock();
      this.fallback = this.element.ownerDocument.pointerLockElement !== this.element;
    } catch {
      this.fallback = true;
    }
    this.active = true;
  }

  /** The browser took the pointer back (Esc) and play goes on: drag to look, until a click locks it again. */
  loosen() {
    this.fallback = true;
    this.relock = true;
  }

  release() {
    this.active = false;
    this.relock = false;
    this.down.clear();
    if (this.element.ownerDocument.pointerLockElement) this.element.ownerDocument.exitPointerLock();
  }

  held(...codes) {
    return codes.some((c) => this.down.has(c));
  }

  hit(...codes) {
    return codes.some((c) => this.hits.has(c));
  }

  /** Call once at the end of every frame. */
  endFrame() {
    this.hits.clear();
    this.dx = 0;
    this.dy = 0;
  }
}
