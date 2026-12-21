extends Control
const Bag = preload("res://scripts/inventory/bag.gd")
const UI = preload("res://scripts/ui/style.gd")
const CELL := 83
signal changed(message: String)
var bag: Bag
var selected := -1
var turns := 0
var moving := false
var pointer := -2
var offset := Vector2i.ZERO
var cursor := Vector2i(-1,-1)
var start := Vector2.ZERO

func _ready() -> void:
	custom_minimum_size = Vector2(CELL*Bag.WIDTH,CELL*Bag.HEIGHT)
	mouse_exited.connect(func(): cursor=Vector2i(-1,-1); queue_redraw())

func pick(i: int) -> void:
	selected = i
	turns = 0 if i<0 else int(bag.items[i].turn)
	offset = Vector2i.ZERO
	changed.emit("")
	queue_redraw()

func rotate_piece() -> void:
	if selected<0: return
	turns = (turns+1)%4
	offset = Vector2i.ZERO
	var pos := bag.anchor(selected)
	if pos.x>=0 and not bag.place(selected,pos,turns):
		changed.emit("현재 위치에서는 회전할 수 없습니다. 빈 곳을 누르세요.")
	else:
		changed.emit("")
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var touch := event is InputEventScreenTouch or event is InputEventScreenDrag
	if not touch and not event is InputEventMouse: return
	if not touch and event.device==InputEvent.DEVICE_ID_EMULATION: return
	var finger: int = event.index if touch else -1
	if pointer!=-2 and pointer!=finger: return
	cursor = Vector2i((event.position/CELL).floor())
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if not touch and event.button_index!=MOUSE_BUTTON_LEFT: return
		if event.pressed:
			pointer = finger
			start = event.position
			moving = bag.cells.has(cursor)
			if moving:
				pick(bag.cells[cursor])
				offset = cursor-bag.anchor(selected)
		elif pointer==finger:
			if selected>=0 and (not moving or start.distance_to(event.position)>7):
				if bag.place(selected,cursor-offset,turns): changed.emit("장착했습니다.")
				else: changed.emit("장비가 겹치거나 열린 칸을 벗어났습니다.")
			offset = Vector2i.ZERO
			pointer = -2
			moving = false
	queue_redraw()
	accept_event()

func _draw() -> void:
	for y in Bag.HEIGHT:
		for x in Bag.WIDTH:
			var point := Vector2i(x,y)
			var rect := Rect2(Vector2(point)*CELL+Vector2(2,2),Vector2.ONE*(CELL-4))
			var locked := x>=bag.size.x or y>=bag.size.y
			draw_rect(rect,Color("101f2e") if locked else Color("1c3349"))
			if locked:
				draw_string(get_theme_default_font(),rect.position+Vector2(30,45),"×",HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("39516a"))
			if point not in bag.cells: continue
			var i: int = bag.cells[point]
			var key: String = bag.items[i].id
			var hot := i==selected
			var tint := UI.GOLD if bag.db.index.equipment[key].group=="sun" else Color("8ac8fd")
			draw_rect(rect,tint.darkened(0.62))
			for dir in [Vector2i.RIGHT,Vector2i.DOWN]:
				if bag.cells.get(point+dir,-1)==i:
					draw_line(rect.get_center(),rect.get_center()+Vector2(dir)*CELL,tint.darkened(0.62),11)
			draw_rect(rect,Color.WHITE if hot else tint,false,3 if hot else 1)
			var name_text: String = bag.db.labels["gear."+key]
			draw_string(get_theme_default_font(),rect.position+Vector2(0,42),name_text,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,15,tint)
			if i in bag.links:
				draw_string(get_theme_default_font(),rect.position+Vector2(0,65),"×1.5",HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,14,UI.MINT)
	if selected>=0 and cursor.x>=0 and (moving or cursor not in bag.cells):
		var color := UI.MINT if bag.fits(selected,cursor-offset,turns) else Color("ff7786")
		for p in bag.footprint(selected,turns):
			var point: Vector2i = cursor-offset+p
			if point.x>=0 and point.y>=0 and point.x<Bag.WIDTH and point.y<Bag.HEIGHT:
				draw_rect(Rect2(Vector2(point)*CELL+Vector2(5,5),Vector2.ONE*(CELL-10)),color,false,4)
