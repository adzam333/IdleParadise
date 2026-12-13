extends SceneTree

const Art = preload("res://scripts/pixel_art.gd")
const Catalog = preload("res://scripts/catalog.gd")


class Gallery:
	extends Control

	func _draw() -> void:
		var art := Art.new(self)
		draw_rect(Rect2(0, 0, 1000, 650), Color(Art.PALETTE.grass))
		for stage: int in range(1, 4):
			for column: int in Catalog.ORDER.size():
				var kind: String = Catalog.ORDER[column]
				var point := Vector2(72 + column * 140, stage * 202 - 28)
				draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * 2)
				art.building(point / 2, kind, stage, 5)
				draw_set_transform(Vector2.ZERO)
				draw_string(
					ThemeDB.fallback_font,
					point + Vector2(-48, 30),
					"%s / S%d" % [kind.capitalize(), stage],
					HORIZONTAL_ALIGNMENT_LEFT,
					-1,
					13,
					Color(Art.PALETTE.ink)
				)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1000, 650)
	root.content_scale_size = root.size
	var gallery := Gallery.new()
	root.add_child(gallery)
	await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png("res://build/era-art-gallery.png")
	gallery.free()
	print("ART GALLERY %s" % ("PASS" if result == OK else "FAIL"))
	quit(0 if result == OK else 1)
