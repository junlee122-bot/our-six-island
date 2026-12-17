// Where the village object runs (server M2.1): parsed from one
// https://www.cloudflare.com/cdn-cgi/trace answer fetched from inside the object.
// Pure, so Node tests can import it (village.ts needs the Workers runtime).

/** Data centers in Korea, Japan and the rest of Asia-Pacific (IATA codes; partial, for a hint only). */
const ASIA_COLOS = new Set(['ICN', 'NRT', 'HND', 'KIX', 'FUK', 'OKA', 'CTS', 'TPE', 'KHH', 'HKG', 'MFM', 'SIN', 'KUL', 'BKK', 'MNL', 'CGK', 'SGN', 'HAN', 'SYD', 'MEL', 'BNE', 'PER', 'AKL']);

/** `colo=ICN` / `loc=KR` lines of a cdn-cgi/trace answer. */
export function parseTrace(text: string): { colo: string | null; loc: string | null; asia: boolean } {
  const field = (k: string) => text.match(new RegExp('^' + k + '=([A-Za-z0-9-]+)$', 'm'))?.[1] ?? null;
  const colo = field('colo'),
    loc = field('loc');
  return { colo, loc, asia: (!!colo && ASIA_COLOS.has(colo.toUpperCase())) || loc === 'KR' || loc === 'JP' };
}
