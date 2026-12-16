-- Only the gateway uses this RPC. No direct read/write rights for the public key.
create schema if not exists vi_rust;
revoke all on schema vi_rust from public, anon, authenticated;
grant usage on schema vi_rust to service_role;
create table if not exists vi_rust.owner_access(
  singleton boolean primary key default true check(singleton), allowed inet not null, verifier text not null,
  token_hash text, device text, expires timestamptz, failures int default 0, cooldown timestamptz);
create table if not exists vi_rust.app(
  device text primary key, first_seen timestamptz default now(), seen timestamptz default now(),
  version text not null, removed_at timestamptz);
create table if not exists vi_rust.log(
  id bigint generated always as identity primary key, device text not null, action text not null, engine text, at timestamptz default now());
create table if not exists vi_rust.posts(
  id bigint generated always as identity primary key, kind text not null, channel text not null,
  device text not null, name text not null, avatar text not null, body text not null,
  extra jsonb not null, pinned boolean default false, at timestamptz default now());
create index if not exists feed_by_room on vi_rust.posts(kind, channel, pinned desc, id desc);
create index if not exists feed_by_author on vi_rust.posts(device,at desc);
create index if not exists log_by_author on vi_rust.log(device, at desc);
create table if not exists vi_rust.bans(
 device text primary key, name text not null, until_at timestamptz, at timestamptz default now());
do $$
declare t text;
begin
 foreach t in array array['owner_access','app','log','posts','bans'] loop
  execute format('alter table vi_rust.%I enable row level security',t);
 end loop;
end $$;
revoke all on all tables in schema vi_rust from public,anon,authenticated;
grant select,insert,update,delete on all tables in schema vi_rust to service_role;
grant usage on all sequences in schema vi_rust to service_role;
create or replace function public.vi_studio_gateway(payload jsonb, gateway_ip text)
returns jsonb language plpgsql security invoker
set search_path = pg_catalog,vi_rust,extensions
as $$
declare
 op text := coalesce(payload->>'op','');
 dev text := encode(extensions.digest(coalesce(payload->>'key',''),'sha256'),'hex');
 ver text := left(payload->>'version',24);
 own owner_access%rowtype;
 permitted boolean := false;
 elevated boolean := false;
 channel_id text := coalesce(payload->>'channel','general');
 k text := coalesce(payload->>'kind','chat');
 nm text := btrim(coalesce(payload->>'name',''));
 av text := coalesce(payload->>'avatar','');
 msg text := btrim(coalesce(payload->>'body',''));
 detail jsonb := coalesce(payload->'extra','{}'::jsonb);
 target bigint;
 blocked boolean;
 token text;
 rows_out jsonb;
 subject posts%rowtype;
