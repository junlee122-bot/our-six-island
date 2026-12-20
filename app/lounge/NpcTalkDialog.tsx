'use client';
// Talking to a resident where they stand (E next to them in the hub, in
// 시장 거리 or the tavern), in the same speech box as a resting friend
// (SpeechBox.tsx). Their lines come from their dialogue file
// (lounge-npc-dialog.ts, the same on every screen), page by page; then the
// choices: talk (once a day), a gift (an item picker inside the box, then
// their reaction as the next page), 주민 수첩, today's request, leave. Talks
// and gifts go through the server like the notebook (the server checks they
// are really here). What the box shows is in lounge-npc-speech.ts.
import { useEffect, useId, useRef, useState, type KeyboardEvent } from 'react';
import type { CloudRoom, CloudRoomView } from '../lounge-cloud-room';
import { itemName } from '../lounge-life-plus';
import { needHave } from '../lounge-life-ui';
import { NPCS, assertNpcSocialContext, birthdayGiftOf, npcGiftReaction, spouseGiftOf, type NpcId, type NpcRelations, type NpcSocialAction } from '../lounge-romance';
import { npcSpouseOf } from '../lounge-npc-data';
import { keepsakeStatus } from '../lounge-keepsake';
import { DRAMA_INDEX, nextDrama, type DramaId } from '../lounge-town-drama';
import { keepsakeScene } from '../lounge-keepsake-lines';
import { fillLoveLine, npcLoveLine, npcWeddingLines } from '../lounge-npc-love';
import { npcSpot } from '../lounge-npc-schedule';
import { npcBirthdayGiftLine } from '../lounge-npc-birthday';
import { npcGiftLine, npcPartnerAside, npcTalk, npcTalkReply } from '../lounge-npc-dialog';
import { npcRequestsOn } from '../lounge-npc-requests';
import { npcHearts, npcLoveChoices, npcLoveRefusal, npcLoveStatus, npcLoveTalk, npcTalkChoices, npcTalkFocus, npcTalkStatus, type NpcLoveChoice } from '../lounge-npc-speech';
import { asLines, nextChapter, npcTalkBook, pickTalk, talkDays, type NpcChapter, type NpcTalkEntry, type TalkReply } from '../lounge-npc-talk';
import { hash32 } from '../lounge-calendar';
import type { LifeAction } from '../lounge-life';
import { talkSceneOf } from './npc-talk-facts';
import { npcInteractionContext } from './npc-interaction';
import { useTalkBooks } from './npc-talk-books';
import { kstDay } from '../lounge-economy';
import { ACTORS } from '../lounge-roster';
import { actionForCode } from '../lounge-keybinds';
import { getSettings } from '../lounge-settings';
import { formatBeom, josa } from '../lounge-text';
import { MessageCircle } from '../ui/icons';
import { ItemIcon } from './ItemIcon';
import { openingEvent, reactionFor, type ReactionInput } from '../lounge-reaction';
import { ReactionPortrait } from './ReactionPortrait';
import { SpeechBox } from './SpeechBox';
import { giftOptions, type GiftOption } from './npc-gifts';
import { useNow } from './use-now';
import { PILL_PRICE, PILL_SELLERS, VOYAGE_LINES } from '../lounge-voyage-data';
import { isNpcId } from '../lounge-npc-data';
import { npcJoinLines, npcSocialExchange, npcSocialOf, type NpcSaid } from '../lounge-npc-social';
import { npcRecentKinds } from '../lounge-npc-recent';
import { NPC_TIE_KEYS, pairKey } from '../lounge-npc-social-ties';
import { COMPANION_REJECT, companionWhyNot, companionWhyShort } from '../lounge-companion';
import { companionBusyLine } from '../lounge-npc-companion-lines';
import './npc-relations.css';

type Direction = Pick<ReactionInput, 'event' | 'face' | 'gift' | 'tier' | 'exchangeKind'> & { exchange?: readonly NpcSaid[] };
type Turn = Direction & { lines: string[]; turn: number };

