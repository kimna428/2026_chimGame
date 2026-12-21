extends RefCounted

const MINT := Color("65edc4")
const GOLD := Color("ffcf7c")
const MUTED := Color("adc2da")
const PANEL := Color("152b41")
const INK := Color("0b1524")
const TIER := {"common":Color("bcd6ea"),"rare":Color("63d9ff"),"epic":Color("daa4ff"),"legendary":GOLD,"mythic":Color("ff91ab")}

static func frame(fill: Color, edge: Color, radius := 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

static func theme() -> Theme:
	var skin := Theme.new()
	var font_path := "res://assets/ui/GowunDodum-Regular.ttf"
	if ResourceLoader.exists(font_path): skin.default_font = load(font_path)
	skin.default_font_size = 17
	skin.set_stylebox("normal","Button",frame(PANEL,Color("36546d")))
	skin.set_stylebox("hover","Button",frame(Color("22435a"),MINT))
	skin.set_stylebox("pressed","Button",frame(Color("205055"),MINT))
	skin.set_stylebox("disabled","Button",frame(INK,Color("273e55")))
	skin.set_stylebox("focus","Button",StyleBoxEmpty.new())
	skin.set_color("font_disabled_color","Button",Color("8093aa"))
	skin.set_color("font_color","Button",Color("ecf5ff"))
	skin.set_constant("separation","VBoxContainer",10)
	skin.set_constant("separation","HBoxContainer",10)
	return skin

static func label(parent: Node, text: String, font_size := 18, color := Color.WHITE) -> Label:
	var item := Label.new()
	item.text = text
	item.add_theme_font_size_override("font_size",font_size)
	item.modulate = color
	parent.add_child(item)
	return item

static func button(parent: Node, text: String, fn: Callable, height := 46) -> Button:
	var item := Button.new()
	item.text = text
	item.custom_minimum_size.y = height
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.pressed.connect(fn)
	parent.add_child(item)
	return item

static func clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
