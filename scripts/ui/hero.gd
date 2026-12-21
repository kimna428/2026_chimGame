extends RefCounted

const PATH := "res://assets/characters/blue.svg"
var texture: Texture2D
var facing := 1
var stride := 0.0
var elapsed := 0.0
var lift := 0.0
var lean := 0.0

func _init() -> void:
	if ResourceLoader.exists(PATH): texture = load(PATH)

func advance(motion: Vector2, delta: float) -> void:
	elapsed += delta
	if absf(motion.x)>0.1: facing = 1 if motion.x>0 else -1
	stride += motion.length()*delta*13
	lift = absf(sin(stride))*motion.length()
	lean = lerpf(lean,motion.x*0.12,1-exp(-20*delta))

func draw(canvas: CanvasItem, center: Vector2, height: float, flash := false) -> void:
	var scale := height/530.0
	canvas.draw_set_transform(center+Vector2(0,height*0.44),0,Vector2(1,0.27))
	canvas.draw_circle(Vector2.ZERO,height*(0.29-lift*0.035),Color("050c178f"))
	var rise := height*(0.062*lift+0.01*sin(elapsed*3))
	canvas.draw_set_transform(center-Vector2(0,rise),lean+sin(stride)*lift*0.08,Vector2(scale*facing,scale))
	if texture:
		canvas.draw_texture(texture,Vector2(-225,-265),Color("ff9caa") if flash else Color.WHITE)
	else:
		canvas.draw_circle(Vector2.ZERO,195,Color.WHITE)
		for side in [-1,1]: canvas.draw_circle(Vector2(side*62,-18),26,Color.BLACK)
	canvas.draw_set_transform(Vector2.ZERO)
