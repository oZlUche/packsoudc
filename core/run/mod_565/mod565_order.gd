## MOD-565：走进有事件的点，屏幕请求 → 挂起 → 落地 → 选牌 → 释放 → 真正打开，逐帧记录。
## 导演、地图屏、流程由测试 / 工具建好传进来；这里只按方法名驱动、读字段、连信号记数。帧由调用方推进（工具等真实帧，测试手动推 _process）。
## 只读宿主，不改过场与奖励。
class_name Mod565Order
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const SCREEN_NAMES := ["主菜单", "开局", "地图", "战斗", "拾取", "搜索", "商店", "事件", "结算", "营地", "设置", "战前", "存档位", "托付", "神坛", "图鉴", "宝箱", "铸炉", "交钱"]

var game: Object = null
var flow: GameFlow = null
var map: Object = null
## 逐条：{f, kind, ...}
var trace: Array = []
## 逐帧：{f, held, overlay, settling, pick, links}；第 f 帧 = 推完第 f 次 _process 之后（0 = 还没推）
var frames: Array = []
var frame := 0
var requests := 0
var settled := 0
var opened: Array = []
var _last_overlay := 0
var _view_settled: Signal


static func look(cfg: Mod565Config) -> Dictionary:
	return {"why": cfg.why()}


static func screen_name(s: int) -> String:
	return SCREEN_NAMES[s] if s >= 0 and s < SCREEN_NAMES.size() else str(s)


#region 内容与种子
static func content() -> Dictionary:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var ch := (load(CHAPTER) as ChapterDef).duplicate() as ChapterDef
	ch.coaches = {}     # 不放教程：只看进点顺序
	return {"items": items, "enemies": enemies, "sets": sets, "chapter": ch}


## 出生点旁边就有 type 的点：{seed, entry, next}
static func find_seed(c: Dictionary, type: StringName, from: int = 1) -> Dictionary:
	for sd in range(from, from + 120):
		var s := RunState.start(c["chapter"], sd, c["items"], c["enemies"], c["sets"], [] as Array[StringName])
		if s == null:
			continue
		for entry in s.map.entry_ids:
			for nid in s.map.neighbors(entry):
				if s.map.get_node(nid).type == type:
					return {"seed": sd, "entry": entry, "next": nid}
	return {}
#endregion


#region 记录
func attach(p_game: Object, p_flow: GameFlow, p_map: Object) -> void:
	game = p_game
	flow = p_flow
	map = p_map
	flow.screen_changed.connect(_on_request)     # 导演先连的：这里看到的是导演处理之后的挂起状态
	_view_settled = map.call("hop_signal")
	if not _view_settled.is_null():
		_view_settled.connect(_on_settled)


func detach() -> void:
	if flow.screen_changed.is_connected(_on_request):
		flow.screen_changed.disconnect(_on_request)
	if not _view_settled.is_null() and _view_settled.is_connected(_on_settled):
		_view_settled.disconnect(_on_settled)


static func node_of(payload: Dictionary) -> int:
	var n: Variant = payload.get("node")
	return (n as MapNode).id if n is MapNode else -1


func held() -> Array:
	var h: Array = game.call("held_screen")
	return [] if h.is_empty() else [int(h[0]), node_of(h[1])]


func _on_request(screen: int, payload: Dictionary) -> void:
	requests += 1
	trace.append({"f": frame, "kind": "请求", "screen": screen, "node": node_of(payload), "held": held()})


func _on_settled() -> void:
	settled += 1
	trace.append({"f": frame, "kind": "落地", "held": held()})


## 导演挂在落地信号上的释放回调有几条
func links() -> int:
	var n := 0
	if _view_settled.is_null():
		return 0
	for c: Dictionary in _view_settled.get_connections():
		if (c["callable"] as Callable).get_object() == game:
			n += 1
	return n


