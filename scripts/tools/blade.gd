extends RefCounted

static func cast(stage, damage: float, _aim: Vector2) -> bool:
	var target: Dictionary = stage.nearest(195)
	if target.is_empty(): return false
	var dir: Vector2 = stage.controls.heading if not stage.motion.is_zero_approx() else stage.player.direction_to(target.pos)
	stage.fields.add("blade",stage.player,dir,damage,0.28,150)
	return true
