-- 管理者ページで登録した資料の元のファイル（PDF・Word・Excel）を残し、管理者がダウンロードできるようにする。
-- 置き場は非公開のバケット chat-files。読み書きできるのは管理者（chat_is_admin）だけ。チャットボットの関数は使わない。
alter table public.chat_docs add column if not exists files jsonb;
comment on column public.chat_docs.files is '資料ごとの元のファイル [{name, path, size}]。name は本文の「＝＝＝ 名前 ＝＝＝」と同じ。path は chat-files バケットの中の場所';

insert into storage.buckets (id, name, public, file_size_limit)
values ('chat-files', 'chat-files', false, 52428800)
on conflict (id) do nothing;

drop policy if exists chat_files_admin_select on storage.objects;
create policy chat_files_admin_select on storage.objects for select to authenticated
  using (bucket_id = 'chat-files' and public.chat_is_admin());
drop policy if exists chat_files_admin_insert on storage.objects;
create policy chat_files_admin_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'chat-files' and public.chat_is_admin());
