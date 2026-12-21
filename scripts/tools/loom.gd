extends RefCounted

static func cast(stage, damage: float, _aim: Vector2) -> bool:
	if stage.motion.is_zero_approx(): return false
	stage.fields.add("loom",stage.player,stage.controls.heading,damage,1.65*(1+stage.run.stats.duration),16)
	return true
