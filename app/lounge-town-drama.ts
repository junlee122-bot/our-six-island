// Only the player's first completed route is saved. Chapter order is part of
// the save format. Keep dialogue and scene rendering out of the server bundle.
import type { NpcId } from './lounge-npc-data.ts';

export const DRAMA_IDS = ['bell', 'orchard', 'stage', 'ledger', 'table', 'lights'] as const;
export type DramaId = (typeof DRAMA_IDS)[number];
export type DramaChoice = 0 | 1;
export type DramaRecord = Partial<Record<DramaId, DramaChoice>>;

type Chapter = {
  title: string;
  place: string;
  hook: string;
  cast: readonly NpcId[];
  memory: readonly [string, string];
};

export const DRAMA_INDEX: Record<DramaId, Chapter> = {
  bell: {
    title: '세 번 울린 종',
    place: '등대 아래 선착장',
    hook: '폐막 종이 벌써 울렸다. 그런데 마지막 배는 아직 바다에 있다.',
    cast: ['gabung', 'lux', 'janna', 'sinjjajang', 'volibas'],
    memory: [
      '등대에서 종을 한 번 더 울리자, 섬 곳곳에서 냄비 뚜껑을 두드려 답했다.',
      '잔나가 신문 뒷면에 새 초대장을 찍고 신짜장이 골목마다 돌렸다.',
    ],
  },
  orchard: {
    title: '나무에 남겨 둔 사과',
    place: '과수원 원두막',
    hook: '젖은 사과 상자와 잘못 찍힌 도장 하나가 스승과 제자 사이에 놓였다.',
    cast: ['haku', 'nilah', 'tsunade', 'nasera', 'yanineko'],
    memory: [
      '과수원에서 함께 돌린 압착기 덕에 늦게 온 사람들도 사과즙을 맛봤다.',
      '닐라와 야니네코가 원두막까지 사과 따러 가는 오솔길에 리본을 묶었다.',
    ],
  },
  stage: {
    title: '박수는 나중에',
    place: '빵집 앞 간이 무대',
    hook: '봇치가 무대를 비운 자리에 기타와 한 줄짜리 쪽지가 남았다.',
    cast: ['bocchi', 'lumi', 'himmel', 'frieren', 'gwen'],
    memory: [
      '봇치가 빵집 커튼 뒤에서 첫 곡을 끝냈다. 그웬의 가위가 박자를 맞췄다.',
      '미쿠와 봇치가 가게 문을 두드리며 골목마다 한 소절씩 나눠 불렀다.',
    ],
  },
  ledger: {
    title: '받을 사람 없음',
    place: '시장 거리 은행 앞',
    hook: '잡화점에서 나온 낡은 외상 장부. 마을 창구 세 곳이 한꺼번에 문을 닫았다.',
    cast: ['nyamo', 'muzan', 'rose', 'makima', 'shinichi', 'thresh'],
    memory: [
      '빈 장부에 서로 대신 봐 줄 가게를 적었다. 첫 교대는 나모와 미스 포츈이었다.',
      '가게마다 빌려 쓸 수 있는 종이패가 생겼다. 무잔이 첫 패를 창구에 걸었다.',
    ],
  },
  table: {
    title: '다리 하나 짧은 식탁',
    place: '허풍 주점 마당',
    hook: '주점의 긴 식탁이 반으로 갈라졌다. 부동산 부부는 수리 견적을 두 장 가져왔다.',
    cast: ['misun', 'realtor', 'carpenter', 'captain', 'maehwa', 'ornn'],
    memory: [
      '발키리와 오른이 식탁을 이어 붙였다. 한가운데 남은 이음새에 두 사람이 서명했다.',
      '주점 식탁이 작은 수레 두 대가 됐다. 형만과 미선은 서로의 수레를 끌었다.',
    ],
  },
  lights: {
    title: '먼저 가면 안 돼?',
    place: '달빛 광장',
    hook: '마지막 불을 끄는 사람까지 축제에 오려면, 대체 누가 불을 끄지?',
    cast: ['mercy', 'beatrice', 'lux', 'janna', 'haku', 'bocchi', 'nyamo', 'carpenter', 'gabung', 'sinjjajang'],
    memory: [
      '다 같이 불을 끈 광장에 반딧불이가 떴다. 메르시도 두 손을 비우고 그 빛을 보았다.',
      '메르시와 함께 새벽 골목을 걸었다. 현관마다 등불이 하나씩 환하게 켜졌다.',
    ],
  },
};

export function nextDrama(record: DramaRecord) {
  return DRAMA_IDS.find((id) => record[id] !== 0 && record[id] !== 1);
}

export function readDrama(value: unknown): DramaRecord {
  const clean: DramaRecord = {};
  if (!value || typeof value !== 'object' || Array.isArray(value)) return clean;
  for (const id of DRAMA_IDS) {
    if (!Object.prototype.hasOwnProperty.call(value, id)) break;
    const choice = (value as Record<string, unknown>)[id];
    if (choice !== 0 && choice !== 1) break;
    clean[id] = choice;
  }
  return clean;
}

export function dramaMemory(record: DramaRecord, npc: NpcId): string | undefined {
  let memory: string | undefined;
  for (const id of DRAMA_IDS) {
    const choice = record[id];
    if (choice === undefined) break;
    const chapter = DRAMA_INDEX[id];
    if (chapter.cast.includes(npc)) memory = chapter.memory[choice];
  }
  return memory;
}
