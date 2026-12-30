## 336 W1（阵营与委托，报告 335 第三、四节）：一局里带着的委托 —— 出征时把接着的至多两份拍个快照带进局（[member tracked]），
## 撤离确认框上的「查验」「交信」记进度（[member rows]），一局结束和其他结果同一次并进局外（[method Commissions.merge_run]）。
##
## 只认真实发生的事：查验 = 人站在撤离点上按了【查验】；交信 = 人站在开着的免费撤离点上、任务信还在身上；
## 342 B2：击败 = 打赢一场（[signal NodeEvents.battle_finished]）；到访 = 真的走进那个点（[signal MapTravel.moved]）。
## 同一处只记一次（行的去重键 = 节点 id / 实例 uid），读档重进、反复进同一个点都不重复。
## 进度跟这一局的存档走（`modules.commission`）；没带委托的局什么也不做。取它用 [method of]
class_name CommissionModule
extends RunModule

const ID := &"commission"
## 撤离点上的两种动作（事件选项 [CommissionReady] / [CommissionAct] 写它）
const INSPECT := &"inspect"
const DELIVER := &"deliver"
## 415：撤离点上和万神院的代表谈话（剧情委托《远道而来》）
const TALK := &"talk"
## NOTE-02：休息点上留一份自带的普通餐食（休息点事件的选项）
const DONATE := &"donate"
## 自带 = 出征时从这几处带上的（[member RunState.item_sources] 的 `source`）
const OWN_SOURCES := ["warehouse", "return", "character"]
## GUILD-01：带崽的母兽那个点上的两种动作（《留种的冬天》）：放走 / 打猎
const SPARE := &"spare"
const HUNT := &"hunt"

## 记了一条进度（委托 id、第几步、这一步做完没有）
signal progressed(id: StringName, stage: int, step_done: bool)
## GUILD-01：地图上标的点变了（[method marks]）
signal marked()
## GUILD-01：走到标着的点，看见了什么（界面弹一句）
signal said(text: String)

## 带进来的委托：[{"id", "stage", "pick", "done": 这一步之前几局已经做到几}]（出征那一刻的局外进度）
var tracked: Array[Dictionary] = []
## 这一局记下的进度：[{"id", "stage", "key", "via"}]（[method Commissions.merge_run] 读）
var rows: Array[Dictionary] = []
## ENVOY-01：在标出来的点取了哪一样，"委托 id|第几步" → relic / rubbing
var taken_here: Dictionary = {}
## GUILD-01：委托自己标的点（足迹、歇脚处、母兽）
var tracks := CommissionTracks.new(self)
## NOTE-03：猎盟、使团的联合委托多记的两样
var trip := JointTrip.new()
## 接过信号的那一局（install 会调两次，信号只接一次）
var _wired: RunState = null


static func of(run: RunState) -> CommissionModule:
	return run.module(ID) as CommissionModule if run != null else null


func id() -> StringName:
	return ID


func current_run() -> RunState:
	return _run


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	run.hooks.register(&"commission_can", _can)
	run.hooks.register(&"commission_act", _act)
	if _wired != run:
		_wired = run
		if run.events != null:
			run.events.battle_finished.connect(func(n: MapNode, r: BattleResult, won: bool):
				on_rings(r)
				on_battle(n, won, run.events.last_battle))
		if run.travel != null:
			run.travel.moved.connect(func(i: MoveIntent, _first: bool): on_visit(run.map.get_node(i.to_id) if run.map != null and run.map.has_node(i.to_id) else null))
		if run.events != null:
			run.events.altar_opened.connect(on_altar_seen)     # NOTE-01：神坛开着就算看过
			run.events.shop_opened.connect(func(_n: MapNode, session: ShopSession): _watch_shop(session))     # ENVOY-01
			run.events.shop_opened.connect(_on_shop)     # NOTE-03
		if run.travel != null:     # GUILD-01：踩上去就算（在这个点自己的事之前）；走完一步再看要不要补标
			run.travel.entering.connect(func(i: MoveIntent, _fresh: bool, _first: bool): on_enter(run.map.get_node(i.to_id) if run.map != null and run.map.has_node(i.to_id) else null))
			run.travel.moved.connect(func(_i: MoveIntent, _first: bool): refresh_marks())
		run.phase_changed.connect(func(phase: int, _why: StringName):
			if phase == RunState.Phase.ON_MAP:
				refresh_marks())     # 站上出生点
	if tracked.is_empty():
		for raw in run.module_input(ID).get("tracked", []):
			if raw is Dictionary:
				tracked.append(_track_of(raw))


## LINK-01：第一张图并进局外以后，照最新的进度重新带上
func track(list: Array) -> void:
	tracked.clear()
	for raw: Dictionary in list:
		tracked.append(_track_of(raw))


## 带进来的一份。`maps` = 之前几局已经记过的图（只有「每张图一次」的那一步写，COMM-01）
static func _track_of(raw: Dictionary) -> Dictionary:
	var out := {"id": String(raw.get("id", "")), "stage": int(raw.get("stage", 0)), "pick": String(raw.get("pick", "")), "done": int(raw.get("done", 0))}
	if raw.has("exit"):
		out["exit"] = int(raw["exit"])     # NOTE-02：返程路标指定的撤离点
	if raw.get("maps", null) is Array:
		out["maps"] = (raw["maps"] as Array).map(func(x: Variant) -> String: return String(x))
	return out


func _can(action: StringName, node: MapNode) -> bool:
	match action:
		INSPECT:
			return can_inspect(node)
		DELIVER:
			return can_deliver(node)
		TALK:
			return can_talk(node)
		DONATE:
			return can_donate(node)
		SPARE, HUNT:
			return not _den_waiting(node).is_empty()
	return false


func _act(action: StringName, node: MapNode) -> Array:
	match action:
		INSPECT:
			return inspect(node)
		DELIVER:
			return deliver(node)
		TALK:
			return talk(node)
		DONATE:
			return donate(node)
		SPARE:
			return spare(node)
		HUNT:
			CommissionTracks.arm(_run, node)     # 打赢才记（[method on_battle]）
	return []


func is_active() -> bool:
	return not tracked.is_empty()


