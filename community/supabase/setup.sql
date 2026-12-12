-- VIStudio Community Next / initial installation on a dedicated Supabase project.
-- Execute as postgres in SQL Editor. No service-role key, password or user account is embedded.
begin;
create schema if not exists vi_private;
revoke all on schema vi_private from public, anon, authenticated;

create table if not exists vi_private.members (
 id uuid primary key references auth.users(id) on delete cascade,
 name text not null check (char_length(name) between 1 and 32),
 blocked boolean not null default false,
 joined_at timestamptz not null default now()
);
create table if not exists vi_private.admin_devices (
 user_id uuid primary key references vi_private.members(id) on delete cascade,
 device_hash text not null check(device_hash ~ '^[a-f0-9]{64}$')
);
create table if not exists public.vi_messages (
 id uuid primary key default gen_random_uuid(),
 sender_id uuid not null references vi_private.members(id) on delete cascade,
 name text not null,
 kind text not null check(kind in ('chat','profile','mod','engine','voice')),
 text text not null check(char_length(text) between 1 and 2000),
 duration integer check(duration between 1 and 20),
 at timestamptz not null default now(),
 check((kind='voice')=(duration is not null))
);
create index if not exists vi_messages_at_idx on public.vi_messages(at desc,id desc);
create index if not exists vi_messages_sender_at_idx on public.vi_messages(sender_id,at desc);
create table if not exists vi_private.voice (
 message_id uuid primary key references public.vi_messages(id) on delete cascade,
 wav bytea not null check(octet_length(wav) between 46 and 640044)
);
create table if not exists public.vi_catalog (
 id uuid primary key default gen_random_uuid(),
 title text not null check(char_length(title) between 1 and 80),
 description text not null check(char_length(description)<=500),
 kind text not null check(kind in ('mod','engine')),
 url text not null,
 at timestamptz not null default now()
);
alter table vi_private.members enable row level security;
alter table vi_private.admin_devices enable row level security;
alter table vi_private.voice enable row level security;
alter table public.vi_messages enable row level security;
alter table public.vi_catalog enable row level security;
revoke all on all tables in schema vi_private from public,anon,authenticated;
revoke all on public.vi_messages,public.vi_catalog from public,anon,authenticated;
grant select on public.vi_messages,public.vi_catalog to authenticated;

-- Security definer helpers use explicit schema names, fixed search_path and no dynamic SQL.
create or replace function public.vi_is_member() returns boolean language sql stable security definer
set search_path = '' as $$
 select exists(select 1 from vi_private.members m where m.id=auth.uid() and not m.blocked)
$$;
revoke all on function public.vi_is_member() from public,anon,authenticated;
grant execute on function public.vi_is_member() to authenticated;
drop policy if exists vi_member_read on public.vi_messages;
create policy vi_member_read on public.vi_messages for select to authenticated using ((select public.vi_is_member()));
drop policy if exists vi_catalog_read on public.vi_catalog;
create policy vi_catalog_read on public.vi_catalog for select to authenticated using ((select public.vi_is_member()));

create or replace function vi_private.require_member() returns vi_private.members language plpgsql security definer set search_path='' as $$
declare m vi_private.members;
begin
 select * into m from vi_private.members where id=auth.uid() and not blocked;
 if not found then raise exception 'Membership required' using errcode='42501'; end if;
 return m;
end $$;
create or replace function vi_private.require_admin(p_device text) returns void language plpgsql security definer set search_path='' as $$
begin
 perform vi_private.require_member();
 if p_device is null or p_device !~ '^[a-f0-9]{64}$' or not exists(
 select 1 from vi_private.admin_devices a where a.user_id=auth.uid() and
 a.device_hash=pg_catalog.encode(pg_catalog.sha256(pg_catalog.convert_to(p_device,'UTF8')),'hex'))
 then raise exception 'Administrator device required' using errcode='42501'; end if;
end $$;
create or replace function vi_private.valid_link(p_url text) returns boolean language sql immutable set search_path='' as $$
 select coalesce(p_url ~ '^https://github\.com/[A-Za-z0-9][A-Za-z0-9-]{0,38}/[A-Za-z0-9_.-]{1,100}(/releases)?/?$'
 and p_url !~ '/\.{1,2}(/|$)',false)
