extends RefCounted

static func cast(stage, damage: float, _aim: Vector2) -> bool:
	var victim := {}
	for enemy in stage.enemies:
		if enemy.hp>0 and (victim.is_empty() or enemy.hp>victim.hp): victim = enemy
	if victim.is_empty(): return false
	var end: Vector2 = victim.pos+stage.player.direction_to(victim.pos)*(victim.get("radius",15)+32)
	stage.trail(end,Color("ffcd75"),8)
	stage.player = end
	stage.immunity = maxf(stage.immunity,0.3)
	stage.hit(victim,damage)
	return true
