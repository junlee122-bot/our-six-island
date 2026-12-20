-- The Edge Function has already authenticated the bearer with getUser.
-- Reuse the existing session, rate, save-size and revision checks. No new
-- tables, public client permissions or writes to player data on migration.
create or replace function public.hh_world_begin(p_uid uuid, p_session uuid)
returns jsonb language plpgsql volatile security invoker set search_path = '' as $$
declare
  m jsonb;
begin
  m := public.hh_session_member(p_uid, p_session);
  if m is null or m->>'user_id' is distinct from p_uid::text then return null; end if;
  if public.hh_rate('api:' || p_uid::text, 300, 60) is not true then
    return jsonb_build_object('limited', true);
  end if;
  return jsonb_build_object('member', jsonb_build_object(
    'user_id', m->'user_id', 'actor', m->'actor', 'username', m->'username', 'save', m->'save'
  ), 'row', public.hh_world_read());
end;
$$;

-- On conflict, the next evaluation can start from the winner's snapshot.
-- Only the server may see this row. No retry ever overwrites another save.
create or replace function public.hh_world_apply(p_expected bigint, p_state jsonb)
returns jsonb language plpgsql volatile security invoker set search_path = '' as $$
declare
  v bigint;
begin
  v := public.hh_world_commit(p_expected, p_state);
  if v is null then
    return jsonb_build_object('retry', public.hh_world_read());
  end if;
  return jsonb_build_object('revision', v);
end;
$$;

revoke all on function public.hh_world_begin(uuid,uuid), public.hh_world_apply(bigint,jsonb) from public, anon, authenticated;
grant execute on function public.hh_world_begin(uuid,uuid), public.hh_world_apply(bigint,jsonb) to service_role;
