begin;
insert into auth.users(id,is_anonymous,email_confirmed_at) values ('11111111-1111-4111-8111-111111111111',false,now()),('22222222-2222-4222-8222-222222222222',true,null);
insert into vi_private.members(id,name) values('11111111-1111-4111-8111-111111111111','Owner Test');
insert into vi_private.owners(user_id) values('11111111-1111-4111-8111-111111111111');
set local role authenticated;
select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',true);
do $$ begin
 perform public.vi_join_guest('Guest Test');
 perform public.vi_send('chat','Hello');
 if has_function_privilege('authenticated','public.vi_send_file(text,text)','EXECUTE') or has_function_privilege('authenticated','public.vi_send_voice(text)','EXECUTE') or has_function_privilege('authenticated','public.vi_get_file(uuid)','EXECUTE') then raise exception 'Media RPC exposed';end if;
 begin perform public.vi_send('profile','test');raise exception 'Nontext accepted';exception when raise_exception then if sqlerrm='Nontext accepted' then raise;end if;end;
 begin perform public.vi_owner_announce('Forged');raise exception 'Guest announcement accepted';exception when insufficient_privilege then null;end;
 begin perform public.vi_owner_unpin();raise exception 'Guest unpin accepted';exception when insufficient_privilege then null;end;
end $$;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);
do $$ begin
 perform public.vi_owner_announce('First');
 perform public.vi_owner_announce('Second');
 if (select count(*) from public.vi_messages where pinned and is_admin)<>1 then raise exception 'Pin uniqueness failed';end if;
end $$;
select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',true);
do $$ begin
 if not exists(select 1 from public.vi_messages where pinned and is_admin and text='Second') then raise exception 'Pinned text not readable';end if;
end $$;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);
do $$ begin perform public.vi_owner_unpin();if exists(select 1 from public.vi_messages where pinned) then raise exception 'Unpin failed';end if;end $$;
rollback;