func sample() -> Dictionary:
	var view: Object = map.get("_view")
	var ov: Object = game.call("overlay")
	var iid := ov.get_instance_id() if ov != null else 0
	if iid != _last_overlay:
		_last_overlay = iid
		if ov != null:
			var on: Variant = ov.get("_node")
			var o := {"f": frame, "kind": "打开", "screen": int(ov.get("screen")), "iid": iid, "node": (on as MapNode).id if on is MapNode else -1}
			trace.append(o)
			opened.append(o)
	var row := {"f": frame, "held": held(), "overlay": int(ov.get("screen")) if ov != null else -1,
		"settling": bool(view.call("settling")), "pick": bool(map.call("level_pick_open")), "links": links()}
	frames.append(row)
	return row
#endregion


#region 操作（帧之外的）
## 返回说明；kind = 真实 / 注入
func apply(op: Array, ctx: Dictionary) -> Dictionary:
	var lv := LevelModule.of(flow.run)
	match String(op[0]):
		"step":
			var ok: bool = map.call("step", int(ctx["next"]))
			ctx["payload"] = flow.last_payload.duplicate()
			return {"text": "走进 %d（%s）%s" % [int(ctx["next"]), flow.run.map.get_node(int(ctx["next"])).type, "" if ok else "被拒"], "kind": "真实"}
		"xp":
			lv.gain(float(lv.progress().y) / lv.mult() + 0.5, &"mod565")
			return {"text": "加经验到欠一次选牌（欠 %d）" % lv.pending(), "kind": "注入"}
		"arrive_pending":
			map.set("_arrive_pending", lv.pending() - 1)
			return {"text": "把这次升级记成这一步升的", "kind": "注入"}
		"choose":
			var panel: Object = map.get("_level_pick_panel")
			if panel == null:
				return {"text": "选牌窗没开", "kind": "真实"}
			panel.call("choose", int(op[1]))
			return {"text": "选第 %d 张" % (int(op[1]) + 1), "kind": "真实"}
		"dismiss":
			map.call("close_level_pick")
			return {"text": "收起选牌", "kind": "真实"}
		"again":
			flow.screen_changed.emit(flow.screen, ctx["payload"])
			return {"text": "同一请求再发一次（%s %d）" % [screen_name(flow.screen), node_of(ctx["payload"])], "kind": "注入"}
		"other":
			var alt: Dictionary = (ctx["payload"] as Dictionary).duplicate()
			alt["node"] = flow.run.map.get_node(int(ctx["entry"]))
			flow.screen_changed.emit(flow.screen, alt)
			return {"text": "换一个点再发（%s %d）" % [screen_name(flow.screen), int(ctx["entry"])], "kind": "注入"}
		"to_map":
			flow.screen_changed.emit(GameFlow.Screen.MAP, {})
			return {"text": "换回地图屏", "kind": "注入"}
		"finish_hop":
			(map.get("_view") as Object).call("finish_hop")
			return {"text": "跳完（跳过剩下的跳）", "kind": "注入"}
	return {"text": "未知操作", "kind": "注入"}
#endregion


#region 情形
## ops 里的 ["frames", n] 由调用方推帧；["anim", bool] 由调用方设换屏动画开关（界面类的静态量）
static func scenes() -> Array:
	return [
		{"name": "动画关·普通抵达", "anim": false, "ops": [["step"], ["frames", 3]]},
		{"name": "动画开·普通抵达", "anim": true, "ops": [["step"], ["frames", 150]]},
		{"name": "同时欠选牌·选完", "anim": true, "ops": [["xp"], ["step"], ["arrive_pending"], ["frames", 150], ["choose", 0], ["frames", 3]]},
		{"name": "同时欠选牌·收起", "anim": true, "ops": [["xp"], ["step"], ["arrive_pending"], ["frames", 150], ["dismiss"], ["frames", 3]]},
		{"name": "动画关·同时欠选牌", "anim": false, "ops": [["xp"], ["step"], ["arrive_pending"], ["frames", 3]]},
		{"name": "等待中换屏", "anim": true, "ops": [["step"], ["frames", 5], ["to_map"], ["frames", 150]]},
		{"name": "连续两次请求·同一请求", "anim": true, "ops": [["step"], ["frames", 5], ["again"], ["frames", 150]]},
		{"name": "连续两次请求·换一个点", "anim": true, "ops": [["step"], ["frames", 5], ["other"], ["frames", 150]]},
	]


