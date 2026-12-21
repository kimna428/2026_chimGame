extends Control
const State = preload("res://scripts/models/game_state.gd")
const Stats = preload("res://scripts/stats/stat_calculator.gd")
const Controls = preload("res://scripts/input/controls.gd")
const SKILLS = preload("res://scripts/tools/registry.gd").ACTIONS
const Encounter = preload("res://scripts/combat/encounter.gd")
const Discs = preload("res://scripts/combat/discs.gd")
var sounds := preload("res://scripts/combat/sounds.gd").new()
var numbers: Array[Dictionary] = []
var discs := Discs.new()
var dots := Discs.new()
var last_grid_size := Vector2.ZERO
var encounter: Encounter
var fields := preload("res://scripts/combat/fields.gd").new()
var motion := Vector2.ZERO
var touched := false
var rings: Array[Dictionary] = []
signal reward
var next_reward := 0
var paused := false
var hero := preload("res://scripts/ui/hero.gd").new()
var dash_left := 0.0
var dash_wait := 0.0
var dash_vector := Vector2.ZERO
var echo_chance := 0.0
var casting: State.Spell
var hit_flash := 0.0
var skill_hint := ""
var hint_time := 0.0
var breaks := false
signal ended(result: String)
var state: State
var run: State.RunState
var controls := Controls.new()
var player := Vector2.ZERO
var enemies: Array[Dictionary] = []
var orbs: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var active: Array[State.Spell] = []
var shield := 0.0
var immunity := 0.0
var spawned := 0
var done := false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	run = state.run
	add_child(sounds)
	encounter = Encounter.new(state.db.index.stages[run.stage_id])
	next_reward = int(run.stats.power_xp[0])
	resume()

func resume() -> void:
	if check_level(): return
	paused = false
	var facing := controls.heading
	controls = Controls.new()
	controls.heading = facing
	show()
	set_physics_process(true)
	active.clear()
	for tool in run.spells:
		if tool and tool.definition.category.begins_with("active"): active.append(tool)

func origin() -> Vector2:
	return Vector2(134,size.y-132)

func pad(i: int) -> Vector2:
	return size-Vector2(96+116*(i%3)+116*floori(i/3.0),100+115*floori(i/3.0))

func dash_pad() -> Vector2:
	return size-Vector2(95,222)

func spread(aim: Vector2) -> Array[Vector2]:
	var headings: Array[Vector2] = [controls.heading if aim.is_zero_approx() else aim]
	for i in mini(8,int(casting.bonus("fork"))):
		headings.append(headings[0].rotated((1 if i%2==0 else -1)*(1+floori(i*0.5))*0.19))
	return headings

func lightning(start: Vector2, end: Vector2) -> void:
	var normal := start.direction_to(end).orthogonal()
	var last := start
	for i in range(1,9):
		var point := start.lerp(end,i/8.0)
		if i<8: point += normal*(11 if i%2 else -9)
		effects.append({"start":last,"end":point,"color":Color("56a2ff"),"width":8,"life":0.15})
		effects.append({"start":last,"end":point,"color":Color("e5ffff"),"width":3,"life":0.19})
		last = point

func nearest(radius: float) -> Dictionary:
	var target := {}
	var closest := radius*radius
	for enemy in enemies:
		var distance := player.distance_squared_to(enemy.pos)
		if distance<=closest and enemy.hp>0:
			closest = distance
			target = enemy
	return target

func trail(end: Vector2, color: Color, width: float) -> void:
	effects.append({"start":player,"end":end,"color":color,"width":width,"life":0.17})

func burst(pos: Vector2, radius: float, power: float, color: Color) -> void:
	rings.append({"pos":pos,"radius":radius,"color":color,"life":0.22})
	for enemy in enemies:
		if pos.distance_squared_to(enemy.pos)<=radius*radius: hit(enemy,power)

func cue(key: String) -> void:
	if state.sfx_enabled: sounds.play_cue(key)

func popup(point: Vector2, text: String, tint: Color) -> void:
	if numbers.size()>=48: numbers.pop_front().life = 0
	numbers.append({"pos":point,"label":text,"tint":tint,"life":0.52})

