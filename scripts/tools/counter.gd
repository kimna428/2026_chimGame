extends RefCounted

static func cast(stage, damage: float, _aim: Vector2) -> bool:
	if not stage.touched: return false
	stage.burst(stage.player,114,damage,Color("ffad9b"))
	return true
