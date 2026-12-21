extends RefCounted
# 동일한 원을 여러 번 그릴 때 정점 생성과 그리기 명령을 반복하지 않는다.
var batch := MultiMesh.new()
var texture := GradientTexture2D.new()
var used := 0

func _init() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	batch.transform_format = MultiMesh.TRANSFORM_2D
	batch.use_colors = true
	batch.mesh = quad
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0,0.96,1.0])
	gradient.colors = PackedColorArray([Color.WHITE,Color.WHITE,Color(1,1,1,0)])
	texture.width = 96
	texture.height = 96
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5,0.5)
	texture.fill_to = Vector2(1,0.5)

func begin(capacity: int) -> void:
	used = 0
	if batch.instance_count<capacity:
		batch.visible_instance_count = -1
		batch.instance_count = maxi(64,nearest_po2(capacity))

func add(pos: Vector2, radius: float, tint: Color) -> void:
	batch.set_instance_transform_2d(used,Transform2D(Vector2(radius,0),Vector2(0,radius),pos))
	batch.set_instance_color(used,tint)
	used += 1

func draw(canvas: CanvasItem) -> void:
	batch.visible_instance_count = used
	if used: canvas.draw_multimesh(batch,texture)
