extends RefCounted

static func cast(stage, damage: float, _aim: Vector2) -> bool:
	var target: Dictionary = stage.nearest(200)
	if target.is_empty(): return false
	var facing: Vector2 = stage.player.direction_to(target.pos)
	if facing.is_zero_approx(): facing = stage.controls.heading
	stage.fields.add("fan",stage.player,facing,damage,1.1*(1+stage.run.stats.duration),210)
	return true