export function NpcTalkDialog({ npc, room, view, onClose, onBook, onBoard, onDrama, shop }: {
  npc: NpcId;
  room: CloudRoom;
  view: CloudRoomView;
  onClose: () => void;
  /** Opens the residents' notebook on this resident. */
  onBook: () => void;
  onDrama: (id: DramaId) => void;
  /** Opens the request board (when they have a request today). */
  onBoard?: () => void;
  /** Their counter opened from the talk (label and opener), e.g. 신이치's 운세 보기. */
  shop?: { label: string; open: () => void };
}) {
  const now = useNow(true, 5000) + view.clockOffset;
  const [opened] = useState(() => Date.now() + view.clockOffset);
  const me = view.players.find((p) => p.id === view.self);
  const context = npcInteractionContext(me, view.life);
  const myName = me ? ACTORS[me.actor] ?? '친구' : '친구';
  const who = me?.actor ?? 0;
  const rows = view.life?.me.npcRelations ?? [];
  const resident = rows.find((r) => r.npc === npc);
  const row = resident ?? { npc, points: 0, talked: false, gifted: false, level: '인사하는 사이', lastGift: undefined, love: undefined, since: undefined, weddingDay: undefined };
  const today = kstDay(now);
  const loveTalk = npcLoveTalk(rows, npc, kstDay(opened));
  const relations: NpcRelations = Object.fromEntries(rows.map((r) => [r.npc, r]));
  const inRoom = me?.area === 'home' && (me.home ?? who) === who && (resident?.atHome || (resident?.invitedUntil ?? 0) > now);
  const spot = inRoom
    ? { area: 'home' as const, activity: 'rest' as const, label: resident?.atHome ? '우리 집' : '내 방에 방문 중' }
    : npcSpot(npc, opened, context);
  const lastGiftName = row.lastGift ? itemName(row.lastGift) : undefined;
  // What I did lately that they may bring up (lounge-npc-recent.ts).
  const recent = npcRecentKinds({
    now: opened,
    actor: who,
    fished: view.life?.angling?.me.last,
    voyage: view.life?.voyage,
    stocks: view.stocks?.me,
    tables: view.tableStats?.week,
    museum: view.life?.museum,
  });
  // 생일 잔치: on my birthday every resident opens with a birthday line.
  const birthday = !!view.life?.birthday?.today.includes(who);
  // Pages: their lines, then (after a talk or a gift) what they answer.
  const [batch, setBatch] = useState<Turn>(() => ({
    lines: npcTalk({ npc, me: myName, who, now: opened, points: row.points, talkedToday: row.talked, spot, lastGiftName, recent, birthday, ...loveTalk }).lines,
    turn: 0,
    event: birthday && !row.talked ? 'birthday' : 'talk',
  }));
  const pages = batch.lines;
  const [page, setPage] = useState(0);
  // Everything said so far, so the talk's answer never repeats a page.
  const said = useRef(pages);
  // Lines, their speaker and any stage direction change together. Keep the
  // old turn intact until a new action succeeds, even when two lines repeat.
  const present = (lines: string[], direction?: Direction) => {
    said.current = [...said.current, ...lines];
    setBatch((prev) => ({ lines, turn: prev.turn + 1, ...direction }));
    setPage(0);
  };
  // 주민과 진짜 대화 (lounge-npc-talk.ts): their book, today's scene, and the
  // reply buttons while a talk or a chapter waits for my answer.
  // The book is its own chunk (npc-talk-books.ts), loading since I came near:
  // the talk waits for it; a book that fails to load gives the old one-line talk.
  const bookWaits = useTalkBooks([npc]).has(npc);
  const book = npcTalkBook(npc);
  const [scene, setScene] = useState(() => (view.life ? talkSceneOf(view, npc, opened, myName) : null));
  const [sceneHasBook, setSceneHasBook] = useState(!!book);
  const weddingToday = row.love === 'married' && row.weddingDay === today;
  if (book && view.life && (!sceneHasBook || !scene || scene.facts.love !== (row.love ?? null) || scene.facts.weddingToday !== weddingToday)) {
    // A book can finish loading or a proposal/wedding can change the relationship in this box.
    setSceneHasBook(true);
    setScene(talkSceneOf(view, npc, now, myName));
  }
  // A chat earlier in the day must not consume the couple's one wedding conversation.
  const vows = !!book && weddingToday && !resident?.mem?.includes('lv-our-vows');
  const [asking, setAsking] = useState<
    | { kind: 'talk'; entry: NpcTalkEntry }
    | { kind: 'story'; chapter: NpcChapter; n: number }
    | { kind: 'keepsake'; step: number; scene: ReturnType<typeof keepsakeScene> }
    | null
  >(null);
  const [picking, setPicking] = useState(false);
  const [focusAfter, setFocusAfter] = useState<'open' | 'reply' | 'picker'>('open');
  const [pending, setPending] = useState<LifeAction | null>(null);
  const busy = !!pending;
  const busyRef = useRef(false);
  const gifts = giftOptions(view.life);
  const blocked = (action: NpcSocialAction) => {
    if (!me) return '마을에 연결되면 이야기할 수 있어요.';
    try {
      assertNpcSocialContext(action, relations, context, now);
      return '';
    } catch (e) {
      return e instanceof Error ? e.message : '지금은 할 수 없어요.';
    }
  };
  const run = async (action: LifeAction, say: string[], direction?: Direction) => {
    if (busyRef.current) return false;
    busyRef.current = true;
    setPending(action);
    try {
      const ok = await room.life(action);
      if (ok) {
        present(say, { event: action.kind === 'npcSocial' ? action.op : undefined, ...direction });
        setPicking(false);
        setFocusAfter('reply');
      }
      return ok;
    } finally {
      busyRef.current = false;
      setPending(null);
    }
  };
  const talkAction: NpcSocialAction = { kind: 'npcSocial', npc, op: 'talk' };
  const talkBlock = blocked(talkAction);
  const request = npcRequestsOn(kstDay(now)).find((r) => r.npc === npc);
  const requestDone = view.life?.me.npcBoard?.requests.find((r) => r.id === request?.id)?.done;
  const info = NPCS[npc];
  const inv = view.life?.me.inv ?? {};
  const love = npcLoveChoices({ npc, rows, day: today, bouquets: inv.bouquet ?? 0, rings: inv['pledge-ring'] ?? 0, area: me?.area ?? '', birthday });
  // 주민끼리 어울리기: they are with another resident right now (lounge-npc-social.ts).
  const meeting = inRoom ? null : npcSocialOf(npc, now, context);
  const otherId = meeting ? (meeting.a === npc ? meeting.b : meeting.a) : null;
  const joinAction: NpcSocialAction | null = otherId ? { kind: 'npcSocial', npc, op: 'join', with: otherId } : null;
  const joined = (id: NpcId) => {
    const r = rows.find((entry) => entry.npc === id);
    return r?.joined ?? r?.joinedDay === today;
  };
  // 주민 동행: "같이 다닐래요?" with why not (hearts, their shop, another friend, my own companion).
  const companions = view.life?.companion;
  const holderUid = Object.entries(companions?.all ?? {}).find(([uid, c]) => c.npc === npc && uid !== view.self)?.[0];
  const holder = holderUid ? ACTORS[companions!.all[holderUid].actor] ?? '친구' : null;
  const mine = companions?.me.out?.npc ?? null;
  const companionWhy = companions
    ? companionWhyNot({ npc, points: row.points, mine, holder, now, world: context })
    : '';
  const storyMe = view.life?.me;
  const story = book && storyMe ? nextChapter(book, row, (item) => needHave(storyMe, { item })) : null;
  const privateStory = keepsakeStatus(npc, row, today);
  const episode = storyMe && nextDrama(storyMe.drama ?? {});
  const memory = keepsakeScene(npc, privateStory.step, resident?.keepsake);
  const choices = npcTalkChoices({
    drama: episode && DRAMA_INDEX[episode].cast.includes(npc) ? DRAMA_INDEX[episode].title : undefined,
    keepsake: privateStory.open ? `${privateStory.label} · ${memory.title}`
      : privateStory.complete && privateStory.later ? `그날의 기억 · ${memory.title}` : undefined,
    story: story?.open && story.chapter ? { label: `이야기 ${story.n}장 · ${story.chapter.title}` } : null,
    talked: row.talked,
    vows,
    gifted: row.gifted,
    // "이야기하기" waits the moment its book is on the way.
    busy: busy || bookWaits,
    blocked: talkBlock,
    request: request && !requestDone && onBoard ? `${itemName(request.item)} ${request.n}개` : null,
    love,
    shop: shop?.label ?? null,
    // 먼바다 낚싯배: 츠나데 (텃밭) and 메르시 (inside her 의원) sell the 멀미약 where they work.
    social: otherId && joinAction
      ? { other: josa(NPCS[otherId].name, '과/와'), joined: joined(npc) && joined(otherId), joinOff: blocked(joinAction) }
      : null,
    companion: companions ? { why: companionWhyShort(companionWhy, npc, holder) } : null,
    pill:
      PILL_SELLERS.some((p) => p.npc === npc && isNpcId(p.npc) && (me?.area ?? '') === p.area) ? `멀미약 사기 · ${formatBeom(PILL_PRICE)}` : null,
  });
  const buyPill = () => {
    const lines = (VOYAGE_LINES as Record<string, { pill?: readonly string[] }>)[npc]?.pill ?? ['멀미약이에요. 배 타기 전에 드세요.'];
    return run({ kind: 'pillBuy', from: npc }, [lines[today % lines.length]]);
  };
  // While they wait for my answer, the choices are my replies (keys 1·2·3).
  const replies: readonly TalkReply[] = asking?.kind === 'talk' ? asking.entry.replies : asking?.kind === 'story' ? asking.chapter.replies : [];
  const fill = (text: string, entry?: NpcTalkEntry) => (scene ? scene.fill(text, entry) : text);
  const talk = () => {
    // Later the same day: one line, nothing sent (today's talk already counted).
    if (row.talked && !vows) {
      const pool = book?.after;
      const line = pool?.length ? fill(pool[hash32(`${npc}:${who}:${today}:after:${said.current.length}`) % pool.length]) : npcTalkReply({ npc, me: myName, who, now, points: row.points, spot, lastGiftName, recent, ...loveTalk }, said.current);
      return answer([line], { event: 'talk' });
    }
    if (!book || !scene) {
      const reply = npcTalkReply({ npc, me: myName, who, now, points: row.points, spot, lastGiftName, recent, ...loveTalk }, said.current);
      return void run(talkAction, [reply]);
    }
    // They open; my reply buttons come after their last page.
    const entry = pickTalk(book, scene.facts, { who: view.self ?? who, day: today, tc: talkDays(row) });
    const lines = asLines(entry.open).map((l) => fill(l, entry));
    setAsking({ kind: 'talk', entry });
    present(lines, { event: openingEvent(entry.when) });
  };
  const playStory = () => {
    if (!story?.chapter || !story.n) return;
    const lines = story.chapter.scene.map((l) => fill(l));
    setAsking({ kind: 'story', chapter: story.chapter, n: story.n });
    present(lines, { event: 'story' });
  };
  const reply = async (i: number) => {
    if (!asking || busyRef.current) return;
    if (asking.kind === 'keepsake') {
      const branch = asking.scene.replies?.[i];
      if (!branch) return;
      await run({ kind: 'npcChat', npc, op: 'keepsake', step: asking.step, pick: i }, [branch[1]], {
        event: privateStory.friendly ? 'friend' : 'love',
      });
      setAsking(null);
      return;
    }
    const r = replies[i];
    if (!r) return;
    const action: LifeAction = asking.kind === 'talk' ? { kind: 'npcChat', npc, op: 'talk', id: asking.entry.id, pick: i } : { kind: 'npcChat', npc, op: 'story', pick: i };
    const lines = asLines(r.answer).map((l) => fill(l, asking.kind === 'talk' ? asking.entry : undefined));
    await run(action, lines, { face: r.face, tier: r.tier });
    // Either way the box is back on the usual choices (a refusal shows the server's reason as a toast).
    setAsking(null);
  };
  const say = (line: string, vars: Record<string, string | number> = {}) => fillLoveLine(line, { me: myName, ...vars }, npc);
  // Their answer to a 꽃다발 or a ring shows either way; only a yes goes to the server (and takes the item).
  const answer = (lines: string[], direction?: Direction) => {
    present(lines, direction);
    setFocusAfter('reply');
  };
  const takenBy = view.life?.npcSpouses?.[npc];
  const loveKey = `${who}:${today}`;
  const doLove = (id: NpcLoveChoice) => {
    if (busy) return;
    const op: NpcSocialAction = { kind: 'npcSocial', npc, op: id };
    // 신형만 · 봉미선 are married to each other: they turn it down (no server call, the item stays).
    if ((id === 'ask' || id === 'propose') && npcSpouseOf(npc)) return answer([say(npcLoveLine(npc, id === 'ask' ? 'ask-decline' : 'propose-decline', loveKey))], { event: 'refusal' });
    if (id === 'ask' || id === 'propose') {
      const coolUntil = Math.max(0, ...rows.map((r) => r.coolUntil ?? 0));
      const refusal = npcLoveRefusal({ op: id, points: row.points, since: row.since, day: today, coolUntil, takenByOther: takenBy !== undefined && takenBy !== who });
      if (refusal) return answer([say(npcLoveLine(npc, refusal, loveKey, myName))], { event: 'refusal' });
      return void run(op, [say(npcLoveLine(npc, id === 'ask' ? 'ask-accept' : 'propose-accept', loveKey, myName))]);
    }
    if (id === 'wedding') return void run(op, npcWeddingLines(npc, myName).map((line) => say(line)));
    if (id === 'bdayGift') {
      const item = view.self ? birthdayGiftOf(npc, view.self, today) : '';
      return void run(op, [say(npcBirthdayGiftLine(npc, loveKey), { item: item ? itemName(item) : '' })]);
    }
    const item = view.self ? spouseGiftOf(npc, view.self, today) : '';
    return void run(op, [say(npcLoveLine(npc, 'gift', loveKey), { item: item ? itemName(item) : '' })]);
  };
  const give = (gift: GiftOption) => {
    if (busy || row.gifted || talkBlock) return;
    const reaction = npcGiftReaction(npc, gift.item, gift.q);
    const line = npcGiftLine(npc, reaction, { me: myName, item: itemName(gift.item), who, now });
    void run({ kind: 'npcSocial', npc, op: 'gift', item: gift.item, ...(gift.q ? { q: gift.q } : {}) }, [line], { gift: reaction });
  };
  const spoken = (exchange: readonly NpcSaid[], event: 'overhear' | 'join') => [
    exchange.map((l) => `${NPCS[l.who].name}: ${l.text}`),
    { exchange, event, exchangeKind: meeting?.kind },
  ] as const;
  const overhear = () => {
    if (!meeting || !otherId) return;
    answer(...spoken(npcSocialExchange(meeting), 'overhear'));
    // The server notes the pair on my 관계 page (same meeting and reach check as 끼어들기).
    const action: NpcSocialAction = { kind: 'npcSocial', npc, op: 'overhear', with: otherId };
    const key = pairKey(npc, otherId);
    if (NPC_TIE_KEYS.has(key) && !view.life?.me.npcTiesSeen?.includes(key) && !blocked(action)) void room.life(action);
  };
  const join = () => {
    if (!meeting || !otherId || !joinAction) return;
    void run(joinAction, ...spoken(npcJoinLines({ ...meeting, a: npc, b: otherId }, myName), 'join'));
  };
  const invite = () => {
    if (busyRef.current) return;
    // Not now: their answer says why (a shopkeeper in character, the rest plainly).
    if (companionWhy) return answer([companionWhy === COMPANION_REJECT.shop || companionWhy === COMPANION_REJECT.night ? companionBusyLine(npc, myName, now) : companionWhy], { event: 'busy' });
    busyRef.current = true;
    const action = { kind: 'companion', op: 'invite', npc } as const;
    setPending(action);
    // A yes: the companion talk takes over at once and opens with their accept line.
    void Promise.resolve(room.life(action))
      .finally(() => {
        busyRef.current = false;
        setPending(null);
      });
  };
  const choose = (index: number) => {
    if (asking) return void reply(index);
    const choice = choices[index];
    if (!choice || choice.disabled) return;
    if (choice.id === 'story') return playStory();
    if (choice.id === 'keepsake') {
      const direction = { event: privateStory.friendly ? 'friend' : 'love' } as const;
      if (privateStory.complete) return answer(memory.lines, direction);
      setAsking({ kind: 'keepsake', step: privateStory.step, scene: memory });
      return present(memory.lines, direction);
    }
    if (choice.id === 'companion') return invite();
    if (choice.id === 'talk') talk();
    else if (choice.id === 'gift') setPicking(true);
    else if (choice.id === 'overhear') overhear();
    else if (choice.id === 'join') join();
    else if (choice.id === 'ask' || choice.id === 'propose' || choice.id === 'wedding' || choice.id === 'homeGift' || choice.id === 'bdayGift') doLove(choice.id);
    else if (choice.id === 'book') onBook();
    else if (choice.id === 'drama' && episode) onDrama(episode);
    else if (choice.id === 'request') onBoard?.();
    else if (choice.id === 'shop') shop?.open();
    else if (choice.id === 'pill') void buyPill();
    else onClose();
  };
  // In a group scene the header and portrait follow whoever is speaking.
  // The original label and actions still refer to the resident I approached.
  const line = picking ? undefined : batch.exchange?.[page];
  const speaker = line?.who ?? npc;
  const active = speaker === npc ? row : rows.find((r) => r.npc === speaker);
  const text = line?.text ?? pages[page] ?? '';
  const event = batch.event === 'birthday' && page > 0 ? 'talk' : batch.event;
  const aside = event === 'talk' ? npcPartnerAside(npc, text, myName, loveTalk.otherPartner) : undefined;
  const reaction = reactionFor({
    text, page, points: active?.points, love: active?.love,
    face: picking ? 'think' : batch.face,
    event: aside ?? event, gift: batch.gift, tier: batch.tier, exchangeKind: batch.exchangeKind,
  });
  const cueKey = `${npc}:${batch.turn}:${page}:${picking ? 'picker' : asking?.kind ?? 'line'}`;
  return (
    <SpeechBox
      label={`${josa(info.name, '과/와')} 이야기`}
      testId="npc-dialog"
      textTestId="npc-dialog-text"
      portrait={<ReactionPortrait npc={speaker} reaction={reaction} cueKey={cueKey} />}
      tall
      name={NPCS[speaker].name}
      hearts={npcHearts(active?.points ?? 0)}
      level={npcLoveStatus(active, today) ?? active?.level}
      status={asking?.kind === 'keepsake' ? `${asking.scene.title} · ${asking.step + 1}/3` : speaker === npc ? npcTalkStatus(npc, spot) : `${josa(info.name, '과/와')} 대화 중`}
      pending={busy ? (picking ? '선물 건네는 중…' : '대답 기다리는 중…') : undefined}
      pages={pages}
      page={page}
      choices={
        asking?.kind === 'keepsake'
          ? asking.scene.replies?.map(([label], i) => ({ label, kind: 'reply', disabled: busy, testId: `npc-reply-${i}` }))
          : asking
          ? replies.map((r, i) => ({ label: fill(r.say, asking.kind === 'talk' ? asking.entry : undefined), kind: 'reply', disabled: busy, testId: `npc-reply-${i}` }))
          : choices.map((c) => ({ label: c.label, kind: c.id, disabled: c.disabled, testId: `npc-choice-${c.id}` }))
      }
      choicesLabel={asking ? '대답 고르기' : '할 일 고르기'}
      focusChoice={asking ? 0 : npcTalkFocus(choices, focusAfter)}
      note={talkBlock || (speaker !== npc ? `다음 행동의 상대는 ${josa(info.name, '이에요/예요')}.` : '')}
      onChoose={choose}
      onNext={() => setPage((p) => Math.min(p + 1, pages.length - 1))}
      onClose={onClose}
      onKeys={pickerKeys}
    >
      {picking && (
        <GiftPicker
          gifts={gifts}
          off={busy || row.gifted || !!talkBlock}
          sending={pending?.kind === 'npcSocial' && pending.op === 'gift' ? pending : undefined}
          onGive={give}
          onBack={() => {
            setPicking(false);
            setFocusAfter('picker');
          }}
        />
      )}
    </SpeechBox>
  );
}

