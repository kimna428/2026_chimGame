extends RefCounted

static func cast(stage, damage: float, _aim: Vector2) -> bool:
	var target: Dictionary = stage.nearest(430)
	if target.is_empty(): return false
	for dir in stage.spread(stage.player.direction_to(target.pos)):
		stage.fields.add("returning",stage.player,dir,damage,1.6,16)
	return true
