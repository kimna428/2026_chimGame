extends SceneTree
const DB = preload("res://scripts/services/data_db.gd")
const Save = preload("res://scripts/services/save_manager.gd")
const State = preload("res://scripts/models/game_state.gd")
const Stats = preload("res://scripts/stats/stat_calculator.gd")
var failures := 0
var checks := 0

func verify(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(title)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var db := DB.new()
	verify(db.load_all()=="","데이터 로드")
	var files := {}
	for key in DB.TABLES.keys()+["balance","localization"]:
		files[key] = JSON.parse_string(FileAccess.get_file_as_string("res://data/"+key+".json"))
	var tool: Dictionary = files.tools.tools[0]
	tool.erase("cooldown")
	verify(DB.new().validate(files)!="","필수 필드")
	tool.cooldown = "1"
	verify(DB.new().validate(files)!="","자료형")
	tool.cooldown = 1
	files.tools.tools.append(tool)
	verify(DB.new().validate(files)!="","중복")
	files.tools.tools.pop_back()
	files.stages.stages[0].waves[0].enemy = "unknown"
	verify("enemy" in DB.new().validate(files),"참조")
	verify(Stats.damage(Stats.attack(18,2,0),Stats.ratio(tool,1,0.25),1,2,0.2,0.5)==40,"치명 피해")
	verify(is_equal_approx(Stats.interval(6,0.2,0.2,db.balance),4),"간격")
	verify(is_equal_approx(Stats.interval(0.1,2,3,db.balance),0.1),"최소 간격")
	var path := "user://phase1_%d.json" % Time.get_ticks_usec()
	var saves := Save.new(db,path)
	var data := saves.restore()
	data.total_xp = 100
	data.license_level = 2
	data.ranks.force = 1
	verify(saves.write(data) and saves.restore().ranks.force==1,"저장 왕복")
	data.total_xp = 150
	verify(saves.write(data),"백업")
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string("{")
	file.close()
	verify(saves.restore().total_xp==100 and saves.read_file(path).total_xp==100,"복구")
	file = FileAccess.open(path,FileAccess.WRITE)
	file.store_string('{"version":99}')
	file.close()
	verify(saves.restore().is_empty() and not saves.write(data),"미래 버전 보호")
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(path+suffix)
	var main := preload("res://scenes/main/main.tscn").instantiate()
	main.saves = Save.new(main.db,path)
	root.add_child(main)
	await process_frame
	verify(not main.state.enter(State.Phase.COMBAT),"잘못된 전환")
	main.box.get_node("save").pressed.emit()
	verify(FileAccess.file_exists(path),"저장 버튼")
	main.box.get_node("start").pressed.emit()
	main.box.get_node("up").pressed.emit()
	var other := State.ToolInstance.new(main.state.run.bag[0].definition)
	verify(main.state.run.bag[0].level==2 and other.level==1,"독립 강화")
	main.box.get_node("reset").pressed.emit()
	verify(main.state.run.bag[0].level==1,"초기화")
	main.box.get_node("back").pressed.emit()
	verify(main.state.run==null and main.box.has_node("start"),"허브 복귀")
	DirAccess.remove_absolute(path)
	main.queue_free()
	await process_frame
	print("Phase 1 검사 %d건 / 실패 %d건" % [checks,failures])
	quit(failures)
