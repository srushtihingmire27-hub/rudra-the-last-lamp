extends Node
## Minimal boot scene. RUDRA builds everything in code: Game (autoload) mounts
## the UI layer and the procedural 3D worlds under this node.


func _ready() -> void:
	Game.boot(self)
