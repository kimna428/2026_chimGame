extends RefCounted

static func cast(stage, _damage: float, _aim: Vector2) -> bool:
	stage.shield = (stage.run.stats.shield_time+0.25*(stage.casting.level-1))*(1+stage.run.stats.duration+stage.casting.bonus("focus"))
	return true