begin
 if coalesce(payload->>'key','') !~ '^[0-9a-f]{64}$' or octet_length(payload::text)>45000 then
   return '{"error":"Identité incorrecte."}';
 end if;
 select * into own from owner_access where singleton;
 permitted:=coalesce(host(own.allowed)=gateway_ip,false);
 elevated:=coalesce(permitted and own.expires>now() and own.device=dev
  and own.token_hash=encode(extensions.digest(payload->>'token','sha256'),'hex'),false);
 if op='access' then return jsonb_build_object('eligible',permitted,'admin',elevated); end if;
 if op='login' and permitted then
   select * into own from owner_access where singleton for update;
   if own.cooldown>now() then return '{"error":"Trop de tentatives. Réessaie dans 15 minutes."}'; end if;
   if length(coalesce(payload->>'password','')) not between 8 and 72
      or extensions.crypt(payload->>'password',own.verifier) is distinct from own.verifier then
     update owner_access set failures=(failures+1)%5,
       cooldown=case when failures>=4 then now()+interval '15 min' end;
     return '{"error":"Connexion refusée."}';
   end if;
   token:=encode(extensions.gen_random_bytes(32),'hex');
   update owner_access set device=dev, token_hash=encode(extensions.digest(token,'sha256'),'hex'),
       expires=now()+interval '2 hours',failures=0,cooldown=null;
   return jsonb_build_object('token',token);
 end if;
 if op in ('summary','logout','delete','pin','ban','unban','login') and not elevated then
   return '{"error":"Accès administrateur refusé ou expiré."}';
 end if;
 if op='logout' then
   update owner_access set token_hash=null,expires=null; return '{"ok":true}';
 end if;
 if op='event' and msg in ('open','play','remove','withdraw') then
   if msg='withdraw' then
     delete from log where device=dev;
     delete from app where device=dev;
     return '{"ok":true}';
   end if;
   if ver is null or ver !~ '^[0-9]+\.[0-9]+\.[0-9]+$' then return '{"error":"Version incorrecte."}'; end if;
   perform pg_advisory_xact_lock(hashtextextended(dev,0));
   if msg='remove' then
     update app set removed_at=now() where device=dev and removed_at is null;
     if not found then return '{"ok":true}'; end if;
   else
     insert into app(device,version) values(dev,ver) on conflict(device) do update set
         version=excluded.version,seen=now(),removed_at=null;
   end if;
   if not exists(select from log where device=dev and action=msg and at>now()-interval '5 seconds') then
     insert into log(device,action,engine) values(dev,msg,case when channel_id in ('vodka','larp') and msg='play' then channel_id end);
   end if;
   return '{"ok":true}';
 end if;
 if op='summary' then
   return jsonb_build_object('total',(select count(*) from app),
    'active',(select count(*) from app where removed_at is null and seen>now()-interval '30 days'),
    'removed',(select count(*) from log where action='remove'),
    'plays',(select count(*) from log where action='play'),
    'vodka',(select count(*) from log where engine='vodka'),
    'larp',(select count(*) from log where engine='larp'),
    'logs',coalesce((select jsonb_agg(z) from (select action,engine,at from log order by id desc limit 35) z),'[]'),
    'bans',coalesce((select jsonb_agg(z) from (select name,device,until_at from bans where until_at is null or until_at>now() order by at desc limit 100) z),'[]'));
 end if;
 if op='unban' then delete from bans where device=payload->>'device'; return '{"ok":true}'; end if;
 if op in ('delete','pin','ban') then
   target:=(payload->>'id')::bigint;
   select * into subject from posts where id=target for update;
   if not found then return '{"error":"Publication introuvable."}'; end if;
   if op='delete' then delete from posts where id=target;
   elsif op='pin' and subject.kind='chat' then
     update posts set pinned=false where kind='chat' and channel=subject.channel and pinned;
     update posts set pinned=not subject.pinned where id=target;
   elsif op='ban' and subject.device<>dev and msg in ('1','24','168','forever') then
     insert into bans(device,name,until_at) values(subject.device,subject.name,
      case when msg<>'forever' then now()+(msg::int)*interval '1 hour' end)
       on conflict(device) do update set until_at=excluded.until_at,name=excluded.name,at=now();
   else return '{"error":"Action indisponible."}'; end if;
   return '{"ok":true}';
 end if;
 if not ((k='chat' and channel_id in ('general','racing','mods')) or
    (k in ('preset','mod') and channel_id in ('larp','vodka')) or (k='engine' and channel_id='all')) then
    return '{"error":"Salon inconnu."}';
 end if;
 blocked:=exists(select from bans where device=dev and (until_at is null or until_at>now()));
 if op='list' then
   select coalesce(jsonb_agg(z),'[]') into rows_out from
    (select id,name,avatar,body,extra,pinned,at,device=dev as mine from posts
      where kind=k and channel=channel_id order by pinned desc,id desc limit 60) z;
   return jsonb_build_object('rows',rows_out,'blocked',blocked,'admin',elevated);
 end if;
 if op='post' then
    if blocked or (k='engine' and not elevated) then return '{"error":"Publication non autorisée."}'; end if;
    if length(nm) not between 1 and 20 or length(msg) not between 1 and 400
      or (av<>'' and (length(av)>30000 or av !~ '^data:image/webp;base64,[A-Za-z0-9+/=]+$'))
      or jsonb_typeof(detail)<>'object' or octet_length(detail::text)>6000
      then return '{"error":"Profil ou contenu incorrect."}'; end if;
    if k='chat' then detail:='{}';
    elsif k='preset' then
      if length(msg)>60 or jsonb_typeof(detail->'settings') is distinct from 'object' or
        detail->'settings'='{}' or exists (select from jsonb_each(detail->'settings') v where
          v.key !~ '^[a-zA-Z_]{1,36}$' or v.key ~* '(token|dir|pass|path|key|secret|user|auth)' or
          jsonb_typeof(v.value) in ('array','object') or length(v.value::text)>48)
        then return '{"error":"Profil incorrect."}'; end if;
      detail:=jsonb_build_object('settings',detail->'settings');
    else
      if coalesce(detail->>'url','') !~ '^https://github\.com/[a-zA-Z0-9_-]+/[a-zA-Z0-9_.-]+(/releases(/(tag|download)/[a-zA-Z0-9._/-]+|/latest)?)?/?$'
         or length(msg)>60 then return '{"error":"Indique un dépôt ou une release GitHub."}'; end if;
      detail:=jsonb_build_object('url',detail->>'url','description',left(detail->>'description',240));
    end if;
    perform pg_advisory_xact_lock(hashtextextended(dev,0));
    if exists(select from posts where device=dev and kind=k and
           at>now()-case when k='chat' then interval '1 second' else interval '10 seconds' end) then
         return '{"error":"Patiente un instant avant de publier."}'; end if;
    insert into posts(kind,channel,device,name,avatar,body,extra) values(k,channel_id,dev,nm,av,msg,detail) returning id into target;
    if k='chat' and target%20=0 then
      delete from posts where id in (select id from posts where kind=k and channel=channel_id and not pinned order by id desc offset 500);
    end if;
    return jsonb_build_object('ok',true,'id',target);
 end if;
 return '{"error":"Action inconnue."}';
end;
$$;
revoke all on function public.vi_studio_gateway(jsonb,text) from public,anon,authenticated;
grant execute on function public.vi_studio_gateway(jsonb,text) to service_role;

