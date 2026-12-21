extends SceneTree
const Save = preload("res://scripts/services/save_manager.gd")
const DB = preload("res://scripts/services/data_db.gd")

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	assert(args.size()==2 and args[1].is_valid_int())
	var path := "user://compatibility_test_"+args[1]+".json"
	var db := DB.new()
	assert(db.load_all()=="")
	var storage := Save.new(db,path)
	if args[0]=="write":
		assert(not FileAccess.file_exists(path))
		var file := FileAccess.open(path,FileAccess.WRITE)
		# Phase 1에서 쓰던 저장 형식
		file.store_string('{"version":1,"license_level":2,"total_xp":150,"ranks":{"force":1},"first_results":["ray"],"unlocks":["wind"]}')
		file.close()
		var old := storage.restore()
		assert(old.ranks.force==1 and old.version==2 and old.gear.size()==5)
		old.gear[0].x = 2
		old.gear[0].y = 1
		old.work.make_wheel = 4
		old.total_xp = 250
		old.license_level = 3
		old.ranks.vigor = 1
		assert(storage.write(old))
		print("기존 프로필 호환 검사 통과")
	else:
		var data := storage.restore()
		assert(data.version==2 and data.gear[0].x==2 and data.gear[0].y==1 and data.work.make_wheel==4)
		assert(data.license_level==3 and data.ranks.vigor==1 and data.unlocks==["wind"] and data.first_results==["ray"])
		for suffix in ["",".bak"]: DirAccess.remove_absolute(path+suffix)
		print("엔진 재시작 복원 검사 통과")
	quit()