$$;
create or replace function vi_private.validate_profile(p_text text) returns text language plpgsql set search_path='' as $$
declare j jsonb;
begin
 j:=p_text::jsonb;
 if jsonb_typeof(j)<>'object' then raise exception 'Invalid profile'; end if;
 if exists(select 1 from jsonb_object_keys(j) as k where k not in ('schema','kind','engine','console','profile'))
 or not coalesce(j->'schema'='1'::jsonb and j->>'kind'='vistudio-profile'
 and j->>'engine' in ('minixs','amd','vodka') and j->>'console' in ('Series S','Series X')
 and case when j->>'engine'='minixs' then j->>'profile' in ('Cinema','Ultra HD','Smart Quality','Equilibre','Action','Auto Intelligence')
 else coalesce(j->>'profile','')='' end,false)
 then raise exception 'Invalid profile'; end if;
 return jsonb_build_object('schema',1,'kind','vistudio-profile','engine',j->>'engine','console',j->>'console','profile',coalesce(j->>'profile',''))::text;
end $$;
-- Shared write lock caps rate and keeps storage retention deterministic.
create or replace function vi_private.before_send(p_user uuid) returns void language plpgsql security definer set search_path='' as $$
begin
 perform pg_catalog.pg_advisory_xact_lock(59313);
 if (select count(*) from public.vi_messages where sender_id=p_user and at>now()-interval '1 minute')>=10 then
 raise exception 'Rate limit'; end if;
end $$;
create or replace function vi_private.trim_feed() returns void language sql security definer set search_path='' as $$
 delete from public.vi_messages where id in (select id from public.vi_messages order by at desc,id desc offset 500);
 delete from public.vi_messages where id in (select id from public.vi_messages where kind='voice' order by at desc,id desc offset 40);
$$;
create or replace function public.vi_me() returns jsonb language plpgsql security definer set search_path='' as $$
declare m vi_private.members;
begin m:=vi_private.require_member();return jsonb_build_object('name',m.name,'voice',true,'id',m.id);end $$;
create or replace function public.vi_send(p_kind text,p_text text) returns jsonb language plpgsql security definer set search_path='' as $$
declare m vi_private.members; v public.vi_messages; txt text;
begin
 m:=vi_private.require_member(); perform vi_private.before_send(m.id);
 txt:=btrim(p_text);
 if txt is null or char_length(txt) not between 1 and 2000 or p_kind is null or p_kind not in ('chat','profile','mod','engine') then raise exception 'Invalid message'; end if;
 if p_kind='profile' then txt:=vi_private.validate_profile(txt);end if;
 if p_kind in ('mod','engine') and not vi_private.valid_link(txt) then raise exception 'GitHub repository required';end if;
 insert into public.vi_messages(sender_id,name,kind,text) values(m.id,m.name,p_kind,txt) returning * into v;
 perform vi_private.trim_feed();return to_jsonb(v);
end $$;

-- Voice: strict bounded WAV, 16 kHz mono PCM 16 bits. Strip unknown chunks.
create or replace function vi_private.le(p bytea,off integer,n integer) returns bigint language plpgsql immutable set search_path='' as $$
declare v bigint:=0; i integer;
begin
 for i in 0..n-1 loop v:=v+(get_byte(p,off+i)::bigint << (8*i));end loop;return v;
end $$;
create or replace function public.vi_send_voice(p_audio text) returns jsonb language plpgsql security definer set search_path='' as $$
declare m vi_private.members; v public.vi_messages; b bytea; fmt bytea; pcm bytea; pos integer:=12; sz bigint; tag text; n integer; wav bytea;
begin
 m:=vi_private.require_member();perform vi_private.before_send(m.id);
 if p_audio is null or length(p_audio)>900000 or p_audio !~ '^[A-Za-z0-9+/]+={0,2}$' then raise exception 'Invalid audio';end if;
 b:=decode(p_audio,'base64');n:=octet_length(b);
 if n<46 or n>670000 or substring(b from 1 for 4)<>decode('52494646','hex') or substring(b from 9 for 4)<>decode('57415645','hex') or vi_private.le(b,4,4)<>n-8 then raise exception 'Invalid WAV';end if;
 while pos<n loop
  if pos+8>n then raise exception 'Invalid chunk';end if;
  tag:=encode(substring(b from pos+1 for 4),'hex');sz:=vi_private.le(b,pos+4,4);
  if pos+8+sz+sz%2>n then raise exception 'Invalid chunk length';end if;
  if tag='666d7420' then
   if fmt is not null or sz<16 or sz>40 then raise exception 'Invalid format';end if;
   fmt:=substring(b from pos+9 for sz::integer);
  elsif tag='64617461' then
   if pcm is not null or sz<2 or sz>640000 or sz%2<>0 then raise exception 'Invalid data';end if;
   pcm:=substring(b from pos+9 for sz::integer);
  end if;
  pos:=pos+8+sz::integer+(sz%2)::integer;
 end loop;
 if fmt is null or pcm is null or substring(fmt from 1 for 16)<>decode('01000100803e0000007d000002001000','hex') then raise exception '16kHz mono PCM required';end if;
 n:=octet_length(pcm);
 -- Canonical header, little endian lengths, only PCM bytes retained.
 wav:=decode('52494646','hex')||decode(lpad(to_hex((n+36)&255),2,'0')||lpad(to_hex(((n+36)>>8)&255),2,'0')||lpad(to_hex(((n+36)>>16)&255),2,'0')||'00','hex')
 ||decode('57415645666d74201000000001000100803e0000007d00000200100064617461','hex')
 ||decode(lpad(to_hex(n&255),2,'0')||lpad(to_hex((n>>8)&255),2,'0')||lpad(to_hex((n>>16)&255),2,'0')||'00','hex')||pcm;
 insert into public.vi_messages(sender_id,name,kind,text,duration) values(m.id,m.name,'voice','Message vocal',ceil(n/32000.0)::integer) returning * into v;
 insert into vi_private.voice(message_id,wav) values(v.id,wav);
 perform vi_private.trim_feed();return to_jsonb(v);
