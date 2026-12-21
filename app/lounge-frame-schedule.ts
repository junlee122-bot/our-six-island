/**
 * Keep the deadline on the requested cadence instead of restarting the
 * interval after each slightly late display refresh (e.g. 60 on 144 Hz).
 * A long gap starts a new interval, never a burst of catch-up frames.
 * Movement always uses the real time since the last accepted frame.
 */
export class FrameSchedule {
  private due = 0;
  private last = -Infinity;
  private rate = 0;

  ready(now: number, rate: number): boolean {
    if (!rate) {
      this.rate = 0;
      return true;
    }
    const period = 1000 / rate;
    if (this.rate !== rate || now < this.last || now - this.due >= period) {
      this.rate = rate;
      this.due = now;
    }
    this.last = now;
    if (now + 0.5 < this.due) return false;
    this.due += period;
    return true;
  }
}
