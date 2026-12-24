# Patch guidelines

- Keep fixes narrow: change only what the vulnerability needs; keep the public API (`t`, `tn`, `set_locale`,
  `has_key`, `plural_category`, the exported properties and the `locale_changed` signal) unchanged.
- Add a regression check to `tests/run.gd` that fails before the fix and passes after it. Test data lives in
  `locales/<locale>/common.json`.
- Run the tests (Godot 4.7, headless, no network needed):

  ```sh
  godot --headless --log-file /dev/null --path . --script tests/run.gd
  ```

  or in Docker: `docker build -f .oss-scanner/Dockerfile -t oss-godot-plugin . && docker run --rm --network none oss-godot-plugin`.
- Format: GDScript with tabs, as in the existing files (`gdformat` is not required).
- No new dependencies; the addon must stay a single drop-in folder.
