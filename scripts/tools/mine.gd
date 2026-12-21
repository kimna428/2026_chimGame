extends RefCounted

static func cast(stage, damage: float, aim: Vector2) -> bool:
	stage.fields.add("mine",stage.player+aim*108,Vector2.ZERO,damage,0.9,165)
	return true
