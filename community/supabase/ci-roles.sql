-- CI assertions using fake users. Never run this fixture against real Supabase.
begin;
insert into auth.users(id) values ('11111111-1111-4111-8111-111111111111'),('22222222-2222-4222-8222-222222222222'),('33333333-3333-4333-8333-333333333333');
insert into vi_private.members(id,name) values ('11111111-1111-4111-8111-111111111111','Owner'),('22222222-2222-4222-8222-222222222222','Member');
insert into vi_private.admin_devices(user_id,device_hash) values ('11111111-1111-4111-8111-111111111111',encode(sha256(convert_to(repeat('a',64),'UTF8')),'hex'));
set local role authenticated;
select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',true);
do $$
declare v jsonb; vid uuid; wav text; received jsonb;
begin
 if not public.vi_is_member() then raise exception 'Missing member';end if;
 v:=public.vi_send('chat','Salut');
 if v->>'name'<>'Member' then raise exception 'Wrong sender';end if;
 if not exists(select 1 from public.vi_messages where id=(v->>'id')::uuid) then raise exception 'Missing feed';end if;
 v:=public.vi_send('profile','{"schema":1,"kind":"vistudio-profile","engine":"vodka","console":"Series S","profile":""}');
 if v->>'kind'<>'profile' then raise exception 'Profile not accepted';end if;
 begin perform public.vi_admin_state(repeat('a',64));raise exception 'Normal member elevated';exception when insufficient_privilege then null;end;
 begin perform public.vi_send('engine','https://evil.example/x');raise exception 'Unsafe URL accepted';exception when raise_exception then if sqlerrm='Unsafe URL accepted' then raise;end if;end;
 begin perform public.vi_send('profile','{"schema":1,"kind":"vistudio-profile","engine":"vodka","console":"Series S","path":"bad"}');raise exception 'Unsafe profile accepted';exception when raise_exception then if sqlerrm='Unsafe profile accepted' then raise;end if;end;
 wav:=encode(decode('524946462600000057415645666d74201000000001000100803e0000007d00000200100064617461020000000000','hex'),'base64');
 v:=public.vi_send_voice(wav);vid:=(v->>'id')::uuid;received:=public.vi_get_voice(vid);
 if received->>'audio'<>wav or v->>'duration'<>'1' then raise exception 'Voice roundtrip failed';end if;
 begin perform public.vi_send_voice('AAAA');raise exception 'Bad audio accepted';exception when raise_exception then if sqlerrm='Bad audio accepted' then raise;end if;end;
end $$;
select set_config('request.jwt.claim.sub','33333333-3333-4333-8333-333333333333',true);
do $$ begin
 if public.vi_is_member() or exists(select 1 from public.vi_messages) then raise exception 'Unapproved account reads feed';end if;
 begin perform public.vi_send('chat','not allowed');raise exception 'Unapproved write accepted';exception when insufficient_privilege then null;end;
end $$;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);
do $$ declare v jsonb; vid uuid;begin
 begin perform public.vi_admin_state(repeat('b',64));raise exception 'Wrong PC accepted';exception when insufficient_privilege then null;end;
 v:=public.vi_admin_state(repeat('a',64));if jsonb_array_length(v->'members')<>2 then raise exception 'Admin state incomplete';end if;
 perform public.vi_admin_action(repeat('a',64),'publish','{"title":"Test","description":"Example","kind":"engine","url":"https://github.com/example/project"}');
 if not exists(select 1 from public.vi_catalog where title='Test') then raise exception 'Catalog missing';end if;
 select id into vid from public.vi_messages where kind='voice' limit 1;
 perform public.vi_admin_action(repeat('a',64),'delete_message',jsonb_build_object('id',vid));
 begin perform public.vi_get_voice(vid);raise exception 'Deleted voice accessible';exception when raise_exception then if sqlerrm='Deleted voice accessible' then raise;end if;end;
 perform public.vi_admin_action(repeat('a',64),'block','{"id":"22222222-2222-4222-8222-222222222222","blocked":true}');
end $$;
select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',true);
do $$ begin
 if public.vi_is_member() or exists(select 1 from public.vi_messages) or exists(select 1 from public.vi_catalog) then raise exception 'Blocked account still reads';end if;
end $$;
rollback;
