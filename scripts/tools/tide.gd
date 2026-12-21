extends RefCounted

static func cast(stage, damage: float, _aim: Vector2) -> bool:
	for i in 3:
		stage.fields.add("tide",stage.player,Vector2.from_angle(i*TAU/3),damage,1.8*(1.0+stage.run.stats.duration),18)
		stage.fields.items.back().phase = i*TAU/3
	return true
