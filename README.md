# Lexiploy for Godot 4

Translations for Godot 4 games from i18next JSON: bundled files for offline play, plus over-the-air updates from the
[Lexiploy](https://lexiploy.com) CDN so fixed texts reach players without a new build.

## Install

Copy `addons/lexiploy` into your project (or install it from the Godot Asset Library), then enable
**Project → Project Settings → Plugins → Lexiploy**. The plugin adds the `Lexiploy` autoload.

Set `project` on the autoload to your Lexiploy project slug. Leave it empty to use bundled files only.

## Use

```gdscript
$Title.text = Lexiploy.t("menu.play")
$Level.text = Lexiploy.t("level.title", {"n": 12})      # {{n}} in the string
$Hearts.text = Lexiploy.tn("hearts", lives)              # hearts_one / _few / _many / _other
Lexiploy.set_locale("uk")
Lexiploy.locale_changed.connect(_refresh_texts)
```

Every loaded key is also registered with `TranslationServer`, so `tr("menu.play")` and plain keys in scene texts are
translated too.

- Bundled files: `res://locales/<locale>/<namespace>.json`, written by `lexiploy pull` from the
  [Lexiploy CLI](https://github.com/lexiploy-dev/cli) (`files: locales/{locale}/{namespace}.json` in `lexiploy.yml`).
- Over the air: `https://lexiploy.com/<project>/production/latest/<locale>/<namespace>.json`, cached in
  `user://lexiploy/` so the game works offline with the last good copy.

Full guide: https://lexiploy.com/integrate.md

## Tests

```sh
godot --headless --path . --script tests/run.gd
```

## License

MIT, see [LICENSE](LICENSE).