func hurt(amount: float) -> void:
	if immunity>0 or shield>0: return
	run.hp = maxf(0,run.hp-amount*(1-clampf(run.stats.defense,0,1)))
	immunity = 0.65
	hit_flash = 0.18
	cue("hurt")

func request(index: int, aim: Vector2) -> void:
	if index<0 or index>=active.size() or paused or done or breaks: return
	var spell := active[index]
	recharge(spell)
	if spell.charges==0 and spell.remaining<=0.18:
		controls.buffer(index,aim)
		return
	if spell.charges==0 or run.mana<cost(spell):
		hint_time = 0.55
		skill_hint = "기합 부족" if spell.charges>0 else "재충전 중"
		return
	if aim.is_zero_approx():
		var target := nearest(INF)
		if target: aim = player.direction_to(target.pos)
	cast(active[index],controls.heading if aim.is_zero_approx() else aim)

func interval(tool: State.Spell) -> float:
	return Stats.interval(tool.definition.cooldown,run.stats.cooldown_reduction,run.stats.haste+tool.bonus("tempo"),run.stats)

func cost(tool: State.Spell) -> float:
	return ceilf(tool.definition.mana_cost*(1.0-clampf(run.stats.cost_reduction,0,1)))

func recharge(tool: State.Spell) -> void:
	var cap := 1+int(run.stats.extra_charges)
	if tool.charges<cap and tool.remaining<=0:
		tool.charges += 1
		if tool.charges<cap: tool.remaining = interval(tool)

func cast(tool: State.Spell, aim: Vector2) -> void:
	var data := tool.definition
	var manual := tool in active
	if manual: recharge(tool)
	if (manual and tool.charges==0) or (not manual and tool.remaining>0) or run.mana<cost(tool): return
	var power: float = run.stats.magic_attack if data.category.ends_with("magic") else run.stats.physical_attack
	var base := power*Stats.ratio(data,tool.level,0)*(1+tool.bonus("power"))
	casting = tool
	echo_chance = tool.bonus("echo")
	fields.echo_chance = echo_chance
	if SKILLS[data.behavior].cast(self,base,aim):
		run.mana -= cost(tool)
		run.hp = minf(run.stats.max_hp,run.hp+tool.bonus("renew"))
		if manual:
			tool.charges -= 1
			cue("cast")
		if tool.remaining<=0: tool.remaining = interval(tool)

func hit(enemy: Dictionary, power: float) -> void:
	var roll := run.rng.randf()
	var amount := Stats.damage(power,1,run.stats.crit_chance,run.stats.crit_multiplier,0,roll)
	var echo := echo_chance>0 and run.rng.randf()<echo_chance
	if echo: amount *= 2
	var strong: bool = echo or roll<run.stats.crit_chance
	# 짧은 시간에 연속 적중하면 같은 적 위의 표기를 합친다.
	var color := Color("ffce74") if strong else Color("d0f5ff")
	var last: Dictionary = enemy.get("number",{})
	if last.get("life",0)>0.24:
		last.total += amount
		last.life = 0.52
		last.strong = last.strong or strong
		if strong: last.tint = color
		last.label = str(last.total)+("!" if last.strong else "")
	else:
		popup(enemy.pos-Vector2(10,enemy.radius+4),str(amount)+("!" if strong else ""),color)
		enemy.number = numbers.back()
		enemy.number.total = amount
		enemy.number.strong = strong
	cue("impact")
	enemy.hp -= amount
	enemy.flash = 0.09

func pause_combat(enabled: bool) -> void:
	breaks = enabled
	controls = Controls.new()
	set_physics_process(not enabled)
	queue_redraw()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and run and not paused and not done:
		pause_combat(true)

