-- Run once after setup.sql and guest-access.sql in the existing VIStudio project.
begin;
alter table public.vi_messages drop constraint if exists vi_messages_kind_check;
alter table public.vi_messages add constraint vi_messages_kind_check check(kind in ('chat','profile','mod','engine','voice','file'));
create table if not exists vi_private.attachments(
 message_id uuid primary key references public.vi_messages(id) on delete cascade,
 filename text not null,
 bytes bytea not null check(octet_length(bytes) between 1 and 1048576)
);
alter table vi_private.attachments enable row level security;
revoke all on vi_private.attachments from public,anon,authenticated;
create or replace function public.vi_send_file(p_name text,p_data text) returns jsonb language plpgsql security definer set search_path='' as $$
declare m vi_private.members; b bytea; v public.vi_messages; ext text;
begin
 m:=vi_private.require_member();perform vi_private.before_send(m.id);
 if p_name is null or p_name !~ '^[[:alnum:] _.-]{1,100}\.(png|jpg|jpeg|webp|pdf|txt)$' or p_name ~ '\.\.' or p_data is null or length(p_data)>1398104 or p_data !~ '^[A-Za-z0-9+/]+={0,2}$' then raise exception 'Unsupported attachment';end if;
 b:=decode(p_data,'base64');ext:=lower(regexp_replace(p_name,'^.*\.',''));
 if octet_length(b) not between 1 and 1048576 then raise exception 'File size limit';end if;
 if not (case ext when 'png' then substring(b from 1 for 8)=decode('89504e470d0a1a0a','hex') when 'jpg' then substring(b from 1 for 3)=decode('ffd8ff','hex') when 'jpeg' then substring(b from 1 for 3)=decode('ffd8ff','hex') when 'webp' then substring(b from 1 for 4)=decode('52494646','hex') and substring(b from 9 for 4)=decode('57454250','hex') when 'pdf' then substring(b from 1 for 5)=decode('255044462d','hex') when 'txt' then position(decode('00','hex') in b)=0 else false end) then raise exception 'Invalid file header';end if;
 if ext='txt' then perform convert_from(b,'UTF8');end if;
 insert into public.vi_messages(sender_id,name,kind,text) values(m.id,m.name,'file',p_name) returning * into v;
 insert into vi_private.attachments values(v.id,p_name,b);
 perform vi_private.trim_feed();
 delete from public.vi_messages where id in (select id from public.vi_messages where kind='file' order by at desc,id desc offset 40);
 return to_jsonb(v);
end $$;
create or replace function public.vi_get_file(p_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare v jsonb;
begin perform vi_private.require_member();
 select jsonb_build_object('name',filename,'data',replace(encode(bytes,'base64'),chr(10),'')) into v from vi_private.attachments where message_id=p_id;
 if v is null then raise exception 'Attachment not found';end if;return v;
end $$;
revoke all on function public.vi_send_file(text,text),public.vi_get_file(uuid) from public,anon,authenticated;
grant execute on function public.vi_send_file(text,text),public.vi_get_file(uuid) to authenticated;
commit;
-- Headers are not antivirus checks. Treat all downloaded files as untrusted.
