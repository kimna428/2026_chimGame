extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func touch(stage, id: int, pos: Vector2, down: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = pos
	event.pressed = down
	event.canceled = canceled
	stage._input(event)

func key(stage, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	stage._input(event)

func test() -> void:
	var main = preload("res://tests/fixture.gd").main_scene()
	root.add_child(main)
	main.play_run(true)
	var stage = main.stage
	stage.set_physics_process(false)
	await process_frame
	stage.encounter.spawn(stage,0.01)
	var run = stage.run
	var mob: Dictionary = stage.enemies[0]
	assert(mob.data.id=="shell")
	mob.data = main.db.index.enemies.mote
	mob.pos = Vector2(120,0)
	mob.hp = 400
	for point in [Vector2(120,88),Vector2(120,220),Vector2(120,350)]:
		var other := mob.duplicate()
		other.pos = point
		stage.enemies.append(other)
	stage.cast(run.find_spell("volt"),Vector2.RIGHT)
	assert(mob.stun>0 and stage.enemies[2].hp<400 and stage.enemies[3].hp==400)
	var first: float = mob.hp
	var nearby: float = stage.enemies[1].hp
	stage.cast(run.find_spell("arc"),Vector2.RIGHT)
	for i in 25: stage.fields.tick(stage,1.0/60)
	assert(mob.hp<first and mob.static_time>0 and stage.enemies[1].hp==nearby)
	var outward: float = mob.hp
	for i in 42: stage.fields.tick(stage,1.0/60)
	assert(mob.hp<outward and mob.static_time==0 and stage.enemies[1].hp<nearby)
	assert(stage.fields.items.is_empty() and stage.rings.size()==1)
	for spell in run.spells: spell.remaining = 9 if spell not in stage.active else 0
	run.mana = 60
	touch(stage,1,stage.origin()+Vector2(60,0),true)
	touch(stage,2,stage.pad(0),true)
	touch(stage,2,stage.pad(0),false,true)
	assert(run.mana==60)
	touch(stage,2,stage.pad(0),true)
	touch(stage,2,stage.pad(0)+Vector2(75,0),false)
	assert(mob.hp<outward-35 and run.mana==45 and stage.controls.finger==1)
	stage.move_player(0.05)
	assert(stage.player.x>12)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = stage.origin()-Vector2(59,0)
	stage._input(drag)
	stage.move_player(1.0/60)
	assert(stage.motion.x<0)
	touch(stage,1,drag.position,false)
	stage.move_player(0.01)
	assert(stage.motion.is_zero_approx())
	key(stage,KEY_SPACE)
	var start: float = stage.player.x
	for i in 10: stage.move_player(1.0/60)
	assert(start-stage.player.x>125 and stage.dash_wait>0 and stage.immunity>0)
	stage.hurt(12)
	assert(run.hp==100)
	key(stage,KEY_P)
	assert(stage.breaks)
	stage.request(1,Vector2.RIGHT)
	assert(run.mana==45)
	key(stage,KEY_P)
	stage.set_physics_process(false)
	stage.request(1,Vector2.RIGHT)
	assert(run.mana==37)
	stage.active[0].remaining = 0.11
	stage.request(0,Vector2.RIGHT)
	assert(not stage.controls.buffered.is_empty())
	for i in 9: stage._physics_process(1.0/60)
	assert(stage.controls.buffered.is_empty() and run.mana<24)
	stage.immunity = 0
	mob.pos = stage.player
	mob.stun = 0
	stage._physics_process(0.01)
	assert(run.hp==88)
	mob.hp = 0
	stage._physics_process(0.01)
	assert(run.xp==1)
	run.hp = 0
	stage._physics_process(0.01)
	await process_frame
	assert(main.state.phase==main.State.Phase.RESULT)
	main.return_home()
	assert(main.state.run==null)
	main.queue_free()
	await process_frame
	print("전투 입력과 감전·부메랑 연계 검사 통과")
	quit()
