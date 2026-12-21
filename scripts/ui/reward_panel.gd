extends VBoxContainer
const Glyph = preload("res://scripts/ui/glyph.gd")
const UI = preload("res://scripts/ui/style.gd")
const Rewards = preload("res://scripts/progression/rewards.gd")
const State = preload("res://scripts/models/game_state.gd")
signal closed
var state: State
var rewards: Rewards
var selected := ""
var boost := false

func _ready() -> void:
	rewards = Rewards.new(state.run)
	custom_minimum_size.x = 1040
	add_theme_constant_override("separation",21)
	render()

func offer_card(parent: Node, key: String, tint: Color, heading: String, title: String, body: String, fn: Callable) -> Button:
	var button := UI.button(parent,"",fn,258)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 12
	col.offset_right = -12
	col.add_theme_constant_override("separation",9)
	col.add_child(Glyph.new(key,tint))
	var info := UI.label(col,heading,17,tint)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var name_label := UI.label(col,title,24,Color.WHITE)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var summary := UI.label(col,body,17,UI.MUTED)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_stylebox_override("normal",UI.frame(UI.PANEL,tint.darkened(0.53)))
	return button

func render() -> void:
	UI.clear(self)
	var labels := state.db.labels
	var run := state.run
	UI.label(self,"POWER    /    LV. %02d                 %s" % [run.power_level,"01    주문" if selected=="" else "02    강화"],18,UI.MINT)
	UI.label(self,"어떤 주문을 키울까요?" if selected=="" else labels["tool."+selected]+"의 효과를 고르세요",34)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation",18)
	add_child(cards)
	if selected=="":
		for offer in run.offers:
			var key: String = offer.id
			var data: Dictionary = state.db.index.spells[key]
			var known := run.find_spell(key)
			var level := "신규 습득" if not known else "Lv.%d → %d" % [known.level,known.level+1]
			var col := VBoxContainer.new()
			col.size_flags_horizontal = SIZE_EXPAND_FILL
			cards.add_child(col)
			var category := "수동" if data.category.begins_with("active") else "자동"
			var tint := UI.MINT if known else Color("98caff") if category=="자동" else UI.GOLD
			var body := "%s\n%.2f초   /   기합 %d" % [labels["desc."+key],data.cooldown,data.mana_cost]
			offer_card(col,data.behavior,tint,category+"   ·   "+level,labels[data.name_key],body,choose.bind(key))
			UI.button(col,"이번 런에서 제외",exclude.bind(key)).disabled = run.banish_left<=0
		if run.offers.is_empty(): UI.label(cards,"가능한 주문이 없습니다. 전투로 돌아가세요.")
		UI.label(self,"하나를 고르면 강화 방향을 선택합니다.   ·   제외 %d회 남음" % run.banish_left,18,UI.MUTED)
		var footer := HBoxContainer.new()
		add_child(footer)
		UI.button(footer,"다시 뽑기   %d회" % run.rerolls,reroll,50).disabled = run.rerolls<=0 or run.offers.is_empty()
		UI.button(footer,"건너뛰기",finish,50)
	else:
		for i in run.choices[selected].size():
			var choice: Dictionary = run.choices[selected][i]
			var value := rewards.value_of(choice,boost)
			var display := roundi(value if state.db.index.upgrades[choice.stat].step>=1 else 100*value)
			var body: String = labels["effect."+choice.stat] % display
			offer_card(cards,choice.stat,UI.TIER[choice.tier],labels["rarity."+choice.tier],labels["mod."+choice.stat],body,accept.bind(i))
		UI.label(self,"효과를 누르면 바로 적용됩니다.   ·   증폭은 확정할 때 한 번 사용합니다.",18,UI.MUTED)
		var footer := HBoxContainer.new()
		add_child(footer)
		UI.button(footer,"주문 선택으로",choose.bind(""),50)
		var text := "증폭 취소" if boost else "이번 효과 증폭   ×1.5    /    %d회" % run.enchant_left
		UI.button(footer,text,toggle_boost,50).disabled = run.enchant_left<=0

func choose(key: String) -> void:
	selected = key
	boost = false
	render()

func accept(i: int) -> void:
	if rewards.take(selected,i,boost): finish()

func toggle_boost() -> void:
	boost = not boost
	render()

func exclude(key: String) -> void:
	rewards.banish(key)
	render()

func reroll() -> void:
	rewards.reroll()
	render()

func finish() -> void:
	closed.emit()