## 这份委托在这一局里现在停在第几步（出征时的那一步 + 这一局里做完的步数）；不在这一局 = -1
func stage_of(cid: StringName) -> int:
	for t in tracked:
		if StringName(String(t["id"])) == cid:
			var s := int(t["stage"])
			var d := Commissions.def(cid)
			while d != null and s < d.stages.size() and progress(cid, s) >= maxi(1, d.stages[s].count):
				s += 1
			return s
	return -1


## 这一步一共做到几处：出征时这一步已经做到的（之前几局并进局外的）+ 这一局记下的
func progress(cid: StringName, stage: int) -> int:
	return _carried(cid, stage) + progress_here(cid, stage)


## 出征那一刻这一步已经做到几（只有带进来的那一步有）
func _carried(cid: StringName, stage: int) -> int:
	for t in tracked:
		if StringName(String(t["id"])) == cid and int(t["stage"]) == stage:
			return int(t.get("done", 0))
	return 0


## 这一步在这一局里记了几处
func progress_here(cid: StringName, stage: int) -> int:
	var n := 0
	for r in rows:
		if StringName(String(r["id"])) == cid and int(r["stage"]) == stage:
			n += 1
	return n


func _has_row(cid: StringName, stage: int, key: String) -> bool:
	for r in rows:
		if StringName(String(r["id"])) == cid and int(r["stage"]) == stage and String(r["key"]) == key:
			return true
	return false


## 带着的委托里，现在这一步是 [param goal] 的那几份（[委托定义, 第几步]）
func waiting(goal: StringName) -> Array:
	var out: Array = []
	for t in tracked:
		var cid := StringName(String(t["id"]))
		var d := Commissions.def(cid)
		var s := stage_of(cid)
		if d != null and s >= 0 and s < d.stages.size() and d.stages[s].goal == goal and difficulty_ok(d.stages[s]):
			out.append([d, s])
	return out


## 449：这一步要求的最低难度（`params.min_a`，告示栏按声望抬的）这一局够不够；没要求 = 够
func difficulty_ok(stage: CommissionStage) -> bool:
	var need := int(stage.params.get("min_a", 0))
	return need <= 0 or (_run != null and _run.difficulty != null and _run.difficulty.level >= need)


static func _is_free(node: MapNode) -> bool:
	return PaidExtracts.fee_of(node) <= 0


## 这个撤离点能不能「查验」：带着查验的委托、这个点这一步还没查过（付费点也能查，不收钱）
func can_inspect(node: MapNode) -> bool:
	if paused:
		return false
	return not _inspect_targets(node).is_empty()


