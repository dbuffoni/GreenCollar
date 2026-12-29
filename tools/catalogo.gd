extends SceneTree
## Riscrive CATALOGO.md da src/catalog.gd: $GODOT --headless --path . -s res://tools/catalogo.gd
func _initialize() -> void:
	FileAccess.open("res://CATALOGO.md", FileAccess.WRITE).store_string(Catalog.markdown())
	quit()
