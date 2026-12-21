extends RefCounted

static func cast(stage, damage: float, _aim: Vector2) -> bool:
	if stage.motion.is_zero_approx(): return false
	stage.fields.add("trap",stage.player,Vector2.ZERO,damage,6*(1+stage.run.stats.duration),85)
	return true
