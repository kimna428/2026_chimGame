extends RefCounted

static func cast(stage, damage: float, _aim: Vector2) -> bool:
	stage.fields.add("orbit",stage.player,Vector2.RIGHT,damage,1.6*(1+stage.run.stats.duration),105)
	return true
