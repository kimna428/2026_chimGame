extends VBoxContainer
const UI = preload("res://scripts/ui/style.gd")
const License = preload("res://scripts/progression/license.gd")
const PERCENT := ["duration","cost_reduction","defense","cooldown_reduction","crit_multiplier","crit_chance","haste","xp_gain","luck"]
const BRANCHES := ["strength","magic","dexterity"]
const COLORS := [Color("ffbc99"),Color("96c2ff"),Color("88eac4")]
signal closed
var license_data: License
var selected := "force"
var branch := 0
var ask := false

class Paths extends Control:
	var edges: Array[Dictionary] = []
	func _draw() -> void:
		for edge in edges:
			var start: Vector2 = edge.from
			var end: Vector2 = edge.to
			var mid := (start.y+end.y)/2
			draw_polyline(PackedVector2Array([start,Vector2(start.x,mid),Vector2(end.x,mid),end]),edge.color,3,true)

func _ready() -> void:
	render()

func value(stat: String, amount: float) -> String:
	if stat in PERCENT: return "+%s%%" % str(snappedf(amount*100,0.01))
	return "+%s" % str(snappedf(amount,0.01))

func render() -> void:
	UI.clear(self)
	var state := license_data.state
	var db := state.db
	var profile := state.profile
	var color: Color = COLORS[branch]
	var top := HBoxContainer.new()
	add_child(top)
	UI.label(top,"별자리 성장   ·   Lv. %d" % profile.license_level,30).size_flags_horizontal = SIZE_EXPAND_FILL
	UI.label(top,"남은 %d P    /    투자 %d · %d" % [license_data.free_points(),license_data.spent(),db.balance.point_cap],22,UI.MINT)
	var tabs := HBoxContainer.new()
	add_child(tabs)
	for i in BRANCHES.size():
		var tab := UI.button(tabs,db.labels["branch."+BRANCHES[i]],change_branch.bind(i),50)
		if i==branch: tab.add_theme_stylebox_override("normal",UI.frame(Color("26415a"),color))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",28)
	add_child(row)
	var graph := Paths.new()
	graph.custom_minimum_size = Vector2(752,399)
	row.add_child(graph)
	var pos := {}
	var points := [Vector2(376,48),Vector2(184,148),Vector2(568,148),Vector2(92,248),Vector2(276,248),Vector2(460,248),Vector2(644,248),Vector2(92,348)]
	for node in db.index.nodes.values():
		if node.branch!=BRANCHES[branch]: continue
		var current: Vector2 = points[pos.size()]
		pos[node.id] = current
		var rank := int(profile.ranks.get(node.id,0))
		var title := "%s\n%d / %d" % [db.labels["node."+node.id],rank,node.max_rank]
		var button := UI.button(graph,title,choose.bind(node.id),68)
		button.add_theme_font_size_override("font_size",16)
		button.size = Vector2(178,70)
		button.position = current-button.size/2
		if node.id==selected: button.add_theme_stylebox_override("normal",UI.frame(Color("26415a"),color,24))
		if rank>0: button.add_theme_color_override("font_color",color)
		for req in node.requires:
			var active: bool = req in profile.ranks
			graph.edges.append({"from":pos[req],"to":current,"color":color if active else Color("34506a")})
			if not active: button.add_theme_color_override("font_color",UI.MUTED)
	var info := VBoxContainer.new()
	row.add_child(info)
	info.custom_minimum_size.x = 312
	var node: Dictionary = db.index.nodes[selected]
	UI.label(info,"",12)
	UI.label(info,db.labels["node."+selected],26,color)
	var rank := int(profile.ranks.get(selected,0))
	UI.label(info,"현재 효과   "+value(node.stat,node.step*rank),19)
	UI.label(info,"1 P당   "+value(node.stat,node.step),18,UI.MUTED)
	if node.requires: UI.label(info,"선행   "+str(db.labels["node."+node.requires[0]])+" 1 P",17,UI.GOLD)
	if node.has("milestone"):
		var extra: Dictionary = node.milestone
		var label := "다시 뽑기"
		for other in db.index.nodes.values():
			if other.stat==extra.stat: label = db.labels["node."+other.id]
		var steps := floori(rank/float(extra.every))
		UI.label(info,"%d P마다 %s %s" % [extra.every,label,value(extra.stat,extra.amount)],17,UI.GOLD)
		if steps>0: UI.label(info,"누적 보너스   "+value(extra.stat,steps*extra.amount),16,UI.MINT)
	UI.button(info,"1 P 투자",buy,52).disabled = not license_data.can_invest(selected)
	UI.button(info,"1 P 회수",remove_point,52).disabled = not license_data.can_remove(selected)
	if rank==1 and not license_data.can_remove(selected): UI.label(info,"연결된 하위 노드부터 회수하세요.",16,UI.GOLD)
	var next := "최고 레벨"
	if profile.license_level<=db.balance.license_xp.size():
		next = "다음 레벨까지 %d XP" % (db.balance.license_xp[int(profile.license_level)-1]-profile.total_xp)
	UI.label(self,license_data.saves.status if license_data.dirty else next+"    ·    클리어와 최초 장비 조합으로 성장합니다. 투자와 회수는 즉시 저장됩니다.",17,UI.MUTED)
	var bottom := HBoxContainer.new()
	add_child(bottom)
	UI.button(bottom,"모든 투자 회수 확인" if ask else "무료 초기화",reset).disabled = license_data.spent()==0
	UI.button(bottom,"마을로",func(): closed.emit())

func change_branch(i: int) -> void:
	branch = i
	for node in license_data.state.db.index.nodes.values():
		if node.branch==BRANCHES[i]:
			choose(node.id)
			return

func choose(key: String) -> void:
	selected = key
	ask = false
	render()

func reset() -> void:
	if ask: license_data.refund()
	ask = not ask
	render()

func buy() -> void:
	license_data.invest(selected)
	choose(selected)

func remove_point() -> void:
	license_data.remove(selected)
	choose(selected)
