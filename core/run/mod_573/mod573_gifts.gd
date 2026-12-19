## MOD-573：选牌赠物 → LevelModule.gifted → 地图屏 _on_card_gift（攒进队列，第一件时延到帧末 _show_gifts）→ 弹窗行 → close_gifts。
## 游戏（导演）由测试 / 工具经 Callable 造出来；这里只按方法名驱动、读字段，接 gifted 信号（接在地图屏之后：先由它入队，再由这里记）。
## 帧由这里推：帧末先跑地图屏延到帧末的那次 _show_gifts（入队时队列从空变 1 才排一次，和宿主一样），再摘掉已 queue_free 的叠层。
## 按实例标识对照：每次信号、每个弹窗的行（弹窗按入队顺序画，行与实例一一对应）、实际去向（地面 / 背包 / 都没有）。不改发放，不改宿主。
class_name Mod573Gifts
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const KIT := &"standard"
const FAITH := &"nature"
## 非角色专属、给道具的自然之神牌（药材感知、食材感知、培育）
const CARDS: Array[StringName] = [&"god_nature_herb_sense", &"god_nature_food_sense", &"god_nature_sow"]
const HARVEST := &"god_nature_harvest"

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var map: Object = null
var lv: LevelModule = null
var f := 0
var gifts: Array = []
var popups: Array = []
var frames: Array = []
var replaced: Array = []
var _pending := 0
var _inject := false
var _ground0: Dictionary = {}


static func look(cfg: Mod573Config) -> Dictionary:
	return {"why": cfg.why()}


#region 开局
## 标准出装、自由模式（不讲解）、自然之神；挑第一个入口，收掉开局选牌
static func open(make_game: Callable, prefix: String, sd: int) -> Mod573Gifts:
	var p := Mod573Gifts.new()
	p.game = make_game.call(prefix)
	p.flow = p.game.get("flow")
	p._begin(sd)
	return p


## 第几局（换局后 +1；旧局的赠物到结束时不在新局里是对的）
var run_no := 0


func _begin(sd: int) -> bool:
	var ch := (load(CHAPTER) as ChapterDef).duplicate() as ChapterDef
	ch.coaches = {}
	flow.chapters = [ch] as Array[ChapterDef]
	var kit: LoadoutDef = null
	for l in flow.loadouts:
		if l.id == KIT:
			kit = l
	run = flow.begin(ch, kit, sd, [] as Array[int], null)
	run_no += 1
	if run == null:
		return false
	map = game.call("base")
	if run.phase == RunState.Phase.PICK_SPAWN:
		map.call("pick_spawn", run.map.entry_ids[0])
	lv = LevelModule.of(run)
	_dismiss_opening()
	run.choose_starting_faith(FAITH)
	lv.gifted.connect(_on_gifted)
	_ground0 = _where_all()
	return true


func _dismiss_opening() -> void:
	if lv != null:
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	if map.get("_level_pick") != null:
		map.call("_drop_level_pick")
	purge()


func close() -> void:
	if lv != null and lv.gifted.is_connected(_on_gifted):
		lv.gifted.disconnect(_on_gifted)
	if game != null and is_instance_valid(game):
		game.call("queue_free")
#endregion


#region 记
## 一件道具现在在哪：地面 / 背包 / 都没有
func where(uid: int) -> String:
	if run.storage.has_item(uid):
		return "ground"
	if run.board.get_item(uid) != null:
		return "board"
	return "none"


func _where_all() -> Dictionary:
	var out := {}
	for inst in run.board.items():
		out[(inst as ItemInstance).uid] = "board"
	for inst in run.storage.items():
		out[(inst as ItemInstance).uid] = "ground"
	return out


func _on_gifted(inst: ItemInstance, on_ground: bool) -> void:
	var q: Array = map.get("_gift_queue")
	var scheduled: bool = q.size() == 1 and q[0] == inst
	if scheduled:
		_pending += 1
	gifts.append({"f": f, "uid": inst.uid if inst != null else -1, "def": String(inst.def.id) if inst != null and inst.def != null else "",
		"name": Names.of(inst.def) if inst != null and inst.def != null else "", "says_ground": on_ground, "at": where(inst.uid) if inst != null else "none",
		"queue": q.size(), "scheduled": scheduled, "injected": _inject, "run": run_no})


