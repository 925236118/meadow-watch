extends SceneTree
## Run with a graphical Godot renderer after editing wooden_house.tscn.
func _initialize() -> void:
	bake.call_deferred()

func bake() -> void:
	var canvas := SubViewport.new()
	canvas.size = Vector2i(80, 64)
	canvas.transparent_bg = true
	canvas.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(canvas)
	canvas.add_child(preload("res://scenes/wooden_house.tscn").instantiate())
	canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var result := canvas.get_texture().get_image().save_png("res://assets/meadow/cottage.png")
	quit(result)
