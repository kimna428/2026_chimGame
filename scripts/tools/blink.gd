extends RefCounted

static func cast(stage, _damage: float, _aim: Vector2) -> bool:
	var end: Vector2 = stage.player + stage.controls.heading*(stage.run.stats.blink_distance+15*(stage.casting.level-1))
	stage.trail(end,Color("b898ff"),12)
	stage.player = end
	stage.immunity = maxf(stage.immunity,0.3*(1+stage.casting.bonus("focus")))
	return true
