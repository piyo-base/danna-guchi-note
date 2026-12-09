# 旦那グチノート（匿名掲示板）

名前を出さずに旦那への愚痴を書ける、匿名掲示板のプログラム一式です。
GitHub に置いて、Supabase（無料枠）をデータベースに使います。

## できること
- 匿名投稿（タイトル／カテゴリ／怒りレベル／本文）
- 投稿の一覧表示・カテゴリ絞り込み
- 共感ボタン「わかる…」（同じ投稿への連打防止つき）
- 通報ボタン（3件で自動的に非表示）
- 簡易NGワードチェック、連続投稿は60秒に1回まで
- 投稿の削除は管理者だけ（Supabaseの画面から）

## セットアップ（管理者が1回だけ）

### 1. Supabase でプロジェクトを作る
1. https://supabase.com でアカウント作成 → New project
2. 左メニュー「SQL Editor」で `supabase/schema.sql` の全文を貼って Run
3. 「Project Settings → API」で Project URL と anon public キーを控える

### 2. 接続設定を入れる
`config.js` の2か所を書き換える：
- `SUPABASE_URL` ← Project URL
- `SUPABASE_ANON_KEY` ← anon public キー
（service_role キーは絶対に入れない・公開しない）

### 3. GitHub に置いて公開する
1. GitHub で新しいリポジトリを作り、このフォルダの中身をアップロード
2. 公開はどちらか：
   - GitHub Pages：Settings → Pages → Branch を main にする
   - Vercel / Netlify：リポジトリを読み込むだけで公開

## 管理メモ
- 投稿の削除：Supabase → Table Editor → posts → 行を選んで Delete
- 通報で消えた投稿も同じ画面で確認できます（reports が 3 以上）
- NGワードの追加：`app.js` の `NG_WORDS` に足す