func _inspect_targets(node: MapNode) -> Array:
	var out: Array = []
	if node == null or _run == null or NodeEvents.effective_type(node) != &"extract":
		return out
	for pair in waiting(&"inspect_extracts"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		if not _has_row(d.id, s, _key("node:%d" % node.id)) and _kind_ok(d.stages[s], node):
			out.append(pair)
	return out


static func _kind_ok(stage: CommissionStage, node: MapNode) -> bool:
	match String(stage.params.get("kind", "")):
		"free":
			return _is_free(node)
		"paid":
			return not _is_free(node)
	return true


## 查验这个撤离点：带着的每份查验委托各记一处。返回记上的那几份 [{"id", "goal", "finished": 这一局里整份做完了}]
func inspect(node: MapNode) -> Array:
	if paused:
		return []
	var out: Array = []
	for pair in _inspect_targets(node):
		out.append(_add(pair[0] as CommissionDef, int(pair[1]), "node:%d" % node.id, "self"))
	return out


## 这个撤离点能不能「交信」：免费撤离点、出口开着、身上有这份委托的任务信
func can_deliver(node: MapNode) -> bool:
	if paused:
		return false
	return not _deliver_targets(node).is_empty()


func _deliver_targets(node: MapNode) -> Array:
	var out: Array = []
	if node == null or _run == null or NodeEvents.effective_type(node) != &"extract":
		return out
	var cd := CountdownModule.of(_run)
	if cd != null and cd.extract_closed(node):
		return out
	for pair in waiting(&"deliver_letter"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		if _kind_ok(d.stages[s], node) and letter_of(d.stages[s]) != null:
			out.append(pair)
	return out


## 身上（棋盘 / 地上）这一步的任务信；没有 null。托付出去的不算（已经交给接应的人了）
func letter_of(stage: CommissionStage) -> ItemInstance:
	if _run == null or stage == null or stage.item == &"":
		return null
	for c in [_run.board, _run.storage]:
		if c == null:
			continue
		for inst in c.items():
			var it := inst as ItemInstance
			if it.def != null and it.def.id == stage.item:
				return it
	return null


## 交信：信从身上拿走，这一步当场成立（之后败退也算）。返回交了的那几份（同 [method inspect]）
func deliver(node: MapNode) -> Array:
	if paused:
		return []
	var out: Array = []
	for pair in _deliver_targets(node):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		var letter := letter_of(d.stages[s])
		if letter == null:
			continue
		for c in [_run.board, _run.storage]:
			if c != null and c.get_item(letter.uid) != null:
				c.remove(letter.uid)
				break
		out.append(_add(d, s, "uid:%d" % letter.uid, "self"))
	return out


## 342 B2：打赢一场 —— 带着的击败委托各记一场。[param battle] = [member NodeEvents.last_battle]（类型、敌人、这一场的 id）
func on_battle(node: MapNode, won: bool, battle: Dictionary) -> Array:
	if paused:
		return []
	var out: Array = []
	if not won or node == null or _run == null:
		return out
	var type := String(battle.get("type", ""))
	var content: Dictionary = battle.get("content", {}) if battle.get("content", null) is Dictionary else {}
	var enemy := String(content.get("enemy", ""))
	var key := "battle:%d:%s:%s" % [node.id, String(battle.get("battle_id", "smite")), enemy]
	for pair in waiting(&"defeat_enemies"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		var p := d.stages[s].params
		if String(p.get("kind", "")) == "normal" and type in ["elite", "core", String(HunterSystem.TYPE)]:
			continue
		if String(p.get("kind", "")) == "core" and type != "core":     # COMM-01
			continue
		if String(p.get("kind", "")) == "beast" and not _is_beast(enemy):     # GUILD-01
			continue
		if String(p.get("enemy", "")) != "" and String(p.get("enemy", "")) != enemy:
			continue
		if String(p.get("per", "")) == "chapter":     # COMM-01：每张图只记一次，跨几局也是
			out.append_array(_add_once(d, s, String(_run.chapter.id)))
			continue
		if String(p.get("per", "")) == "origin":     # NOTE-04：没有来头的不算，同一种来头跨几局也只记一次
			out.append_array(_add_once(d, s, String(EliteOrigin.of(content))))
			continue
		if not _has_row(d.id, s, _key(key)):
			out.append(_add(d, s, key, "self"))
	for pair in _den_waiting(node):     # GUILD-01：打下了那头母兽
		if enemy == String(CommissionTracks.prey(_run).id):
			out.append(_add(pair[0] as CommissionDef, int(pair[1]), "den", "self", false, HUNT))
	if String(tracks.at(node.id).get("kind", "")) == String(CommissionTracks.BEAST):
		refresh_marks()     # GUILD-02：标着的那头打掉了，换一头
	return out


## NOTE-04：这一场里自己的两件乐器合上够次数 —— 各记一次，胜负都算
func on_rings(result: BattleResult) -> Array:
	var out: Array = []
	var open := waiting(&"ring_pairs") if not paused and result != null else []
	if open.is_empty():
		return out
	var pairs := Instruments.pairs(result, 0)
	for pair in open:
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		if pairs >= maxi(1, int(d.stages[s].params.get("times", 1))) and not _has_row(d.id, s, _key("rings")):
			out.append(_add(d, s, "rings", "self"))
	return out


#region GUILD-01：北境猎盟
func _is_beast(enemy: String) -> bool:
	var def := _run.enemies.enemy(StringName(enemy)) if _run != null and _run.enemies != null else null
	return def != null and def.species == &"beast"


## 按现在停在哪一步重标地图上的点
func refresh_marks() -> void:
	if not paused and tracks.refresh():
		marked.emit()


## 地图上要写的字：点 id → 一句
func marks() -> Dictionary:
	var out := {}
	if paused:
		return out
	for m in tracks.marks:
		match StringName(String(m["kind"])):
			CommissionTracks.CAMP:
				var spots := _spots()
				if int(m["i"]) < spots.size():
					out[int(m["node"])] = Commissions.words(spots[int(m["i"])])
			CommissionTracks.DEN:
				out[int(m["node"])] = UiText.t("track.den")
			CommissionTracks.RELIC, CommissionTracks.SITE:
				out[int(m["node"])] = UiText.t("track." + String(m["kind"]))
			CommissionTracks.BEAST:
				out[int(m["node"])] = UiText.t("track.freed" if tracks.freed.has(int(m["node"])) else "track.beast")
			_:
				out[int(m["node"])] = UiText.t("track.mark")
	return out


## 现在要挑歇脚处的那一步写的几处
func _spots() -> Array:
	for pair in waiting(&"pick_camp"):
		return (pair[0] as CommissionDef).stages[int(pair[1])].params.get("spots", [])
	return []


## 踩上一个标着的点：足迹记一处；歇脚处对了才记，不对说一句、划掉；母兽那个点挂上它的事件
func on_enter(node: MapNode) -> void:
	if paused or node == null or _run == null:
		return
	_look_around(node)
	var m := tracks.at(node.id)
	if m.is_empty():
		return
	match StringName(String(m["kind"])):
		CommissionTracks.TRACK:
			tracks.remove(node.id)
			for pair in waiting(&"visit_tracks"):
				var d := pair[0] as CommissionDef
				var s := int(pair[1])
				var found: Array = d.stages[s].params.get("found", [])
				var nth := progress(d.id, s)
				_add(d, s, "track:%d" % node.id, "self")
				if nth < found.size():
					said.emit(Commissions.words(found[nth]))
		CommissionTracks.CLUE:
			tracks.remove(node.id)
			for pair in waiting(&"pick_camp"):
				var clues: Array = (pair[0] as CommissionDef).stages[int(pair[1])].params.get("found", [])
				if int(m["i"]) < clues.size():
					said.emit(Commissions.words(clues[int(m["i"])]))
		CommissionTracks.CAMP:
			var spots := _spots()
			var i := int(m["i"])
			tracks.remove(node.id)
			if i < spots.size():
				if CommissionTracks.is_right(spots, i):
					for pair in waiting(&"pick_camp"):
						_add(pair[0] as CommissionDef, int(pair[1]), "camp", "self", false)
				said.emit(Commissions.words(spots[i], "say"))
		CommissionTracks.DEN:
			CommissionTracks.set_den(node)
		CommissionTracks.RELIC, CommissionTracks.SITE:     # ENVOY-01：办什么由玩家在地图上点【取证】【核对】
			said.emit(UiText.t("case.here_" + String(m["kind"])))
	marked.emit()


## GUILD-02：站在标着的野兽旁边 —— 「辨认足迹」每个点记一处；「脚下留痕」在同一头旁边看够两处记一头
func _look_around(node: MapNode) -> void:
	for seen in tracks.look(_run, node.id):
		for pair in waiting(&"near_beast"):
			var d := pair[0] as CommissionDef
			var key := "near:%d" % node.id
			if not _has_row(d.id, int(pair[1]), _key(key)):
				_add(d, int(pair[1]), key, "self")
		if bool(seen["full"]):
			for pair in waiting(&"watch_beast"):
				_add(pair[0] as CommissionDef, int(pair[1]), "watch:%d" % int(seen["node"]), "self")


## 站在母兽那个点上、还没了结的那几份
func _den_waiting(node: MapNode) -> Array:
	if paused or node == null or String(tracks.at(node.id).get("kind", "")) != String(CommissionTracks.DEN):
		return []
	return waiting(&"wild_family")


## 放它走，拓下足迹：当场办成
func spare(node: MapNode) -> Array:
	var out: Array = []
	for pair in _den_waiting(node):
		out.append(_add(pair[0] as CommissionDef, int(pair[1]), "den", "self", false, SPARE))
	return out


## 打赢了选定的猎物：尸体里多一份猎获证明（身上已经有一份就不再给）。由 [RunState] 在交出尸体之前调
func add_proof(node: MapNode, corpse: GridInventory) -> void:
	if paused or node == null or corpse == null or _run == null or _run.items == null:
		return
	var content: Dictionary = _run.events.last_battle.get("content", {})
	for pair in waiting(&"hunt_proof"):
		var d := pair[0] as CommissionDef
		var def := _run.items.get_def(StringName(String(d.stages[int(pair[1])].params.get("proof", ""))))
		if def == null or pick_of(d.id) == "" or String(content.get("enemy", "")) != pick_of(d.id) or _has_item(def.id):
			continue
		var inst := ItemInstance.create(def, 0)
		if not corpse.try_add(inst, true):
			corpse.grow_rows(1)
			corpse.try_add(inst, true)


func _has_item(id_: StringName) -> bool:
	return _on_board(id_) or (_run.storage != null and _run.storage.items().any(func(i: ItemInstance) -> bool: return i.def.id == id_))


func _on_board(id_: StringName) -> bool:
	return _run.board != null and _run.board.items().any(func(i: ItemInstance) -> bool: return i.def.id == id_)


## 出征前在营地选的那一样（猎物的 id）
func pick_of(cid: StringName) -> String:
	for t in tracked:
		if StringName(String(t["id"])) == cid:
			return String(t["pick"])
	return ""


## 撤离时证明还在棋盘上，才算带回
func _bring_proof() -> void:
	for pair in waiting(&"hunt_proof"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		if _on_board(StringName(String(d.stages[s].params.get("proof", "")))):
			_add(d, s, "proof", "self")
#endregion


## 342 B2：走进一个点 —— 带着的到访委托（类型对得上的；342 B3：`params.search_kind` 认材料点那一种）各记一处；同一局同一处只记一次
func on_visit(node: MapNode) -> Array:
	if paused:
		return []
	var out: Array = []
	if node == null or _run == null:
		return out
	for pair in waiting(&"visit_nodes"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		var key := "node:%d" % node.id
		if String(d.stages[s].params.get("per", "")) == "glade":     # COMM-02：同一块空地只记一次；没有空地的图不算
			var glade := glade_of(node)
			if glade < 0:
				continue
			key = "glade:%d" % glade
		elif String(d.stages[s].params.get("per", "")) == "low_side":     # COMM-03：船往哪边歪就算哪边，一边只记一次；放平、船中、高舷不算
			var hull := HullModule.of(_run)
			if hull == null or not hull.on_low(node):
				continue
			key = "low:%d" % hull.low()
		elif String(d.stages[s].params.get("per", "")) == "chapter":     # NOTE-04：`side` = 只认小型区域，每处只记一次，跨几局也是
			if not bool(d.stages[s].params.get("side", false)) or SideAreas.is_side(_run.chapter):
				out.append_array(_add_once(d, s, String(_run.chapter.id)))
			continue
		var want := String(d.stages[s].params.get("type", ""))
		if want != "" and String(NodeEvents.effective_type(node)) != want and String(node.type) != want:
			continue
		if bool(d.stages[s].params.get("top", false)) and not is_top(node):     # COMM-01
			continue
		var kind := String(d.stages[s].params.get("search_kind", ""))     # 342 B3：材料点（矿点、林地……）
		if kind != "" and not ResourceNodes.offers(node, kind):     # 456：能搜这一种的资源点就算
			continue
		if not _has_row(d.id, s, _key(key)):
			out.append(_add(d, s, key, "self"))
	out.append_array(_on_visit_kind(node))     # NOTE-01
	ways()     # NOTE-02：还没指定撤离点的在这时定下来
	if not waiting(&"one_trip").is_empty():
		trip.on_visit(_run, node)     # NOTE-03
	out.append_array(on_trip(null, [], null, node))     # JOINT-01
	return out


## COMM-01：这个点在不在最上一层（按层排的图才有层；别的图都不算）
func is_top(node: MapNode) -> bool:
	var rows_ := int(_run.map.layout_meta.get("rows", 0)) if _run != null and _run.map != null else 0
	return node != null and rows_ > 1 and int(node.layout.get("row", -1)) == rows_ - 1


## COMM-02：这个点在第几块空地（没有空地的图、路上的点 = -1）
func glade_of(node: MapNode) -> int:
	var glades: Array = _run.map.layout_meta.get("glades", []) if _run != null and _run.map != null else []
	var row := int(node.layout.get("row", -1)) if node != null else -1
	return row if row >= 0 and row < glades.size() else -1


#region COMM-02 在点上留下一件东西
## 站在这儿能留下的那一件（带着这种委托、点的类别对、背包里有）；没有 = null
func leave_ready() -> ItemInstance:
	if paused or _run == null or _run.current_node() == null:
		return null
	var node := _run.current_node()
	for pair in waiting(&"leave_item"):
		var p := (pair[0] as CommissionDef).stages[int(pair[1])].params
		if String(NodeEvents.effective_type(node)) != String(p.get("type", "")):
			continue
		for c: ItemContainer in [_run.board, _run.storage]:
			for raw in c.items():
				var inst := raw as ItemInstance
				if String(inst.def.id) == String(p.get("id", "")) and not inst.is_pinned() and not inst.is_issued() and not inst.is_locked_by_player():
					return inst
	return null


## 留下一件（一摞只拿一份），这一步当场成立。返回记上的那几份（同 [method inspect]）
func leave() -> Array:
	var out: Array = []
	var inst := leave_ready()
	if inst == null:
		return out
	for pair in waiting(&"leave_item"):
		var d := pair[0] as CommissionDef
		if String(d.stages[int(pair[1])].params.get("id", "")) == String(inst.def.id):
			out.append(_add(d, int(pair[1]), "left:%d:%d" % [_run.current_node().id, inst.uid], "self"))
	var from: ItemContainer = _run.board if _run.board.has_item(inst.uid) else (_run.storage as ItemContainer)
	if inst.def.stackable and inst.stack_count() > 1:
		inst.set_stack(inst.stack_count() - 1)
	else:
		preload("res://core/run/scavenger_bundle.gd").take_one(from, inst.uid)     # CHK-1225-151：捆里记的编号一起减
	return out
#endregion


## 「每张图一次」「每种来头一次」（[constant Commissions.ONCE_KEYS]）：[param what] 以前几局和这一局都没记过才记；空的不记
func _add_once(d: CommissionDef, stage: int, what: String) -> Array:
	var key := String(Commissions.ONCE_KEYS[String(d.stages[stage].params["per"])]) % what
	if what == "" or _has_row(d.id, stage, key) or _maps_before(d.id, stage).has(what):
		return []
	return [_add(d, stage, key, "self", false)]


## 出征前这一步已经记过哪几个（图、来头，[method Commissions.maps_done]）
func _maps_before(cid: StringName, stage: int) -> Array:
	for t in tracked:
		if StringName(String(t["id"])) == cid and int(t["stage"]) == stage:
			return t.get("maps", [])
	return []


## COMM-01：在这个点的火堆点着了火 —— 同一处火堆一局只记一次
func on_fire(node: MapNode) -> Array:
	var out: Array = []
	if paused or _run == null or node == null:
		return out
	var key := "fire:%d" % node.id
	for pair in waiting(&"light_fire"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		if not _has_row(d.id, s, _key(key)):
			out.append(_add(d, s, key, "self"))
	return out


## NOTE-01：带着的「到访几种」—— 这个点的类别这一局头一回到就记一种
func _on_visit_kind(node: MapNode) -> Array:
	var out: Array = []
	var kind := String(NodeEvents.effective_type(node))
	if kind == "":
		return out
	var key := "kind:%s" % kind
	for pair in waiting(&"visit_kinds"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		if not _has_row(d.id, s, _key(key)):
			out.append(_add(d, s, key, "self"))
	return out


## NOTE-01：神坛开了（看过就算，不要求献祭）—— 带着的「问路」各记一座（同一座只记一次）
func on_altar_seen(node: MapNode) -> Array:
	if paused:
		return []
	var out: Array = []
	if node == null or _run == null:
		return out
	out.append_array(on_trip(node))     # JOINT-01
	var key := "altar_seen:%d" % node.id
	for pair in waiting(&"altar_visit"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		if not _has_row(d.id, s, _key(key)):
			out.append(_add(d, s, key, "self"))
	return out


## 真到了营地的几件 [param carried]：「带出几种」各记一次。撤离时是带出的全部，接着走（LINK-01）时是先送回去的
func on_home(carried: Array) -> Array:
	var out: Array = []
	if paused or _run == null:
		return out
	for pair in waiting(&"carry_kinds"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		var p := d.stages[s].params
		var per_item := String(p.get("per", "")) == "item"
		if bool(p.get("night", false)) and _run.night.is_empty():     # NOTE-04：夜里出发的才算
			continue
		for raw in carried:
			var inst := raw as ItemInstance
			if inst == null or inst.def == null or not carry_match(p, inst.def):
				continue
			for n in (inst.stack_count() if per_item else 1):
				var key := "carry:%s" % (("%d:%d" % [inst.uid, n]) if per_item else String(inst.def.id))
				if progress(d.id, s) >= maxi(1, d.stages[s].count):
					break
				if not _has_row(d.id, s, _key(key)):
					out.append(_add(d, s, key, "self"))
	return out


## LINK-01：离开第一张图 —— 当场算数的和送回营的先并进局外；要整趟带回去的、「同一局」没凑够的留到最后。
## 一份委托前面的留着，后面的也留着（并的时候按步走）。返回 {"credit": [...], "hold": [...]}
## [param big] = 首领的大件也送回去了（NOTE-04）
func split_leg(sent: Array, big: bool = false) -> Dictionary:
	var out := {"credit": [], "hold": []}
	if paused:
		return out
	var from := rows.size()
	on_home(sent)
	if big:
		on_trophy()
	var held := {}
	for i in rows.size():
		var row := rows[i]
		var cid := StringName(String(row["id"]))
		var d := Commissions.def(cid)
		var at := int(row["stage"])
		if d == null or at < 0 or at >= d.stages.size():
			continue
		var st := d.stages[at]
		var short := bool(st.params.get("one_run", false)) and progress_here(cid, at) < maxi(1, st.count)
		if held.has(cid) or short or (st.where == CommissionStage.CARRY and i < from):
			held[cid] = true
			out["hold"].append(row.duplicate())
		else:
			out["credit"].append(row.duplicate())
	return out


## NOTE-04：首领留下的大件带回营地了。撤离时由 [method GameFlow._merge_commissions] 调，先送回营的由 [method split_leg] 调
func on_trophy() -> Array:
	return [] if paused or _run == null else _once(&"trophy_home", "trophy")


## NOTE-01：成功撤离时带出的东西 —— 带着的「带出几种」各按自己的条件记：同一种只记一次（`per` = "item" 时按件记）。
## 撤离结算前由 [method GameFlow._merge_commissions] 调；没撤离不调（这一步是带回的）
func on_extract(carried: Array) -> Array:
	if paused:
		return []
	var out: Array = []
	if _run == null:
		return out
	_bring_proof()     # GUILD-01
	out.append_array(on_home(carried))
	out.append_array(on_trip(null, carried))     # JOINT-01
	out.append_array(_on_leave())     # NOTE-02
	return out


#region JOINT-01 联合委托：同一局里做齐几样
## 走到一个点、开了神坛（[param altar]）、带着 [param carried] 撤离时各问一次：每一样做成了记一次，先后不限
## NOTE-03：[param shop] = 刚打开的店，[param here] = 刚走到的点
func on_trip(altar: MapNode, carried: Array = [], shop: MapNode = null, here: MapNode = null) -> Array:
	var out: Array = []
	if paused or _run == null:
		return out
	for pair in waiting(&"one_trip"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		var parts: Array = d.stages[s].params.get("parts", [])
		for i in parts.size():
			if not _has_row(d.id, s, _key("part:%d" % i)) and (_part_done(parts[i], altar) or trip.done(_run, parts[i], d.stages[s].params, shop, here, carried)):
				out.append(_add(d, s, "part:%d" % i, "self"))
	return out


func _part_done(part: Dictionary, altar: MapNode) -> bool:
	if part.has("visit"):
		return _count_kind(String(part["visit"]), _run.travel.arrivals.keys()) >= int(part.get("count", 1))
	if part.has("altar"):
		return altar != null and _holds(part.get("hold", []))
	return false


## NOTE-03：打开一家店（随行商人不算店）；成交一次再问一遍
func _on_shop(node: MapNode, session: ShopSession) -> void:
	if node == null or session == null or session.private or _run.board == null:
		return
	session.dealt.connect(func(_got: Array, _gave: Array, _paid: int, _change: int) -> void: on_trip(null))
	if paused or waiting(&"one_trip").is_empty():
		return
	trip.on_shop(_run, node)
	on_trip(null, [], node)


func _count_kind(kind: String, ids: Array) -> int:
	return ids.filter(func(nid: int) -> bool:
		var n := _run.map.get_node(nid) if _run.map.has_node(nid) else null
		return n != null and (ResourceNodes.is_resource(n) if kind == "resource" else String(NodeEvents.effective_type(n)) == kind)).size()


## 背包里有没有其中一样（没写 = 不用带）
func _holds(ids: Array) -> bool:
	return ids.is_empty() or (_run.board != null and _run.board.items().any(func(it: ItemInstance) -> bool: return ids.has(String(it.def.id))))


## 这一局的图上根本没有要去的地方
func trip_lacking(cid: StringName) -> bool:
	var s := stage_of(cid)
	var d := Commissions.def(cid)
	if d == null or _run == null or _run.map == null or s < 0 or s >= d.stages.size():
		return false
	match d.stages[s].goal:     # NOTE-02
		&"rest_exit":
			return exit_of(cid) < 0
		&"donate_meal":
			return _count_kind("rest", _run.map.node_ids()) < 1
		&"use_aid":
			var lv := LevelModule.of(_run)
			return lv == null or lv.rerolls_total() + lv.skips_total() <= 0
	if d.stages[s].goal != &"one_trip":
		return false
	for part: Dictionary in d.stages[s].params.get("parts", []):
		var kind := "rest" if part.has("altar") else String(part.get("visit", ""))
		if kind != "" and _count_kind(kind, _run.map.node_ids()) < int(part.get("count", 1)):
			return true
		if JointTrip.lacking(_run, part):
			return true
	return false
#endregion


#region NOTE-02 六种新纸条里在局里办的四种（[SecondNotes]）
## 撤离那一刻：货捆还在背包里的、到过休息点又站在指定撤离点上的，各记一次
func _on_leave() -> Array:
	var out: Array = []
	if holds_parcel():
		out.append_array(_once(&"carry_parcel", "parcel"))
	for pair in waiting(&"rest_exit"):
		var d := pair[0] as CommissionDef
		if _run.travel != null and _run.travel.current_id == exit_of(d.id) and _count_kind("rest", _run.travel.arrivals.keys()) > 0:
			out.append(_add(d, int(pair[1]), "way", "self"))
	return out


## 带着的 [param goal] 各记一次，一局只记一次
func _once(goal: StringName, key: String) -> Array:
	var out: Array = []
	for pair in waiting(goal):
		var d := pair[0] as CommissionDef
		if not _has_row(d.id, int(pair[1]), _key(key)):
			out.append(_add(d, int(pair[1]), key, "self"))
	return out


func holds_parcel() -> bool:
	return _run != null and _run.board != null and _run.board.items().any(func(it: ItemInstance) -> bool: return SecondNotes.is_parcel(it))


## 出征时带上了货捆、却没能带出去的那几份（结算时作废，[method SecondNotes.spoil]）
func spoiled(extracted: bool) -> Array[StringName]:
	var out: Array[StringName] = []
	if _run == null or not _run.item_sources.values().any(func(r: Dictionary) -> bool: return String(r.get("def", "")) == String(SecondNotes.PARCEL)):
		return out
	for pair in _tracked_with(&"carry_parcel"):
		if not extracted or progress_here(pair[0].id, int(pair[1])) == 0:
			out.append(pair[0].id)
	return out


## 带进来时停在 [param goal] 这一步的，做没做完都算
func _tracked_with(goal: StringName) -> Array:
	var out: Array = []
	for t in tracked:
		var d := Commissions.def(StringName(String(t["id"])))
		var s := int(t["stage"])
		if d != null and s >= 0 and s < d.stages.size() and d.stages[s].goal == goal:
			out.append([d, s])
	return out


## 返程路标指定的撤离点：第一次问的时候定下来，之后不变。先挑免费的；从脚下到不了任何「休息点再到撤离点」= -1
func exit_of(cid: StringName) -> int:
	for t in tracked:
		if StringName(String(t["id"])) != cid:
			continue
		if not t.has("exit"):
			if _run == null or _run.map == null or _run.travel == null or not _run.map.has_node(_run.travel.current_id):
				return -1
			t["exit"] = _pick_exit(String(cid))
		return int(t["exit"])
	return -1


func _pick_exit(salt: String) -> int:
	var free: Array[int] = []
	var paid: Array[int] = []
	var near := MapNavigator.distance_map(_run.map, _run.travel.current_id)
	for r: int in near:
		if NodeEvents.effective_type(_run.map.get_node(r)) != &"rest":
			continue
		for e: int in MapNavigator.distance_map(_run.map, r):
			var n := _run.map.get_node(e)
			if NodeEvents.effective_type(n) != &"extract" or free.has(e) or paid.has(e) or _run.hooks.extract_closed(n):
				continue
			(free if _is_free(n) else paid).append(e)
	var pool := free if not free.is_empty() else paid
	pool.sort()
	return pool[posmod(hash([_run.run_id, salt]), pool.size())] if not pool.is_empty() else -1


## 返程路标现在怎么走：[{"name", "from", "to", "steps"（走不到了 = -1）, "rested": 到过休息点没有}]（状态石板、撤离确认框写它）
func ways() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if paused or _run == null or _run.travel == null:
		return out
	for pair in waiting(&"rest_exit"):
		var d := pair[0] as CommissionDef
		var to := exit_of(d.id)
		if to >= 0:
			var steps := MapNavigator.distance_map(_run.map, _run.travel.current_id)
			out.append({"name": Names.of(d), "from": _run.travel.current_id, "to": to, "steps": int(steps.get(to, -1)),
				"rested": _count_kind("rest", _run.travel.arrivals.keys()) > 0})
	return out


## 能留下的那一份：出征时自己带的普通餐食，价值最低的先给。没有 = null
func spare_meal() -> ItemInstance:
	var best: ItemInstance = null
	if _run == null or _run.board == null:
		return best
	for it: ItemInstance in _run.board.items():
		if it.def == null or it.def.rarity > 0 or not it.def.has_tag(FoodModule.TAG) or not FoodModule.is_edible(it.def) or it.is_locked_by_player() or it.is_reserved() \
				or not OWN_SOURCES.has(String((_run.item_sources.get(str(it.uid), {}) as Dictionary).get("source", ""))):
			continue
		if best == null or ItemValue.of(it.def) < ItemValue.of(best.def) or (ItemValue.of(it.def) == ItemValue.of(best.def) and it.uid < best.uid):
			best = it
	return best


func can_donate(node: MapNode) -> bool:
	return not paused and node != null and _run != null and NodeEvents.effective_type(node) == &"rest" \
		and not waiting(&"donate_meal").is_empty() and spare_meal() != null


## 留下一份：从背包里拿走，当场成立
func donate(node: MapNode) -> Array:
	if not can_donate(node):
		return []
	var meal := spare_meal()
	if meal.stack_count() > 1:
		meal.set_stack(meal.stack_count() - 1)
		_run.board.touch()
	else:
		_run.board.remove(meal.uid)
	_run.refresh_encumbrance()
	return on_meal_given()


## 有一份自带的口粮给出去了（留在休息点，或随行救护交给伤员）
func on_meal_given() -> Array:
	return [] if paused or _run == null else _once(&"donate_meal", "meal")


## 升级选牌时重选或跳过了一次
func on_aid() -> Array:
	return [] if paused or _run == null else _once(&"use_aid", "aid")
#endregion


## NOTE-01：「同一局」的步骤（`params.one_run`）这一局没凑够就不往局外并：下一局从零数。撤离结算前调
func drop_short_runs() -> void:
	var keep: Array[Dictionary] = []
	for r in rows:
		var cid := StringName(String(r["id"]))
		var s := int(r["stage"])
		var d := Commissions.def(cid)
		if d != null and s >= 0 and s < d.stages.size() and bool(d.stages[s].params.get("one_run", false)) \
				and progress_here(cid, s) < maxi(1, d.stages[s].count):
			continue
		keep.append(r)
	rows = keep


## NOTE-01：这件东西算不算「带出几种」要的那一类
static func carry_match(p: Dictionary, def: ItemDef) -> bool:
	if def == null or def.is_bag or def.is_commission() or def.is_token():
		return false
	var ids: Array = p.get("ids", [])
	if not ids.is_empty() and not ids.has(String(def.id)):
		return false
	for t in p.get("tags", []):
		if not def.has_tag(StringName(String(t))):
			return false
	for t in p.get("not_tags", []):
		if def.has_tag(StringName(String(t))):
			return false
	if p.has("material") and not (def.has_tag(&"material") and String(def.material) == String(p["material"])):     # FACTION-03 回程车：指定一类材料
		return false
	if p.has("rarity_max") and def.rarity > int(p["rarity_max"]):
		return false
	return true


#region ENVOY-01：标出来的点、取证、卖出本局捡的货
## 站在标出来的点上能办的一件：[委托定义, 第几步]；没有 = 空。取证（`testify`）、现场核对（`verify`）
func case_at(node: MapNode) -> Array:
	var goal: Variant = CommissionTracks.GOALS.find_key(StringName(String(tracks.at(node.id).get("kind", "")))) if node != null and not paused else null
	return open_cases(goal).front() if goal in [&"testify", &"verify"] and not open_cases(goal).is_empty() else []


## [param goal] 这种还没办的（取证：已经取走一样的不算）
func open_cases(goal: StringName) -> Array:
	return waiting(goal).filter(func(pair: Array) -> bool: return not taken_here.has("%s|%d" % [(pair[0] as CommissionDef).id, int(pair[1])]))


## 取证：[param what] = relic（实物）/ rubbing（拓印）。只取一样，放在脚边（作者 12-05：直接给的东西都落在地上）。返回取到的那一件
func testify(node: MapNode, what: StringName) -> ItemInstance:
	var pair := case_at(node)
	if pair.is_empty() or not [&"relic", &"rubbing"].has(what):
		return null
	var d := pair[0] as CommissionDef
	var s := int(pair[1])
	var def := _run.items.get_def(StringName(String(d.stages[s].params.get(String(what), "")))) if d.stages[s].goal == &"testify" and _run.items != null else null
	if def == null:
		return null
	var inst := ItemInstance.create(def)
	taken_here["%s|%d" % [d.id, s]] = String(what)
	refresh_marks()
	_run.storage.admit(inst)
	progressed.emit(d.id, s, false)
	return inst


## 撤离时：取到的那一件还在背包里就算带回（丢在路上的不算，下一局重来）。由 [method GameFlow._merge_commissions] 调
func on_testimony() -> void:
	for pair in waiting(&"testify"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		var what := String(taken_here.get("%s|%d" % [d.id, s], ""))
		var want := StringName(String(d.stages[s].params.get(what, "")))
		if what != "" and _on_board(want):
			_add(d, s, "testimony", "self", true, StringName(what))


## 现场核对：点错返回空，可以再点
func compare(node: MapNode, line: int) -> Dictionary:
	var pair := case_at(node)
	if pair.is_empty():
		return {}
	var d := pair[0] as CommissionDef
	var s := int(pair[1])
	if d.stages[s].goal != &"verify" or line != CaseFile.odd(d.stages[s].params, 0):
		return {}
	var got := _add(d, s, "node:%d" % node.id, "self")
	refresh_marks()
	return got


func _watch_shop(session: ShopSession) -> void:
	if session != null and not session.dealt.is_connected(_on_dealt):
		session.dealt.connect(_on_dealt)


func _on_dealt(_got: Array, gave: Array, _paid: int, _change: int) -> void:
	for item: ItemInstance in gave:
		on_sold(item)


## 在店里卖掉（或按执照交掉）一件：本局捡的才记，同一件买回来再卖不重复记
func on_sold(item: ItemInstance) -> void:
	if paused or _run == null or item == null:
		return
	if not KitModule.SEAL_FROM.has(String((_run.item_sources.get(str(item.uid), {}) as Dictionary).get("source", ""))):
		return
	for pair in waiting(&"sell_found"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		if not _has_row(d.id, s, _key("sold:%d" % item.uid)):
			_add(d, s, "sold:%d" % item.uid, "self")
#endregion


## 377：在神坛献祭了一次 —— 带着的献祭委托各记一处（同一座神坛只记一次）
func on_offer(node: MapNode) -> Array:
	if paused:
		return []
	var out: Array = []
	if _run == null:
		return out
	var key := "altar:%d" % (node.id if node != null else -1)
	for pair in waiting(&"altar_offer"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		if not _has_row(d.id, s, _key(key)):
			out.append(_add(d, s, key, "self"))
	return out


## 377：奉着神升到了 [param level] 级 —— 带着的修行委托各记一次（同一级只记一次；撤离才算，[constant CommissionStage.CARRY]）
func on_faith_level(level: int) -> Array:
	if paused:
		return []
	var out: Array = []
	if _run == null:
		return out
	var key := "level:%d" % level
	for pair in waiting(&"faith_levels"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		if not _has_row(d.id, s, _key(key)):
			out.append(_add(d, s, key, "self"))
	return out


## 396：奉着神撤离了 —— 带着的「奉神出征」委托各记一次（一局只记一次）。结算前由 [method GameFlow._merge_commissions] 调
func on_faith_run() -> Array:
	if paused:
		return []
	var out: Array = []
	if _run == null:
		return out
	for pair in waiting(&"faith_runs"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		if not _has_row(d.id, s, _key("run")):
			out.append(_add(d, s, "run", "self"))
	return out


## 415：这个撤离点上能不能和万神院的代表谈：带着《远道而来》这一步、这一局还没谈过。哪个撤离点都行（付费的、关了的也行，谈话不等于撤离）
func can_talk(node: MapNode) -> bool:
	if paused:
		return false
	return not _talk_targets(node).is_empty()


func _talk_targets(node: MapNode) -> Array:
	var out: Array = []
	if node == null or _run == null or NodeEvents.effective_type(node) != &"extract":
		return out
	for pair in waiting(&"envoy_talk"):
		var d := pair[0] as CommissionDef
		var s := int(pair[1])
		if not _has_row(d.id, s, _key("talk")):
			out.append(pair)
	return out


## 415：谈话 —— 点开对话那一刻记一份；这一步是带回的（[constant CommissionStage.CARRY]，作者 154 选 B），撤离成功才算，战败不算。返回记上的那几份（同 [method inspect]）
func talk(node: MapNode) -> Array:
	if paused:
		return []
	var out: Array = []
	for pair in _talk_targets(node):
		out.append(_add(pair[0] as CommissionDef, int(pair[1]), "talk", "self"))
	return out


## 按点记的几类去重键：接着走的第二张图点号从头排（LINK-01），另起一份；按件、按整趟记的照旧
const NODE_KEYS: Array[String] = ["node", "battle", "track", "near", "watch", "left", "fire", "altar_seen", "altar"]


func _key(key: String) -> String:
	var again := LinkedTrip.second(_run) and NODE_KEYS.has(key.get_slice(":", 0))
	return "%s%s/%s" % [_run.run_id, "#2" if again else "", key]


## 去重键带上这一局的 id：uid 每局从 1 重来，别的局的同号不是同一件
## （[param here] 假 = 不带：跨几局也只记一次的，COMM-01；[param choice] = 这一步玩家选的，GUILD-01）
func _add(d: CommissionDef, stage: int, key: String, via: String, here: bool = true, choice: StringName = &"") -> Dictionary:
	var row := {"id": String(d.id), "stage": stage, "key": _key(key) if here else key, "via": via}
	if choice != &"":
		row["choice"] = String(choice)
	rows.append(row)
	var step_done := progress(d.id, stage) >= maxi(1, d.stages[stage].count)
	progressed.emit(d.id, stage, step_done)
	return {"id": String(d.id), "stage": stage, "goal": String(d.stages[stage].goal), "finished": stage_of(d.id) >= d.stages.size()}


## 局内小牌的几行：[{"id", "name", "text": 这一步做什么, "done": 这一步一共做到几（带上之前几局）, "need": 要几, "finished": 全做完了}]
func lines() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t in tracked:
		var cid := StringName(String(t["id"]))
		var d := Commissions.def(cid)
		if d == null:
			continue
		var s := stage_of(cid)
		var finished := s >= d.stages.size()
		var shown := mini(s, d.stages.size() - 1)
		var need := maxi(1, d.stages[shown].count)
		out.append({"id": String(cid), "name": Names.of(d), "text": Commissions.stage_text(d, shown, String(t["pick"])),
			"done": need if finished else progress(cid, s), "need": need, "finished": finished})
	return out


func to_dict() -> Dictionary:
	var out := {"tracked": tracked.duplicate(true), "rows": rows.duplicate(true)}
	if not taken_here.is_empty():
		out["taken_here"] = taken_here.duplicate()
	if not tracks.is_empty():
		out["tracks"] = tracks.to_dict()
	var more := trip.to_dict()
	if not more.is_empty():
		out["trip"] = more
	return out


func restore(d: Dictionary) -> void:
	tracked.clear()
	rows.clear()
	taken_here = {}
	for k in d.get("taken_here", {}):
		taken_here[String(k)] = String(d["taken_here"][k])
	for raw in d.get("tracked", []):
		if raw is Dictionary:
			tracked.append(_track_of(raw))
	for raw in d.get("rows", []):
		if raw is Dictionary:
			var row := {"id": String(raw.get("id", "")), "stage": int(raw.get("stage", 0)), "key": String(raw.get("key", "")), "via": String(raw.get("via", "self"))}
			if raw.has("choice"):
				row["choice"] = String(raw["choice"])
			rows.append(row)
	trip.restore(d.get("trip", {}) if d.get("trip", null) is Dictionary else {})
	if d.get("tracks", null) is Dictionary:
		tracks.restore(d["tracks"])
