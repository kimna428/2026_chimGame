extends Control
# 카드 위에서 공격 범위와 강화 방향을 간단한 선으로 그린다.
const SHAPES := {
	"chain":[-2,-20,-15,3,0,3,-4,20,15,-5,1,-5,7,-20,-2,-20],
	"blade":[-12,11,5,-12,18,-18,12,-4,-12,11,-16,17],
	"blink":[-17,-13,-4,0,-17,13],
	"beam":[-18,12,18,-12],
	"thrust":[-17,15,11,-12,9,-3,17,-17,3,-10,11,-12],
	"ward":[0,-18,16,-12,13,6,0,18,-13,6,-16,-12,0,-18],
	"loom":[-15,9,-6,-13,13,10,17,-8],
	"trap":[-16,-7,-9,6,0,-6,8,6,16,-7,13,11,-13,11,-16,-7],
	"ambush":[-8,-17,0,-5,8,-17,13,2,0,16,-13,2,-8,-17],
	"fan":[-15,0,11,-16,16,0,11,16,-15,0],
	"power":[-6,15,-1,0,-12,0,0,-17,12,0,4,0,8,15,-6,15],
	"focus":[-13,-16,13,-16,-9,15,9,15,-13,-16],
	"renew":[-5,-15,5,-15,5,-5,15,-5,15,5,5,5,5,15,-5,15,-5,5,-15,5,-15,-5,-5,-5,-5,-15]
}
var symbol: String
var ink: Color

func _init(key: String, tint: Color) -> void:
	symbol = key
	ink = tint
	custom_minimum_size = Vector2(60,58)
	mouse_filter = MOUSE_FILTER_IGNORE

func _draw() -> void:
	draw_set_transform(size/2)
	draw_circle(Vector2.ZERO,27,Color(ink,0.09))
	draw_arc(Vector2.ZERO,27,0,TAU,40,Color(ink,0.35),1,true)
	var key: String = {"surge":"chain","tempo":"blink"}.get(symbol,symbol)
	if key in SHAPES:
		var path: Array = SHAPES[key]
		var line := PackedVector2Array()
		for i in range(0,path.size(),2): line.append(Vector2(path[i],path[i+1]))
		draw_polyline(line,ink,3,true)
		if key=="blink":
			draw_set_transform(size/2+Vector2(14,0))
			draw_polyline(line,ink,3,true)
		if key=="beam":
			for signum in [-1,1]:
				var shift: Vector2 = Vector2(3,5)*signum
				draw_line(line[0]+shift,line[1]+shift,ink,1.5,true)
	elif key=="returning":
		draw_arc(Vector2.ZERO,16,-2.65,1.7,28,ink,5,true)
		draw_arc(Vector2.ZERO,10,-2.45,0.8,24,ink,1.5,true)
	elif key in ["bolt","comet"]:
		draw_circle(Vector2(7,-6),10,ink,false,3,true)
		for x in [-1,0,1]: draw_line(Vector2(-3,1)+Vector2(5,5)*x,Vector2(-13,11)+Vector2(5,5)*x,ink,2,true)
	elif key in ["fork","echo"]:
		for i in [-1,0,1]:
			var pos := Vector2(14*i,-13+abs(i)*10)
			draw_line(Vector2(0,16),pos,ink,2,true)
			draw_circle(pos,4,ink)
	elif key in ["orbit","tide","gust"]:
		draw_arc(Vector2.ZERO,14,0,TAU,32,ink,2,true)
		for i in 3: draw_circle(Vector2.from_angle(i*TAU/3)*14,5,ink)
	else:
		draw_circle(Vector2.ZERO,10,ink,false,2,true)
		for i in 8:
			var d := Vector2.from_angle(i*TAU/8)
			draw_line(d*13,d*19,ink,2,true)
