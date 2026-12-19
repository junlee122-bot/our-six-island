import {
  remoteStepDistance,
  RUN_SPEED_MULTIPLIER,
} from './lounge-locomotion.ts';
import { HTTP_MOVE_GAP_MS, SOCKET_MOVE_GAP_MS } from './lounge-move-lanes.ts';
import { realtime } from './lounge-village-socket.ts';

/**
 * One local playback clock per visible friend. Packets carry positions only.
 * Retime from the point already on screen, never from the old packet or
 * beyond the newest confirmed position. This also bounds motion on a stall.
 * x/z are the scene's two floor axes (x/y in an interior).
 */
export class RemoteTrack {
  private fromX: number;
  private fromZ: number;
  private goalX: number;
  private goalZ: number;
  private x: number;
  private z: number;
  private sampledAt = -Infinity;
  private frameAt = -Infinity;
  private duration = 0;
  private period = 0;
  private live = false;
  private readonly speed: number;
  private readonly snapDistance: number;

  constructor(x: number, z: number, speed: number, snapDistance: number) {
    this.fromX = this.goalX = this.x = x;
    this.fromZ = this.goalZ = this.z = z;
    this.speed = speed;
    this.snapDistance = snapDistance;
  }

  step(x: number, z: number, now: number, live = realtime.live) {
    const oldX = this.x,
      oldZ = this.z;
    const resumed =
      Number.isFinite(this.frameAt) &&
      (now - this.frameAt > 500 || now < this.frameAt);
    this.frameAt = now;
    if (this.duration > 0) {
      const u = Math.min(
        1,
        Math.max(0, (now - this.sampledAt) / this.duration),
      );
      this.x =
        u === 1 ? this.goalX : this.fromX + u * (this.goalX - this.fromX);
      this.z =
        u === 1 ? this.goalZ : this.fromZ + u * (this.goalZ - this.fromZ);
      if (u === 1) this.duration = 0;
    }
    let snapped = resumed;
    if (resumed || x !== this.goalX || z !== this.goalZ) {
      const elapsed = now - this.sampledAt;
      const expected = live ? SOCKET_MOVE_GAP_MS : HTTP_MOVE_GAP_MS;
      // Small rooms can be crossed in one normal run packet. Only warp
      // for a real relocation, not for a late running sample.
      const seconds = Math.min(0.8, Math.max(expected, elapsed) / 1000);
      const plausible = this.speed * RUN_SPEED_MULTIPLIER * seconds * 1.2;
      const jump = Math.hypot(x - this.goalX, z - this.goalZ);
      snapped ||= jump > Math.max(this.snapDistance, plausible);
      const restart = snapped || this.live !== live || elapsed > expected * 2.5;
      this.live = live;
      // Ease towards observed cadence. A single late packet shouldn't make
      // the next few seconds lag, and a burst shouldn't make avatars sprint.
      const measured = Math.min(
        expected * 1.2,
        Math.max(expected * 0.55, elapsed),
      );
      this.period = restart ? expected : this.period * 0.7 + measured * 0.3;
      this.sampledAt = now;
      this.goalX = x;
      this.goalZ = z;
      if (snapped) {
        this.x = x;
        this.z = z;
        this.duration = 0;
      } else {
        this.fromX = this.x;
        this.fromZ = this.z;
        const distance = Math.hypot(x - this.x, z - this.z);
        const ms =
          restart || distance < this.speed * 0.09
            ? Math.min(
                this.period + 20,
                Math.max(70, (distance / this.speed) * 1100),
              )
            : this.period + 20;
        // Cap catch-up speed for the whole leg. Recomputing it per frame
        // would make the very end of every stride slow down abruptly.
        const step = remoteStepDistance(distance, ms / 1000, this.speed);
        this.duration = step > 0 ? ms * (distance / step) : 0;
      }
    }
    const horizontal = this.x - oldX,
      vertical = this.z - oldZ;
    return {
      x: this.x,
      z: this.z,
      horizontal,
      vertical,
      snapped,
      distance: snapped ? 0 : Math.hypot(horizontal, vertical),
    };
  }
}