## 弹窗里的行（名字），按画的顺序
static func popup_rows(pop: Object) -> Array:
	var out: Array = []
	if pop == null or not is_instance_valid(pop):
		return out
	var first: Array = (pop as Node).find_children("Gift", "", true, false)
	if first.is_empty():
		return out
	for row: Node in (first[0] as Node).get_parent().get_children():     # 同名的行会被引擎改名，按列里的横排取
		if not row is HBoxContainer:
			continue
		for c in row.get_children():
			if c is Label:
				out.append((c as Label).text)
	return out


func popup_open() -> bool:
	var pop: Variant = map.call("gift_popup")
	return pop != null and is_instance_valid(pop) and not (pop as Node).is_queued_for_deletion()


## 帧末：先跑排着的 _show_gifts（入队顺序 = 行顺序，画之前把队列里的实例记下），再摘掉已 queue_free 的叠层
func frame_end(tag: String = "") -> Dictionary:
	for i in _pending:
		var q: Array = (map.get("_gift_queue") as Array).duplicate()
		var was_open := popup_open()
		var old_uids: Array = (popups[-1]["uids"] as Array) if was_open and not popups.is_empty() else []
		map.call("_show_gifts")
		var pop: Variant = map.call("gift_popup")
		var row := {"f": f, "uids": q.map(func(x: ItemInstance) -> int: return x.uid), "want": q.map(func(x: ItemInstance) -> String: return Names.of(x.def)),
			"rows": popup_rows(pop), "id": (pop as Object).get_instance_id() if pop != null else 0, "replaced": old_uids}
		popups.append(row)
		if was_open:
			replaced.append({"f": f, "old": old_uids, "new": row["uids"]})
	_pending = 0
	purge()
	var s := sample(tag)
	frames.append(s)
	f += 1
	return s


## 摘掉已 queue_free 的叠层（手动推帧时它们留到帧末才真正释放）
func purge() -> void:
	for c: Node in (map as Node).get_children():
		if c.is_queued_for_deletion():
			(map as Node).remove_child(c)


func sample(tag: String) -> Dictionary:
	var pop: Variant = map.call("gift_popup")
	return {"f": f, "tag": tag, "queue": (map.get("_gift_queue") as Array).size(), "popup": popup_open(), "rows": popup_rows(pop) if popup_open() else [],
		"ground": run.storage.items().size(), "bag": run.board.items().size(), "gifts": gifts.size()}
#endregion


#region 动作
## 升一级并弹出选牌（测试安排：直接加经验到下一级）
func level_up() -> bool:
	lv.gain(float(lv.progress().y) / lv.mult() + 0.5, &"mod573")
	return bool(map.call("show_level_pick"))


## 选牌里拿 [param cid]：[param replace] 假 = 只在它自然出现时拿（找不到返回假）；真 = 把第一张换成它（测试安排）
func pick(cid: StringName, replace: bool) -> bool:
	var panel: Object = map.call("level_pick_panel")
	if panel == null:
		return false
	var offer := lv.offer()
	var at := offer.find(cid)
	if replace:
		lv.offer_ids[0] = String(cid)
		at = 0
	if at < 0:
		return false
	panel.call("choose", at)
	if bool(map.call("level_pick_open")):
		map.call("close_level_pick")
	return true


## 收获：打完一场时按身上新生层数给自然系道具（宿主结算入口，战报是构造的：新生 = every × [param n]）
func harvest(n: int) -> void:
	var every := maxf(1.0, lv.card_value(HARVEST, "every", 40.0))
	var res := BattleResult.new()
	res.final = {"sides": [{"buffs": {String(NatureCycle.RENEWAL): int(every) * n}}, {"buffs": {}}]}
	NatureCyclePerk.settle(lv, res)


