extends SceneTree
const Fixture = preload("res://tests/fixture.gd")
func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var main = Fixture.main_scene()
	root.add_child(main)
	assert(main.db.index.spells.size()==18 and main.db.index.enemies.size()==6)
	main.play_run(true)
	var stage = main.stage
	stage.set_physics_process(false)
	stage.encounter.spawn(stage,0.1)
	var mob: Dictionary = stage.enemies[0]
	var run = stage.run
	for key in main.db.index.spells:
		var tool = main.State.Spell.new(main.db.index.spells[key])
		tool.remaining = 0
		if tool.definition.category.begins_with("active"): stage.active.append(tool)
		stage.player = Vector2.ZERO
		stage.motion = Vector2.RIGHT
		stage.touched = true
		stage.fields.items.clear()
		run.mana = run.stats.max_mana
		mob.pos = Vector2({"tide":80,"loom":10}.get(key,30),0)
		mob.hp = 10000
		stage.cast(tool,Vector2.RIGHT)
		assert(tool.remaining>0,key)
		for i in 120: stage.fields.tick(stage,1.0/60)
		if key=="wind": assert(stage.player.x>150)
		elif key=="halo": assert(stage.shield>0)
		else: assert(mob.hp<10000,key)
	main.queue_free()
	await process_frame
	for key in ["pier","rim"]:
		await encounter(key)
	print("주문 18종과 보스 전투 검사 통과")
	quit()

func encounter(key: String) -> void:
	var main = Fixture.main_scene()
	root.add_child(main)
	main.stage_id = key
	if key=="rim":
		main.state.profile.merge({"total_xp":1600,"license_level":12,"ranks":{"force":1,"vigor":5,"guard":5}},true)
		assert(main.saves.valid(main.state.profile))
	main.play_run(true)
	# 보스전 검사는 실습 구성에 추가 주문 두 개를 넣는다.
	main.state.run.learn("flare")
	main.state.run.learn("ring")
	var stage = main.stage
	var run = stage.run
	run.rng.seed = 804
	stage.set_physics_process(false)
	var boss_seen := false
	var volleys := false
	for tick in 10800:
		stage.controls.finger = 0
		stage.controls.stick = Vector2.from_angle(tick*0.032)*0.85
		if tick%10==0: stage.request(0,Vector2.ZERO)
		stage._physics_process(1.0/60)
		if stage.encounter.boss:
			boss_seen = true
			if stage.encounter.shots.size()>=9: volleys = true
		if stage.done: break
		if stage.paused:
			await process_frame
			var editor = main.panel
			editor.choose(run.offers[0].id)
			editor.accept(0)
			stage.set_physics_process(false)
	print(key," | ",stage.spawned," | HP ",run.hp," | Lv ",run.power_level," | ",stage.encounter.elapsed)
	assert(stage.done and run.cleared and boss_seen and volleys and stage.spawned==stage.encounter.total)
	await process_frame
	assert(main.saves.restore().total_xp==main.db.index.stages[key].clear_xp+(1600 if key=="rim" else 0))
	main.queue_free()
	await process_frame
