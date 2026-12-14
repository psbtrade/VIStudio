begin;
insert into auth.users(id,is_anonymous) values('22222222-2222-4222-8222-222222222222',true),('33333333-3333-4333-8333-333333333333',true);
insert into vi_private.members(id,name,blocked) values('22222222-2222-4222-8222-222222222222','Support Test',false),('33333333-3333-4333-8333-333333333333','Blocked Test',true);
do $$ begin
 if has_function_privilege('authenticated','public.vi_support_reserve(uuid)','EXECUTE') then raise exception 'Direct RPC available to guest';end if;
 if not has_function_privilege('service_role','public.vi_support_reserve(uuid)','EXECUTE') then raise exception 'Service grant missing';end if;
end $$;
set local role service_role;
do $$ begin
 if public.vi_support_reserve('33333333-3333-4333-8333-333333333333') then raise exception 'Blocked member accepted';end if;
 if public.vi_support_reserve('44444444-4444-4444-8444-444444444444') then raise exception 'Unknown member accepted';end if;
 for i in 1..3 loop if not public.vi_support_reserve('22222222-2222-4222-8222-222222222222') then raise exception 'Valid member rejected';end if;end loop;
 if public.vi_support_reserve('22222222-2222-4222-8222-222222222222') then raise exception 'Rate cap not enforced';end if;
end $$;
rollback;
