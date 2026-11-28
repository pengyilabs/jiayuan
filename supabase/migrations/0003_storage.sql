-- Property B — private media bucket for listing/post images
-- Run after 0002_rls.sql.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('media', 'media', false, 10485760,
        array['image/jpeg','image/png','image/webp','image/avif'])
on conflict (id) do update
  set public = false,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- Objects are stored as: <company_id>/<folder>/<uuid>-<filename>
drop policy if exists media_select on storage.objects;
create policy media_select on storage.objects for select to authenticated
  using (
    bucket_id = 'media'
    and split_part(name, '/', 1) = public.current_company_id()::text
  );

drop policy if exists media_insert on storage.objects;
create policy media_insert on storage.objects for insert to authenticated
  with check (
    bucket_id = 'media'
    and split_part(name, '/', 1) = public.current_company_id()::text
  );

drop policy if exists media_update on storage.objects;
create policy media_update on storage.objects for update to authenticated
  using (
    bucket_id = 'media'
    and split_part(name, '/', 1) = public.current_company_id()::text
    and (owner = auth.uid() or public.is_company_owner())
  );

drop policy if exists media_delete on storage.objects;
create policy media_delete on storage.objects for delete to authenticated
  using (
    bucket_id = 'media'
    and split_part(name, '/', 1) = public.current_company_id()::text
    and (owner = auth.uid() or public.is_company_owner())
  );
