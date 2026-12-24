extends SceneTree

# Headless tests: godot --headless --log-file /dev/null --path . --script tests/run.gd
# Uses only the bundled files in res://locales (project is empty, so nothing is fetched).

var failures := 0


func check(name: String, actual, expected) -> void:
	if actual == expected:
		print("ok   ", name)
	else:
		failures += 1
		print("FAIL ", name, ": expected ", expected, ", got ", actual)


func _initialize() -> void:
	var lx = load("res://addons/lexiploy/lexiploy.gd").new()
	lx.source_locale = "en"
	root.add_child(lx)
	lx.set_locale("en")
	check("nested key", lx.t("menu.play"), "Play")
	check("vars", lx.t("hi", {"name": "Ann"}), "Hi Ann")
	# A value is inserted as text: "{{b}}" inside a (player-supplied) value must not pull in b.
	check("values are not interpolated again", lx.t("pair", {"a": "{{b}}", "b": "secret"}), "{{b}} and secret")
	check("unknown variables stay as they are", lx.t("pair", {"a": "x"}), "x and {{b}}")
	check("plural en", lx.tn("hearts", 2), "2 hearts")
	lx.set_locale("uk")
	check("locale", lx.t("menu.play"), "Грати")
	check("plural uk few", lx.tn("hearts", 3), "3 серця")
	check("plural uk many", lx.tn("hearts", 5), "5 сердець")
	check("falls back to the source locale", lx.t("only.en"), "English only")
	check("TranslationServer", TranslationServer.translate("menu.play"), "Грати")
	print("all passed" if failures == 0 else "%d failed" % failures)
	quit(1 if failures else 0)
