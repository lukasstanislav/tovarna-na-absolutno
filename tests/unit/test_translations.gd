extends GutTest
## Every legend line must exist in English and Czech.

const LOCALES: Array[String] = ["en", "cs"]


func test_legend_keys_are_translated() -> void:
	var keys: Array[String] = Legend.LINES.duplicate()
	keys.append(Legend.TITLE)
	keys.append(Legend.BUTTON_KEY)
	keys.append_array(InfoWindow.KEYS)
	keys.append_array(Hud.KEYS)
	keys.append_array(SelectionPanel.KEYS)
	keys.append_array(GameOver.KEYS)
	keys.append_array(SelectionPanel.BUILDING_KEYS)
	keys.append_array(BuildPanel.KEYS)
	for path: String in ["res://data/karburator_large.tres", "res://data/karburator_small.tres",
			"res://data/factory.tres", "res://data/house.tres"]:
		keys.append(load(path).get("name_key"))
	for locale: String in LOCALES:
		var translation: Translation = TranslationServer.get_translation_object(locale)
		assert_not_null(translation, "locale %s" % locale)
		if translation == null:
			continue
		for key: String in keys:
			var text: String = translation.get_message(key)
			assert_true(text != "" and text != key, "%s missing in %s" % [key, locale])
