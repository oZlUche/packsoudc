## MOD-626 真实游戏屏的驱动：自由模式、进阶九、种子 7，关猎手。从出生点走一条侵蚀带由浅到深的链（1 → 9 → 16 → 26，侵蚀带 0 / 1 / 2 / 3），
## 布置：中间点标走过、侵蚀档拨到指定层、下一次推进点摆到某一步落脚的前一拍 / 同拍 / 后一拍；背包放能被侵蚀的道具（预置层数）；
## 体力或倒计时摆到第几步先到；最终档场景把「仅终局」的扣金币临时打开（人工调整，走完还原）。每一项人工调整都记在 adjust 里单列。
## 地图屏真实悬停（中英，原浮窗）与点击连走（walk_to / _walk_next），逐步记推进、落脚深度、侵蚀道具、扣体力与金币，对照本卡逐步时钟与冻结起始档。
## 界面对象由测试 / 工具给的 make_game 造，这里只按方法名调。
class_name Mod626Run
extends RefCounted

const KEY := "mod626"
const CHAPTER := &"free_mode"
const DIFFICULTY := &"ascension_9"
const SEED := 7
const PLAIN := [&"battle", &"search", &"junction", &"event", &"random", &"resource", &"rest", &"elite", &"altar"]

const HOST_POINTS := [
	{"at": "core/run/action_preview.gd _preview", "use": "悬停：整条路逐步推进侵蚀档（同一套 while 推进），各落脚点按推进后的深度过门；不看侵蚀是否暂停、不分落脚前后、不找停点"},
	{"at": "core/run/map_travel.gd apply", "use": "扣行动 → ErosionField.on_action 推进 → 途经点与目的地 settle(entered = 真)；推进在结算之前"},
	{"at": "core/run/erosion/erosion_field.gd on_action / settle", "use": "按 erosion 自己的有效行动点推进，到最终档不再推进；深度 = 已侵蚀档 − 点的侵蚀带；体力扣光发 defeated"},
	{"at": "core/run/erosion/erosion_effect.gd applies", "use": "四道门：开关、起始层、仅终局、概率（概率走 erosion 随机流）"},
	{"at": "core/run/erosion/effects/erode_item_layer.gd", "use": "进阶九：深度 ≥ 2、走进来才算；合格道具等权挑一件 +1 层，到上限毁掉；没有合格道具什么也不做"},
	{"at": "core/run/modules/countdown_module.gd _on_stepped", "use": "走完一步看倒计时，归零当场失败（在侵蚀结算之后）"},
	{"at": "ui/game/map_screen.gd _on_node_hovered / walk_to / _walk_next", "use": "悬停浮窗；点击连走逐步 step_to，停下就清余路"},
	{"at": "save / load", "use": "Mod626Run.save / restore（开关）"},
]

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var notes: Array[String] = []
var adjust: Array[String] = []
var line: Array[int] = []
var _fades_before := true
var _log: Array = []
var _undo: Array = []


