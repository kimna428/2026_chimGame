extends RefCounted
const Bag = preload("res://scripts/inventory/bag.gd")
const DB = preload("res://scripts/services/data_db.gd")
enum Phase { BOOT, HUB, PREPARE, COMBAT, REWARD, RESULT }
const NEXT := [[Phase.HUB],[Phase.PREPARE],[Phase.HUB,Phase.COMBAT],[Phase.REWARD,Phase.RESULT],[Phase.COMBAT],[Phase.HUB]]
signal changed(phase: Phase)
var phase := Phase.BOOT
var sfx_enabled := true
var profile: Dictionary
var run: RunState
var db: DB

class Spell:
	var definition: Dictionary
	var level := 1
	var mods := {}
	var remaining := 0.0
	var charges := 0
	func bonus(key: String) -> float:
		return float(mods.get(key,0.0))

	func _init(source: Dictionary) -> void:
		definition = source
		remaining = 0.0

class RunState:
	var hp: float
	var mana: float
	var power_level := 1
	var xp := 0
	var xp_fraction := 0.0
	var stage_id := "yard"
	var practice := false
	var cleared := false
	var settled := false
	var earned := 0
	var spells: Array[Spell] = []
	var stats: Dictionary
	var banish_left: int
	var enchant_left: int
	var excluded := {}
	var offers: Array[Dictionary] = []
	var offered_level := -1
	var choices := {}
	var rerolls: int
	var loot: Array[String] = []
	var forging := {}
	var new_space := false
	var source: DB
	var rng := RandomNumberGenerator.new()

	func find_spell(key: String) -> Spell:
		for spell in spells:
			if spell.definition.id==key: return spell
		return null

	func learn(key: String) -> Spell:
		var spell := find_spell(key)
		if spell==null:
			spell = Spell.new(source.index.spells[key])
			if spell.definition.category.begins_with("active"):
				spell.charges = 1+int(stats.extra_charges)
			spells.append(spell)
		else:
			spell.level = mini(spell.level+1,int(spell.definition.max_level))
		return spell

	func _init(db_source: DB, profile_data: Dictionary, starter: String) -> void:
		source = db_source
		var ranks: Dictionary = profile_data.ranks
		stats = db_source.balance.duplicate(true)
		for key in ranks:
			var node: Dictionary = db_source.index.nodes[key]
			stats[node.stat] += ranks[key]*node.step
			if node.has("milestone"):
				var extra: Dictionary = node.milestone
				stats[extra.stat] += floori(ranks[key]/float(extra.every))*extra.amount
		var pack := Bag.new(source,profile_data)
		for key in pack.bonuses: stats[key] += pack.bonuses[key]
		for pair in pack.recipes: forging[pair.recipe.id] = true
		xp = int(stats.initial_xp)
		banish_left = int(stats.banish)
		enchant_left = int(stats.enchant)
		hp = stats.max_hp
		mana = stats.max_mana
		rerolls = int(stats.rerolls)
		learn(starter)

func _init(source: DB, data: Dictionary) -> void:
	db = source
	profile = data
	enter(Phase.HUB)

func enter(target: Phase, starter := "") -> bool:
	if target not in NEXT[phase]: return false
	if target==Phase.PREPARE: run = RunState.new(db,profile,db.balance.starter if starter.is_empty() else starter)
	if target==Phase.HUB: run = null
	phase = target
	changed.emit(phase)
	return true
