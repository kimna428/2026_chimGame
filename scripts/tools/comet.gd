extends RefCounted

static func cast(stage, damage: float, _aim: Vector2) -> bool:
	var target: Dictionary = stage.nearest(550)
	if target.is_empty(): return false
	for dir in stage.spread(stage.player.direction_to(target.pos)):
		stage.fields.add("comet",stage.player,dir,damage,1.1,118)
	return true
