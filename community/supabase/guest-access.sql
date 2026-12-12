-- Run AFTER setup.sql. Anonymous Auth must be enabled in the dashboard.
begin;
create table if not exists vi_private.owners (
 user_id uuid primary key references vi_private.members(id) on delete cascade
);
alter table vi_private.owners enable row level security;
revoke all on vi_private.owners from public,anon,authenticated;
create or replace function vi_private.require_admin(p_device text) returns void language plpgsql security definer set search_path='' as $$
begin
 perform vi_private.require_member();
 if not exists(select 1 from vi_private.owners o join auth.users u on u.id=o.user_id where o.user_id=auth.uid() and not coalesce(u.is_anonymous,false) and u.email_confirmed_at is not null)
 then raise exception 'Administrator account required' using errcode='42501';end if;
end $$;
create or replace function public.vi_join_guest(p_name text) returns jsonb language plpgsql security definer set search_path='' as $$
declare m vi_private.members; nick text:=btrim(p_name);
begin
 if auth.uid() is null or not exists(select 1 from auth.users u where u.id=auth.uid() and u.is_anonymous) then raise exception 'Anonymous sign-in required' using errcode='42501';end if;
 perform pg_catalog.pg_advisory_xact_lock(59313);
 select * into m from vi_private.members where id=auth.uid();
 if found then
  if m.blocked then raise exception 'Blocked' using errcode='42501';end if;
  return jsonb_build_object('id',m.id,'name',m.name,'voice',true);
 end if;
 if nick is null or nick !~ '^[[:alnum:] _.-]{2,24}$' or lower(nick) ~ '(admin|moderateur|moderator|killian|vistudio|staff|support)' then raise exception 'Choose another nickname';end if;
 if exists(select 1 from vi_private.members where lower(name)=lower(nick)) then raise exception 'Nickname taken';end if;
 if (select count(*) from vi_private.members)>=300 or (select count(*) from vi_private.members where joined_at>now()-interval '1 day')>=40 then raise exception 'Guest capacity reached';end if;
 insert into vi_private.members(id,name) values(auth.uid(),nick) returning * into m;
 return jsonb_build_object('id',m.id,'name',m.name,'voice',true);
end $$;
revoke all on function public.vi_join_guest(text) from public,anon,authenticated;
grant execute on function public.vi_join_guest(text) to authenticated;
commit;
-- Then run the owner assignment SQL in the dashboard (replace UUID).
-- The old PC proof is no longer required. Never embed a password.
