extends SceneTree

func _initialize() -> void:
	test.call_deferred()

func test() -> void:
	var main = preload("res://tests/fixture.gd").main_scene()
	root.add_child(main)
	var state = main.state
	var bank = main.license_data
	var storage = main.saves
	assert(state.db.index.nodes.size()==20 and not bank.invest("force"))
	bank.add_xp(state.profile,550)
	assert(bank.free_points()==4 and not bank.invest("vigor"))
	main.open_tree()
	await process_frame
	assert(main.panel.size.y<=720)
	main.panel.buy()
	main.panel.choose("vigor")
	main.panel.buy()
	assert(not bank.remove("force"))
	main.panel.remove_point()
	main.panel.buy()
	main.panel.change_branch(2)
	main.panel.closed.emit()
	assert(bank.invest("force") and bank.invest("force"))
	assert(storage.restore().ranks.force==3 and bank.free_points()==0)
	main.play_run(false)
	assert(not bank.invest("force") and not bank.refund() and not bank.remove("force"))
	assert(state.run.stats.physical_attack==24 and state.run.stats.max_hp==112)
	main.stage.stop("스테이지 클리어")
	await process_frame
	bank.settle()
	assert(storage.restore().total_xp==550+state.db.index.stages.yard.clear_xp)
	assert(state.profile.gear.size()==6 and state.profile.clears==["yard"])
	main.return_home()
	main.open_pack()
	assert(main.panel.bag.size==Vector2i(5,3))
	main.panel.closed.emit()
	assert(bank.refund() and storage.restore().ranks.is_empty() and bank.free_points()==5)
	state.profile.total_xp = state.db.balance.license_xp.back()
	state.profile.license_level = 171
	for node in state.db.index.nodes.values():
		var points := mini(bank.free_points(),int(node.max_rank))
		if points>0: state.profile.ranks[node.id] = points
	assert(bank.spent()==170 and bank.flush() and not bank.invest("impact"))
	var over: Dictionary = state.profile.duplicate(true)
	over.ranks.impact = over.ranks.get("impact",0)+1
	assert(not storage.valid(over))
	assert(bank.refund() and storage.restore().clears==["yard"])
	main.queue_free()
	await process_frame
	print("별자리 선행 조건·회수·추가 효과·정산 검사 통과")
	quit()
