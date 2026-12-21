extends RefCounted
# 수명이 있는 공격만 관리한다. 공격 생성 시점의 피해량을 보관한다.
var items: Array[Dictionary] = []
var echo_chance := 0.0

func add(kind: String, pos: Vector2, direction: Vector2, power: float, lifetime: float, radius: float) -> void:
	items.append({"echo":echo_chance,"kind":kind,"pos":pos,"direction":direction,"power":power,"life":lifetime,
		"age":0.0,"radius":radius,"next":0.0,"returning":false,"hits":[]})

func tick(stage, dt: float) -> void:
	for i in range(items.size()-1,-1,-1):
		var item := items[i]
		stage.echo_chance = item.echo
		item.age += dt
		var expired: bool = item.age>=item.life
		match item.kind:
			"trap","mine":
				if item.kind=="trap":
					for enemy in stage.enemies:
						if item.pos.distance_squared_to(enemy.pos)<42*42:
							expired = true
							break
				if expired: stage.burst(item.pos,item.radius,item.power,Color("ffbf6e"))
			"orbit","fan":
				item.pos = stage.player
				if item.kind=="orbit": item.direction = Vector2.from_angle(item.age*6.8)
				if item.age>=item.next:
					item.next += 0.08 if item.kind=="orbit" else 0.24
					for enemy in stage.enemies:
						var offset: Vector2 = enemy.pos-item.pos
						if item.kind=="orbit":
							var blade := Geometry2D.get_closest_point_to_segment(offset,Vector2.ZERO,item.direction*item.radius)
							if offset.distance_to(blade)<20+enemy.radius:
								stage.hit(enemy,item.power)
						elif offset.length_squared()<=item.radius*item.radius and item.direction.dot(offset.normalized())>=0.7:
							stage.hit(enemy,item.power)
			"tide","blade","loom":
				area_tick(stage,item)
			"returning","comet","bolt":
				expired = projectile(stage,item,dt,expired)
		if expired: items.remove_at(i)

func area_tick(stage, item: Dictionary) -> void:
	var progress: float = item.age/item.life
	if item.kind=="tide":
		item.pos = stage.player+Vector2.from_angle(item.phase+item.age*4.7)*(64+235*progress*progress)
	if item.kind=="blade":
		item.radius = 80+progress*135
	for enemy in stage.enemies:
		if enemy.hp<=0 or enemy in item.hits: continue
		var diff: Vector2 = enemy.pos-item.pos
		var touched := false
		match item.kind:
			"blade":
				touched = diff.length()<=item.radius and (diff.length()<30 or item.direction.dot(diff.normalized())>0.05)
			"loom":
				var closest := Geometry2D.get_closest_point_to_segment(enemy.pos,item.pos,stage.player)
				touched = closest.distance_to(enemy.pos)<item.radius+enemy.radius
			"tide": touched = diff.length()<item.radius+enemy.radius
		if touched:
			item.hits.append(enemy)
			stage.hit(enemy,item.power)

func projectile(stage, item: Dictionary, dt: float, expired: bool) -> bool:
	if item.kind=="returning" and item.age>0.48:
		if not item.returning:
			item.returning = true
			item.hits.clear()
		item.direction = item.pos.direction_to(stage.player)
		if item.pos.distance_to(stage.player)<12: return true
	if item.kind=="bolt" and item.target.hp>0:
		item.direction = item.direction.lerp(item.pos.direction_to(item.target.pos),0.18).normalized()
	var start: Vector2 = item.pos
	item.pos += item.direction*dt*(940 if item.returning else 750)
	for enemy in stage.enemies:
		if enemy.hp<=0: continue
		var point := Geometry2D.get_closest_point_to_segment(enemy.pos,start,item.pos)
		if point.distance_to(enemy.pos)>12+enemy.radius: continue
		if item.kind=="comet":
			expired = true
			break
		if enemy in item.hits: continue
		stage.hit(enemy,item.power)
		if item.kind=="bolt": return true
		item.hits.append(enemy)
		if item.returning and enemy.get("static_time",0)>0:
			enemy.static_time = 0.0
			stage.popup(enemy.pos-Vector2(20,62),"방전!",Color("78eaff"))
			stage.cue("shock")
			stage.burst(enemy.pos,112,item.power*0.72,Color("90ecff"))
	if expired and item.kind=="comet":
		stage.burst(item.pos,item.radius,item.power,Color("ff925a"))
	return expired

func draw(stage: Control, offset: Vector2) -> void:
	for item in items:
		var p: Vector2 = item.pos+offset
		var r: float = item.radius
		var dir: Vector2 = item.direction
		match item.kind:
			"trap","mine":
				stage.draw_circle(p,12,Color("ffc557"))
				stage.draw_arc(p,r,0,TAU*item.age/item.life,40,Color("ffae67"),3)
			"fan":
				var points := PackedVector2Array([p])
				for i in 17: points.append(p+dir.rotated(i*0.1-0.8)*r)
				stage.draw_colored_polygon(points,Color("ffad454d"))
				stage.draw_arc(p,r,dir.angle()-0.8,dir.angle()+0.8,24,Color("ffb476"),4)
			"orbit":
				stage.draw_arc(p,r,dir.angle()-1.3,dir.angle(),28,Color("98caff"),7)
				stage.draw_line(p,p+dir*r,Color("98caff"),6)
				stage.draw_circle(p+dir*r,15,Color.WHITE)
			"blade":
				stage.draw_arc(p,r,dir.angle()-1.52,dir.angle()+1.52,30,Color("99e4ff"),8,true)
			"loom":
				stage.draw_line(p,stage.player+offset,Color("b3a3ff"),5,true)
				stage.draw_circle(p,8,Color.WHITE)
			"tide":
				stage.draw_circle(p,r,Color("44e7cc77"))
				stage.draw_arc(p,r,0,TAU,16,Color("b1fff2"),3,true)
			"returning":
				var angle: float = item.age*19
				stage.draw_line(p-dir*40,p,Color("a89cfc77"),8,true)
				stage.draw_arc(p,17,angle,angle+3.9,20,Color("c0adff"),8,true)
				stage.draw_arc(p,21,angle,angle+3.9,20,Color.WHITE,2,true)
			"comet","bolt":
				var color := Color("ff9157") if item.kind=="comet" else Color("83f4ff")
				stage.draw_line(p-dir*36,p,color,7)
				stage.draw_circle(p,12,color)