const DT := 1.0 / 60.0


## 跑一个情形。make_game：() -> 导演（已挂进场景树）；set_anim：(bool) -> 设换屏动画开关。帧 = 固定 1/60 s 手动推地图视图与导演的 _process
static func run_scene(sc: Dictionary, make_game: Callable, set_anim: Callable, c: Dictionary, info: Dictionary) -> Dictionary:
	set_anim.call(bool(sc["anim"]))
	var g: Object = make_game.call()
	var fl: GameFlow = g.get("flow")
	if fl.settings != null:
		fl.settings.ui_fades = true
	var ch: ChapterDef = c["chapter"]
	fl.chapters = [ch] as Array[ChapterDef]
	fl.player_baseline = CombatantBaseline.with_hp(10000.0)
	var kit: LoadoutDef = null
	for l in GameFlow.load_loadouts():
		if l.id == &"standard":
			kit = l
	fl.begin(ch, kit, int(info["seed"]), [] as Array[int], null)
	var m: Object = g.call("base")
	m.call("pick_spawn", int(info["entry"]))
	var lv := LevelModule.of(fl.run)
	if lv != null:     # 开局那次质变不在这儿看（与 tests/run/flow_support.gd skip_opening_pick 同做法）
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	if m.get("_level_pick") != null:
		m.call("_drop_level_pick")
	var o := Mod565Order.new()
	o.attach(g, fl, m)
	o.sample()
	var ctx := {"next": int(info["next"]), "entry": int(info["entry"])}
	var ops: Array = []
	for op: Array in sc["ops"]:
		if String(op[0]) == "frames":
			for i in int(op[1]):
				o.frame += 1
				(m.get("_view") as Object).call("_process", DT)
				g.call("_process", DT)
				o.sample()
			ops.append({"f": o.frame, "text": "推 %d 帧" % int(op[1]), "kind": "帧"})
		else:
			var r := o.apply(op, ctx)
			o.trace.append({"f": o.frame, "kind": "操作", "text": r["text"], "src": r["kind"]})
			o.sample()
			ops.append({"f": o.frame, "text": r["text"], "kind": r["kind"]})
	var out := o.summary()
	out["name"] = sc["name"]
	out["anim"] = sc["anim"]
	out["ops"] = ops
	out["trace"] = o.trace
	out["frames"] = o.frames
	out["node"] = int(info["next"])
	out["pending_event"] = fl.run.events.pending_event() != null
	out["flow_screen"] = screen_name(fl.screen)
	o.detach()
	g.call("queue_free")
	set_anim.call(false)
	return out


## 汇总一个情形：挂起开始 / 释放帧、打开了哪几次、落地次数、释放回调条数最大值
func summary() -> Dictionary:
	var first_held := -1
	var released := -1
	var max_links := 0
	for r: Dictionary in frames:
		if first_held < 0 and not (r["held"] as Array).is_empty():
			first_held = int(r["f"])
		if first_held >= 0 and released < 0 and (r["held"] as Array).is_empty():
			released = int(r["f"])
		max_links = maxi(max_links, int(r["links"]))
	var req_held: Array = []
	for e: Dictionary in trace:
		if e["kind"] == "请求":
			req_held.append(not (e["held"] as Array).is_empty())
	return {"requests": requests, "req_held": req_held, "settled": settled, "opened": opened.map(func(o: Dictionary) -> Array: return [int(o["f"]), screen_name(int(o["screen"])), int(o["node"])]),
		"first_held": first_held, "released": released, "max_links": max_links}
#endregion
