-- Non-destructive catalog assertions, run after setup.sql.
begin;
do $$
begin
 if has_table_privilege('anon','public.vi_messages','SELECT') or has_table_privilege('authenticated','public.vi_messages','INSERT') then raise exception 'Unexpected message privileges';end if;
 if has_schema_privilege('authenticated','vi_private','USAGE') then raise exception 'Private schema exposed';end if;
 if has_function_privilege('anon','public.vi_send(text,text)','EXECUTE') or has_function_privilege('anon','public.vi_admin_state(text)','EXECUTE') then raise exception 'Anonymous RPC exposed';end if;
 if exists(select 1 from storage.buckets where id='vistudio-images' and public) then raise exception 'Public media bucket';end if;
end $$;
set local role authenticated;
-- No JWT => no active membership, even with authenticated DB role.
do $$ begin
 if public.vi_is_member() then raise exception 'Unexpected membership';end if;
 if exists(select 1 from public.vi_messages) then raise exception 'Unexpected feed access';end if;
 begin perform public.vi_admin_state(repeat('a',64));raise exception 'Admin accepted without JWT';exception when insufficient_privilege then null;end;
end $$;
rollback;
