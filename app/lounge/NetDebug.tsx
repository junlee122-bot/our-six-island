// Hidden network overlay (server M2.1): `?netdebug=1` turns it on for this
// browser (`?netdebug=0` off). Reads lounge-netdebug.ts and the friend motion
// registry twice a second; draws nothing otherwise.
import { useEffect, useState } from 'react';
import { netDebugEnabled, netStats, type NetMode } from '../lounge-netdebug';
import { friendMotion, motionDebug } from '../lounge-friend-motion';

const MODE_LABEL: Record<NetMode, string> = {
  socket: '소켓 (CF)',
  'cf-http': 'CF HTTP',
  supabase: '옛 서버 (Supabase)',
  offline: '끊김',
};

type Line = { mode: NetMode; rtt: string; rate: string; delay: string };

function sample(): Line {
  const rtt = netStats.rtt();
  const now = performance.now();
  // Only figures a scene is drawing now.
  const delays = [...motionDebug.delays.values()].filter((d) => now - d.at < 1000).map((d) => d.ms);
  const playing = delays.filter((d) => d >= 0);
  const following = delays.length - playing.length;
  const delay = playing.length
    ? `${Math.round(playing.reduce((a, b) => a + b, 0) / playing.length)}ms` + (playing.length > 1 ? ` (최대 ${Math.max(...playing)})` : '')
    : '—';
  return {
    mode: netStats.mode(),
    rtt: rtt.ms === null ? '—' : `${Math.round(rtt.ms)}ms${rtt.from === 'ping' ? '' : rtt.from === 'socket' ? ' (요청)' : ' (HTTP)'}`,
    rate: `${friendMotion.rate().toFixed(1)}/초`,
    delay: delay + (following ? ` · 따라가기 ${following}` : ''),
  };
}

export function NetDebug() {
  const [on] = useState(() => netDebugEnabled());
  const [line, setLine] = useState<Line | null>(null);
  useEffect(() => {
    if (!on) return;
    setLine(sample());
    const id = setInterval(() => {
      setLine(sample());
    }, 500);
    return () => clearInterval(id);
  }, [on]);
  if (!on || !line) return null;
  return (
    <div
      data-testid="netdebug"
      aria-hidden="true"
      style={{
        position: 'fixed',
        left: 6,
        bottom: 6,
        zIndex: 9999,
        pointerEvents: 'none',
        font: '11px/1.35 ui-monospace, monospace',
        color: '#fff',
        background: 'rgba(0,0,0,.62)',
        borderRadius: 6,
        padding: '4px 7px',
        whiteSpace: 'pre',
      }}
    >
      {`연결 ${MODE_LABEL[line.mode]}\n왕복 ${line.rtt}\n친구 위치 ${line.rate}\n보간 지연 ${line.delay}`}
    </div>
  );
}
