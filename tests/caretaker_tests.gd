extends SceneTree

var failures: int = 0


func _initialize() -> void:
	if not FileAccess.file_exists("res://scripts/caretaker.gd"):
		check(false, "tap-to-walk Caretaker controller exists")
	else:
		var controller: GDScript = load("res://scripts/caretaker.gd")
		var hero: Caretaker = controller.new()
		var tended: Array[int] = []
		hero.tended.connect(func(plot: int) -> void: tended.append(plot))
		hero.walk_to(Vector2(60, 0), 2)
		hero.advance(0.5)
		check(hero.position == Vector2(24, 0), "walking moves at 48 native pixels per second")
		check(tended.is_empty(), "tending never grants its reward while travelling")
		hero.advance(0.75)
		check(hero.position == Vector2(60, 0), "arrival stops exactly at the destination")
		check(tended.is_empty(), "arrival begins a short tending gesture")
		hero.advance(1.19)
		check(tended.is_empty(), "gesture must finish before awarding tending")
		hero.advance(0.01)
		check(tended == [2], "completed gesture tends the destination once")
		hero.advance(100)
		check(tended == [2], "idle animation cannot repeat the reward")
		hero.walk_to(Vector2(60, 48), 3)
		hero.advance(1.5)
		hero.walk_to(Vector2(60, 0))
		hero.advance(5)
		check(tended == [2], "new ground destination cancels pending tending")
		var whole: Caretaker = controller.new()
		whole.tended.connect(func(plot: int) -> void: tended.append(plot))
		whole.walk_to(Vector2(48, 0), 4)
		whole.advance(2.2)
		check(tended == [2, 4], "large frame consumes travel and gesture exactly once")
	print("CARETAKER %s" % ("PASS" if failures == 0 else "FAIL"))
	quit(1 if failures else 0)


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + message)