end $$;
create or replace function public.vi_get_voice(p_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare result jsonb;
begin
 perform vi_private.require_member();
 select jsonb_build_object('audio',replace(encode(v.wav,'base64'),chr(10),''),'duration',m.duration) into result from vi_private.voice v join public.vi_messages m on m.id=v.message_id where v.message_id=p_id;
 if result is null then raise exception 'Voice not found';end if;return result;
end $$;

-- Administration requires authenticated allowlisted account AND the enrolled PC proof.
create or replace function public.vi_admin_state(p_device text) returns jsonb language plpgsql security definer set search_path='' as $$
begin
 perform vi_private.require_admin(p_device);
 return jsonb_build_object('messages',coalesce((select jsonb_agg(to_jsonb(q)) from (select * from public.vi_messages order by at desc limit 100) q),'[]'::jsonb),
 'catalog',coalesce((select jsonb_agg(to_jsonb(c)) from public.vi_catalog c),'[]'::jsonb),
 'members',coalesce((select jsonb_agg(jsonb_build_object('id',m.id,'name',m.name,'blocked',m.blocked)) from vi_private.members m),'[]'::jsonb));
end $$;
create or replace function public.vi_admin_action(p_device text,p_action text,p_data jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
declare target uuid; k text; u text; title text; descr text;
begin
 perform vi_private.require_admin(p_device);perform pg_catalog.pg_advisory_xact_lock(59313);
 if p_action='delete_message' then delete from public.vi_messages where id=(p_data->>'id')::uuid;
 elsif p_action='delete_catalog' then delete from public.vi_catalog where id=(p_data->>'id')::uuid;
 elsif p_action='block' then
  target:=(p_data->>'id')::uuid;
  if target=auth.uid() or exists(select 1 from vi_private.admin_devices where user_id=target) or jsonb_typeof(p_data->'blocked') is distinct from 'boolean' then raise exception 'Invalid target';end if;
  update vi_private.members set blocked=(p_data->>'blocked')::boolean where id=target;
 elsif p_action='publish' then
  k:=p_data->>'kind';u:=p_data->>'url';title:=btrim(p_data->>'title');descr:=coalesce(p_data->>'description','');
  if k is null or k not in ('mod','engine') or not vi_private.valid_link(u) or title is null or length(title) not between 1 and 80 or length(descr)>500 or (select count(*) from public.vi_catalog)>=100 then raise exception 'Invalid catalog';end if;
  insert into public.vi_catalog(kind,url,title,description) values(k,u,title,descr);
 else raise exception 'Invalid action';end if;
 return jsonb_build_object('ok',true);
end $$;

revoke all on all functions in schema vi_private from public,anon,authenticated;
revoke all on function public.vi_me(),public.vi_send(text,text),public.vi_send_voice(text),public.vi_get_voice(uuid),public.vi_admin_state(text),public.vi_admin_action(text,text,jsonb) from public,anon,authenticated;
grant execute on function public.vi_me(),public.vi_send(text,text),public.vi_send_voice(text),public.vi_get_voice(uuid),public.vi_admin_state(text),public.vi_admin_action(text,text,jsonb) to authenticated;
-- Reserved private bucket for a later image client; no upload/read policies yet.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('vistudio-images','vistudio-images',false,2097152,array['image/png','image/jpeg','image/webp'])
on conflict(id) do nothing;
commit;

-- AFTER creating individual confirmed users in Authentication > Users:
-- Run the separate enrollment template with actual UUIDs. No open signup.
-- Media stays in a private table, limited to 40 recent 20-second recordings (~25.6 MB raw).
-- No realtime publication is enabled: client polls the bounded feed.