/** Inside the box: what is in my bag that they could get (icon, name, count). */
function GiftPicker({ gifts, off, sending, onGive, onBack }: {
  gifts: GiftOption[]; off: boolean; sending?: Extract<NpcSocialAction, { op: 'gift' }>;
  onGive: (gift: GiftOption) => void; onBack: () => void;
}) {
  const first = useRef<HTMLButtonElement>(null);
  const back = useRef<HTMLButtonElement>(null);
  const title = useId();
  useEffect(() => {
    (first.current ?? back.current)?.focus({ preventScroll: true });
  }, []);
  return (
    <div className="l-talk-pick" data-testid="npc-gift-picker">
      <p className="l-talk-pick-title" id={title}>
        선물할 물건 고르기
      </p>
      {gifts.length ? (
        <ul className="l-talk-items" aria-labelledby={title}>
          {gifts.map((gift, i) => (
            <li key={gift.key}>
              <button
                type="button"
                ref={i === 0 ? first : undefined}
                className="l-talk-item"
                aria-disabled={off || undefined}
                data-responding={(sending?.item === gift.item && (sending.q ?? 0) === gift.q) || undefined}
                onClick={() => {
                  if (!off) onGive(gift);
                }}
                data-testid={`npc-gift-${gift.key}`}
              >
                <ItemIcon id={gift.item} size={28} quality={gift.q || undefined} />
                <span className="l-talk-item-name">{gift.name}</span>
                <em>{gift.n}개</em>
              </button>
            </li>
          ))}
        </ul>
      ) : (
        <p className="l-talk-empty">주머니에 선물할 물건이 없어요.</p>
      )}
      <div className="l-talk-pick-foot">
        <button type="button" ref={back} className="l-talk-back" disabled={!!sending} onClick={onBack} data-testid="npc-gift-back">
          돌아가기
        </button>
        <p className="l-talk-hint">
          <MessageCircle size={13} aria-hidden="true" /> 방향키로 고르고 E·Space로 건네기
        </p>
      </div>
    </div>
  );
}

