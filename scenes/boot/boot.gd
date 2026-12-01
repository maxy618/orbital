extends Node
## Boot — entry point. Loads save if present, then routes to the title screen.

func _ready() -> void:
	if SaveManager.has_save():
		SaveManager.load_game()
	# Route on the next frame so the boot splash is visible briefly.
	await get_tree().process_frame
	SceneRouter.goto("res://scenes/title/Title.tscn", 0.5)