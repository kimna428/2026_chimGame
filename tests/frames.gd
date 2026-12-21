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
	var enemy: Dictionary = stage.enemies.pop_back()
	stage.encounter.waves = []
	stage.run.spells.clear()
	stage.active.clear()
	for i in 240:
		var copy := enemy.duplicate()
		var direction := Vector2.from_angle(2.4*i)
		copy.pos = direction*(160+i%100)
		copy.data = enemy.data.duplicate()
		copy.data.speed = 25
		stage.enemies.append(copy)
		stage.encounter.shots.append({"pos":direction*100,"velocity":direction*44,"ttl":12.0,"damage":1})
	var samples: Array[int] = []
	var last := Time.get_ticks_usec()
	for i in 180:
		stage.immunity = 1.0
		stage._physics_process(1.0/60)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if i>=30: samples.append(now-last)
		last = now
	samples.sort()
	print("macOS 240 + 240 프레임 간격 중앙값 %.2f ms, p95 %.2f ms" % [samples[75]/1000.0,samples[142]/1000.0])
	main.queue_free()
	await process_frame
	quit()
