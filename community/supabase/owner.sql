-- Run after guest-access.sql. Replace UUID with confirmed, non-anonymous Auth user ID.
begin;
do $$
declare owner_id uuid:='REMPLACER_UUID_ADMIN'::uuid;
begin
 if not exists(select 1 from auth.users where id=owner_id and not coalesce(is_anonymous,false) and email_confirmed_at is not null) then raise exception 'Confirmed account required';end if;
 insert into vi_private.members(id,name) values(owner_id,'Killian') on conflict(id) do update set blocked=false,name=excluded.name;
 delete from vi_private.owners where user_id<>owner_id;
 insert into vi_private.owners(user_id) values(owner_id) on conflict do nothing;
end $$;
commit;