/**
 * Keys in the gift picker: arrows move over the grid (down from the last row
 * reaches "돌아가기"), E gives the focused item. Space / Enter press the
 * focused button themselves; with nothing in the picker focused (after a
 * click on the text), E / Space / Enter only move to the first item, never
 * give. Esc closes the box like everywhere else.
 */
function pickerKeys(e: KeyboardEvent<HTMLDialogElement>) {
  const box = e.currentTarget;
  const items = [...box.querySelectorAll<HTMLButtonElement>('.l-talk-item')];
  const back = box.querySelector<HTMLButtonElement>('.l-talk-back');
  const all = back ? [...items, back] : items;
  if (!all.length) return false;
  const at = all.findIndex((b) => b === document.activeElement);
  const press = e.code === 'Space' || e.code === 'Enter' || e.code === 'NumpadEnter';
  if (actionForCode(getSettings().keys, e.code) === 'action' || (press && at < 0)) {
    e.preventDefault();
    if (at >= 0) all[at].click();
    else all[0].focus();
    return true;
  }
  if (!['ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown'].includes(e.key)) return false;
  e.preventDefault();
  if (at < 0) {
    all[0].focus();
    return true;
  }
  const top = (b: HTMLElement) => Math.round(b.getBoundingClientRect().top);
  const cols = Math.max(1, items.filter((b) => top(b) === top(items[0])).length);
  const onBack = at === items.length;
  const lastRow = Math.floor((items.length - 1) / cols);
  let next: number;
  if (e.key === 'ArrowRight') next = (at + 1) % all.length;
  else if (e.key === 'ArrowLeft') next = (at - 1 + all.length) % all.length;
  else if (e.key === 'ArrowDown') {
    if (onBack) next = 0;
    else if (at + cols < items.length) next = at + cols;
    else if (Math.floor(at / cols) < lastRow) next = items.length - 1;
    else next = all.length - 1;
  } else if (onBack) next = Math.max(0, items.length - 1);
  else next = at - cols >= 0 ? at - cols : all.length - 1;
  all[next]?.focus();
  return true;
}
