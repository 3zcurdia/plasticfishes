# Plastic Fishes — agent notes

Minimal Roda + Falcon demo app (HTML + JSON API). No database, no Rails.

## Setup and commands

- Ruby is pinned to **4.1.0** in `Gemfile`, `mise.toml`, `Dockerfile`, and CI — keep all four in sync. `mise install` then `bundle install`.
- Tests: `bundle exec rake test` (also the default rake task). Pattern is `test/**/*_test.rb`.
- One test file: `bundle exec rake test TEST=test/app_test.rb`
- One test: `bundle exec ruby -Itest test/app_test.rb -n test_api_returns_a_single_fish`
- Lint: `bundle exec rubocop` (no rake lint task; CI runs test and lint as separate jobs in `.github/workflows/ci.yml`).
- Dev server: `rackup --server falcon -p 9393` from the repo root. **Do not use `bundle exec rackup`** — the `rackup` gem is not in the Gemfile, so `bundle exec rackup` fails; plain `rackup` works (same as the Dockerfile CMD). `config.ru` requires `bundler/setup`, so app gems still come from the bundle.
- Dockerfile is multi-stage (`RACK_ENV=production`, `RUBY_YJIT_ENABLE=1`) and needs a build arg: `docker build --build-arg PORT=9393 .` (`ARG PORT` feeds `EXPOSE $PORT`, no default).

## Architecture quirks

- Entry point: `config.ru` wraps `PlasticFishes::App` (`lib/plastic_fishes/app.rb`, the only routing file) in `Rack::Cache` + `Rack::Deflater`. Tests run `App.app` directly via Rack::Test, bypassing that middleware.
- Routes: HTML `/`, `/fishes/random` (302 redirect), `/fishes/:id`; JSON `/api/fishes`, `/api/fishes/random`, `/api/fishes/:id`. JSON is serialized with **RapidJSON** (`plugin :json, serializer: proc { RapidJSON.encode(it) }`), not stdlib `json`.
- **`random` must stay matched before the `String` id segment** in both `/fishes` and `/api/fishes` route blocks, or "random" is treated as a fish id.
- Single-fish and list responses set `Cache-Control: public, max-age=36000`; the `random` endpoints do not.
- Unknown fish id returns `404` with JSON `{"error":"Fish not found"}` — even on the HTML route `/fishes/:id` (no HTML error page).
- ERB views live in top-level `views/` (not under `lib/`); `show.erb` reads the `@fish` hash with symbol keys. `public/` is served statically (`plugin :public`), e.g. `/images/blue.png`.

## Data model: the filesystem is the database

- There is no registry or seed data. `Assets.filenames` globs `public/images/*.png` (anchored via `__dir__/../../public/images`) and strips directories/`.png`; that basename is the fish `id`. **To add a fish, drop a PNG in `public/images/`** — no code change needed.
- `Fishes#builder` invents the rest per `Fishes.new` with `SecureRandom`: `uuid`, `number` (< 2^48), `bigint` (< 2^256), a 20-word lipsum `text`, `created_at` (now, UTC), plus paths derived from the id (`api_path`, `web_path`, `image_path`).
- Consequence: responses are **volatile between instances/requests**. Tests assert ids, names, paths, ranges, and key sets — never equality of `uuid`/`number`/`bigint`/`text`/`created_at` across two `Fishes.new` objects. Keep it that way when adding tests.
- `App#fishes` memoizes one `Fishes` per app instance (`@fishes ||= Fishes.new`), so a newly added PNG may need an app restart/new instance to appear.
- Tests hardcode ids (`blue`, `red`, `black`, `white`, `full-pool-fishes`, `empty-pool`) and assume files like `public/images/blue.png` exist — renaming/removing PNGs breaks `test/assets_test.rb` and `test/fishes_test.rb`.

## Style

- Every Ruby file starts with `# frozen_string_literal: true`.
- `.rubocop.yml`: double quotes enforced, `NewCops: enable`, **line length 500**, `Metrics/MethodLength` 12, `Metrics/BlockLength` 50, target Ruby 4.1. Run `bundle exec rubocop` before finishing a change.
- Endless-method style is used for one-liners in `lib/plastic_fishes/fishes.rb` (`def all = list.values`).
- Fish hashes use symbol keys internally; JSON keys become strings only at serialization.

## Tests

- Minitest + Rack::Test only; `test/test_helper.rb` requires `lib/plastic_fishes`. No fixtures, services, or DB needed; the suite is fast (31 tests). `Rakefile` runs with warnings enabled, so don't leave unused variables/imports.
