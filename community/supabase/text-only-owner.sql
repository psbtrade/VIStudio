-- Run after setup.sql, guest-access.sql and attachments.sql. Owner allowlist required.
begin;
alter table public.vi_messages add column if not exists is_admin boolean not null default false;
alter table public.vi_messages add column if not exists pinned boolean not null default false;
create unique index if not exists vi_one_pin on public.vi_messages(pinned) where pinned;
-- Accommodate production databases where optional media RPCs were never installed.
do $media$
declare f regprocedure;
begin
 for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname in ('vi_send_file','vi_send_voice','vi_get_file','vi_get_voice') loop
 execute format('revoke execute on function %s from public,anon,authenticated',f);
 end loop;
end $media$;
create or replace function public.vi_send(p_kind text,p_text text) returns jsonb language plpgsql security definer set search_path='' as $$
declare m vi_private.members; v public.vi_messages; txt text;
begin
 m:=vi_private.require_member(); perform vi_private.before_send(m.id); txt:=btrim(p_text);
 if p_kind is distinct from 'chat' or txt is null or char_length(txt) not between 1 and 2000 then raise exception 'Text only';end if;
 insert into public.vi_messages(sender_id,name,kind,text) values(m.id,m.name,'chat',txt) returning * into v;
 perform vi_private.trim_feed();return to_jsonb(v);
end $$;
create or replace function vi_private.trim_feed() returns void language sql security definer set search_path='' as $$
 delete from public.vi_messages where id in (select id from public.vi_messages where not pinned order by at desc,id desc offset 499);
$$;
create or replace function public.vi_owner_announce(p_text text) returns jsonb language plpgsql security definer set search_path='' as $$
declare m vi_private.members; v public.vi_messages; txt text:=btrim(p_text);
begin
 perform vi_private.require_admin('');m:=vi_private.require_member();
 if txt is null or char_length(txt) not between 1 and 2000 then raise exception 'Invalid announcement';end if;
 perform pg_catalog.pg_advisory_xact_lock(59313);
 update public.vi_messages set pinned=false where pinned;
 insert into public.vi_messages(sender_id,name,kind,text,is_admin,pinned) values(m.id,'VIStudio','chat',txt,true,true) returning * into v;
 perform vi_private.trim_feed();return to_jsonb(v);
end $$;
create or replace function public.vi_owner_unpin() returns void language plpgsql security definer set search_path='' as $$
begin perform vi_private.require_admin('');perform pg_catalog.pg_advisory_xact_lock(59313);update public.vi_messages set pinned=false where pinned;end $$;
revoke all on function public.vi_owner_announce(text),public.vi_owner_unpin(),public.vi_send(text,text) from public,anon,authenticated;
grant execute on function public.vi_owner_announce(text),public.vi_owner_unpin(),public.vi_send(text,text) to authenticated;
commit;
