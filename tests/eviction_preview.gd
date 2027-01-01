extends Node


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	SaveGame.slot = 0
	SaveGame.pending.clear()
	SaveGame.new_seed = ""

	var bedroom: Node3D = load("res://scenes/bedroom.tscn").instantiate()
	add_child(bedroom)
	await get_tree().process_frame

	var game := bedroom.get_node_or_null("GameState") as GameState
	if not game:
		push_error("The bedroom scene has no GameState node.")
		get_tree().quit(1)
		return

	game.wallet.cash = 0
	game.binder.cards.clear()
	game.rent.stage = RentLedger.Stage.EVICTION
	game._resolve_eviction()
	print("Eviction preview running. Close the game window to exit.")
