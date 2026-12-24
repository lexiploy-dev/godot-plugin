# Threat model: Lexiploy for Godot 4

The addon is one GDScript autoload (`addons/lexiploy/lexiploy.gd`) that ships inside games. It loads i18next
JSON translations from the game's own files (`res://locales/...`), from a cache in `user://lexiploy/`, and over
the air from the Lexiploy CDN (`<cdn>/<project>/<environment>/latest/<locale>/<namespace>.json`), then serves
strings through `t()`, `tn()` and Godot's `TranslationServer`.

## In scope

- `addons/lexiploy/lexiploy.gd`: URL building, the HTTP fetch, parsing of CDN responses, writes to the cache in
  `user://`, flattening and merging of JSON, variable interpolation in `t()` / `tn()`, plural rules.
- `addons/lexiploy/plugin.gd`: editor plugin that registers the autoload.
- `.github/workflows/`: CI (pinned actions, checksum of the downloaded Godot build).

## Adversarial inputs

- **CDN responses.** Body, status and headers of the over-the-air request. Assume an attacker who controls
  the response (a hostile network that defeats a misconfigured `cdn` such as `http://`, a compromised CDN
  object, or a project editor who publishes crafted strings). The addon must not write outside
  `cache_dir`, must not crash or hang the game, and must treat the content as data only.
- **Cached files in `user://lexiploy/`.** Writable by anything on the player's device that can already write
  the game's user data; treat them like CDN responses.
- **Interpolation values.** Arguments to `t(key, vars)` and `tn(key, count, vars)` often carry player input
  (names, chat text, values from other players in multiplayer). A value must be inserted as text and never
  interpreted as a template.
- **Locale codes** from `OS.get_locale_language()` or game code; they become path and URL segments.

## Trusted

- The game developer: exported properties (`project`, `cdn`, `environment`, `namespaces`, `bundled_dir`,
  `cache_dir`) and files under `res://`.
- The Godot engine itself (HTTPRequest, TLS verification, JSON parser).

## Out of scope

- Translation text that is rendered as BBCode in a `RichTextLabel` by the game: the game chooses the control.
- A player modifying their own game install or cache (cheating) when it only affects that player.
- Availability of lexiploy.com and its CDN; the addon is expected to fall back to bundled and cached strings.
- Vulnerabilities in Godot itself.

## Severity rubric

- **Critical:** a CDN response or cached file leads to code execution in the game, or writes files outside
  `user://lexiploy/` (for example via `..` in a locale or namespace taken from the network).
- **High:** a CDN response makes the game crash or hang on start for every player (unbounded memory, infinite
  loop, recursion without limit); TLS verification can be skipped for the default `https://` CDN.
- **Medium:** a crafted response or value overrides strings of another locale or namespace, poisons the cache
  so the bundled strings never come back, or leaks player data into requests.
- **Low:** interpolation quirks where a player-supplied value pulls in another variable's value, noisy errors,
  memory growth bounded by the response size.

## Useful proof-of-concept types

- A headless test in `tests/run.gd` that feeds a crafted Dictionary or JSON string to `_on_fetched` or
  `_read_json` and checks the result.
- A small local HTTP server and a `cdn` pointing to it, showing a write outside `cache_dir` or a hang.
