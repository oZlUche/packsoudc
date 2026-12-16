## P06-4 r2 地图上开启遗失包裹（ui/game/map_screen.gd）：到过落点后点当前点 → 确认框（只说开了以后会怎样，不露内容）；
## 「暂不开启」什么都不动、之后还能开；「开启」才提交并给看容器。中英两种文字。
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const SafeTests := preload("res://tests/run/test_safe.gd")
const Protection := preload("res://tests/run/test_p06_protection.gd")
const PREFIX := "p06_trip_ui"


## 局外先放一包（这张图），开一局、出生、站到落点上并算到过。返回 {game, flow, run, map}
static func game_at_parcel(root: Window, prefix: String = PREFIX) -> Dictionary:
	var c = NodeScreens._content()
	Support.cleanup(prefix)
	var game = (load(GAME) as PackedScene).instantiate()
	game.save_path = String(Support.paths(prefix)["run"])
	game.meta_path = String(Support.paths(prefix)["meta"])
	game.settings_path = String(Support.paths(prefix)["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.settings.p06_entrust = true
	flow.chapters = [c.chapter] as Array[ChapterDef]
	flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	var r := RunResult.new()
	r.outcome = &"defeated"
	r.run_id = "run-10-1"
	var inst := ItemInstance.create(Protection._small(c))
	r.lost_items.append(inst)
	r.destinations[inst.uid] = {"source": "found", "target": "lost"}
	P06MapParcels.commit(flow.meta, P06MapParcels.plan(r, flow.meta, c.items, c.chapter.id))
	var run := flow.begin(c.chapter, NodeScreens._kit(c), 1)
	if run == null:
		game.queue_free()
		return {"game": null}
	flow.pick_spawn(run.map.entry_ids[0])
	var id := P06ParcelTrip.node_of(run)
	if id < 0:
		game.queue_free()
		return {"game": null}
	var node := run.map.get_node(id)
	SafeTests.stand_on(run, node)
	node.state = MapNode.State.VISITED
	return {"game": game, "flow": flow, "run": run, "map": game.base(), "c": c}


## 局内、局外的内存和存盘原文（盘上的直接比文件，写过一次就算变）
static func _both(flow: GameFlow) -> Dictionary:
	return {"局外": flow.meta.to_dict(), "局内": flow.run.to_dict(),
		"局外存档": FileAccess.get_file_as_string(flow.meta_path), "局内存档": FileAccess.get_file_as_string(flow.save_path)}


static func _texts(n: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for l in n.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	for b in n.find_children("*", "Button", true, false):
		out.append((b as Button).text)
	return out


static func frame_ask(t: TestCase, root: Window) -> void:
	t.begin("P06-4 r2 · 点当前点 → 确认框：卡上原文、「开启」「暂不开启」、不露内容；暂不开启什么都不动；开启才提交并给看容器")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var s := game_at_parcel(root)
		if s["game"] == null:
			t.check(false, "%s：开局、有落点" % lang)
			continue
		var flow: GameFlow = s["flow"]
		var map = s["map"]
		var c = s["c"]
		t.check(map.parcel_actions(), "%s：点当前点有包裹操作" % lang)
		t.check(map.parcel_ask_open(), "%s：只有这一项，直接确认" % lang)
		var sheet: Node = map.find_child("ParcelAsk", true, false)
		var texts := _texts(sheet)
		t.check(texts.has(UiText.t("parcel.ask")) and texts.has(UiText.t("parcel.yes")) and texts.has(UiText.t("parcel.no")), "%s：原文与两个键" % lang)
		var name_ := Names.of(Protection._small(c))
		t.check(not texts.has(name_) and not Array(texts).any(func(x: String) -> bool: return x.contains(name_)), "%s：不露包里有什么" % lang)
		# QA-Entrust-Coverage：局内、局外、两份存档都在真按「暂不开启」前后对照（误扣、错写盘都会让某一份变）
		t.check(flow.save() and MetaSave.write(flow.meta, flow.meta_path) == OK, "%s：按键前局内、局外都在盘上" % lang)
		var before := _both(flow)
		(sheet.find_child("ParcelNo", true, false) as Button).pressed.emit()
		t.check(not map.parcel_ask_open(), "%s：暂不开启关掉" % lang)
		var after := _both(flow)
		for k in before:
			t.eq(after[k], before[k], "%s：暂不开启 → %s不动" % [lang, k])
		t.eq(flow.parcel_open_why(), "", "%s：之后还能开" % lang)
		map.parcel_actions()
		(map.find_child("ParcelYes", true, false) as Button).pressed.emit()
		t.eq(flow.screen, GameFlow.Screen.LOOT, "%s：开启 → 给看容器" % lang)
		t.check(not flow.meta.map_parcels.has(String(c.chapter.id)), "%s：包取走了" % lang)
		(s["game"] as Node).queue_free()
		Support.cleanup(PREFIX)
	UiText.lang = keep


static func frame_stale(t: TestCase, root: Window) -> void:
	t.begin("P06-4 接 4B · 确认框开着时局外那一包被换掉：按「开启」用的是弹出时的原请求 → 不开、提示「包裹状态已变化，请重新查看」、不露内容")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var s := game_at_parcel(root)
		if s["game"] == null:
			t.check(false, "%s：开局、有落点" % lang)
			continue
		var flow: GameFlow = s["flow"]
		var map = s["map"]
		var c = s["c"]
		map.parcel_actions()
		t.check(map.parcel_ask_open(), "%s：确认框开着" % lang)
		var p: Dictionary = flow.meta.map_parcels[String(c.chapter.id)]
		p["event"] = "run-newer"     # 别处又败了一次，这张图换成了新的一包
		var before := flow.meta.to_dict()
		(map.find_child("ParcelYes", true, false) as Button).pressed.emit()
		t.check(flow.screen != GameFlow.Screen.LOOT and flow.run.parcel_box == null, "%s：没开" % lang)
		t.eq(flow.meta.to_dict(), before, "%s：局外原样" % lang)
		t.check(Array(_texts(s["game"])).any(func(x: String) -> bool: return x.contains(UiText.t("parcel.stale"))), "%s：提示「%s」" % [lang, UiText.t("parcel.stale")])
		(s["game"] as Node).queue_free()
		Support.cleanup(PREFIX)
	UiText.lang = keep


static func frame_clue(t: TestCase, root: Window) -> void:
	t.begin("P06-4 r2 · 地图协会线索上图：没到节点不画；调查画一片范围、落点悬停不点名；结案落点一圈 + 悬停说附近，不露包里有什么")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var s := game_at_parcel(root)
		if s["game"] == null:
			t.check(false, "%s：开局、有落点" % lang)
			continue
		var flow: GameFlow = s["flow"]
		var map = s["map"]
		var run: RunState = s["run"]
		var c = s["c"]
		var id := P06ParcelTrip.node_of(run)
		var view: MapView = map._view
		map._refresh_parcel_clue()
		t.eq(view.parcel_clue, {}, "%s：没到声望节点不画" % lang)
		t.eq(map.parcel_tip(id), "", "%s：悬停也不说" % lang)
		flow.meta.commissions.rep["cartographers"] = Commissions.INQUIRY_REP
		map._refresh_parcel_clue()
		t.eq(view.parcel_clue.get("level", ""), P06ParcelTrip.CLUE_SURVEY, "%s：调查上图" % lang)
		t.eq(map.parcel_tip(id), "", "%s：调查不点名哪个点" % lang)
		flow.meta.commissions.rep["cartographers"] = Commissions.FINALE_REP
		map._refresh_parcel_clue()
		t.eq(view.parcel_clue.get("node", -1), id, "%s：结案标在落点" % lang)
		var tip: String = map.parcel_tip(id)
		t.check(tip.begins_with(UiText.t("parcel.marked")), "%s：悬停先说是协会标的遗失包裹" % lang)
		t.check(not tip.contains(Names.of(Protection._small(c))), "%s：不露包里有什么" % lang)
		(s["game"] as Node).queue_free()
		Support.cleanup(PREFIX)
	UiText.lang = keep
