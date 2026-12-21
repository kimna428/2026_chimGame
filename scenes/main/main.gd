extends ColorRect
const DB = preload("res://scripts/services/data_db.gd")
const Save = preload("res://scripts/services/save_manager.gd")
const State = preload("res://scripts/models/game_state.gd")
const Stats = preload("res://scripts/stats/stat_calculator.gd")
var db := DB.new()
var saves := Save.new(db)
var state: State
@onready var box: VBoxContainer = $Center/Content

func _ready() -> void:
	var issue := db.load_all()
	if issue:
		line(issue,20)
		return
	var profile := saves.restore()
	if profile.is_empty():
		line(saves.status,22)
		return
	state = State.new(db,profile)
	state.changed.connect(render)
	render(state.phase)

func line(value: String, size: int, tint: Color = Color.WHITE) -> void:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",size)
	label.modulate = tint
	box.add_child(label)

func action(key: String, callback: Callable) -> Button:
	var button := Button.new()
	button.name = key.trim_prefix("ui.")
	button.text = db.labels[key]
	button.custom_minimum_size.y = 54
	button.add_theme_font_size_override("font_size",19)
	button.pressed.connect(callback)
	box.add_child(button)
	return button

func render(phase: State.Phase) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	line("CHIM    /    SYSTEM LAB     01",16,Color("60e2c4"))
	if phase==State.Phase.HUB:
		line(db.labels["ui.title"],44)
		line("자격증 Lv. %d    ·    경험치 %d" % [state.profile.license_level,state.profile.total_xp],20)
		action("ui.start",start)
		action("ui.save",save_profile)
		line(saves.status,16,Color("a4bcd6"))
	elif phase==State.Phase.COMBAT:
		var tool := state.run.bag[0]
		var data := tool.definition
		line("%s   Lv. %d" % [db.labels[data.name_key],tool.level],38)
		var ratio := Stats.ratio(data,tool.level,0)
		var hit := Stats.damage(state.run.stats.physical_attack,ratio,0,2,0,0.5)
		line("기본 피해 %d     /     간격 %.2f초" % [hit,Stats.interval(data.cooldown,0,0,db.balance)],22)
		line("체력 %d    ·    기합 %d" % [state.run.hp,state.run.mana],18,Color("60e2c4"))
		action("ui.up",upgrade).disabled = tool.level>=data.max_level
		action("ui.reset",restart)
		action("ui.back",finish)

func save_profile() -> void:
	if saves.write(state.profile):
		var loaded := saves.restore()
		if not loaded.is_empty(): state.profile = loaded
	else:
		saves.status = "저장 실패"
	render(state.phase)

func start() -> void:
	state.enter(State.Phase.PREPARE)
	state.enter(State.Phase.COMBAT)

func upgrade() -> void:
	state.run.bag[0].level += 1
	render(state.phase)

func finish() -> void:
	state.enter(State.Phase.RESULT)
	state.enter(State.Phase.HUB)

func restart() -> void:
	finish()
	start()
