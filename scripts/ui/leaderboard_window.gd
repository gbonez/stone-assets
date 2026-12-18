class_name LeaderboardWindow
extends ModalWindow
## Standings between rounds. When final, it names the winner and offers New Game or Quit.

const COUNT_UP_SECONDS := 0.8

var _is_final: bool


func _init(is_final: bool) -> void:
	_is_final = is_final
	if is_final:
		window_title = "FINAL RESULTS"
		escape_closes = false
	else:
		window_title = "Leaderboard - round %d of %d" % [GameManager.current_round, GameManager.round_count]


func _build_content(body: VBoxContainer) -> void:
	var order := _sorted_indices()

	if _is_final:
		var winner := Label.new()
		winner.text = _winner_text(order)
		winner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		winner.add_theme_font_size_override("font_size", 34)
		winner.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		body.add_child(winner)

		for line in _best_lines():
			var stat := Label.new()
			stat.text = line
			stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			stat.modulate = Color(1.0, 1.0, 1.0, 0.8)
			body.add_child(stat)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)

	for index in order:
		var info := GameManager.players[index]

		var dot := ColorRect.new()
		dot.color = info.color
		dot.custom_minimum_size = Vector2(18.0, 18.0)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(dot)

		var name_label := Label.new()
		name_label.text = info.display_name
		name_label.add_theme_font_size_override("font_size", 24)
		name_label.custom_minimum_size = Vector2(170.0, 0.0)
		grid.add_child(name_label)

		var delta_label := Label.new()
		delta_label.text = "+%d" % Scoring.last_deltas[index]
		delta_label.add_theme_font_size_override("font_size", 20)
		delta_label.add_theme_color_override("font_color", Color(0.5, 0.95, 0.55))
		delta_label.custom_minimum_size = Vector2(60.0, 0.0)
		grid.add_child(delta_label)

		var total_label := Label.new()
		total_label.add_theme_font_size_override("font_size", 28)
		total_label.custom_minimum_size = Vector2(70.0, 0.0)
		total_label.text = str(Scoring.totals[index])
		grid.add_child(total_label)
		var before := Scoring.totals[index] - Scoring.last_deltas[index]
		create_tween().tween_method(_set_total_text.bind(total_label), float(before), float(Scoring.totals[index]), COUNT_UP_SECONDS)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	body.add_child(buttons)

	if _is_final:
		var new_game := Button.new()
		new_game.text = "New Game"
		new_game.custom_minimum_size = Vector2(140.0, 36.0)
		new_game.pressed.connect(_on_new_game_pressed)
		buttons.add_child(new_game)

		var quit := Button.new()
		quit.text = "Quit"
		quit.custom_minimum_size = Vector2(140.0, 36.0)
		quit.pressed.connect(_on_quit_pressed)
		buttons.add_child(quit)
		new_game.grab_focus()
	else:
		var next := Button.new()
		next.text = "Next round"
		next.custom_minimum_size = Vector2(160.0, 36.0)
		next.pressed.connect(close)
		buttons.add_child(next)
		next.grab_focus()


func _sorted_indices() -> Array[int]:
	var order: Array[int] = []
	for i in range(GameManager.players.size()):
		order.append(i)
	order.sort_custom(_by_total)
	return order


func _by_total(a: int, b: int) -> bool:
	if Scoring.totals[a] != Scoring.totals[b]:
		return Scoring.totals[a] > Scoring.totals[b]
	return a < b


## Highest total wins. A tie is broken by rounds won; if still tied, the winners share the title.
func _winner_text(order: Array[int]) -> String:
	var best_total := Scoring.totals[order[0]]
	var tied: Array[int] = []
	for index in order:
		if Scoring.totals[index] == best_total:
			tied.append(index)

	var best_firsts := 0
	for index in tied:
		best_firsts = maxi(best_firsts, Scoring.first_places[index])
	var winners := PackedStringArray()
	for index in tied:
		if Scoring.first_places[index] == best_firsts:
			winners.append(GameManager.players[index].display_name)

	if winners.size() == 1:
		return "%s wins!" % winners[0]
	return "%s tie for the win!" % " and ".join(winners)


func _best_lines() -> Array[String]:
	var lines: Array[String] = []
	var distance: Dictionary = Scoring.bests["distance"]
	if int(distance["index"]) >= 0:
		lines.append("Longest throw: %s (%.1f m)" % [GameManager.players[int(distance["index"])].display_name, float(distance["value"])])
	var bounces: Dictionary = Scoring.bests["bounces"]
	if int(bounces["index"]) >= 0:
		lines.append("Most skips: %s (%d)" % [GameManager.players[int(bounces["index"])].display_name, int(bounces["value"])])
	var trick: Dictionary = Scoring.bests["trick"]
	if int(trick["index"]) >= 0:
		lines.append("Best trick: %s (%s)" % [GameManager.players[int(trick["index"])].display_name, trick["name"]])
	return lines


func _set_total_text(value: float, label: Label) -> void:
	label.text = str(roundi(value))


func _on_new_game_pressed() -> void:
	close()
	GameManager.return_to_menu()


func _on_quit_pressed() -> void:
	get_tree().quit()
