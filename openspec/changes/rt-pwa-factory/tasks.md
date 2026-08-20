# Tasks: RT PWA Factory — Generate Real-Time Apps

- [ ] 1. **Intent algebra.** Create `Valoric.RT.Intent` and `Valoric.RT.Interview` with closed types and `to_intent/1` deriving an `Intent` from answers. Test: complete interview → `{:ok, %Intent{}}`; partial → `{:error, :incomplete}`; out-of-range / unsupported domain rejected.
  - Gate: `test/valoric_rt/interview_test.exs`

- [ ] 2. **Generator mapping.** Create `Valoric.RT.Generator.generate/1` mapping each domain to a distinct LiveView + schema template (`:shopping_list`, `:coordination_board`, `:packing_list`, `:availability`). Test: each domain yields a distinct `GeneratedApp`; unsupported domain → `{:error, :unsupported_domain}`.
  - Gate: `test/valoric_rt/generator_test.exs`

- [ ] 3. **Shopping-list template.** Implement the first template: schema `{:name,:string}, {:checked,:boolean}, {:added_by,:string}` and a LiveView handling `add_item`, `toggle_item`, `remove_item`. Test: add renders, toggle flips `checked`, remove drops the row.
  - Gate: `test/valoric_rt/templates/shopping_list_test.exs`

- [ ] 4. **SQLite schema + reversible migrations.** Wire Ecto + `exqlite` for generated apps. Migrations use `IF NOT EXISTS` / reversible change. Test: `ecto.migrate` creates table; `ecto.rollback` drops it; re-run no-ops; app boots with no Postgres/Redis.
  - Gate: `test/valoric_rt/sqlite_test.exs`

- [ ] 5. **Real-time sync via PubSub.** Broadcast every mutation on a per-resource topic; all mounted viewers update with no polling. Test: two clients on same resource; mutation on A appears on B without refresh.
  - Gate: `test/valoric_rt/realtime_test.exs` (two PubSub subscribers)

- [ ] 6. **Presence + remount resync.** Track viewers via `ValoricWeb.Presence`; on remount, read current state from SQLite so a disconnected client resyncs. Test: second mount increments viewer count; a remounted client sees post-disconnect mutations.
  - Gate: `test/valoric_rt/presence_test.exs`

- [ ] 7. **PWA shell.** Each generated app ships `/manifest.json` (`name`, `start_url`, `display: standalone`, `icons`) and `/service-worker.js`. Test: manifest present and valid; service worker registers; generated app passes Lighthouse "Installable".
  - Gate: `test/valoric_rt/pwa_test.exs` + `verify.sh` Lighthouse stanza

- [ ] 8. **Deployable output.** `Generator.generate/1` emits a self-contained Mix project. Test: `mix deps.get` + `mix compile` succeeds; `mix phx.server` serves the LiveView; `mix release` produces a standalone release with SQLite as the only data dependency.
  - Gate: `test/valoric_rt/release_test.exs` + `verify.sh` release stanza

- [ ] 9. **Intent interview UI.** LiveView page that walks the four questions, accumulates answers, and triggers generation on completion. Test: answering all four questions produces a generated project at the expected path.
  - Gate: `test/valoric_web/interview_live_test.exs`
