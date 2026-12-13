extends Control

const State = preload("res://scripts/game_state.gd")
const Catalog = preload("res://scripts/catalog.gd")
const SaveStore = preload("res://scripts/save_store.gd")
const Meadow = preload("res://scripts/meadow.gd")
const INK := Color("#365c50")
const MUTED := Color("#52695a")
const CREAM := Color("#fff9e9")

var state := State.new()
var store := SaveStore.new()
var meadow: Meadow
var selected_kind: String = "cottage"
var selected_plot: int = 0
var save_path: String = SaveStore.DEFAULT_PATH
var _coins_label: Label
var _income_label: Label
var _quest_label: Label
var _detail_label: Label
var _growth_bar: ProgressBar
var _build_button: Button
var _tend_button: Button
var _line_buttons: Dictionary = {}
var _status_label: Label
var _motion_button: Button
var _land_button: Button
var _clearing_button: Button
var _clearing: Control
var _catalogue: ScrollContainer
var _catalogue_next_button: Button
var _fraction: float = 0.0
var _autosave: float = 0.0
var _notice_left: float = 0.0
var _saved_at: int = 0
var _suspended_at: int = 0
var _save_blocked: bool = false
var _save_problem: String = ""
var _initialised: bool = false
var _test_mode: bool = false


func _ready() -> void:
	_test_mode = "--test-mode" in OS.get_cmdline_user_args()
	if _test_mode:
		save_path = "user://smoke_%d.json" % OS.get_process_id()
	get_tree().auto_accept_quit = false
	_fit_pixel_viewport()
	get_window().size_changed.connect(_fit_pixel_viewport)
	_build_ui()
	_restore()
	_initialised = true
	_refresh()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("#eaf1df")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	meadow = Meadow.new()
	meadow.state = state
	meadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	meadow.plot_selected.connect(_select_plot)
	meadow.tend_requested.connect(_on_tended)
	add_child(meadow)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 16)
	add_child(margin)
	_apply_safe_area(margin)
	get_viewport().size_changed.connect(_apply_safe_area.bind(margin))
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	var header := _card(column)
	var title_row := HBoxContainer.new()
	title_row.custom_minimum_size.y = 48
	header.add_child(title_row)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	title_row.add_child(titles)
	titles.add_child(_label("THE MEADOW  /  EARLY SPRING", 10, MUTED))
	titles.add_child(_label("Idle Paradise", 25, INK))
	_motion_button = _button("Motion\non", 48)
	_motion_button.tooltip_text = "Toggle reduced motion"
	_motion_button.pressed.connect(_toggle_motion)
	title_row.add_child(_motion_button)
	_land_button = _button("", 48)
	_land_button.pressed.connect(_expand_land)
	title_row.add_child(_land_button)
	var stats := HBoxContainer.new()
	stats.custom_minimum_size.y = 30
	header.add_child(stats)
	_coins_label = _label("", 24, INK)
	_coins_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(_coins_label)
	_income_label = _label("", 14, MUTED)
	stats.add_child(_income_label)
	_quest_label = _label("", 13, INK)
	_quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_label.custom_minimum_size.y = 36
	header.add_child(_quest_label)
	_clearing = Control.new()
	_clearing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clearing.custom_minimum_size.y = 300
	_clearing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_clearing)
	_clearing.resized.connect(_update_world_layout)
	_clearing.item_rect_changed.connect(_update_world_layout)
	var dock := _card(column)
	var detail_row := HBoxContainer.new()
	dock.add_child(detail_row)
	_detail_label = _label("", 14, INK)
	_detail_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_label.custom_minimum_size.y = 42
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_row.add_child(_detail_label)
	_clearing_button = _button("", 48)
	_clearing_button.custom_minimum_size.x = 78
	_clearing_button.pressed.connect(_next_clearing)
	detail_row.add_child(_clearing_button)
	_growth_bar = ProgressBar.new()
	_growth_bar.custom_minimum_size.y = 5
	_growth_bar.show_percentage = false
	_growth_bar.add_theme_stylebox_override("background", _style(Color("#d9e3cb"), 4))
	_growth_bar.add_theme_stylebox_override("fill", _style(Color("#81ac89"), 4))
	dock.add_child(_growth_bar)
	var shelf := HBoxContainer.new()
	dock.add_child(shelf)
	_catalogue = ScrollContainer.new()
	_catalogue.custom_minimum_size.y = 72
	_catalogue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalogue.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_catalogue.follow_focus = true
	shelf.add_child(_catalogue)
	var lines := HBoxContainer.new()
	lines.add_theme_constant_override("separation", 8)
	_catalogue.add_child(lines)
	for kind: String in Catalog.ORDER:
		var button := _button("", 60)
		button.custom_minimum_size.x = 120
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_select_line.bind(kind))
		lines.add_child(button)
		_line_buttons[kind] = button
	_catalogue_next_button = _button("More\n>", 60)
	_catalogue_next_button.custom_minimum_size.x = 48
	_catalogue_next_button.tooltip_text = "Show more building lines"
	_catalogue_next_button.pressed.connect(_page_catalogue)
	shelf.add_child(_catalogue_next_button)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	dock.add_child(actions)
	_build_button = _button("", 54, Color("#3f7861"), Color("#fff9e9"))
	_build_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_button.pressed.connect(_build_or_upgrade)
	actions.add_child(_build_button)
	_tend_button = _button("", 54, Color("#f4d988"), INK)
	_tend_button.custom_minimum_size.x = 112
	_tend_button.pressed.connect(meadow.walk_to_selected)
	actions.add_child(_tend_button)
	_status_label = _label("", 11, MUTED)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size.y = 30
	dock.add_child(_status_label)
	_motion_button.focus_next = meadow.get_path()
	meadow.focus_previous = _motion_button.get_path()
	meadow.focus_next = _line_buttons.cottage.get_path()
	_update_world_layout.call_deferred()


