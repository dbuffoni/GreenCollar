extends SceneTree
## Rewrites CATALOG.md from src/catalog.gd: $GODOT --headless --path . -s res://tools/catalog.gd
func _initialize() -> void:
	FileAccess.open("res://CATALOG.md", FileAccess.WRITE).store_string(Catalog.markdown())
	quit()
