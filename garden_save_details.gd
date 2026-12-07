extends RefCounted

const NAME_LIMIT := 32


static func clean_name(value: Variant) -> String:
	if not value is String:
		return ""
	var cleaned := ""
	for ch in value.strip_edges():
		var code: int = ch.unicode_at(0)
		if code >= 32 and not (code >= 127 and code <= 159):
			cleaned += ch
	return cleaned.strip_edges().left(NAME_LIMIT)


static func read(file: ConfigFile) -> Dictionary:
	var heart: Variant = file.get_value("heart", "state", {})
	return {
		"garden_name": clean_name(file.get_value("garden", "display_name", "")),
		"awakened": not heart is Dictionary or heart.get("awakened", true) != false,
	}
