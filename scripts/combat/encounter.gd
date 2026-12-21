extends RefCounted
var waves: Array
var counts: Array[int] = []
var elapsed := 0.0
var total := 0
var phase := 0
var shots: Array[Dictionary] = []
var boss := {}

func _init(stage: Dictionary) -> void:
	waves = stage.waves
	counts.resize(waves.size())
	counts.fill(0)
	for wave in waves: total += int(wave.count)

func spawn(stage, dt: float) -> void:
	elapsed += dt
	for i in waves.size():
		var wave: Dictionary = waves[i]
		if elapsed<wave.start: break
		phase = i+1
		if counts[i]>=wave.count or elapsed<wave.start+counts[i]*wave.interval: continue
		var id: String = wave.enemy
		if stage.run.practice and stage.run.stage_id=="yard" and stage.spawned==0:
			id = stage.run.stats.practice_enemy
		var mob: Dictionary = stage.state.db.index.enemies[id]
		var enemy := {
			"data":mob, "hp":mob.hp,"radius":mob.radius, "tint":Color(mob.tint),
			"pos":stage.player+Vector2.from_angle(stage.spawned*2.4)*350,
			"boss":mob.mode=="boss","cool":1.6,"warning":0.0,
			"dash":0.0,"heading":Vector2.ZERO
		}
		if enemy.boss: boss = enemy
		stage.enemies.append(enemy)
		stage.spawned += 1
		counts[i] += 1

func advance(enemy: Dictionary, player: Vector2, dt: float) -> void:
	var data: Dictionary = enemy.data
	if data.mode=="chase":
		enemy.pos = enemy.pos.move_toward(player,dt*data.speed)
		return
	enemy.cool -= dt
	if enemy.dash>0:
		enemy.dash -= dt
		enemy.pos += enemy.heading*dt*540
	elif enemy.warning>0:
		enemy.warning -= dt
		if enemy.warning<=0:
			enemy.dash = 0.44
			if enemy.boss:
				var count := 14 if enemy.hp<data.hp*0.5 else 9
				for i in count:
					fire(enemy,enemy.heading.rotated(TAU*i/count))
	elif enemy.cool<=0 and enemy.pos.distance_squared_to(player)<480*480:
		enemy.heading = enemy.pos.direction_to(player)
		enemy.cool = 2.8
		if data.mode=="shoot":
			fire(enemy,enemy.heading)
		else:
			enemy.warning = 0.72 if enemy.boss else 0.48
	else:
		enemy.pos = enemy.pos.move_toward(player,dt*data.speed)

func fire(enemy: Dictionary, direction: Vector2) -> void:
	shots.append({"pos":enemy.pos,"velocity":direction*215,"damage":enemy.data.damage,"ttl":3.6})

func projectiles(stage, dt: float) -> void:
	for i in range(shots.size()-1,-1,-1):
		var bolt := shots[i]
		bolt.pos += bolt.velocity*dt
		bolt.ttl -= dt
		if bolt.pos.distance_squared_to(stage.player)<24*24:
			stage.hurt(bolt.damage)
			shots.remove_at(i)
		elif bolt.ttl<=0:
			shots.remove_at(i)

func draw_boss(stage: Control) -> void:
	if boss and boss.hp>0:
		var p := Vector2(stage.size.x/2-150,100)
		stage.draw_rect(Rect2(p,Vector2(300,8)),Color("293b50"))
		stage.draw_rect(Rect2(p,Vector2(300*boss.hp/boss.data.hp,8)),boss.tint)
