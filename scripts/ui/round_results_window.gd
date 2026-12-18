class_name RoundResultsWindow
extends ModalWindow
## Shows how each player did in the round: place, result and points earned.
## rows: Dictionaries with "index", "name", "color", "text", "rank" and "points".

var _rows: Array


func _init(title: String, rows: Array) -> void:
	window_title = title
	_rows = rows.duplicate()
	_rows.sort_custom(_by_rank)


func _build_content(body: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)

	for row: Dictionary in _rows:
		var place := Label.new()
		place.text = _ordinal(row["rank"])
		place.add_theme_font_size_override("font_size", 22)
		grid.add_child(place)

		var name_label := Label.new()
		name_label.text = row["name"]
		name_label.add_theme_font_size_override("font_size", 22)
		name_label.add_theme_color_override("font_color", (row["color"] as Color).lightened(0.3))
		name_label.custom_minimum_size = Vector2(150.0, 0.0)
		grid.add_child(name_label)

		var result_label := Label.new()
		result_label.text = row["text"]
		result_label.add_theme_font_size_override("font_size", 22)
		result_label.custom_minimum_size = Vector2(240.0, 0.0)
		grid.add_child(result_label)

		var points_label := Label.new()
		points_label.text = "+%d" % row["points"]
		points_label.add_theme_font_size_override("font_size", 22)
		points_label.add_theme_color_override("font_color", Color(0.5, 0.95, 0.55))
		grid.add_child(points_label)

		var bonus_label := Label.new()
		if int(row["bonus"]) > 0:
			bonus_label.text = "(includes +%d bonus)" % int(row["bonus"])
		bonus_label.add_theme_font_size_override("font_size", 18)
		bonus_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		grid.add_child(bonus_label)

	var next := Button.new()
	next.text = "Continue"
	next.custom_minimum_size = Vector2(160.0, 36.0)
	next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next.pressed.connect(close)
	body.add_child(next)
	next.grab_focus()


func _by_rank(a: Dictionary, b: Dictionary) -> bool:
	if a["rank"] != b["rank"]:
		return a["rank"] < b["rank"]
	return a["index"] < b["index"]


func _ordinal(rank: int) -> String:
	match rank:
		1:
			return "1st"
		2:
			return "2nd"
		3:
			return "3rd"
	return "%dth" % rank
