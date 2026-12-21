extends RefCounted
const State = preload("res://scripts/models/game_state.gd")
const TIERS := ["common","rare","epic","legendary","mythic"]
var run: State.RunState
var finished := false

func _init(current: State.RunState) -> void:
	run = current
	if run.offered_level != run.power_level:
		run.offered_level = run.power_level
		deal()

func deal() -> void:
	var pool: Array[String] = []
	var known: Array[String] = []
	for data in run.source.index.spells.values():
		if data.id in run.excluded: continue
		var spell := run.find_spell(data.id)
		if spell and spell.level>=data.max_level: continue
		if spell: known.append(data.id)
		pool.append(data.id)
	run.offers.clear()
	run.choices.clear()
	while run.offers.size()<3 and pool:
		var key: String
		if run.offers.is_empty() and known:
			key = known[run.rng.randi_range(0,known.size()-1)]
		else:
			key = pool[run.rng.randi_range(0,pool.size()-1)]
		pool.erase(key)
		run.offers.append({"id":key})
		run.choices[key] = roll_traits(key)

func roll_traits(key: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var weights := PackedFloat32Array()
	for i in TIERS.size(): weights.append(run.stats.weights[i]*(1+run.stats.luck*i))
	for stat in run.source.index.spells[key].variants:
		var rarity := run.rng.rand_weighted(weights)
		var step: float = run.source.index.upgrades[stat].step
		var value := step*(1+0.35*rarity)
		if step>=1: value = roundf(value)
		else: value = snappedf(value,0.01)
		result.append({"stat":stat,"tier":TIERS[rarity],"value":value})
	return result

func reroll() -> void:
	if finished or run.rerolls<=0: return
	run.rerolls -= 1
	deal()

func banish(key: String) -> void:
	if finished or key not in run.choices or run.banish_left<=0: return
	run.excluded[key] = true
	run.banish_left -= 1
	deal()

func value_of(trait_data: Dictionary, boost: bool) -> float:
	var value: float = trait_data.value
	if not boost: return value
	return ceilf(value*1.5) if value>=1 else snappedf(value*1.5,0.01)

func take(key: String, index: int, boost: bool) -> bool:
	if finished or key not in run.choices or index<0 or index>=run.choices[key].size(): return false
	if boost and run.enchant_left<=0: return false
	var choice: Dictionary = run.choices[key][index]
	var spell := run.learn(key)
	if boost: run.enchant_left -= 1
	spell.mods[choice.stat] = spell.bonus(choice.stat)+value_of(choice,boost)
	finished = true
	run.offers.clear()
	run.choices.clear()
	return true
