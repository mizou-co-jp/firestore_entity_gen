# HANDOFF（firestore_entity_gen）

最終更新: 2026-12-12 ／ 担当 issue: mizou-co-jp/tasks#440 ／ 作業枝: `dev`（push 済み）

## いまの状態
- 版は `0.1.0`（pubspec・CHANGELOG とも）。**pub.dev へはまだ出していない。タグも打っていない**
- pana（pub.dev の採点）: **120 → 160 / 160**（記録は `.agent-logs/pana_before.txt` / `pana_after.txt`。git 管理外）
- `dart pub publish --dry-run`: **警告 0 件**
- `.github/` が `.gitignore` で除外されていたので外した（workflow が push されていなかった）
- `dart analyze --fatal-infos` 0 件、テスト 12 本（本体）+ 2 本（example）すべて通過
- 依存の下限は `dart pub downgrade` で実測して決めた（analyzer 9.0.0 / build 4.0.3 / source_gen 4.1.1 / dart_style 3.1.3 / args 2.7.0 で解析・テストが通る）。
  **CI の `downgrade` ジョブで毎回確かめる**（SDK 3.9.0）。古い `test` は読み込みで落ちるので、テストの道具だけ
  `dart pub upgrade --unlock-transitive test frontend_server_client` で最新に戻している（本体の依存は下限のまま）
- 道具は fvm の Flutter 3.47.1（Dart 3.13.1）。`export PATH="$HOME/fvm/versions/3.47.1/bin:$PATH"` してから `dart ...`

## コードレビュー指摘 8 件の対応（2026-12-12）
1. `--enum`: 値が name / index / hashCode / toString / runtimeType / noSuchMethod なら enum にしない
2. Dart 名の衝突（`created_at` と `createdAt` など）は後の方に 2, 3… を付ける。snake_case は camelCase にする
3. 配列に null が混ざると `List<T?>`。読み込みも合わせた
4. 文書に `id` 項目があれば、ドキュメント ID が `id`、文書側は `idField`（キーは `id` のまま）。
   CLI の `fromFirestore(map, {String? id})` に ID を渡す形にした。README に記載
5. `-c users/u1/posts` はファイル名・クラス名を最後の段 `posts` から作る（REST の URL はパス全体）
6. build_runner: 既定値付き引数はキーが無ければ既定値（非 null なら null のときも）
7. build_runner: `Map<String, X>` の値も変換する
8. CI に下限ジョブ（上記）。下限は上げずに通った

## 0.1.0 で壊す変更（CHANGELOG に英語で記載済み）
1. Dart 3.9 以上が必須。analyzer / build / source_gen を現行版へ
2. CLI の part ファイル名が `<コレクション>.g.dart` → `<コレクション>.firestore.dart`
   （`.g.dart` は build_runner が自分の物として消すため。古い `.g.dart` を消して CLI を再実行してもらう）
3. CLI の `--enum` は項目の型そのものを enum にする。enum 名はクラス名が頭に付く（`UserPlan`）
4. 注釈方式は「名前付き引数だけのコンストラクタ」と `fromFirestore` ファクトリが前提

## 配布（GitHub Actions からの自動配布。利用者が決定）
`.github/workflows/publish.yml` を置いた。`v0.1.0` のようなタグを push すると pub.dev へ出る。
**その前に pub.dev の管理画面で利用者が 1 回だけ設定する:**
1. https://pub.dev/packages/firestore_entity_gen/admin を開く（mizou.co.jp パブリッシャーの管理者で）
2. 「Automated publishing」→「Enable publishing from GitHub Actions」にチェック
3. Repository に `mizou-co-jp/firestore_entity_gen`
4. Tag pattern に `v{{version}}`
5. 保存

## 配布に残る作業（親／利用者）
1. ~~CI が緑になるか~~ → 2026-12-12 に dev で緑を確認済み（Dart 3.9.0 と stable の両方）
2. `/code-review` を回す
3. `dev` → `main` へ合流（既定ブランチ。README のバッジ・画像は main を見ている）
4. 上の pub.dev 設定
5. main で `git tag v0.1.0 && git push origin v0.1.0` → Actions の「Publish to pub.dev」が動く

## メモ
- golden（期待される生成結果）の更新は `UPDATE_GOLDENS=1 dart test`
- example は `cd example && dart run build_runner build` で `book.g.dart` を作り直す。
  `lib/cli/` は `dart run firestore_entity_gen:gen_from_firestore -c users --enum -j ../test/fixtures/users.json -o lib/cli`
- 実データ（gcloud + Firestore REST）での CLI 実行は未確認（認証が無いため）。fixture の JSON でだけ確認

## README 改善（2026-12-18, #472）
冒頭に説明・Before/After（example の Book の実出力）・Quick start・Why を追加し、CLI と注釈の比較表は「Two ways to generate」へ移した。dry-run 警告 0。画像 image/snapshot-bmc-button.png は main に実在。版上げ・タグ・main への merge は未実施（利用者に確認してから）。
