-- 旦那グチノート（匿名掲示板） Supabase セットアップ用SQL
-- Supabaseダッシュボード → SQL Editor に全文を貼って Run するだけでOK

create extension if not exists pgcrypto;

create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(title) between 1 and 60),
  body text not null check (char_length(body) between 1 and 1000),
  category text not null default 'その他'
    check (category in ('家事','育児','お金','スマホ','言い方','仕事','その他')),
  anger int not null default 2 check (anger between 1 and 3), -- 1:モヤッ 2:イラッ 3:限界
  empathy int not null default 0,
  reports int not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists posts_created_at_idx on public.posts (created_at desc);

alter table public.posts enable row level security;

-- 読む: 通報3件未満の投稿だけ公開
drop policy if exists "anyone can read visible posts" on public.posts;
create policy "anyone can read visible posts"
  on public.posts for select
  to anon, authenticated
  using (reports < 3);

-- 書く: 匿名で投稿可（empathy/reports は 0 でしか作れない）
drop policy if exists "anyone can post" on public.posts;
create policy "anyone can post"
  on public.posts for insert
  to anon, authenticated
  with check (empathy = 0 and reports = 0);

-- 更新・削除はポリシーを作らない = anonキーでは不可（管理者はダッシュボードから削除）

-- 共感ボタン用（empathyだけを+1する関数）
create or replace function public.add_empathy(post_id uuid)
returns void language sql security definer set search_path = public as $$
  update public.posts set empathy = empathy + 1 where id = post_id and reports < 3;
$$;

-- 通報用（reportsだけを+1する関数。3件で自動的に非表示になる）
create or replace function public.add_report(post_id uuid)
returns void language sql security definer set search_path = public as $$
  update public.posts set reports = reports + 1 where id = post_id;
$$;

-- Data API（anonキー）からの読み書き権限。update/delete は渡さない
grant select, insert on table public.posts to anon, authenticated;

grant execute on function public.add_empathy(uuid) to anon, authenticated;
grant execute on function public.add_report(uuid) to anon, authenticated;

-- ===== 削除キー方式（あとから追加した分。既存DBにはこのブロックだけ流せばOK） =====
alter table public.posts add column if not exists delete_key_hash text;

-- 投稿時に送られた生キーを、保存前にハッシュ化する
create or replace function public.hash_delete_key()
returns trigger language plpgsql security definer set search_path = public, extensions as $$
begin
  if new.delete_key_hash is not null then
    new.delete_key_hash := encode(digest(new.delete_key_hash, 'sha256'), 'hex');
  end if;
  return new;
end;
$$;
drop trigger if exists posts_hash_delete_key on public.posts;
create trigger posts_hash_delete_key
  before insert on public.posts
  for each row execute function public.hash_delete_key();

-- キーが合った投稿だけを削除する
create or replace function public.delete_post(post_id uuid, delete_key text)
returns boolean language plpgsql security definer set search_path = public, extensions as $$
declare n int;
begin
  delete from public.posts
    where id = post_id
      and delete_key_hash is not null
      and delete_key_hash = encode(digest(delete_key, 'sha256'), 'hex');
  get diagnostics n = row_count;
  return n > 0;
end;
$$;
grant execute on function public.delete_post(uuid, text) to anon, authenticated;

-- ハッシュ値を読み取られないよう、読める列を限定する
revoke select on table public.posts from anon, authenticated;
grant select (id, title, body, category, anger, empathy, created_at)
  on table public.posts to anon, authenticated;
grant insert on table public.posts to anon, authenticated;
