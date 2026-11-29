extends "res://scripts/world_manager.gd"

# The preview renderer uses the real production world builders but skips
# the default modern-world eager load. Each world is initialized only when
# its cinematic segment is reached.
func _ready() -> void:
	create_worlds()
