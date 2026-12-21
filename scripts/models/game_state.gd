extends RefCounted
const DB = preload("res://scripts/services/data_db.gd")
enum Phase { BOOT, HUB, PREPARE, COMBAT, REWARD, RESULT }
const NEXT := [[Phase.HUB],[Phase.PREPARE],[Phase.HUB,Phase.COMBAT],[Phase.REWARD,Phase.RESULT],[Phase.COMBAT],[Phase.HUB]]
signal changed(phase: Phase)
var phase := Phase.BOOT
var profile: Dictionary
var run: RunState
var db: DB

class ToolInstance:
	var definition: Dictionary
	var level := 1
	var remaining := 0.0
	var charges := 1
	var enhancements: Array[String] = []

	func _init(source: Dictionary) -> void:
		definition = source
		remaining = source.cooldown

class RunState:
	var hp: float
	var mana: float
	var power_level := 1
	var xp := 0
	var bag: Array[ToolInstance] = []
	var stats: Dictionary

	func _init(db_source: DB, ranks: Dictionary) -> void:
		stats = db_source.balance.duplicate(true)
		for key in ranks:
			var node: Dictionary = db_source.index.nodes[key]
			stats[node.stat] += ranks[key]*node.step
		hp = stats.max_hp
		mana = stats.max_mana
		bag.resize(6)
		bag[0] = ToolInstance.new(db_source.index.tools[stats.starter])

func _init(source: DB, data: Dictionary) -> void:
	db = source
	profile = data
	enter(Phase.HUB)

func enter(target: Phase) -> bool:
	if target not in NEXT[phase]: return false
	if target==Phase.PREPARE: run = RunState.new(db,profile.ranks)
	if target==Phase.HUB: run = null
	phase = target
	changed.emit(phase)
	return true
