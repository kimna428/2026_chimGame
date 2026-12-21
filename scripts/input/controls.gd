extends RefCounted

var heading := Vector2.RIGHT
var stick := Vector2.ZERO
var base := Vector2.ZERO
var finger := -1
var buttons := {}
var buffered := {}
var held := {}
var dash_queued := false
var velocity := Vector2.ZERO

func movement(delta: float) -> Vector2:
	var axis := stick
	if finger<0:
		var right := int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
		var left := int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var down := int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
		var up := int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
		axis = Vector2(right-left,down-up).limit_length()
	if axis.length_squared()<0.004:
		velocity = Vector2.ZERO
		return velocity
	heading = axis.normalized()
	if velocity.dot(axis)<0: velocity = Vector2.ZERO
	velocity = velocity.move_toward(axis,delta*28)
	return velocity

func pc(event: InputEvent, stage) -> void:
	var slot := -1
	var binding := 0
	if event is InputEventKey and not event.echo:
		if event.pressed and event.keycode in [KEY_SPACE,KEY_SHIFT]: dash_queued = true
		if event.keycode>=KEY_1 and event.keycode<=KEY_6:
			slot = event.keycode-KEY_1
			binding = event.keycode
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			slot = 0
			binding = -1
		elif event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			if stage.dash_pad().distance_to(event.position)<44: dash_queued = true
			for i in stage.active.size():
				if stage.pad(i).distance_to(event.position)<46:
					stage.request(i,Vector2.ZERO)
					return
	if slot<0: return
	if not event.pressed:
		held.erase(binding)
	elif slot<stage.active.size():
		held[binding] = slot
		stage.request(slot,(stage.get_local_mouse_position()-stage.size/2).normalized())

func repeat_cast(stage) -> void:
	for slot in held.values():
		var spell = stage.active[slot]
		if spell.charges>0 and stage.run.mana>=stage.cost(spell):
			stage.request(slot,(stage.get_local_mouse_position()-stage.size/2).normalized())

func touch(event: InputEvent, stage) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.distance_to(stage.dash_pad())<52:
				dash_queued = true
			elif finger<0 and event.position.x<stage.size.x*0.5:
				finger = event.index
				base = stage.origin() if event.position.distance_to(stage.origin())<95 else event.position
			else:
				for i in stage.active.size():
					if event.position.distance_to(stage.pad(i))<52:
						buttons[event.index] = {"index":i,"start":event.position,"drag":Vector2.ZERO}
						break
		else:
			if event.index==finger:
				finger = -1
				stick = Vector2.ZERO
			if buttons.has(event.index):
				var command: Dictionary = buttons[event.index]
				var drag: Vector2 = event.position-command.start
				if not event.canceled:
					stage.request(command.index,drag.normalized() if drag.length()>14 else Vector2.ZERO)
				buttons.erase(event.index)
	elif buttons.has(event.index):
		buttons[event.index].drag = event.position-buttons[event.index].start
	if event.index==finger:
		var offset: Vector2 = event.position-base
		if offset.length()>70:
			base = event.position-offset.limit_length(70)
		stick = offset.normalized()*clampf((offset.length()-6)/50,0,1)

func buffer(slot: int, aim: Vector2) -> void:
	buffered = {"slot":slot,"aim":aim,"ttl":0.18}
