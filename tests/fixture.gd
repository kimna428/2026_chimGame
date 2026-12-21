extends RefCounted

static func main_scene():
	var main = preload("res://scenes/main/main.tscn").instantiate()
	var path := "user://test_%d_%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	main.saves = main.Save.new(main.db,path)
	main.tree_exiting.connect(func():
		for suffix in ["",".bak",".tmp",".bak.tmp"]:
			if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	)
	return main
