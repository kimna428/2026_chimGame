extends RefCounted

static func cast(stage, damage: float, _aim: Vector2) -> bool:
	var visited: Array[Dictionary] = []
	var from: Vector2 = stage.player
	var extra := int(stage.casting.bonus("surge"))
	for i in 3+extra:
		var closest := {}
		var limit := 465.0 if i==0 else 205.0
		for enemy in stage.enemies:
			if enemy.hp<=0 or enemy in visited: continue
			var distance := from.distance_to(enemy.pos)
			if distance<=limit:
				limit = distance
				closest = enemy
		if closest.is_empty(): break
		visited.append(closest)
		stage.lightning(from,closest.pos)
		closest.stun = 0.0 if closest.boss else minf(0.65,0.22+0.05*extra)
		closest.static_time = 2.2
		stage.hit(closest,damage*pow(0.89,i))
		from = closest.pos
	if visited: stage.cue("shock")
	return not visited.is_empty()
