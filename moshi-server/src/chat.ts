// Chat and typing are transient. The socket attachment stores only capability,
// place, sequence and throttling. Never add text or recipients to this record.
import type { As, At, ChatEvent, Who } from './words.ts';

export type ChatSeat = {
  who: Who; at?: At; as?: As; room?: string;
  chat?: { id: number; sent?: number; typing?: number; active?: boolean };
};
type Listener = { site: ChatSeat; send: (packet: object) => boolean };

function near(a: ChatSeat, b: ChatSeat): boolean {
  if (!a.room || a.room !== b.room || a.as?.off || b.as?.off || !a.at || !b.at) return false;
  const p = a.at.p, q = b.at.p;
  return Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2]) <= 26;
}

/** Only the sender receives the return value. An echo means accepted here, not read. */
export function routeChat(me: ChatSeat, m: ChatEvent, now: number, others: () => Listener[]): object | null {
  if (m.t === 'chat_ready') {
    me.chat ??= { id: 0 }; // a second hello cannot reset the rate limit or replay a message
    return null;
  }
  const state = me.chat;
  if (m.t === 'typing') {
    if (!state || !me.room || me.as?.off) return null;
    if (m.on) {
      if (state.typing !== undefined && now - state.typing < 1000) return null;
      state.typing = now;
    } else if (!state.active) return null;
    state.active = m.on;
    for (const { site, send } of others()) {
      if (site.chat && near(me, site)) send({ t: 'typing', who: me.who, on: m.on });
    }
    return null;
  }
  const fail = (why: string) => ({ t: 'chat_error', id: m.id, why });
  if (!state) return fail('upgrade');
  if (m.t === 'invalid_chat') return fail('invalid');
  if (m.id <= state.id) return fail('repeat');
  state.id = m.id;
  if (state.sent !== undefined && now - state.sent < 800) return fail('slow');
  state.sent = now;
  const message = { ...m, who: me.who };
  if (m.scope === 'whisper') {
    if (!m.to || m.to === me.who) return fail('invalid');
    const recipient = others().find(({ site }) => site.who === m.to);
    if (!recipient) return fail('unavailable');
    if (!recipient.site.chat) return fail('upgrade');
    return recipient.send(message) ? message : fail('unavailable');
  }
  if (m.scope === 'near') {
    if (!me.at || !me.room || me.as?.off) return fail('away');
    state.active = false;
  }
  let sent = false;
  for (const { site, send } of others()) {
    if (m.scope === 'near' && (!site.chat || !near(me, site))) continue;
    // Only an explicitly island-wide message may be passed to a legacy game.
    if (send(site.chat ? message : { t: 'say', who: me.who, text: m.text })) sent = true;
  }
  return sent ? message : { ...message, alone: true };
}
