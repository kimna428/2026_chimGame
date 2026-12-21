extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func press(grid, cell: Vector2i, down: bool, touch: bool) -> void:
	var event
	if touch:
		event = InputEventScreenTouch.new()
	else:
		event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
	event.position = (Vector2(cell)+Vector2(0.5,0.5))*grid.CELL
	event.pressed = down
	grid._gui_input(event)

func test() -> void:
	var main = preload("res://tests/fixture.gd").main_scene()
	root.add_child(main)
	main.open_pack()
	var editor = main.panel
	var grid = editor.grid
	var bag = editor.bag
	await process_frame
	assert(bag.cells.is_empty() and bag.items.size()==5 and bag.size==Vector2i(4,3))
	grid.pick(0)
	press(grid,Vector2i.DOWN,true,true)
	press(grid,Vector2i.DOWN,false,true)
	assert(bag.cells[Vector2i.DOWN]==0)
	press(grid,Vector2i.DOWN,true,false)
	press(grid,Vector2i.ZERO,false,false)
	assert(bag.cells[Vector2i.ZERO]==0)
	assert(not bag.place(1,Vector2i.ZERO,0) and not bag.place(1,Vector2i(3,0),0))
	grid.pick(1)
	grid.rotate_piece()
	press(grid,Vector2i.RIGHT,true,true)
	press(grid,Vector2i.RIGHT,false,true)
	assert(bag.cells[Vector2i(1,1)]==1 and bag.links.size()==2 and bag.recipes.size()==1)
	assert(bag.bonuses.physical_attack==4.5 and bag.bonuses.magic_attack==4.5)
	editor.closed.emit()
	assert(main.state.profile.gear[0].x==-1)
	main.open_pack()
	editor = main.panel
	assert(editor.bag.place(0,Vector2i.ZERO,0) and editor.bag.place(1,Vector2i.RIGHT,0))
	editor.refresh("")
	assert(editor.craft_button.disabled)
	editor.save()
	var restored: Dictionary = main.saves.restore()
	assert(restored.gear[1].x==1)
	restored.gear[1].x = 0
	assert(not main.saves.valid(restored))
	main.play_run(false)
	assert(main.state.run.stats.magic_attack==24.5 and main.state.run.spells.size()==1)
	main.state.run.xp = 7
	main.stage.stop("전투 실패")
	await process_frame
	main.return_home()
	main.open_pack()
	editor = main.panel
	assert(editor.work.make_wheel==7 and not editor.craft_button.disabled)
	editor.craft()
	assert(editor.bag.items.size()==5)
	editor.craft()
	assert(editor.bag.items.size()==4 and editor.bag.items[0].id=="wheel")
	assert(main.state.profile.first_results.is_empty())
	editor.save()
	restored = main.saves.restore()
	assert(restored.first_results==["wheel"] and restored.total_xp==100 and restored.work.make_wheel==1)
	main.queue_free()
	await process_frame
	print("영구 장비 배치·인접·취소·제작 검사 통과")
	quit()