## 宿主发放函数直调（不经牌）：[param ids] 各给一件
func give(ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		var got := NatureGifts.give(run, run.items.get_def(StringName(id)))
		if got != null:
			out.append(got.uid)
	return out


## 注入：只发信号，不放东西（没有真实来源，只作对照）
func inject(id: StringName) -> int:
	var inst := ItemInstance.create(run.items.get_def(id))
	_inject = true
	lv.gifted.emit(inst, true)
	_inject = false
	return inst.uid


## 真实换局：这一局输掉 → 结算 → 看完回局外 → 再开一局（底屏换成新的地图屏）
func new_run(sd: int) -> bool:
	if lv.gifted.is_connected(_on_gifted):
		lv.gifted.disconnect(_on_gifted)
	var old_lv := lv
	var old_map := map
	run.events.defeated.emit(&"battle")
	var guard := 0
	while GameFlow.is_overlay(flow.screen) and guard < 20:
		guard += 1
		flow.resume()
	if flow.screen != GameFlow.Screen.META:
		if flow.result != null:
			flow.finish_result()
		else:
			flow.show_meta()
	purge()
	var ok := _begin(sd)
	_old = {"lv": old_lv, "map_same": map == old_map, "old_connected_to_new": old_lv.gifted.is_connected(Callable(map, "_on_card_gift"))}
	return ok


var _old: Dictionary = {}
#endregion


#region 情形
static func scenes() -> Array:
	return ["single_natural", "single_replace", "same_frame", "same_name", "overlap", "reopen", "new_run", "inject"]


## 自然出现：在 [param seeds] 里找第一局、升一级时选牌里自然就有给道具的牌的种子；返回 {seed, card} 或空
static func find_natural(make_game: Callable, seeds: Array) -> Dictionary:
	var empty := {}
	for sd: int in seeds:
		var p := Mod573Gifts.open(make_game, "m573_find", sd)
		var hit := {}
		if p.run != null and p.level_up():
			for cid in p.lv.offer():
				if CARDS.has(cid):
					var n := p.pool_size(cid)
					if n > 0:
						hit = {"seed": sd, "card": String(cid), "pool": n}
						break
					empty[String(cid)] = sd     # 选牌里有、可这局它能给的东西是空的（选了也不给）
		p.close()
		if not hit.is_empty():
			hit["empty_pool"] = empty
			return hit
	return {"empty_pool": empty}


## 这张牌在这一局能给的东西有几样（宿主同一个池子）
func pool_size(cid: StringName) -> int:
	var kind: StringName = {&"god_nature_herb_sense": &"herb", &"god_nature_food_sense": &"ingredient", &"god_nature_sow": &"seed"}.get(cid, &"")
	return NatureGifts.pool(run, kind).size() if kind != &"" else 0


static func run_scene(name: String, make_game: Callable, sd: int, natural: Dictionary = {}) -> Dictionary:
	var use := int(natural.get("seed", sd)) if name == "single_natural" else sd
	var p := Mod573Gifts.open(make_game, "m573_" + name, use)
	var out := {"name": name, "seed": use, "ok": p.run != null, "steps": []}
	if p.run == null:
		p.close()
		return out
	var st: Array = out["steps"]
	match name:
		"single_natural":
			out["kind"] = "自然出现"
			out["empty_pool"] = natural.get("empty_pool", {})
			if not natural.has("seed"):
				out["ok"] = false
			else:
				p.level_up()
				st.append(["选牌（自然出现 %s）" % natural["card"], p.pick(StringName(natural["card"]), false)])
				p.frame_end("选完·帧末")
				p.frame_end("下一帧")
				p.map.call("close_gifts")
				p.frame_end("关窗")
		"single_replace":
			out["kind"] = "替换候选牌"
			p.level_up()
			st.append(["选药材感知", p.pick(CARDS[0], true)])
			p.frames.append(p.sample("选完·同帧"))
			p.frame_end("帧末")
			p.map.call("close_gifts")
			p.frame_end("关窗")
		"same_frame":
			out["kind"] = "替换候选牌（收获）+ 宿主结算（构造战报）"
			p.level_up()
			st.append(["选收获", p.pick(HARVEST, true)])
			p.frame_end("选完")
			p.harvest(3)
			p.frames.append(p.sample("结算三件·同帧"))
			p.frame_end("帧末")
			p.map.call("close_gifts")
			p.frame_end("关窗")
		"same_name":
			out["kind"] = "宿主发放直调"
			st.append(["同帧给两件同名", p.give(["dried_herbs", "dried_herbs"])])
			p.frame_end("帧末")
			p.map.call("close_gifts")
			p.frame_end("关窗")
		"overlap":
			out["kind"] = "替换候选牌"
			p.level_up()
			st.append(["选药材感知", p.pick(CARDS[0], true)])
			p.frame_end("第一批帧末")
			p.level_up()
			st.append(["窗没关又选食材感知", p.pick(CARDS[1], true)])
			p.frame_end("第二批帧末")
			p.map.call("close_gifts")
			p.frame_end("关窗")
		"reopen":
			out["kind"] = "替换候选牌"
			p.level_up()
			st.append(["选药材感知", p.pick(CARDS[0], true)])
			p.frame_end("第一批帧末")
			p.map.call("close_gifts")
			p.frame_end("关窗")
			p.level_up()
			st.append(["再选食材感知", p.pick(CARDS[1], true)])
			p.frame_end("第二批帧末")
			p.map.call("close_gifts")
			p.frame_end("再关窗")
		"new_run":
			out["kind"] = "替换候选牌 + 真实换局"
			p.level_up()
			st.append(["旧局选药材感知", p.pick(CARDS[0], true)])
			p.frame_end("旧局帧末（窗开着）")
			st.append(["换局", p.new_run(sd + 1000)])
			p.frame_end("新局第一帧")
			out["old"] = {"map_same": p._old.get("map_same", true), "old_connected_to_new": p._old.get("old_connected_to_new", true)}
			var old_lv: LevelModule = p._old.get("lv", null)
			if old_lv != null:
				p._inject = true
				old_lv.gifted.emit(ItemInstance.create(p.run.items.get_def(&"dried_herbs")), true)     # 旧局的模块再发一次：新屏不该接
				p._inject = false
			p.frame_end("旧局模块发信号后")
			p.level_up()
			st.append(["新局选食材感知", p.pick(CARDS[1], true)])
			p.frame_end("新局帧末")
			p.map.call("close_gifts")
			p.frame_end("关窗")
		"inject":
			out["kind"] = "注入信号（无真实来源）"
			st.append(["只发信号", p.inject(&"dried_herbs")])
			p.frame_end("帧末")
			p.map.call("close_gifts")
			p.frame_end("关窗")
	out["gifts"] = p.gifts.duplicate(true)
	out["popups"] = p.popups.duplicate(true)
	out["frames"] = p.frames.duplicate(true)
	out["replaced"] = p.replaced.duplicate(true)
	out["silent"] = p.silent()
	out["final_at"] = {}
	for g: Dictionary in p.gifts:
		out["final_at"][int(g["uid"])] = p.where(int(g["uid"])) if int(g["run"]) == p.run_no else "old_run"
	p.close()
	return out


## 开局之后多出来、却没有发过信号的（无声发放）
func silent() -> Array:
	var said := {}
	for g: Dictionary in gifts:
		said[int(g["uid"])] = true
	var out: Array = []
	var now := _where_all()
	for uid in now:
		if not _ground0.has(uid) and not said.has(uid):
			out.append(int(uid))
	return out
#endregion


#region 判定
## 每件：弹窗里出现几次、名字对不对、去向；漏显示 / 重复显示 / 漏发 / 只显示未发 分开
static func verdict(r: Dictionary) -> Dictionary:
	var shown := {}
	var bad_rows: Array = []
	for pp: Dictionary in r.get("popups", []):
		if str(pp["rows"]) != str(pp["want"]):
			bad_rows.append("帧 %d 行与队列不符" % int(pp["f"]))
		for u in pp["uids"]:
			shown[int(u)] = int(shown.get(int(u), 0)) + 1
	var missing_show: Array = []
	var twice: Array = []
	var missing_give: Array = []
	var shown_not_given: Array = []
	for g: Dictionary in r.get("gifts", []):
		var uid := int(g["uid"])
		var n := int(shown.get(uid, 0))
		var at := String(r["final_at"].get(uid, "none"))
		if n == 0:
			missing_show.append(uid)
		elif n > 1:
			twice.append(uid)
		if at == "none" or String(g["at"]) == "none":
			if bool(g["injected"]):
				shown_not_given.append(uid)
			else:
				missing_give.append(uid)
	return {"bad_rows": bad_rows, "missing_show": missing_show, "twice": twice, "missing_give": missing_give, "shown_not_given": shown_not_given,
		"silent": r.get("silent", []), "replaced": r.get("replaced", [])}
#endregion