static func save(cfg: Mod626Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod626Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod626Config.from({})
	return Mod626Config.from(m["cfg"])


## 开关关 / 写坏：只回原因（原浮窗照常）
static func look(cfg: Mod626Config, r: RunState, path: Array[int]) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	var q := Mod626Tick.plan(r, path)
	var zh: Array[String] = []
	var en: Array[String] = []
	for row: Dictionary in q["rows"]:
		zh.append(Mod626Tick.row_line(row, "zh"))
		en.append(Mod626Tick.row_line(row, "en"))
	return {"why": "", "plan": q, "zh": Mod626Tick.line(q, "zh"), "en": Mod626Tick.line(q, "en"), "rows_zh": zh, "rows_en": en}


#region 开局
static func open(make_game: Callable, prefix: String, entry: int) -> Mod626Run:
	var r := Mod626Run.new()
	r.game = make_game.call(prefix)
	r.flow = r.game.get("flow")
	var gs: Object = r.game.get_script()
	r._fades_before = bool(gs.get("fades_allowed"))
	gs.set("fades_allowed", false)
	if r.flow.settings != null:
		r.flow.settings.ui_fades = false
	for gch in r.flow.chapters:
		if gch.grants_unlock != &"":
			r.flow.meta.grant_unlock(gch.grants_unlock)
	for i in range(1, 10):
		r.flow.meta.grant_unlock(StringName("ascension_%d" % i))
	r.flow.next_run_seed = SEED
	r.flow.new_run()
	var setup: Object = r.game.call("base")
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == CHAPTER:
			setup.call("choose_chapter", gi)
	var avail := r.flow.available_difficulties()
	for i in avail.size():
		if avail[i].id == DIFFICULTY:
			setup.call("choose_difficulty", i)
	var went: bool = setup.call("depart")
	if went and r.flow.screen == GameFlow.Screen.EVENT and bool(r.flow.last_payload.get("briefing", false)):
		r.flow.close_briefing()
	r.run = r.flow.run
	if r.run == null:
		return r
	var ms := r.map()
	if r.run.phase == RunState.Phase.PICK_SPAWN:
		ms.call("pick_spawn", entry)
	var lv := LevelModule.of(r.run)
	if lv != null:
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	if ms.get("_level_pick") != null:
		ms.call("_drop_level_pick")
	r.run.set_module_enabled(&"hunters", false)
	r.set_vit(9999)
	r.adjust.append("自由模式、进阶九、种子 %d、出生点 %d；关猎手；体力抬到 9999" % [SEED, entry])
	return r


func close() -> void:
	for u in _undo:
		(u[0] as ErosionEffect).enabled = bool(u[1])
	_undo.clear()
	if game != null and is_instance_valid(game):
		game.get_script().set("fades_allowed", _fades_before)
		game.call("queue_free")


func map() -> Object:
	return game.call("base")


func on_map() -> bool:
	return run != null and run.phase == RunState.Phase.ON_MAP


func set_vit(v: int) -> void:
	if run.vitality.maximum < v:
		run.vitality.maximum = v
	run.vitality.current = v
#endregion




#region 布置（每一项都记进 adjust）
func band_of(id: int) -> int:
	return run.map.get_node(id).erosion_band


## 路 [param p]：沿途点标走过（回头不开屏），侵蚀档拨到 [param eroded]，下一次推进挪远（之后用 push_at 摆）
func lay(p: Array[int], eroded: int) -> bool:
	line = p
	if line.is_empty():
		notes.append("没有布得开的路")
		return false
	for id in line:
		run.travel.mark_visited(id)
	var f := run.travel.erosion
	if f == null or f.mechanic == null:
		notes.append("这一局没有侵蚀")
		return false
	f.eroded_bands = mini(eroded, f.max_band)
	f.next_at_action = run.module_actions(&"erosion", run.travel.clock.total) + 100000
	var walk: Array = map().call("preview_path", line[line.size() - 1])
	adjust.append("路 %s（侵蚀带 %s）标走过；侵蚀档拨到 %d；下一次推进挪远" % [str(line), str(line.map(band_of)), f.eroded_bands])
	notes.append("地图连走的路 %s" % ("与布置相同" if str(walk) == str(line) else "不同 %s" % str(walk)))
	return str(walk) == str(line)


## 前 [param k] 步走完时的累计行动点（erosion 有效行动点）
func eff_after(k: int) -> int:
	var sp := Mod626Tick.spec(run, line)
	var t := int(sp["total"]) - int(sp["e_skip"])
	for i in k:
		t += int((sp["steps"] as Array)[i]["acts"])
	return t


## 下一次推进点摆到第 [param k] 步落脚那一拍 + [param off]（-1 前一拍 / 0 同拍 / 1 后一拍）
func push_at(k: int, off: int) -> int:
	var at := eff_after(k) + off
	run.travel.erosion.next_at_action = at
	adjust.append("下一次推进点摆到 %d（第 %d 步落脚那一拍 %+d）" % [at, k, off])
	return at


## 背包放能被侵蚀的普通道具，第 i 件预置 [param preset][i] 层（上限 3）
func arm(preset: Array) -> Array[int]:
	var out: Array[int] = []
	var ids: Array = flow.items.all_ids()
	ids.sort()
	for id in ids:
		if out.size() >= preset.size():
			break
		var def := flow.items.get_def(id)
		if def == null or def.is_bag:
			continue
		var inst := ItemInstance.create(def, 0)
		if not ItemErosion.eligible(inst):
			continue
		var placed := false
		for y in 12:
			for x in 12:
				if not placed and run.board.can_place_item(inst, Vector2i(x, y), 0):
					placed = run.board.place(inst, Vector2i(x, y), 0)
		if placed:
			for i in int(preset[out.size()]):
				ItemErosion.add(inst)
			out.append(inst.uid)
	adjust.append("背包放 %d 件能被侵蚀的道具，预置层数 %s（上限 3）" % [out.size(), str(preset)])
	return out


## 第 [param k] 步体力正好扣光（按本卡逐步时钟一定扣的累计）
func vit_at(k: int) -> void:
	set_vit(9999)
	var q := Mod626Tick.plan(run, line)
	var v := 0
	for i in k:
		v += int((q["rows"] as Array)[i]["vit"])
	set_vit(maxi(1, v))
	adjust.append("体力摆到 %d（逐步时钟下第 %d 步扣光）" % [run.vitality.current, k])


## 第 [param k] 步倒计时正好归零：把行动时钟往前拨（倒计时与侵蚀都按它算，侵蚀的推进点跟着平移）
func cd_at(k: int) -> bool:
	var cd := CountdownModule.of(run)
	if cd == null or not cd.has_countdown():
		notes.append("这一局没有倒计时")
		return false
	var f := run.travel.erosion
	var rel := f.next_at_action - run.module_actions(&"erosion", run.travel.clock.total)
	var clock := run.travel.clock
	var base := clock.total
	var best := -1
	for t in range(base, base + cd.limit() + 50):
		clock.total = t
		var sp := Mod626Tick.spec(run, line)
		var spent: Array = sp["cd_spent"]
		if spent.size() >= k and int(spent[k - 1]) >= int(sp["cd_left"]) and (k == 1 or int(spent[k - 2]) < int(sp["cd_left"])):
			best = t
			break
	if best < 0:
		clock.total = base
		notes.append("摆不出第 %d 步倒计时归零" % k)
		return false
	clock.total = best
	f.next_at_action = run.module_actions(&"erosion", best) + rel
	adjust.append("行动时钟从 %d 拨到 %d（倒计时剩 %d，第 %d 步归零）；侵蚀推进点跟着平移" % [base, best, cd.left(), k])
	return true


## 临时打开「仅终局」的扣金币（进阶九数据里关着），钱包摆到 [param funds]；close 时还原
func open_drain(funds: int) -> void:
	for e in run.travel.erosion.mechanic.effects:
		if e is ErodeDrainMoney:
			_undo.append([e, (e as ErosionEffect).enabled])
			(e as ErosionEffect).enabled = true
	if run.wallet != null:
		run.wallet.balance = funds
	adjust.append("临时打开「仅终局」扣金币（数据里关着），钱包摆到 %d；走完还原" % funds)
#endregion


#region 读数
func items() -> Dictionary:
	var out := {}
	if run.board != null:
		for inst in run.board.items():
			var it := inst as ItemInstance
			if ItemErosion.eligible(it) or it.is_pinned():
				out[it.uid] = ItemErosion.count(it)
	return out


func snap() -> Dictionary:
	return {"phase": phase_name(int(run.phase)), "at": run.travel.current_id, "clock": run.travel.clock.total, "vit": run.vitality.current,
		"items": items(), "save": RunSave.to_text(run).hash(), "rng": JSON.stringify(run.rng.to_dict()) if run.rng != null else "", "screen": screen_name(int(flow.screen))}


static func phase_name(p: int) -> String:
	for k in RunState.Phase.keys():
		if int(RunState.Phase[k]) == p:
			return String(k)
	return str(p)


static func screen_name(sc: int) -> String:
	for k in GameFlow.Screen.keys():
		if int(GameFlow.Screen[k]) == sc:
			return String(k)
	return str(sc)


## 地图屏真实悬停：浮窗文字（[param lang] 下）
func hover(id: int, lang: String) -> String:
	var keep := UiText.lang
	UiText.lang = lang
	var m := map()
	m.call("_on_node_hovered", id)
	var tip: Object = m.get("_tip")
	var s := String(tip.call("text")) if tip != null and bool(tip.call("is_showing")) else ""
	m.call("_on_node_hovered", -1)
	UiText.lang = keep
	return s


## 两份存档文本里不一样的键路径（最多往下三层）
static func save_diff(a: String, b: String) -> Array[String]:
	var out: Array[String] = []
	_diff(JSON.parse_string(a), JSON.parse_string(b), "", 0, out)
	return out


static func _diff(a: Variant, b: Variant, at: String, depth: int, out: Array[String]) -> void:
	if str(a) == str(b):
		return
	if depth < 3 and a is Dictionary and b is Dictionary:
		var keys: Array = (a as Dictionary).keys()
		for k in (b as Dictionary).keys():
			if not keys.has(k):
				keys.append(k)
		for k in keys:
			_diff((a as Dictionary).get(k), (b as Dictionary).get(k), "%s/%s" % [at, str(k)], depth + 1, out)
		return
	out.append(at)
#endregion




#region 一次走
func field_now() -> Dictionary:
	var f := run.travel.erosion
	return {"bands": f.eroded_bands, "next_at": f.next_at_action, "eff": run.module_actions(&"erosion", run.travel.clock.total), "clock": run.travel.clock.total,
		"vit": run.vitality.current, "money": run.wallet.balance if run.wallet != null else 0, "items": items()}


## [param preview] 真：悬停（中英）×2 与本卡判 ×2，核存档与随机流不变；假：不预览直接走（对照）。然后点击连走，逐步记
func go(name: String, preview: bool = true) -> Dictionary:
	var target := line[line.size() - 1]
	var op := {"name": name, "path": line.duplicate(), "preview": preview, "adjust": adjust.duplicate()}
	var s0 := snap()
	op["before"] = s0
	op["field0"] = field_now()
	if preview:
		var cfg := Mod626Config.from({})
		var lk := Mod626Run.look(cfg, run, line)
		var lk2 := Mod626Run.look(cfg, run, line)
		var hz := hover(target, "zh")
		var he := hover(target, "en")
		var hz2 := hover(target, "zh")
		var s0b := snap()
		op.merge({"plan": lk["plan"], "look": lk, "hover_zh": hz, "hover_en": he, "plan_same": str(lk) == str(lk2), "hover_same": hz == hz2,
			"save_same": s0["save"] == s0b["save"], "rng_same": s0["rng"] == s0b["rng"], "field_same": str(field_now()) == str(op["field0"])})
	else:
		op["plan"] = Mod626Tick.plan(run, line)
	_log = []
	var f := run.travel.erosion
	var cb_a := func(b: int) -> void: _log.append({"sig": "advanced", "bands": b, "eff": run.module_actions(&"erosion", run.travel.clock.total)})
	var cb_e := func(node: MapNode, d: Variant) -> void:
		_log.append({"sig": "erosion", "node": node.id, "depth": f.depth_of(node), "items": (d as Dictionary).get("eroded", []) if d is Dictionary else []})
	var cb_d := func(inst: ItemInstance, why: StringName) -> void: _log.append({"sig": "destroyed", "uid": inst.uid, "why": String(why)})
	var cb_s := func(id: int, _why: StringName) -> void:
		var x := field_now()
		x["sig"] = "stepped"
		x["node"] = id
		_log.append(x)
	f.advanced.connect(cb_a)
	f.applied.connect(cb_e)
	run.item_destroyed.connect(cb_d)
	run.stepped.connect(cb_s)
	var m := map()
	op["went"] = bool(m.call("walk_to", target))
	var guard := 0
	while bool(m.call("walking")) and guard < 10:
		guard += 1
		m.call("_walk_next")
	f.advanced.disconnect(cb_a)
	f.applied.disconnect(cb_e)
	run.item_destroyed.disconnect(cb_d)
	run.stepped.disconnect(cb_s)
	op["after"] = snap()
	op["after_text"] = RunSave.to_text(run)
	op["field1"] = field_now()
	op["phase"] = phase_name(int(run.phase))
	op["log"] = _log.duplicate()
	return judge(op)


## 逐步核：每一步落脚时的已侵蚀档、下一推进点、侵蚀命中次数与本卡逐步对得上；走到的步数 = 停点
static func judge(op: Dictionary) -> Dictionary:
	var q: Dictionary = op["plan"]
	var rows: Array = q["rows"]
	var per: Array = []
	var cur := {"hits": 0, "depths": []}
	var steps: Array = []
	for e: Dictionary in op["log"]:
		match String(e["sig"]):
			"erosion":
				cur["hits"] = int(cur["hits"]) + (e["items"] as Array).size()
				(cur["depths"] as Array).append(int(e["depth"]))
			"stepped":
				var x := e.duplicate()
				x["hits"] = cur["hits"]
				x["depths"] = cur["depths"]
				steps.append(x)
				cur = {"hits": 0, "depths": []}
	var ok_bands := true
	var ok_next := true
	var ok_hits := true
	var hits := 0
	for i in steps.size():
		var s: Dictionary = steps[i]
		hits += int(s["hits"])
		if i >= rows.size():
			ok_bands = false
			continue
		var r: Dictionary = rows[i]
		var want_next := int(r["next_after"]) if int(r["next_after"]) >= 0 else int(s["next_at"])
		var b_ok := int(s["bands"]) == int(r["bands"])
		var n_ok := int(s["next_at"]) == want_next
		## 道具耗尽之后侵蚀照样结算但不加层：真实命中 = min(一定, 剩下还能吃的)
		var room := int(r["left_before"]) if String(r["status"]) == Mod626Tick.ROW_KNOWN else 0
		var h_ok := int(s["hits"]) == mini(int(r["sure"]), maxi(0, room)) or int(r["maybe"]) > 0
		ok_bands = ok_bands and b_ok
		ok_next = ok_next and n_ok
		ok_hits = ok_hits and h_ok
		per.append({"k": i + 1, "node": s["node"], "eff": s["eff"], "bands": s["bands"], "next_at": s["next_at"], "hits": s["hits"], "depths": s["depths"], "vit": s["vit"], "money": s["money"],
			"want_bands": r["bands"], "want_next": want_next, "want_sure": r["sure"], "ok": b_ok and n_ok and h_ok})
	var lost := 0
	var a: Dictionary = op["before"]["items"]
	var b: Dictionary = op["after"]["items"]
	for u in a:
		if not b.has(u):
			lost += 1
	op["per"] = per
	op["steps"] = steps.size()
	op["hits"] = hits
	op["lost"] = lost
	op["bands_ok"] = ok_bands
	op["next_ok"] = ok_next
	op["hits_ok"] = ok_hits
	op["stop_ok"] = steps.size() == int(q["stop"])
	var v := String(q["verdict"])
	op["verdict_ok"] = (lost == 0 or v in [Mod626Tick.MAYBE, Mod626Tick.SURE]) and (lost > 0 or v != Mod626Tick.SURE)
	return op
#endregion