func _input(event: InputEvent) -> void:
	if paused or done: return
	if event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION: return
	var press: bool = (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT)) and event.pressed
	if event is InputEventKey and event.keycode==KEY_M and event.pressed and not event.echo:
		state.sfx_enabled = not state.sfx_enabled
		queue_redraw()
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_P):
		pause_combat(not breaks)
		return
	if breaks:
		if press and Rect2(size/2+Vector2(-150,-5),Vector2(300,60)).has_point(event.position):
			pause_combat(false)
		elif press and Rect2(size/2+Vector2(-150,70),Vector2(300,60)).has_point(event.position):
			stop("산책 종료")
		elif press and Rect2(size/2+Vector2(-150,145),Vector2(300,60)).has_point(event.position):
			state.sfx_enabled = not state.sfx_enabled
			queue_redraw()
		return
	if press and event.position.x>size.x-125 and event.position.y<70:
		pause_combat(true)
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		controls.touch(event,self)
	else:
		controls.pc(event,self)

func move_player(delta: float) -> void:
	motion = controls.movement(delta)
	dash_wait = maxf(0,dash_wait-delta)
	hit_flash -= delta
	hint_time -= delta
	if controls.dash_queued:
		controls.dash_queued = false
		if dash_wait<=0:
			dash_vector = controls.heading
			cue("dash")
			dash_left = run.stats.dash_time
			dash_wait = run.stats.dash_wait
			immunity = maxf(immunity,dash_left+0.08)
	var dash_tick := minf(delta,dash_left)
	dash_left -= dash_tick
	if dash_tick>0:
		var end: Vector2 = player+dash_vector*run.stats.dash_speed*dash_tick
		trail(end,Color("77d8e999"),19)
		player = end
	player += motion*run.stats.move_speed*(delta-dash_tick)
	hero.advance(motion,delta)

func stop(result: String) -> void:
	if done: return
	run.cleared = result=="스테이지 클리어"
	done = true
	set_physics_process(false)
	ended.emit(result)

func collect(xp: int) -> void:
	run.xp_fraction += xp*(1+run.stats.xp_gain)
	var whole := floori(run.xp_fraction)
	run.xp += whole
	run.xp_fraction -= whole

func _physics_process(delta: float) -> void:
	if done or paused or breaks: return
	move_player(delta)
	immunity -= delta
	shield -= delta
	run.hp = minf(run.stats.max_hp,run.hp+run.stats.hp_regen*delta) if run.hp>0 else 0.0
	run.mana = minf(run.stats.max_mana,run.mana+run.stats.mana_regen*delta)
	encounter.spawn(self,delta)
	encounter.projectiles(self,delta)
	fields.tick(self,delta)
	touched = false
	for enemy in enemies:
		if enemy.hp<=0: continue
		enemy.flash = enemy.get("flash",0.0)-delta
		enemy.stun = enemy.get("stun",0.0)-delta
		enemy.static_time = enemy.get("static_time",0.0)-delta
		if enemy.stun<=0: encounter.advance(enemy,player,delta)
		var contact: float = 17+enemy.radius
		if enemy.stun<=0 and player.distance_squared_to(enemy.pos)<contact*contact:
			touched = true
			hurt(enemy.data.damage)
	for tool in run.spells:
		if not tool: continue
		tool.remaining = maxf(0,tool.remaining-delta)
		if tool in active: recharge(tool)
		else: cast(tool,controls.heading)
	if controls.buffered:
		var buffer := controls.buffered
		buffer.ttl -= delta
		if active[buffer.slot].charges>0:
			request(buffer.slot,buffer.aim)
			controls.buffered = {}
		elif buffer.ttl<=0: controls.buffered = {}
	controls.repeat_cast(self)
	for i in range(enemies.size()-1,-1,-1):
		var enemy := enemies[i]
		if enemy.hp<=0:
			if enemy.boss:
				var pool: Array = run.stats.boss_loot
				run.loot.append(pool[run.rng.randi_range(0,pool.size()-1)])
			orbs.append({"pos":enemy.pos,"xp":enemy.data.xp,"drawn":false})
			enemies.remove_at(i)
	for i in range(orbs.size()-1,-1,-1):
		var orb := orbs[i]
		if orb.drawn or player.distance_squared_to(orb.pos)<run.stats.magnet*run.stats.magnet:
			orb.drawn = true
			orb.pos = orb.pos.move_toward(player,780*delta)
			if player.distance_squared_to(orb.pos)<20*20:
				collect(orb.xp)
				orbs.remove_at(i)
	for pool in [effects,rings,numbers]:
		for i in range(pool.size()-1,-1,-1):
			pool[i].life -= delta
			if pool[i].life<=0: pool.remove_at(i)
	queue_redraw()
	if run.hp<=0: stop("전투 실패")
	elif spawned>=encounter.total and enemies.is_empty():
		for orb in orbs: collect(orb.xp)
		orbs.clear()
		stop("스테이지 클리어")
	else: check_level()

