extends RefCounted

static func cast(stage, damage: float, aim: Vector2) -> bool:
	for dir in stage.spread(aim):
		var end: Vector2 = stage.player + dir*stage.run.stats.beam_length
		stage.trail(end,Color("80eaff"),22)
		for enemy in stage.enemies:
			if enemy.pos.distance_to(Geometry2D.get_closest_point_to_segment(enemy.pos,stage.player,end)) <= 11+enemy.radius:
				stage.hit(enemy,damage)
	return true