func _update_world_layout() -> void:
	meadow.set_play_area(_clearing.get_global_rect())
	if _initialised:
		_refresh_clearing_button()


func _expand_land() -> void:
	var first_new: int = state.buildings.size()
	var problem := state.expand_land()
	if problem.is_empty():
		selected_plot = first_new
		_save()
	_notice(
		problem if not problem.is_empty() else "Three fresh plots! A new clearing to make your own."
	)
	_refresh()


func _next_clearing() -> void:
	var next: int = meadow.visible_start() + meadow.visible_capacity()
	selected_plot = next if next < state.buildings.size() else 0
	_refresh()


func _page_catalogue() -> void:
	var bar := _catalogue.get_h_scroll_bar()
	var maximum: int = maxi(0, floori(bar.max_value - bar.page))
	for kind: String in Catalog.ORDER:
		var button: Button = _line_buttons[kind]
		if button.get_global_rect().end.x > _catalogue.get_global_rect().end.x + 1:
			_catalogue.scroll_horizontal = mini(roundi(button.position.x), maximum)
			return
	_catalogue.scroll_horizontal = 0


func _refresh_clearing_button() -> void:
	var count: int = ceili(state.buildings.size() / float(meadow.visible_capacity()))
	_clearing_button.text = (
		"%d / %d\nNext area" % [meadow.visible_start() / meadow.visible_capacity() + 1, count]
	)
	_clearing_button.disabled = count == 1


