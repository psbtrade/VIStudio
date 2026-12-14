-- Apply only after the existing community schema. No public payment secrets.
begin;
create table if not exists vi_private.support_attempts (
 id bigint generated always as identity primary key,
 user_id uuid not null,
 created_at timestamptz not null default now()
);
create index if not exists vi_support_attempts_time on vi_private.support_attempts(created_at);
create index if not exists vi_support_attempts_user_time on vi_private.support_attempts(user_id,created_at);
alter table vi_private.support_attempts enable row level security;
revoke all on vi_private.support_attempts from public,anon,authenticated;
create or replace function public.vi_support_reserve(p_user uuid) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from vi_private.members where id=p_user and not blocked) then return false;end if;
 perform pg_catalog.pg_advisory_xact_lock(59319);
 delete from vi_private.support_attempts where created_at<now()-interval '1 day';
 if (select count(*) from vi_private.support_attempts where user_id=p_user and created_at>=now()-interval '1 minute')>=3
 or (select count(*) from vi_private.support_attempts where user_id=p_user)>=20
 or (select count(*) from vi_private.support_attempts where created_at>=now()-interval '1 minute')>=30
 or (select count(*) from vi_private.support_attempts)>=500 then return false;end if;
 insert into vi_private.support_attempts(user_id) values(p_user);
 return true;
end $$;
revoke all on function public.vi_support_reserve(uuid) from public,anon,authenticated;
grant execute on function public.vi_support_reserve(uuid) to service_role;
commit;
