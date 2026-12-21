extends SceneTree
const Rewards = preload("res://scripts/progression/rewards.gd")
func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var main = preload("res://tests/fixture.gd").main_scene()
	root.add_child(main)
	main.play_run(false)
	var stage = main.stage
	var run = stage.run
	run.rng.seed = 15
	run.xp = 16
	assert(stage.check_level())
	await process_frame
	var editor = main.panel
	assert(run.offers.size()==3 and run.choices.size()==3 and run.power_level==2)
	var removed: String = run.offers[1].id
	editor.exclude(removed)
	editor.reroll()
	assert(run.banish_left==1 and run.rerolls==1 and not run.choices.has(removed))
	var before: Array = run.choices.arc.duplicate(true)
	editor.choose("arc")
	editor.toggle_boost()
	editor.choose("")
	assert(run.enchant_left==2 and run.choices.arc==before and run.find_spell("arc").level==1)
	editor.choose("arc")
	editor.toggle_boost()
	var value: float = editor.rewards.value_of(before[0],true)
	editor.accept(0)
	assert(not editor.rewards.take("arc",0,true))
	await process_frame
	assert(run.enchant_left==1 and run.find_spell("arc").level==2 and run.find_spell("arc").bonus("power")==value)
	assert(run.power_level==3 and stage.paused and run.xp==16)
	editor = main.panel
	var key: String = run.offers[1].id
	assert(not run.find_spell(key))
	editor.choose(key)
	editor.accept(2)
	assert(run.find_spell(key).level==1 and run.spells.size()==2 and not stage.paused)
	stage.stop("산책 종료")
	await process_frame
	main.return_home()
	main.play_run(false)
	run = main.state.run
	assert(run.enchant_left==2 and run.excluded.is_empty() and run.spells.size()==1)
	for id in main.db.index.spells: run.learn(id)
	assert(run.spells.size()==18)
	for spell in run.spells: spell.level = 10
	var choices := Rewards.new(run)
	assert(run.offers.is_empty() and not choices.take("arc",0,false))
	main.queue_free()
	await process_frame
	print("주문과 강화 선택·증폭·연속 레벨업 검사 통과")
	quit()