func _card(parent: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	var background := _style(CREAM, 2)
	background.set_border_width_all(2)
	background.border_color = Color("#c39a68")
	background.content_margin_top = 8
	background.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", background)
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	return column


func _apply_safe_area(margin: MarginContainer) -> void:
	if OS.get_name() != "Android":
		return
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var screen: Vector2i = DisplayServer.screen_get_size()
	var insets := _safe_area_margins(safe, screen, get_viewport_rect().size)
	for index: int in 4:
		var edge: String = ["left", "top", "right", "bottom"][index]
		margin.add_theme_constant_override("margin_" + edge, insets[index])


static func _pixel_viewport_size(pixels: Vector2i) -> Vector2i:
	var scale: int = maxi(1, floori(minf(pixels.x / 480.0, pixels.y / 854.0)))
	return Vector2i(pixels.x / scale, pixels.y / scale)


func _fit_pixel_viewport() -> void:
	var logical: Vector2i = _pixel_viewport_size(get_window().size)
	if get_window().content_scale_size != logical:
		get_window().content_scale_size = logical


static func _safe_area_margins(safe: Rect2i, screen: Vector2i, logical_size: Vector2) -> Vector4i:
	if screen.x <= 0 or safe.size.x <= 0:
		return Vector4i(16, 16, 16, 16)
	var ratio: float = logical_size.x / screen.x
	return Vector4i(
		maxi(16, ceili(safe.position.x * ratio)),
		maxi(16, ceili(safe.position.y * ratio)),
		maxi(16, ceili((screen.x - safe.end.x) * ratio)),
		maxi(16, ceili((screen.y - safe.end.y) * ratio))
	)


func _process(delta: float) -> void:
	if not _initialised or _suspended_at > 0:
		return
	_fraction += delta
	_autosave += delta
	_notice_left = maxf(_notice_left - delta, 0)
	var seconds: int = floori(_fraction)
	if seconds > 0:
		_fraction -= seconds
		state.advance(mini(seconds, SaveStore.MAX_OFFLINE))
		_refresh()
	if _autosave >= 10:
		_autosave = 0
		_save()


func _notification(what: int) -> void:
	if not _initialised:
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_save()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		_suspend()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_resume()


func _suspend() -> void:
	if _suspended_at > 0:
		return
	_suspended_at = _now()
	meadow.set_process(false)
	_save()


func _resume() -> void:
	if _suspended_at == 0:
		return
	var seconds: int = clampi(_now() - _suspended_at, 0, SaveStore.MAX_OFFLINE)
	state.advance(seconds)
	_suspended_at = 0
	meadow.set_process(true)
	_save()
	_refresh()


func _restore() -> void:
	var result: Dictionary = store.load_game(_now(), save_path)
	if result.error != "":
		_save_blocked = true
		_save_problem = "Saving paused. Temporary meadow only; original save kept."
		push_warning(str(result.error))
		_notice(_save_problem, 86400)
		return
	state = result.state
	meadow.state = state
	_saved_at = result.saved_at
	_save_blocked = result.read_only
	_save_problem = result.warning
	if not result.warning.is_empty():
		_notice(result.warning, 86400)
	elif result.offline_seconds > 0:
		_notice(
			(
				"Welcome home! %ds away: +%d coins (up to 8h)."
				% [result.offline_seconds, result.offline_coins]
			),
			12
		)
		_save()
	else:
		_notice("Choose a plot, then build your first little home.", 8)


func _save() -> void:
	if _save_blocked:
		return
	_saved_at = maxi(_saved_at, _now())
	var problem := store.save_game(state, _saved_at, save_path)
	if not problem.is_empty():
		_save_blocked = true
		_save_problem = "Saving paused. Progress is not being saved."
		push_warning(problem)
		_notice(_save_problem, 86400)


func _now() -> int:
	return int(Time.get_unix_time_from_system())


func _select_plot(plot: int) -> void:
	selected_plot = plot
	_refresh()


func _select_line(kind: String) -> void:
	selected_kind = kind
	_refresh()


func _build_or_upgrade() -> void:
	var empty: bool = state.buildings[selected_plot].is_empty()
	var result: String = (
		state.build(selected_kind, selected_plot) if empty else state.upgrade(selected_plot)
	)
	if result.is_empty():
		_notice(
			(
				"A new beginning! Construction is underway."
				if empty
				else "Lovely! More coins per second."
			)
		)
		_save()
	else:
		_notice(result)
	_refresh()


func _on_tended(plot: int) -> void:
	var problem := state.tend(plot)
	_notice(problem if not problem.is_empty() else "Tended with care! +25% income for ten minutes.")
	_save()
	_refresh()


func _toggle_motion() -> void:
	meadow.reduced_motion = not meadow.reduced_motion
	_motion_button.text = "Motion\noff" if meadow.reduced_motion else "Motion\non"
	_motion_button.tooltip_text = (
		"Reduced motion on" if meadow.reduced_motion else "Reduced motion off"
	)


func _refresh() -> void:
	_coins_label.text = "%s coins" % _number(state.coins)
	_income_label.text = "+%d / sec" % state.total_income()
	_quest_label.text = "ERA 1 / A LIVING HAMLET\nAll seven lines unlocked. Make yourself at home."
	for kind: String in Catalog.ORDER:
		if not state.is_unlocked(kind):
			_quest_label.text = (
				"NEXT / %s\n%s" % [Catalog.LINES[kind].name.to_upper(), Catalog.LINES[kind].hint]
			)
			break
	var land_cost: int = state.land_cost()
	_land_button.text = "Land +3\n%d coins" % land_cost if land_cost > 0 else "All land\nopen"
	_land_button.disabled = land_cost == 0 or state.coins < land_cost
	_refresh_selection()
	for kind: String in Catalog.ORDER:
		var button: Button = _line_buttons[kind]
		var unlocked: bool = state.is_unlocked(kind)
		var short_name: String = kind.capitalize()
		button.text = (
			"%s\n%d coins" % [short_name, state.build_cost(kind)]
			if unlocked
			else ("%s\nStage 2 %s" % [short_name, Catalog.LINES[kind].requires])
		)
		button.disabled = not unlocked
		button.tooltip_text = Catalog.LINES[kind].hint
		button.add_theme_stylebox_override(
			"normal", _style(Color("#f7e6b8") if kind == selected_kind else CREAM, 2)
		)
	var tended: int = int(state.buildings[selected_plot].get("tended", 0))
	_tend_button.text = (
		"Tended +25%%\n%dm %02ds" % [tended / 60, tended % 60]
		if tended > 0
		else "Walk & tend\n+25% / 10 min"
	)
	_tend_button.disabled = state.stage(selected_plot) == 0
	meadow.selected = selected_plot
	meadow.sync()
	_refresh_clearing_button()
	if _save_blocked:
		_status_label.text = _save_problem
	elif _notice_left == 0:
		var reward: int = 0
		var names: Array[String] = []
		for scene: Dictionary in state.shared_scenes():
			reward += int(scene.coins)
			if scene.name not in names:
				names.append(scene.name)
		_status_label.text = (
			"%s: +%d coins / 10s." % [", ".join(names), reward]
			if reward > 0
			else "Tip: place a garden beside a cottage for a shared routine."
		)


func _refresh_selection() -> void:
	var building: Dictionary = state.buildings[selected_plot]
	if building.is_empty():
		_detail_label.text = (
			"Plot %d  /  A fresh start\n%s" % [selected_plot + 1, Catalog.LINES[selected_kind].name]
		)
		_growth_bar.value = 0
		var cost: int = state.build_cost(selected_kind)
		_build_button.text = "Build %s  -  %d" % [selected_kind.capitalize(), cost]
		_build_button.disabled = state.coins < cost or not state.is_unlocked(selected_kind)
		if state.owned_count(selected_kind) >= Catalog.MAX_COPIES:
			_build_button.text = "Two %ss is the meadow limit" % selected_kind
			_build_button.disabled = true
		return
	var info: Dictionary = Catalog.LINES[building.kind]
	var current_stage: int = state.stage(selected_plot)
	if current_stage == 0:
		_detail_label.text = (
			"%s  /  Building...\nReady in %d seconds" % [info.name, building.remaining]
		)
		_growth_bar.value = 100 * (1 - float(building.remaining) / float(info.seconds))
		_build_button.text = "Making something lovely..."
		_build_button.disabled = true
		return
	var growth: String = "Fully grown"
	if current_stage < 3:
		var target: int = info.ages[current_stage]
		growth = "Next stage in %ds" % (target - int(building.age))
		_growth_bar.value = 100.0 * float(building.age) / target
	else:
		_growth_bar.value = 100
	_detail_label.text = (
		"%s  /  Stage %d  /  Lv %d\n%s  -  %s"
		% [info.name, current_stage, building.level, info.stages[current_stage - 1], growth]
	)
	var maxed: bool = building.level >= Catalog.MAX_LEVEL
	_build_button.text = (
		"Fully upgraded" if maxed else "Upgrade  -  %d coins" % state.upgrade_cost(selected_plot)
	)
	_build_button.disabled = maxed or state.coins < state.upgrade_cost(selected_plot)


func _notice(text: String, duration: float = 5) -> void:
	_status_label.text = _save_problem if _save_blocked else text
	_notice_left = 86400 if _save_blocked else duration


func _number(value: int) -> String:
	if value >= 1000000:
		return "%.1fm" % (value / 1000000.0)
	if value >= 10000:
		return "%.1fk" % (value / 1000.0)
	return str(value)


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _button(
	text: String, height: float, background: Color = CREAM, foreground: Color = INK
) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = height
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", foreground)
	button.add_theme_color_override("font_hover_color", foreground)
	button.add_theme_color_override("font_pressed_color", foreground)
	button.add_theme_color_override("font_focus_color", foreground)
	button.add_theme_color_override("font_hover_pressed_color", foreground)
	button.add_theme_color_override("font_disabled_color", Color("#879183"))
	button.add_theme_stylebox_override("normal", _style(background, 2))
	button.add_theme_stylebox_override("hover", _style(background.lightened(0.06), 2))
	button.add_theme_stylebox_override("pressed", _style(background.darkened(0.08), 2))
	button.add_theme_stylebox_override("disabled", _style(Color("#dce4d0"), 2))
	var focus := _style(Color.TRANSPARENT, 2)
	focus.set_border_width_all(2)
	focus.border_color = Color("#d6ab57")
	button.add_theme_stylebox_override("focus", focus)
	return button


func _style(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = 10
	box.content_margin_right = 10
	return box
