extends RefCounted

static func attack(base: float, fixed: float, bonus: float) -> float:
	return maxf(0,(base+fixed)*(1+bonus))

static func ratio(tool: Dictionary, level: int, linked: float) -> float:
	return tool.damage_ratio + tool.level_step*(clampi(level,1,int(tool.max_level))-1)+linked

static func damage(power: float, coefficient: float, chance: float, multiplier: float, reduction: float, roll: float) -> int:
	var critical := roll < clampf(chance,0,1)
	return maxi(0,roundi(power*coefficient*(multiplier if critical else 1.0)*(1-clampf(reduction,0,1))))

static func interval(base: float, reduction: float, speed: float, balance: Dictionary) -> float:
	return maxf(balance.min_interval,base*(1-clampf(reduction,0,balance.reduction_cap))/maxf(0.01,1+speed))
