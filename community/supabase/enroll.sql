-- Run separately after setup.sql and creating confirmed users in Authentication > Users.
-- Replace the UUIDs with the corresponding users' real IDs. Replace the hash with
-- the 64 lowercase hex characters copied from VIStudio's "Configurer ce PC".
-- Do not run unchanged: placeholders deliberately fail UUID conversion.
begin;
insert into vi_private.members(id,name)
values ('REMPLACER_UUID_ADMIN'::uuid,'Killian')
on conflict(id) do update set name=excluded.name;
insert into vi_private.admin_devices(user_id,device_hash)
values ('REMPLACER_UUID_ADMIN'::uuid,'REMPLACER_EMPREINTE_PC')
on conflict(user_id) do update set device_hash=excluded.device_hash;
-- Add each member individually after creating their Auth user:
-- insert into vi_private.members(id,name) values ('UUID_DU_MEMBRE'::uuid,'Pseudo');
commit;
