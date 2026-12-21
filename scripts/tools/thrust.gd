extends RefCounted

static func cast(stage, damage: float, _aim: Vector2) -> bool:
	var enemy: Dictionary = stage.nearest(stage.run.stats.reach)
	if enemy.is_empty(): return false
	stage.trail(enemy.pos,Color("ffe388"),7)
	stage.hit(enemy,damage)
	return true
