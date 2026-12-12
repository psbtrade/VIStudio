begin;
insert into auth.users(id,is_anonymous) values('22222222-2222-4222-8222-222222222222',true),('33333333-3333-4333-8333-333333333333',true);
set local role authenticated;
select set_config('request.jwt.claim.sub','22222222-2222-4222-8222-222222222222',true);
do $$ declare v jsonb;begin
 perform public.vi_join_guest('File Test');
 v:=public.vi_send_file('note.txt','SGVsbG8=');
 if public.vi_get_file((v->>'id')::uuid)->>'data'<>'SGVsbG8=' then raise exception 'Roundtrip failed';end if;
 begin perform public.vi_send_file('run.exe','SGVsbG8=');raise exception 'Executable accepted';exception when raise_exception then if sqlerrm='Executable accepted' then raise;end if;end;
 begin perform public.vi_send_file('bad.png','SGVsbG8=');raise exception 'Bad header accepted';exception when raise_exception then if sqlerrm='Bad header accepted' then raise;end if;end;
end $$;
select set_config('request.jwt.claim.sub','33333333-3333-4333-8333-333333333333',true);
do $$ begin
 begin perform public.vi_get_file('00000000-0000-0000-0000-000000000001');raise exception 'Unjoined access';exception when insufficient_privilege then null;end;
end $$;
rollback;