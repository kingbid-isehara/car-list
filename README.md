# 低価格車両一覧

お客様はログインなしで在庫を見られ、スタッフはログインして車両の追加・編集・写真アップロードができる一覧ページです。

- 画面: `index.html`（GitHub Pages で公開）
- 接続先: `config.js`（Supabase の URL と anon key。anon key は公開前提の鍵）
- データベース: `supabase/schema.sql`（表・RLS・写真バケット）
- 仕入れ金額・車体番号は `car_costs` 表にあり、`staff` 表に登録された人しか読めません。
