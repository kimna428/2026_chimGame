extends RefCounted

static func cast(stage, damage: float, _aim: Vector2) -> bool:
	if stage.nearest(180).is_empty(): return false
	stage.burst(stage.player,180,damage,Color("78ffdf"))
	for enemy in stage.enemies:
		if stage.player.distance_to(enemy.pos)<=180:
			enemy.pos += stage.player.direction_to(enemy.pos)*(32 if enemy.get("boss",false) else 110)
	return true
