-- Apply after schema.sql. Membership must come from a trusted server,
-- not editable profile fields or client-written friendship status alone.
begin;
insert into storage.buckets(id,name,public) values ('documents','documents',false)
on conflict(id) do update set public=false;
alter table public.documents add column if not exists body_json jsonb;
alter table public.documents add column if not exists size_bytes bigint;
alter table public.documents add column if not exists file_ext text;

create table if not exists public.document_audience (
 owner_id uuid references public.profiles(id) on delete cascade,
 viewer_id uuid references public.profiles(id) on delete cascade,
 scope text not null check(scope in ('friends','class')),
 primary key(owner_id,viewer_id,scope), check(owner_id<>viewer_id)
);
alter table public.document_audience enable row level security;
revoke all on public.document_audience from anon, authenticated;
grant select on public.document_audience to authenticated;
drop policy if exists "Read own document grants" on public.document_audience;
create policy "Read own document grants" on public.document_audience
for select to authenticated using (auth.uid() in (owner_id,viewer_id));

alter table public.documents enable row level security;
drop policy if exists "Read granted documents" on public.documents;
create policy "Read granted documents" on public.documents for select to authenticated
using (exists(select 1 from public.document_audience a
 where a.owner_id=documents.user_id and a.viewer_id=auth.uid() and a.scope=documents.access_level));

drop policy if exists "Own study files" on storage.objects;
create policy "Own study files" on storage.objects for all to authenticated
using (bucket_id='documents' and (storage.foldername(name))[1]=auth.uid()::text)
with check (bucket_id='documents' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists "Read granted study files" on storage.objects;
create policy "Read granted study files" on storage.objects for select to authenticated
using (bucket_id='documents' and exists(
 select 1 from public.documents d where d.file_url=objects.name
 and objects.name=d.user_id::text||'/'||d.id::text||'/file'
 and d.access_level in ('friends','class')
));
commit;
