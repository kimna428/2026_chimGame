extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var main = preload("res://tests/fixture.gd").main_scene()
	root.add_child(main)
	main.box.find_child("Play",true,false).pressed.emit()
	var stage = main.stage
	stage.set_physics_process(false)
	stage.run.rng.seed = 127
	# 연속 강화만 허용한 경우의 반복 출격 경로도 확인한다.
	for key in main.db.index.spells:
		if key!="arc": stage.run.excluded[key] = true
	var rewards := 0
	for tick in 5400:
		stage.controls.finger = 0
		stage.controls.stick = Vector2.from_angle(tick*0.035)*0.85
		stage._physics_process(1.0/60)
		if stage.done: break
		if stage.paused:
			await process_frame
			var editor = main.panel
			rewards += 1
			assert(stage.run.offers.size()==1)
			editor.choose("arc")
			editor.accept(2)
			assert(stage.run.spells.size()==1 and stage.run.spells[0].level==rewards+1)
			stage.set_physics_process(false)
	print("진행 ", stage.spawned, " / 남은 적 ",stage.enemies.size(), " / 체력 ",stage.run.hp, " / 경험치 ",stage.run.xp)
	assert(rewards>=1 and stage.done and stage.run.hp>0 and stage.enemies.is_empty())
	print("기본 출격 완료 / 보상 %d회 / 체력 %d" % [rewards,stage.run.hp])
	await process_frame
	main.queue_free()
	await process_frame
	quit()
