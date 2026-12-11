extends RefCounted
## Buildings are freestanding illustrations. Their bounds use the same map units as the hotspots.
static func create(parent: Node, bounds: Rect2, art_name: String, node_name: String) -> Sprite2D:
	var house := Sprite2D.new()
	house.texture = load("res://assets/storybook/%s.svg" % art_name)
	house.centered = false
	house.position = bounds.position * 3.0
	house.scale = bounds.size * 3.0 / house.texture.get_size()
	house.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	house.name = node_name
	parent.add_child(house)
	return house
