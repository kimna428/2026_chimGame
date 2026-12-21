extends RefCounted
# 가방은 보유 장비의 위치만 다룬다. 주문 목록과는 독립이다.
const DB = preload("res://scripts/services/data_db.gd")
const WIDTH := 6
const HEIGHT := 4
var db: DB
var items: Array
var size: Vector2i
var cells := {}
var links := {}
var recipes: Array[Dictionary] = []
var bonuses := {}

static func piece(key: String) -> Dictionary:
	return {"id":key,"x":-1,"y":-1,"turn":0}

func _init(source: DB, profile: Dictionary) -> void:
	db = source
	items = profile.gear.duplicate(true)
	size = Vector2i(4+mini(2,profile.clears.size()),3+int(profile.clears.size()>=2))
	rebuild()

func footprint(i: int, turns: int) -> Array[Vector2i]:
	var shape: Array[Vector2i] = []
	var origin := Vector2i.ZERO
	for p in db.index.equipment[items[i].id].shape:
		var point := Vector2i(int(p[0]),int(p[1]))
		for t in turns: point = Vector2i(-point.y,point.x)
		shape.append(point)
		origin = origin.min(point)
	for n in shape.size(): shape[n] -= origin
	return shape

func anchor(i: int) -> Vector2i:
	return Vector2i(int(items[i].x),int(items[i].y))

func fits(i: int, pos: Vector2i, turns: int) -> bool:
	if pos.x<0 or pos.y<0: return false
	for offset in footprint(i,turns):
		var point := pos+offset
		if point.x>=size.x or point.y>=size.y or cells.get(point,i)!=i: return false
	return true

func place(i: int, pos: Vector2i, turns: int) -> bool:
	if i<0 or i>=items.size() or not fits(i,pos,turns): return false
	items[i].merge({"x":pos.x,"y":pos.y,"turn":turns%4},true)
	return rebuild()

func store_item(i: int) -> void:
	items[i].x = -1
	items[i].y = -1
	rebuild()

func rebuild() -> bool:
	cells.clear()
	links.clear()
	recipes.clear()
	bonuses.clear()
	for i in items.size():
		var point := anchor(i)
		if point==Vector2i(-1,-1): continue
		var turns := int(items[i].turn)
		if not fits(i,point,turns): return false
		for offset in footprint(i,turns): cells[point+offset] = i
	var pairs := {}
	for point in cells:
		for direction in [Vector2i.RIGHT,Vector2i.DOWN]:
			var neighbor: Vector2i = point+direction
			if neighbor not in cells: continue
			var a: int = cells[point]
			var b: int = cells[neighbor]
			var pair := Vector2i(mini(a,b),maxi(a,b))
			if a==b or pair in pairs: continue
			pairs[pair] = true
			var first: Dictionary = db.index.equipment[items[a].id]
			var second: Dictionary = db.index.equipment[items[b].id]
			if first.link==second.group: links[a] = true
			if second.link==first.group: links[b] = true
			for recipe in db.index.recipes.values():
				if [first.id,second.id]==recipe.inputs or [second.id,first.id]==recipe.inputs:
					recipes.append({"pair":pair,"recipe":recipe})
	for i in items.size():
		if items[i].x<0: continue
		var data: Dictionary = db.index.equipment[items[i].id]
		bonuses[data.stat] = bonuses.get(data.stat,0.0)+data.amount*(1.5 if i in links else 1.0)
	return true

func craft(index: int, work: Dictionary) -> String:
	if index<0 or index>=recipes.size(): return ""
	var choice := recipes[index]
	var recipe: Dictionary = choice.recipe
	if work.get(recipe.id,0)<recipe.required: return ""
	var pair: Vector2i = choice.pair
	items.remove_at(pair.y)
	items[pair.x] = piece(recipe.result)
	work[recipe.id] -= int(recipe.required)
	rebuild()
	return recipe.result
