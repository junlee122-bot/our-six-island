-- 새 섬에서 "나를 알아볼 주민" 찾기 (읽기 전용). Supabase → SQL Editor에 붙여 넣고 실행한다.
-- 친구마다 예전 친밀도가 20 이상(친구 사이)인 주민 이름만 읽는다. 잔액, 편지, 채팅, 이메일은 읽지 않는다.
with n(id, 이름) as (values
  ('lumi','미쿠'),('maehwa','예림이'),('captain','샹크스'),('realtor','신형만'),('misun','봉미선'),('carpenter','발키리'),
  ('rose','미스 포츈'),('nyamo','나모'),('gwen','그웬'),('nasera','나세라'),('frieren','프리렌'),('thresh','쓰레쉬'),
  ('sinjjajang','신짜장'),('volibas','볼리바스'),('janna','잔나'),('gabung','가붕'),('lux','럭스'),('himmel','힘멜'),
  ('beatrice','베아트리스'),('bocchi','봇치'),('tsunade','츠나데'),('makima','마키마'),('yanineko','야니네코'),('muzan','무잔'),
  ('nilah','닐라'),('haku','하쿠'),('ornn','오른'),('mercy','메르시'),('shinichi','쿠도 신이치')),
f(username, 이름) as (values
  ('dowon','도원'),('gangjae','강재'),('minseo','민서'),('seungjun','승준'),('minjae','민재'),('jaemin','재민'),('hohyeon','호현'),('yuchan','유찬'))
select coalesce(f.이름, m.username) as 친구, count(n.id) as 몇_명,
  coalesce(string_agg(n.이름, ', ' order by (r.value->>'points')::numeric desc) filter (where n.id is not null), '없음') as 나를_알아볼_주민
from hohyeon.members m
cross join hohyeon.world w
left join f on f.username = m.username
left join lateral jsonb_each(coalesce(w.state->'life'->'ext'->(m.user_id::text)->'npcRelations', '{}'::jsonb)) r
  on (r.value->>'points')::numeric >= 20
left join n on n.id = r.key
where w.id
group by m.actor, m.username, f.이름
order by m.actor;
