extends RefCounted
const State = preload("res://scripts/models/game_state.gd")
const Save = preload("res://scripts/services/save_manager.gd")
var state: State
var saves: Save
var dirty := false

func _init(game: State, storage: Save) -> void:
	state = game
	saves = storage

func spent() -> int:
	var total := 0
	for rank in state.profile.ranks.values(): total += int(rank)
	return total

func free_points() -> int:
	return mini(int(state.db.balance.point_cap),int(state.profile.license_level)-1)-spent()

func can_invest(key: String) -> bool:
	if state.phase!=State.Phase.HUB or free_points()<=0 or key not in state.db.index.nodes: return false
	var node: Dictionary = state.db.index.nodes[key]
	if state.profile.ranks.get(key,0)>=node.max_rank: return false
	for req in node.requires:
		if req not in state.profile.ranks: return false
	return true

func invest(key: String) -> bool:
	if not can_invest(key): return false
	state.profile.ranks[key] = int(state.profile.ranks.get(key,0))+1
	return flush()

func refund() -> bool:
	if state.phase!=State.Phase.HUB: return false
	state.profile.ranks = {}
	return flush()

func flush() -> bool:
	dirty = not saves.write(state.profile)
	saves.status = "저장 실패 · 저장 버튼으로 재시도하세요" if dirty else "저장 완료"
	return not dirty

func can_remove(key: String) -> bool:
	if state.phase!=State.Phase.HUB or key not in state.profile.ranks: return false
	if state.profile.ranks[key]>1: return true
	for other in state.profile.ranks:
		if key in state.db.index.nodes[other].requires: return false
	return true

func remove(key: String) -> bool:
	if not can_remove(key): return false
	state.profile.ranks[key] -= 1
	if state.profile.ranks[key]<=0: state.profile.ranks.erase(key)
	return flush()

func add_xp(profile: Dictionary, amount: int) -> void:
	profile.total_xp += amount
	var level := 1
	for threshold in state.db.balance.license_xp:
		if profile.total_xp<threshold: break
		level += 1
	profile.license_level = level

func store_pack(items: Array, work: Dictionary, crafted: Array[String]) -> bool:
	if state.phase!=State.Phase.HUB: return false
	var next := state.profile.duplicate(true)
	next.gear = items.duplicate(true)
	next.work = work.duplicate()
	for key in crafted:
		if key in next.first_results: continue
		next.first_results.append(key)
		var rarity: String = state.db.index.equipment[key].rarity
		if rarity in ["rare","epic"]: add_xp(next,int(state.db.balance[rarity+"_xp"]))
	if not saves.write(next): return false
	state.profile = next
	saves.status = "장비 저장 완료"
	dirty = false
	return true

func settle() -> void:
	var run := state.run
	if state.phase!=State.Phase.RESULT or run.settled: return
	run.settled = true
	var profile := state.profile
	for recipe_id in run.forging:
		profile.work[recipe_id] = profile.work.get(recipe_id,0)+run.xp-int(run.stats.initial_xp)
	if run.cleared:
		run.earned = int(state.db.index.stages[run.stage_id].clear_xp)
		add_xp(profile,run.earned)
		if run.stage_id not in profile.clears:
			run.new_space = profile.clears.size()<2
			profile.clears.append(run.stage_id)
		var pool: Array = state.db.balance.base_loot
		run.loot.append(pool[run.rng.randi_range(0,pool.size()-1)])
	for id in run.loot: profile.gear.append(State.Bag.piece(id))
	if run.cleared or run.loot or run.forging or dirty: flush()
