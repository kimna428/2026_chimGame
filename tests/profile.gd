extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var main = preload("res://tests/fixture.gd").main_scene()
	root.add_child(main)
	main.play_run(true)
	var stage = main.stage
	stage.set_physics_process(false)
	stage.encounter.spawn(stage,0.01)
	var original: Dictionary = stage.enemies[0]
	stage.run.spells.clear()
	stage.active.clear()
	stage.encounter.total = 9999
	stage.encounter.waves = []
	for n in [80,240,480]:
		stage.enemies.clear()
		stage.encounter.shots.clear()
		for i in n:
			var enemy := original.duplicate()
			enemy.pos = Vector2.from_angle(float(i)*2.4)*(160+i%100)
			stage.enemies.append(enemy)
			stage.encounter.shots.append({"pos":enemy.pos,"velocity":Vector2(15,0),"damage":5,"ttl":300.0})
		var times: Array[int] = []
		for i in 240:
			stage.immunity = 2.0
			var start := Time.get_ticks_usec()
			stage._physics_process(1.0/60)
			if i>=30: times.append(Time.get_ticks_usec()-start)
		times.sort()
		print("적/탄 각각 %d | 물리 틱 CPU μs 중앙값 %d p95 %d" % [n,times[105],times[199]])
	main.queue_free()
	await process_frame
	quit()
