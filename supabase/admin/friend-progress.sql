-- 친구별 진행 기록 (읽기 전용). Supabase → SQL Editor에 붙여 넣고 실행한다.
-- 숫자와 물건 이름만 읽는다. 편지, 방명록, 채팅, 이메일, 비밀 값은 읽지 않는다.
-- 결과에는 친구들의 잔액이 들어 있으니 저장소나 공개된 곳에 올리지 않는다.
with w as (select state, state->'life' as life, state->'ledger' as led from hohyeon.world where id),
m as (
  select m.actor, m.username, m.user_id::text as uid, m.activated, w.life, w.led,
         coalesce(w.life->'ext'->(m.user_id::text), '{}'::jsonb) as x,
         coalesce(w.life->'growth'->'u'->(m.user_id::text), '{}'::jsonb) as g
  from hohyeon.members m cross join w
)
select username as 친구, activated as 가입,
  (led->'accounts'->>('wallet-' || uid))::bigint as 가진_범,
  (led->'vault'->>('wallet-' || uid))::bigint as 맡긴_범,
  coalesce((x->>'house')::int, 1) as 집_단계,
  coalesce((x->'stats'->>'harvest')::int, 0) as 수확,
  coalesce((x->'stats'->>'fish')::int, 0) as 낚시,
  coalesce((x->'stats'->>'bug')::int, 0) as 곤충,
  coalesce((x->'stats'->>'forage')::int, 0) as 채집,
  coalesce((x->'stats'->>'cook')::int, 0) as 요리,
  coalesce((x->'stats'->>'craft')::int, 0) as 만들기,
  coalesce((x->'stats'->>'tables')::int, 0) as 놀이판,
  coalesce((x->'stats'->>'visit')::int, 0) as 친구집_방문,
  coalesce((x->'stats'->>'gift')::int, 0) as 선물,
  jsonb_array_length(coalesce(x->'dex', '[]'::jsonb)) as 도감,
  jsonb_array_length(coalesce(x->'ach', '[]'::jsonb)) as 업적,
  (select count(*) from jsonb_each(coalesce(life->'museum', '{}'::jsonb)) d where (d.value->>'actor')::int = m.actor) as 박물관_첫기증,
  (select count(*) from jsonb_each(coalesce(x->'best', '{}'::jsonb))) as 잡아본_물고기,
  (select string_agg(b.key || ' ' || (b.value #>> '{}') || 'cm', ', ') from (select * from jsonb_each(coalesce(x->'best', '{}'::jsonb)) order by (value #>> '{}')::numeric desc limit 3) b) as 가장_큰_물고기,
  (select coalesce(sum((f.value #>> '{}')::int), 0) from jsonb_each(coalesce(x->'furn', '{}'::jsonb)) f) as 가구,
  coalesce((g->'mine'->>'deep')::int, 0) as 광산_최고층,
  (select string_agg(s.key || ' ' || round((s.value #>> '{}')::numeric), ', ' order by (s.value #>> '{}')::numeric desc) from jsonb_each(coalesce(g->'xp', '{}'::jsonb)) s) as 많이_한_일,
  (select string_agg(n.key || ' ' || (n.value->>'points'), ', ') from (select * from jsonb_each(coalesce(x->'npcRelations', '{}'::jsonb)) order by (value->>'points')::numeric desc nulls last limit 5) n) as 친한_주민
from m order by actor;
