// The walking clock and picking stay in world / CSS units. Change only the
// WebGL backing buffer. No GPU readback, React updates, timer or per-frame
// allocations. One slow frame (e.g. first texture upload) is not a trend.
const SCALES = [1, 0.86, 0.72, 0.60] as const;
const WINDOW_MS = 720;
const STOP_MS = 1800;
const RECOVERY_MS = 9000;
const MIN_PIXELS = 1152 * 648;

export class TravelResolution {
  private base = 1;
  private floor = 1;
  private step = 0;
  private lastMove = -Infinity;
  private previous = -Infinity;
  private elapsed = 0;
  private missed = 0;
  private samples = 0;
  private late = 0;
  private resizeDeadline = 0;
  private good = 0;

  reset(base: number, width: number, height: number) {
    this.base = base;
    this.floor = Math.min(base, Math.sqrt(MIN_PIXELS / Math.max(1, width * height)));
    this.step = 0;
    this.lastMove = this.previous = -Infinity;
    this.clearWindow();
    this.good = 0;
  }

  private clearWindow() {
    this.elapsed = this.missed = this.samples = this.late = 0;
    this.resizeDeadline = 0;
  }

  sample(now: number, moving: boolean, cap: number, enabled: boolean): number {
    const gap = now - this.previous;
    this.previous = moving ? now : -Infinity;
    if (!enabled || this.base === this.floor || !moving) {
      if (!enabled || now - this.lastMove >= STOP_MS) {
        this.step = 0;
        this.good = 0;
        this.clearWindow();
      }
      return Math.max(this.floor, this.base * SCALES[this.step]);
    }
    this.lastMove = now;
    // Exclude entry, camera cuts, paused tabs and the first frame of a walk.
    if (gap > 0 && gap <= 400) {
      this.elapsed += gap;
      this.samples++;
      const lowCap = cap > 0 && cap <= 30;
      const budget = lowCap ? 50 : 35;
      if (gap > budget) this.missed++;
      // A missed refresh on 60 Hz usually costs 33.3 ms. Counting only
      // >35 ms gaps missed sustained drops to 40–50 fps entirely.
      if (!lowCap && gap >= 25) this.late++;
      // Wait twice as long at 72% before lowering the buffer again. A
      // transient stall just after a resize shouldn't trigger a second one.
      const windows = this.step === 2 ? 2 : 1;
      if (this.elapsed >= WINDOW_MS * windows) {
        const uneven = this.late >= 6 * windows && this.elapsed >= this.samples * 19;
        if (this.missed >= 3 * windows || uneven) {
          // setPixelRatio reallocates the canvas and can block behind the
          // GPU. Let a burst of very late frames clear first, but still
          // downshift on a device that never gets a short frame.
          if (gap > 66 && this.step < SCALES.length - 1) {
            if (!this.resizeDeadline) this.resizeDeadline = now + 160;
            if (now < this.resizeDeadline) return Math.max(this.floor, this.base * SCALES[this.step]);
          }
          const jump = this.step === 0 && this.missed >= 6 ? 2 : 1;
          this.step = Math.min(SCALES.length - 1, this.step + jump);
          this.good = 0;
        } else if (this.missed === 0 && this.late <= 2 * windows && this.step > 0) {
          this.good += this.elapsed;
          if (this.good >= RECOVERY_MS) {
            this.step--;
            this.good = 0;
          }
        } else this.good = 0;
        this.clearWindow();
      }
    } else if (gap > 400) {
      this.clearWindow();
      this.good = 0;
    }
    return Math.max(this.floor, this.base * SCALES[this.step]);
  }
}
