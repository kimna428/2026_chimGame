extends SceneTree
const Fixture = preload("res://tests/fixture.gd")

func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var clears := 0
	for seed_value in range(1,11):
		if await play(seed_value,"arc"): clears += 1
	print("기본 마당 10회 완료 · 클리어 %d회" % clears)
	assert(clears>0)
	for starter in ["volt","bolt","blade","awl"]:
		print(starter," 완료 ",await play(7,starter))
	quit()

func play(seed_value: int, starter: String) -> bool:
	var main = Fixture.main_scene()
	root.add_child(main)
	main.starter = starter
	main.play_run(false)
	var stage = main.stage
	var run = stage.run
	run.rng.seed = seed_value
	stage.set_physics_process(false)
	for tick in 5400:
		stage.controls.finger = 0
		stage.controls.stick = Vector2.from_angle(tick*0.035)*0.85
		if tick%15==0:
			for i in stage.active.size():
				if stage.active[i].definition.id!="wind": stage.request(i,Vector2.ZERO)
		stage._physics_process(1.0/60)
		if stage.done: break
		if stage.paused:
			await process_frame
			var editor = main.panel
			var best := -1.0
			var picked := {}
			for card in run.offers:
				var tool: Dictionary = main.db.index.spells[card.id]
				var score: float = tool.damage_ratio/tool.cooldown
				if run.find_spell(card.id): score *= 0.15
				if score>best:
					best = score
					picked = card
			if picked:
				editor.choose(picked.id)
				if run.enchant_left>0: editor.toggle_boost()
				editor.accept(0)
			else: editor.finish()
			stage.set_physics_process(false)
	assert(stage.done)
	var won: bool = run.cleared
	await process_frame
	print("시드 %d / Lv %d / HP %d" % [seed_value,run.power_level,run.hp])
	main.queue_free()
	await process_frame
	return won