func check_level() -> bool:
	if run.xp>=next_reward:
		run.power_level += 1
		cue("level")
		next_reward += int(run.stats.power_xp[mini(run.power_level-1,run.stats.power_xp.size()-1)])
		paused = true
		set_physics_process(false)
		hide()
		reward.emit()
		return true
	return false

func caption(pos: Vector2, value: String, tint := Color.WHITE) -> void:
	draw_string(get_theme_default_font(),pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,19,tint)

func _draw() -> void:
	if not run: return
	var center := size/2
	var offset := center-player
	var mint := Color("62f3c6")
	var screen := Rect2(Vector2.ZERO,size)
	if last_grid_size!=size:
		last_grid_size = size
		var cols := ceili(size.x/64)+2
		var rows := ceili(size.y/64)+2
		dots.begin(cols*rows)
		for x in range(-1,cols-1):
			for y in range(-1,rows-1):
				dots.add(Vector2(x,y)*64,2,Color("233b53"))
	draw_set_transform(offset.posmod(64))
	dots.draw(self)
	draw_set_transform(Vector2.ZERO)
	discs.begin(orbs.size()+2*(enemies.size()+encounter.shots.size()))
	for orb in orbs: discs.add(orb.pos+offset,7,mint)
	fields.draw(self,offset)
	for ring in rings: draw_arc(ring.pos+offset,ring.radius*(1-ring.life*2),0,TAU,40,ring.color,4)
	encounter.draw_boss(self)
	for enemy in enemies:
		var pos: Vector2 = enemy.pos+offset
		if not screen.has_point(pos):
			var direction := center.direction_to(pos)
			var extent := size/2-Vector2(20,20)
			var scale_factor := maxf(absf(direction.x)/extent.x,absf(direction.y)/extent.y)
			discs.add(center+direction/scale_factor,5,Color("fc687d"))
			continue
		if enemy.warning>0:
			draw_line(pos,pos+enemy.heading*238,Color("fc6b6177"),enemy.radius*2)
			draw_line(pos,pos+enemy.heading*238,Color("ffd3ae"),2)
		discs.add(pos,enemy.radius,Color.WHITE if enemy.get("flash",0)>0 else enemy.tint)
		if enemy.get("static_time",0)>0: draw_arc(pos,enemy.radius+4,0,TAU,18,Color("8cf5ff"),3,true)
		if enemy.boss: draw_arc(pos,enemy.radius+5,0,TAU,36,Color("ffe9b1"),3)
		if enemy.hp<enemy.data.hp:
			draw_arc(pos,enemy.radius+2,0,TAU*maxf(0,enemy.hp/enemy.data.hp),28,Color.WHITE,3)
		discs.add(pos+pos.direction_to(center)*6,5,Color("52223c"))
	for bolt in encounter.shots:
		discs.add(bolt.pos+offset,8,Color("ff726d"))
		discs.add(bolt.pos+offset,4,Color("ffefcf"))
	discs.draw(self)
	for effect in effects: draw_line(effect.start+offset,effect.end+offset,effect.color,effect.width,true)
	for number in numbers:
		var alpha := clampf(number.life*5,0,1)
		var point: Vector2 = number.pos+offset-Vector2(0,40*(0.52-number.life))
		caption(point+Vector2(1,2),number.label,Color(0,0,0,alpha))
		caption(point,number.label,Color(number.tint,alpha))
	for command in controls.buttons.values():
		if command.drag.length()>14:
			draw_dashed_line(center,center+command.drag.normalized()*270,mint,3,10)
	hero.draw(self,center,64,hit_flash>0)
	if immunity>0: draw_arc(center,20,0,TAU,24,Color("ffffff99"),2,true)
	if hint_time>0: caption(center-Vector2(40,48),skill_hint,Color("ffda87"))
	if shield>0: draw_arc(center,34,0,TAU,48,mint,4,true)
	caption(Vector2(32,42),"체력 %d    기합 %d    Lv.%d    경험치 %d/%d    남은 적 %d" % [run.hp,run.mana,run.power_level,run.xp,next_reward,encounter.total-spawned+enemies.size()])
	bar(Vector2(30,51),143,run.hp/run.stats.max_hp,Color("ff8092"))
	bar(Vector2(180,51),142,run.mana/run.stats.max_mana,Color("74c8ff"))
	var previous := next_reward-int(run.stats.power_xp[mini(run.power_level-1,run.stats.power_xp.size()-1)])
	bar(Vector2(335,51),253,(run.xp-previous)/float(next_reward-previous),mint)
	caption(Vector2(size.x-510,42),"%s   /   %d · %d" % [state.db.labels["stage."+run.stage_id],encounter.phase,encounter.waves.size()],mint)
	if encounter.boss and encounter.boss.hp>0:
		caption(Vector2(center.x-150,90),state.db.labels["enemy."+encounter.boss.data.id],Color("ffce86"))
	caption(Vector2(size.x-110,42),"일시정지")
	for i in run.spells.size():
		var spell := run.spells[i]
		var slot := Vector2(32+168*floori(i/12.0),94+27*(i%12))
		var data := spell.definition
		var tone := Color("92ceff") if spell in active else mint
		var ready := 1.0-spell.remaining/interval(spell)
		bar(slot+Vector2(0,4),116,ready,Color(tone,0.55))
		caption(slot,"%s  ·  %d" % [state.db.labels[data.name_key],spell.level],tone)
	var stick_center := controls.base if controls.finger>=0 else origin()
	draw_circle(stick_center,68,Color("32465d"),false,3)
	draw_circle(stick_center+controls.stick*57,26,Color("547491"))
	draw_circle(dash_pad(),42,Color("203952"))
	draw_arc(dash_pad(),42,0,TAU*(1-dash_wait/run.stats.dash_wait),40,Color("ffcf7c"),3,true)
	caption(dash_pad()+Vector2(-19,5),"회피" if dash_wait<=0 else "%.1f" % dash_wait)
	if not OS.has_feature("mobile"):
		caption(Vector2(36,size.y-28),"WASD 이동    ·    Space 회피    ·    우클릭 / 숫자키로 시전",Color("a1b8cb"))
	for i in active.size():
		var tool := active[i]
		var p := pad(i)
		draw_circle(p,46,Color("203952"))
		draw_arc(p,46,0,TAU,48,mint if tool.charges>0 and run.mana>=cost(tool) else Color.SLATE_GRAY,3)
		var name_text := "%d %s" % [i+1,state.db.labels[tool.definition.name_key]]
		draw_string(get_theme_default_font(),p-Vector2(52,2),name_text,HORIZONTAL_ALIGNMENT_CENTER,104,16,Color.WHITE)
		var detail := "%.1fs" % tool.remaining if tool.charges==0 else "%d MP ×%d" % [cost(tool),tool.charges]
		draw_string(get_theme_default_font(),p+Vector2(-52,20),detail,HORIZONTAL_ALIGNMENT_CENTER,104,15,mint)

	if breaks:
		draw_rect(Rect2(Vector2.ZERO,size),Color("091323e6"))
		caption(center-Vector2(40,40),"일시정지",mint)
		var actions := ["계속하기","산책 종료","효과음 켜짐  M" if state.sfx_enabled else "효과음 꺼짐  M"]
		for n in actions.size():
			var pos := center+Vector2(-150,-5+75*n)
			draw_rect(Rect2(pos,Vector2(300,60)),Color("214659"))
			draw_string(get_theme_default_font(),pos+Vector2(0,37),actions[n],HORIZONTAL_ALIGNMENT_CENTER,300,19,Color.WHITE)

func bar(pos: Vector2, width: int, value: float, color: Color) -> void:
	draw_rect(Rect2(pos,Vector2(width,4)),Color("30445a"))
	draw_rect(Rect2(pos,Vector2(width*clampf(value,0,1),4)),color)
