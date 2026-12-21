extends SceneTree
func _initialize() -> void:
	test.call_deferred()

func capture(key: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(768,432,Image.INTERPOLATE_LANCZOS)
	image.save_png("res://build/checks/"+key+".png")

func test() -> void:
	var main = preload("res://tests/fixture.gd").main_scene()
	root.add_child(main)
	await capture("hub")
	main.open_tree()
	await capture("tree")
	main.panel.change_branch(2)
	await capture("dex")
	main.panel.closed.emit()
	main.open_pack()
	await capture("stash")
	main.panel.bag.place(0,Vector2i(0,0),0)
	main.panel.bag.place(1,Vector2i(1,0),0)
	main.panel.bag.place(2,Vector2i(1,1),0)
	main.panel.grid.pick(2)
	await capture("loadout")
	main.panel.closed.emit()
	main.play_run(true)
	var stage = main.stage
	stage.set_physics_process(false)
	for i in 6: stage._physics_process(1.0/60)
	await capture("shock")
	for i in 30: stage._physics_process(1.0/60)
	assert(stage.rings.size()==1)
	await capture("discharge")
	for i in 139: stage._physics_process(1.0/60)
	await capture("combat")
	stage.run.xp = 5
	stage.check_level()
	await capture("cards")
	main.panel.choose(stage.run.offers[0].id)
	await capture("mods")
	main.queue_free()
	await process_frame
	print("화면 검사 완료")
	quit()
