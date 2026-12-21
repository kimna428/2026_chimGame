extends VBoxContainer
const Bag = preload("res://scripts/inventory/bag.gd")
const Grid = preload("res://scripts/inventory/grid.gd")
const UI = preload("res://scripts/ui/style.gd")
const License = preload("res://scripts/progression/license.gd")

signal closed
var license_data: License
var bag: Bag
var grid := Grid.new()
var work: Dictionary
var crafted: Array[String] = []
var detail: Label
var hint: Label
var stash := VBoxContainer.new()
var recipe_menu := OptionButton.new()
var recipe_list: Array[Dictionary] = []
var craft_button: Button
var checking := false
var page := 0

func _ready() -> void:
	var state := license_data.state
	bag = Bag.new(state.db,state.profile)
	work = state.profile.work.duplicate()
	grid.bag = bag
	grid.changed.connect(refresh)
	var top := HBoxContainer.new()
	add_child(top)
	UI.label(top,"장비 공방",30).size_flags_horizontal = SIZE_EXPAND_FILL
	UI.label(top,"서로 다른 색을 맞대면 효과 1.5배   ·   첫 클리어로 공간 확장",17,UI.MINT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",28)
	add_child(row)
	var left := VBoxContainer.new()
	row.add_child(left)
	left.add_child(grid)
	var actions := HBoxContainer.new()
	left.add_child(actions)
	UI.button(actions,"회전   R",grid.rotate_piece)
	UI.button(actions,"보관함으로",unequip)
	detail = UI.label(left,"",17,UI.GOLD)
	var right := VBoxContainer.new()
	row.add_child(right)
	right.custom_minimum_size.x = 485
	UI.label(right,"보관함   /   장비 선택 후 왼쪽 칸에 놓기",19)
	right.add_child(stash)
	stash.custom_minimum_size.y = 290
	right.add_child(recipe_menu)
	recipe_menu.fit_to_longest_item = false
	recipe_menu.custom_minimum_size.y = 45
	recipe_menu.item_selected.connect(show_recipe)
	craft_button = UI.button(right,"재료 조합",craft)
	hint = UI.label(self,"",17,UI.MUTED)
	var footer := HBoxContainer.new()
	add_child(footer)
	UI.button(footer,"취소",func(): closed.emit(),51)
	UI.button(footer,"장비 저장",save,51).add_theme_color_override("font_color",UI.MINT)
	refresh("")

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_R: grid.rotate_piece()

func gear_name(id: String) -> String:
	return bag.db.labels["gear."+id]

func describe(i: int) -> String:
	var data: Dictionary = bag.db.index.equipment[bag.items[i].id]
	var stat_name := ""
	for node in bag.db.index.nodes.values():
		if node.stat==data.stat: stat_name = bag.db.labels["node."+node.id]
	var amount: float = data.amount*(1.5 if i in bag.links else 1.0)
	var value := str(snappedf(amount,0.01))
	if data.stat in ["haste","crit_chance","defense","xp_gain","cooldown_reduction","crit_multiplier"]: value = str(snappedf(amount*100,0.1))+"%"
	return "%s   %s +%s" % [gear_name(data.id),stat_name,value]

func refresh(message: String) -> void:
	detail.text = "장비를 탭하거나 끌어서 이동하세요."
	if grid.selected>=0:
		var points := bag.footprint(grid.selected,grid.turns)
		var glyph := ""
		for y in 4:
			var row := ""
			for x in 4:
				if Vector2i(x,y) in points: row+="■"
				else: row+="·"
			if "■" in row: glyph+=row+"  "
		detail.text = describe(grid.selected)+"    "+glyph
	hint.text = message if message else "조합 재료를 붙여 출격하면 모은 경험치가 제작에 쌓입니다. 확정 전까지 취소할 수 있습니다."
	render_stash()
	recipe_menu.clear()
	recipe_list.clear()
	for data in bag.recipes: recipe_list.append(data.recipe)
	for recipe in bag.db.index.recipes.values():
		if recipe not in recipe_list: recipe_list.append(recipe)
	for i in recipe_list.size():
		var recipe := recipe_list[i]
		var ready := "연결" if i<bag.recipes.size() else "도안"
		recipe_menu.add_item("%s   /   %s + %s → %s   %d/%d" % [ready,gear_name(recipe.inputs[0]),gear_name(recipe.inputs[1]),gear_name(recipe.result),work.get(recipe.id,0),recipe.required])
	show_recipe(0)
	if message: hint.text = message
	grid.queue_redraw()

func render_stash() -> void:
	UI.clear(stash)
	var indices: Array[int] = []
	for i in bag.items.size():
		if bag.items[i].x==-1: indices.append(i)
	page = clampi(page,0,maxi(0,ceili(indices.size()/5.0)-1))
	for n in range(page*5,mini(indices.size(),page*5+5)):
		var i := indices[n]
		var data: Dictionary = bag.db.index.equipment[bag.items[i].id]
		var button := UI.button(stash,"%s    ·    %d칸" % [describe(i),data.shape.size()],grid.pick.bind(i),40)
		button.add_theme_color_override("font_color",UI.GOLD if data.group=="sun" else Color("8ac8fd"))
		if i==grid.selected: button.add_theme_stylebox_override("normal",UI.frame(Color("215466"),UI.MINT))
	if indices.is_empty(): UI.label(stash,"장비가 모두 장착되었습니다.",17,UI.MUTED)
	if indices.size()>5:
		var pager := HBoxContainer.new()
		stash.add_child(pager)
		UI.button(pager,"이전",turn.bind(-1),38).disabled = page==0
		UI.label(pager,"%d / %d" % [page+1,ceili(indices.size()/5.0)])
		UI.button(pager,"다음",turn.bind(1),38).disabled = (page+1)*5>=indices.size()

func turn(delta: int) -> void:
	page += delta
	render_stash()

func unequip() -> void:
	if grid.selected<0: return
	bag.store_item(grid.selected)
	grid.pick(-1)

func show_recipe(i: int) -> void:
	checking = false
	craft_button.text = "재료 조합"
	craft_button.disabled = true
	if i<0 or i>=recipe_list.size(): return
	var recipe := recipe_list[i]
	if i<bag.recipes.size():
		craft_button.disabled = work.get(recipe.id,0)<recipe.required
		hint.text = "연결된 재료로 전투에 나가면 모은 경험치가 제작에 쌓입니다." if craft_button.disabled else "조합 시 재료 두 개를 소비합니다. 장비 저장 전까지 취소할 수 있습니다."
	else:
		hint.text = "%s 제작   ·   %s + %s 두 장비를 붙여 놓고 경험치를 %d만큼 모으세요." % [gear_name(recipe.result),gear_name(recipe.inputs[0]),gear_name(recipe.inputs[1]),recipe.required]

func craft() -> void:
	if craft_button.disabled: return
	if not checking:
		craft_button.text = "두 재료 소비 확인"
		checking = true
		return
	var id := bag.craft(recipe_menu.selected,work)
	if not id.is_empty():
		crafted.append(id)
		grid.pick(-1)
		hint.text = gear_name(id)+" 제작 완료 · 장비 저장을 눌러 확정하세요."

func save() -> void:
	if license_data.store_pack(bag.items,work,crafted): closed.emit()
	else: hint.text = "저장할 수 없습니다. 변경 사항을 확인한 뒤 다시 시도하세요."
