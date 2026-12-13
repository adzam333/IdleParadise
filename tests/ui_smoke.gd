extends SceneTree

const MainScene = preload("res://scenes/main.tscn")
var failures: int = 0
var assertions: int = 0


func _initialize() -> void:
	create_timer(20).timeout.connect(_timeout)
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(480, 854)
	var game := MainScene.instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	await process_frame
	var backdrop: Color = game.get_child(0).color
	for label: Label in [game._income_label, game._status_label]:
		var foreground: Color = label.get_theme_color("font_color")
		var ratio: float = (_luminance(backdrop) + 0.05) / (_luminance(foreground) + 0.05)
		check(ratio >= 4.5, "small income and save labels meet 4.5:1 text contrast")
	check(
		(
			game._safe_area_margins(
				Rect2i(100, 150, 1600, 2100), Vector2i(1800, 2400), Vector2(640.5, 854)
			)
			== Vector4i(36, 54, 36, 54)
		),
		"wide portrait insets use the expanded logical viewport on all edges"
	)
	check(
		(
			game._safe_area_margins(
				Rect2i(0, 150, 1080, 2100), Vector2i(1080, 2400), Vector2(480, 1066.67)
			)
			== Vector4i(16, 67, 16, 67)
		),
		"tall portrait retains correct physical-to-logical insets"
	)
	check(
		(
			game._safe_area_margins(Rect2i(), Vector2i(), Vector2(480, 854))
			== Vector4i(16, 16, 16, 16)
		),
		"unavailable display geometry retains minimum padding"
	)
	game._process(0.75)
	game._suspend()
	game._resume()
	check(is_equal_approx(game._fraction, 0.75), "resume preserves accumulated foreground time")
	var resumed_at: int = game.state.elapsed
	game._process(0.25)
	check(
		game.state.elapsed == resumed_at + 1,
		"foreground fractions across a pause complete one tick"
	)
	game._resume()
	check(game.state.elapsed == resumed_at + 1, "duplicate resume does not add simulation ticks")
	check(game.state.coins == 55, "main scene starts with a playable new meadow")
	check(
		game.meadow.get_global_rect().size == Vector2(root.size),
		"pixel world fills the portrait behind the HUD"
	)
	check(game.has_method("_pixel_viewport_size"), "integer pixel viewport adapts to device size")
	if game.has_method("_pixel_viewport_size"):
		check(
			game._pixel_viewport_size(Vector2i(1080, 2400)) == Vector2i(540, 1200),
			"1080 portrait uses the entire screen at integer two-times UI scale"
		)
		check(
			game._pixel_viewport_size(Vector2i(480, 854)) == Vector2i(480, 854),
			"desktop reference keeps its original scale"
		)
	check(game.meadow.has_method("walk_to_selected"), "world supports Caretaker tending")
	check(
		game.meadow.centre(0).y != game.meadow.centre(1).y,
		"neighbouring plots are visibly staggered rather than lined up"
	)
	check(
		(
			game.meadow.centre(1).x - game.meadow.centre(0).x
			!= game.meadow.centre(2).x - game.meadow.centre(1).x
		),
		"small clusters use varied horizontal spacing"
	)
	game._motion_button.grab_focus()
	await _key(KEY_TAB)
	check(game.meadow.has_focus(), "meadow is reachable in the keyboard tab order")
	for step: Array in [
		[KEY_RIGHT, 1],
		[KEY_RIGHT, 2],
		[KEY_DOWN, 5],
		[KEY_LEFT, 4],
		[KEY_LEFT, 3],
		[KEY_UP, 0],
		[KEY_LEFT, 0],
	]:
		await _key(step[0])
		check(game.selected_plot == step[1], "directional keys reach plots without row wrapping")
	await _key(KEY_TAB)
	check(not game.meadow.has_focus(), "tab can leave the meadow for action controls")
	check(not game._build_button.disabled, "first construction action is enabled")
	check(game._line_buttons.garden.disabled, "locked line is visibly disabled")
	check(game._tend_button.size.y >= 48, "tending touch target meets 48px minimum")
	check(game._build_button.size.y >= 48, "build touch target meets 48px minimum")
	check(
		game._status_label.get_global_rect().end.y <= root.size.y, "portrait controls fit viewport"
	)
	if "--capture" in OS.get_cmdline_user_args():
		await _capture("build/meadow-new.png")
	await _click(game._build_button)
	check(game.state.buildings[0].get("kind", "") == "cottage", "real build button places cottage")
	check(game._build_button.disabled, "construction cannot be bought twice")
	game._process(24)
	check(game.state.stage(0) == 2, "main loop completes construction and grows cottage")
	check(not game._line_buttons.garden.disabled, "growth unlock appears in UI")
	game._process(40)
	await _click(game._line_buttons.garden)
	check(game.selected_kind == "garden", "line button selects garden")
	await _touch_plot(game, 1)
	check(game.selected_plot == 1, "touch selects the adjacent meadow plot")
	await _click(game._build_button)
	check(game.state.buildings[1].get("kind", "") == "garden", "garden builds from touch selection")
	game._process(31)
	check(game.state.neighbour_pairs().size() == 1, "playable neighbourhood shares a routine")
	check(not game._line_buttons.bakery.disabled, "bakery unlock appears after garden growth")
	game._process(40)
	await _click(game._line_buttons.bakery)
	await _touch_plot(game, 4)
	await _click(game._build_button)
	check(game.state.buildings[4].get("kind", "") == "bakery", "bakery builds from UI")
	game._process(98)
	check(game.state.stage(4) == 3, "bakery visibly reaches final stage")
	await _click(game._build_button)
	check(game.state.buildings[4].get("level", 0) == 2, "same action upgrades an existing building")
	var before: int = game.state.coins
	await _click(game._tend_button)
	check(game.state.coins == before, "walking to tend never instantly grants coins")
	check(game.state.buildings[4].tended == 0, "distant tending waits for arrival")
	game.meadow._process(20)
	check(game.state.buildings[4].tended == 600, "Caretaker arrival and gesture tend the building")
	check("+25%" in game._tend_button.text, "active tending bonus is visible")
	await _click(game._motion_button)
	check(game.meadow.reduced_motion, "reduced-motion control works")
	await _click(game._motion_button)
	game._notice_left = 0
	game._refresh()
	if "--capture" in OS.get_cmdline_user_args():
		await _capture("build/meadow-grown.png")
	game._save()
	var saved: Dictionary = game.store.load_game(game._saved_at, game.save_path)
	check(saved.error == "", "playable scene persists its state")
	check(
		saved.state.buildings == game.state.buildings,
		"saved scene retains all buildings and upgrades"
	)
	check(game.has_method("_expand_land"), "land can be purchased from the portrait UI")
	check(game.has_method("_page_catalogue"), "touch-friendly catalogue paging reaches every line")
	if game.has_method("_expand_land"):
		game.state.coins = 20000
		game._refresh()
		for count: int in [9, 12, 15]:
			await _click(game._land_button)
			check(game.state.buildings.size() == count, "land button opens three plots")
			check(game.selected_plot == count - 3, "new land selects the first fresh plot")
		check(game._land_button.disabled, "land button stops at the Era 1 limit")
		await _click(game._clearing_button)
		check(
			game.selected_plot == 0, "Next area wraps from partial final clearing to the first plot"
		)
		await _click(game._clearing_button)
		check(game.selected_plot == 6, "Next area reaches the second clearing")
		for entry: Array in [
			["woodcutter", 6, 98], ["forager", 7, 190], ["windmill", 8, 312], ["tavern", 9, 1815]
		]:
			var button: Button = game._line_buttons[entry[0]]
			var catalogue: ScrollContainer = button.get_parent().get_parent()
			for attempt: int in 4:
				if catalogue.get_global_rect().encloses(button.get_global_rect()):
					break
				await _click(game._catalogue_next_button)
			check(
				catalogue.get_global_rect().encloses(button.get_global_rect()),
				(
					"large More button reveals %s: viewport=%s button=%s offset=%d"
					% [
						entry[0],
						catalogue.get_global_rect(),
						button.get_global_rect(),
						catalogue.scroll_horizontal
					]
				)
			)
			await _click(button)
			await _touch_plot(game, entry[1])
			await _click(game._build_button)
			check(
				game.state.buildings[entry[1]].get("kind", "") == entry[0],
				"scrolled catalogue and touch selection build " + entry[0]
			)
			game._process(entry[2])
			check(game.state.stage(entry[1]) >= 2, "new line grows through the real scene loop")
	check(game.meadow.has_method("plot_art_rect"), "plot layout exposes its full art bounds")
	if game.meadow.has_method("plot_art_rect"):
		for dimensions: Vector2i in [
			Vector2i(480, 854), Vector2i(1080, 2400), Vector2i(1800, 2400)
		]:
			root.size = dimensions
			await process_frame
			await process_frame
			for plot: int in game.state.buildings.size():
				game._select_plot(plot)
				var art: Rect2 = game.meadow.plot_art_rect(plot)
				var clearing: Rect2 = game._clearing.get_global_rect()
				check(
					clearing.encloses(art),
					"all plot art clears both HUD panels at " + str(dimensions)
				)
				if game.meadow.has_method("plot_touch_rect"):
					var target: Rect2 = game.meadow.plot_touch_rect(plot)
					check(
						target.size.x >= 48 and target.size.y >= 48,
						"organic plots retain generous touch targets"
					)
					for other: int in range(
						game.meadow.visible_start(),
						mini(
							game.meadow.visible_start() + game.meadow.visible_capacity(),
							game.state.buildings.size()
						)
					):
						if other != plot:
							check(
								not target.intersects(game.meadow.plot_touch_rect(other)),
								"organic plot hit areas never overlap"
							)
		root.size = Vector2i(480, 854)
		await process_frame
		await process_frame
		game._select_plot(4)
	var damaged := FileAccess.open(game.save_path, FileAccess.WRITE)
	damaged.store_string("broken")
	damaged.close()
	game._restore()
	check(game._save_blocked, "recovered game keeps original save protected")
	game._on_tended(4)
	check(
		"Saving paused" in game._status_label.text,
		"save recovery warning stays visible after gameplay actions"
	)
	game._notice_left = 0
	game._refresh()
	check("Saving paused" in game._status_label.text, "save warning outlives temporary notices")
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(game.save_path + suffix):
			DirAccess.remove_absolute(game.save_path + suffix)
	game.free()
	if failures == 0:
		print("UI PASS: %d assertions" % assertions)
	else:
		printerr("UI FAIL: %d of %d assertions" % [failures, assertions])
	quit(1 if failures > 0 else 0)


func _click(button: Button) -> void:
	var point: Vector2 = button.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = point
		root.push_input(event, true)
		await process_frame


func _touch_plot(game: Control, plot: int) -> void:
	for pressed: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.pressed = pressed
		touch.position = game.meadow.plot_screen_position(plot)
		root.push_input(touch, true)
		await process_frame


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)
		await process_frame


func _capture(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var problem := image.save_png(path)
	check(problem == OK, "rendered screenshot saves: " + path)


func check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures += 1
		printerr("UI FAIL: " + message)


func _timeout() -> void:
	printerr("UI FAIL: smoke test exceeded twenty seconds")
	quit(1)


func _luminance(color: Color) -> float:
	var linear := color.srgb_to_linear()
	return linear.r * 0.2126 + linear.g * 0.7152 + linear.b * 0.0722
