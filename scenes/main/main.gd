extends ColorRect
const DB = preload("res://scripts/services/data_db.gd")
const Save = preload("res://scripts/services/save_manager.gd")
const State = preload("res://scripts/models/game_state.gd")
const License = preload("res://scripts/progression/license.gd")
const UI = preload("res://scripts/ui/style.gd")
const Stage = preload("res://scenes/stage/stage.gd")
const TreePanel = preload("res://scripts/ui/tree.gd")
const Equipment = preload("res://scripts/inventory/editor.gd")
const Rewards = preload("res://scripts/ui/reward_panel.gd")
var db := DB.new()
var saves := Save.new(db)
var state: State
var license_data: License
var stage_id := "yard"
var starter := ""
var stage: Stage
var panel: Control
@onready var box: VBoxContainer = $Center/Content

class Portrait extends Control:
	var hero := preload("res://scripts/ui/hero.gd").new()
	func _process(delta: float) -> void:
		hero.advance(Vector2.ZERO,delta)
		queue_redraw()

	func _draw() -> void:
		var center := size/2
		for radius in [115,150]:
			draw_arc(center,radius,0,TAU,96,Color("335470"),2,true)
		for i in 9:
			var p := center+Vector2.from_angle(i*TAU/9+hero.elapsed*0.12)*(115 if i%2==0 else 150)
			draw_circle(p,4,Color("79d0ec"))
			if i%3==0:
				draw_line(p-Vector2(0,11),p+Vector2(0,11),Color("ffcf7c"),3,true)
				draw_line(p-Vector2(8,0),p+Vector2(8,0),Color("ffcf7c"),3,true)
		hero.draw(self,center,174)

func _ready() -> void:
	theme = UI.theme()
	var issue := db.load_all()
	if issue:
		UI.label(box,issue,20)
		return
	var profile := saves.restore()
	if profile.is_empty():
		UI.label(box,saves.status,22)
		return
	state = State.new(db,profile)
	license_data = License.new(state,saves)
	starter = db.balance.starter
	hub()

func hub() -> void:
	UI.clear(box)
	box.show()
	var row := HBoxContainer.new()
	box.add_child(row)
	row.add_theme_constant_override("separation",90)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 380
	row.add_child(left)
	var title := UI.label(left,db.labels["ui.title"],52,UI.MINT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var portrait := Portrait.new()
	portrait.custom_minimum_size.y = 342
	left.add_child(portrait)
	var stats := UI.label(left,"별자리 Lv.%d    ·    %d XP    ·    %d P" % [state.profile.license_level,state.profile.total_xp,license_data.free_points()],20)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 460
	row.add_child(right)
	UI.label(right,"목적지",18,UI.MUTED)
	var destinations := OptionButton.new()
	destinations.custom_minimum_size.y = 48
	for key in db.index.stages:
		destinations.add_item(db.labels["stage."+key]+("     ✓" if key in state.profile.clears else ""))
	destinations.select(db.index.stages.keys().find(stage_id))
	destinations.item_selected.connect(func(i: int): stage_id = db.index.stages.keys()[i])
	right.add_child(destinations)
	UI.label(right,"첫 주문",18,UI.MUTED)
	var spells := OptionButton.new()
	spells.custom_minimum_size.y = 48
	right.add_child(spells)
	for id in db.balance.starters: spells.add_item(db.labels["tool."+id])
	spells.select(db.balance.starters.find(starter))
	var desc := UI.label(right,db.labels["desc."+starter],17,UI.MUTED)
	spells.item_selected.connect(func(i: int):
		starter = db.balance.starters[i]
		desc.text = db.labels["desc."+starter]
	)
	var play := UI.button(right,db.labels["ui.play"],play_run.bind(false),62)
	play.name = "Play"
	play.add_theme_font_size_override("font_size",23)
	play.add_theme_stylebox_override("normal",UI.frame(Color("194945"),UI.MINT))
	var actions := HBoxContainer.new()
	right.add_child(actions)
	UI.button(actions,db.labels["ui.pack"],open_pack,52)
	UI.button(actions,db.labels["ui.tree"],open_tree,52)
	UI.button(right,db.labels["ui.lab"],play_run.bind(true),48).name = "Practice"
	if license_data.dirty: UI.button(right,"저장 재시도",retry)
	else: UI.label(right,saves.status,16,UI.MUTED)

func retry() -> void:
	license_data.flush()
	hub()

func open_tree() -> void:
	var tree := TreePanel.new()
	tree.license_data = license_data
	tree.closed.connect(close_panel)
	open_panel(tree)

func open_pack() -> void:
	var editor := Equipment.new()
	editor.license_data = license_data
	editor.closed.connect(close_panel)
	open_panel(editor)

func open_panel(next: Control) -> void:
	box.hide()
	panel = next
	$Center.add_child(panel)

func close_panel() -> void:
	panel.hide()
	panel.queue_free()
	panel = null
	hub()

func play_run(practice: bool) -> void:
	if not state.enter(State.Phase.PREPARE,db.balance.practice_spells[0] if practice else starter): return
	state.run.stage_id = stage_id
	if practice:
		state.run.practice = true
		for key in db.balance.practice_spells.slice(1): state.run.learn(key)
	state.enter(State.Phase.COMBAT)
	$Center.hide()
	UI.clear(box)
	stage = Stage.new()
	stage.state = state
	stage.reward.connect(show_reward,CONNECT_DEFERRED)
	stage.ended.connect(show_result,CONNECT_DEFERRED)
	add_child(stage)

func show_reward() -> void:
	if not state.enter(State.Phase.REWARD): return
	var rewards := Rewards.new()
	rewards.state = state
	rewards.closed.connect(continue_run,CONNECT_ONE_SHOT)
	$Center.show()
	open_panel(rewards)

func continue_run() -> void:
	if not state.enter(State.Phase.COMBAT): return
	panel.hide()
	panel.queue_free()
	panel = null
	$Center.hide()
	stage.resume()

func show_result(result: String) -> void:
	if not state.enter(State.Phase.RESULT): return
	stage.queue_free()
	stage = null
	license_data.settle()
	$Center.show()
	box.show()
	UI.clear(box)
	UI.label(box,db.labels["stage."+stage_id],19,UI.MUTED)
	UI.label(box,result,42)
	UI.label(box,"별자리 경험치  +%d" % state.run.earned,24,UI.MINT)
	UI.label(box,"주문 %d개   ·   Lv.%d    ·    전투 경험치 %d" % [state.run.spells.size(),state.run.power_level,state.run.xp])
	for key in state.run.loot: UI.label(box,"장비 획득    /    "+db.labels["gear."+key],20,UI.GOLD)
	if state.run.new_space: UI.label(box,"장비 공방의 배치 공간이 넓어졌습니다.",18,UI.GOLD)
	if state.run.forging: UI.label(box,"장비 제작 진척도  +%d" % (state.run.xp-state.run.stats.initial_xp))
	if license_data.dirty: UI.label(box,saves.status,16)
	UI.button(box,db.labels["ui.back"],return_home,56)

func return_home() -> void:
	state.enter(State.Phase.HUB)
	hub()
