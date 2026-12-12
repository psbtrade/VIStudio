begin;
insert into auth.users(id,is_anonymous,email_confirmed_at) values ('11111111-1111-4111-8111-111111111111',false,now()),('22222222-2222-4222-8222-222222222222',true,null),('33333333-3333-4333-8333-333333333333',false,now());
insert into vi_private.members(id,name) values('11111111-1111-4111-8111-111111111111','Killian');
insert into vi_private.owners(user_id) values('11111111-1111-4111-8111-111111111111');
set local role authenticated;
select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',true);
do $$ begin
 if public.vi_is_member() then raise exception 'Not yet joined';end if;
 perform public.vi_join_guest('Guest Test');
 if not public.vi_is_member() then raise exception 'Guest not joined';end if;
 perform public.vi_send('chat','Hello');
 begin perform public.vi_admin_state('');raise exception 'Guest elevated';exception when insufficient_privilege then null;end;
end $$;
select set_config('request.jwt.claim.sub','33333333-3333-4333-8333-333333333333',true);
do $$ begin
 begin perform public.vi_join_guest('Other');raise exception 'Non anonymous autojoined';exception when insufficient_privilege then null;end;
end $$;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);
do $$ begin
 perform public.vi_admin_state('');
 perform public.vi_admin_action('','block','{"id":"22222222-2222-4222-8222-222222222222","blocked":true}');
end $$;
select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',true);
do $$ begin
 begin perform public.vi_join_guest('New Nick');raise exception 'Blocked guest rejoined';exception when insufficient_privilege then null;end;
 if exists(select 1 from public.vi_messages) then raise exception 'Blocked read';end if;
end $$;
rollback;