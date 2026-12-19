## MOD-571：猎手在地图上的可见性 —— 猎手系统（移动、感知）→ visible_hunters → 地图屏 _refresh_hunter_marks → 视图标记，
## 以及悬停点的浮窗（_hunter_tip 拼进去的那几行）。游戏（导演）由测试 / 工具经 Callable 造出来；这里只按方法名驱动、读字段、连信号记数。
## 可见集合按本卡自己的规则独立复算（定义的可见方式、离玩家距离、侦察距离），逐帧对照视图标记与浮窗文字，并查隐藏的猎手有没有被说出来。
## 帧由这里手动推（地图屏 / 视图 _process 固定 1/60 s）。不改追击数值，不改宿主。
class_name Mod571Presence
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const DIFFICULTY := &"ascension_3"
const DT := 1.0 / 60.0
## 注入的「隐藏」猎手：照抄 hunter_1 的定义，只把可见方式改成 HIDDEN、换个 id（名字不改：同名才看得出有没有多说）
const HIDDEN_ID := &"m571_hidden"
const VISIBLE_ID := &"hunter_2"
const NEAR_ID := &"hunter_1"

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var map: Object = null
var view: Object = null
var frames: Array = []
var f := 0
var injected: Dictionary = {}
var sensed: Array = []
var hover_id := -1
## 悬停之后还没有动过（走、挪、注入、移除、开关）：浮窗是「新浮窗」；动过没重新悬停 = 旧字
var fresh := false


static func look(cfg: Mod571Config) -> Dictionary:
	return {"why": cfg.why()}


#region 开局
## 真实通用局：自由模式 + A3（带 hunter_1），角色取第一个；开着的叠层一路看完，挑第一个入口，收掉开局选牌
static func open(make_game: Callable, prefix: String, sd: int) -> Mod571Presence:
	var p := Mod571Presence.new()
	p.game = make_game.call(prefix)
	p.flow = p.game.get("flow")
	var fl := p.flow
	for d in fl.difficulties:
		if d.requires_unlock != &"":
			fl.meta.grant_unlock(d.requires_unlock)
	var ch := load(CHAPTER) as ChapterDef
	var diff: DifficultyDef = null
	for d in fl.difficulties:
		if d.id == DIFFICULTY:
			diff = d
	var chars := fl.characters_for(ch)
	p.run = fl.begin(ch, null, sd, [] as Array[int], chars[0] if not chars.is_empty() else null, [], diff)
	if p.run == null:
		return p
	settle(fl)
	if p.run.phase == RunState.Phase.PICK_SPAWN:
		p.run.pick_spawn(p.run.map.entry_ids[0])
	p.attach(p.game.call("base"))
	p.dismiss_pick()
	return p


func attach(m: Object) -> void:
	map = m
	view = m.get("_view")
	if run.retained_hunters != null and not run.retained_hunters.sensed.is_connected(_on_sensed):
		run.retained_hunters.sensed.connect(_on_sensed)


func detach() -> void:
	if run != null and run.retained_hunters != null and run.retained_hunters.sensed.is_connected(_on_sensed):
		run.retained_hunters.sensed.disconnect(_on_sensed)


func close() -> void:
	detach()
	if game != null and is_instance_valid(game):
		game.call("queue_free")


## 看完叠层（同测试夹具 flow_support.settle：事件选第一项、战前开打、战利品全拿、搜索 / 商店离开）
static func settle(fl: GameFlow) -> void:
	var guard := 0
	while GameFlow.is_overlay(fl.screen) and guard < 30:
		guard += 1
		match fl.screen:
			GameFlow.Screen.PREBATTLE:
				fl.start_battle()
			GameFlow.Screen.LOOT:
				fl.take_all_loot()
			GameFlow.Screen.SEARCH:
				fl.run.events.current_search.leave()
			GameFlow.Screen.SHOP:
				fl.run.events.current_shop.leave()
			GameFlow.Screen.RANSOM:
				fl.refuse_ransom()
			GameFlow.Screen.EVENT:
				if fl.run.events.pending_event() != null:
					fl.choose_event(0)
				else:
					fl.resume()
			_:
				fl.resume()


## 开局那一次质变选牌（同测试夹具 skip_opening_pick），摘下已 queue_free 的窗
func dismiss_pick() -> void:
	var lv := LevelModule.of(run)
	if lv != null:
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	var lp: Variant = map.get("_level_pick")
	if lp != null:
		map.call("_drop_level_pick")
		if is_instance_valid(lp) and (lp as Node).get_parent() != null:
			(lp as Node).get_parent().remove_child(lp)
#endregion


#region 独立复算
func sys() -> HunterSystem:
	return run.retained_hunters


## 本卡的规则：活着、有定义；VISIBLE 一直看得见；NEAR 在 max(near_range, 侦察距离) 以内；其余只在侦察距离 > 0 且以内。服务关了一个都不算
func mine_visible() -> Array:
	var out: Array = []
	var s := run.hunters
	if s == null:
		return out
	var scout := run.buff_context().scout_range
	var me := run.travel.current_id
	for h: Hunter in s.hunters:
		if not h.alive:
			continue
		var def: HunterDef = s.defs.get(h.def_id, null)
		if def == null:
			continue
		var d := s.metric.distance(h.node_id, me)
		var seen := false
		match def.visibility:
			HunterDef.Visibility.VISIBLE:
				seen = true
			HunterDef.Visibility.NEAR:
				seen = d <= maxf(def.near_range, scout)
			_:
				seen = scout > 0.0 and d <= scout
		if seen:
			out.append(h)
	return out


static func label_of(s: HunterSystem, h: Hunter) -> String:
	var def: HunterDef = s.defs.get(h.def_id, null)
	return Names.of(def) if def != null else "?"


func mine_marks() -> Array:
	var out: Array = []
	for h: Hunter in mine_visible():
		out.append({"node": h.node_id, "label": label_of(sys(), h)})
	return out


## 标记按「点:名字」计数比较（顺序不论）
static func mark_keys(marks: Array) -> Array:
	var out: Array = []
	for m: Dictionary in marks:
		out.append("%d:%s" % [int(m.get("node", -1)), String(m.get("label", ""))])
	out.sort()
	return out
#endregion


#region 逐帧
func _on_sensed(h: Hunter) -> void:
	var seen_mine := mine_visible().has(h)
	var line := last_log_line()
	sensed.append({"f": f, "uid": h.uid, "seen": seen_mine, "named": line.contains(label_of(sys(), h)), "line": line})


func last_log_line() -> String:
	var log_box: Variant = map.get("_log")
	if log_box == null:
		return ""
	var lines := (log_box as RichTextLabel).get_parsed_text().strip_edges().split("\n")
	return lines[-1] if not lines.is_empty() else ""


func tip_text() -> String:
	return String(map.call("tooltip_text"))


func tip_pinned() -> bool:
	var t: Object = map.get("_tip")
	return t != null and bool(t.call("is_pinned"))


## 悬停点 [param id]（地图屏自己的悬停处理，和鼠标停上去一样）
func hover(id: int) -> void:
	hover_id = id
	fresh = true
	map.call("_on_node_hovered", id)


## 钉住现在开着的主窗（同点一下钉住）
func pin_tip() -> void:
	var t: Object = map.get("_tip")
	if t != null and bool(t.call("is_showing")):
		t.call("pin", t.get("_panel"))


func unpin_tip() -> void:
	var t: Object = map.get("_tip")
	if t != null:
		t.call("hide_tip")


## 浮窗里写了几次 [param name]
static func count_in(text: String, name: String) -> int:
	return text.count(name) if name != "" else 0


## 这一帧的样子：猎手（含本卡判定与宿主判定）、视图标记、浮窗、外泄检查
func sample(tag: String) -> Dictionary:
	var s := sys()
	var hs: Array = []
	var mine := mine_visible()
	var host: Array = run.hunters.visible_hunters() if run.hunters != null else []
	if s != null:
		for h: Hunter in s.hunters:
			hs.append({"uid": h.uid, "def": String(h.def_id), "node": h.node_id, "alive": h.alive, "d": s.metric.distance(h.node_id, run.travel.current_id),
				"mine": mine.has(h), "host": host.has(h), "injected": injected.has(h.uid)})
	var marks: Array = (view.get("hunters") as Array).duplicate(true)
	var want := mine_marks()
	var tip := tip_text()
	var row := {"f": f, "tag": tag, "at": run.travel.current_id, "hunters": hs, "marks": mark_keys(marks), "want": mark_keys(want),
		"marks_ok": mark_keys(marks) == mark_keys(want), "hover": hover_id, "tip": tip, "pinned": tip_pinned(), "paused": run.hunters == null}
	row["fresh"] = fresh
	row["tip_want"] = tip_want(hover_id)
	row["tip_ok"] = tip_matches(tip, hover_id)
	var lk := leaks(marks, tip)
	row["leaks"] = lk["shown_hidden"]
	row["stale"] = lk["gone"]
	return row


## 悬停点上本卡认为该写的名字及次数
func tip_want(id: int) -> Dictionary:
	var out := {}
	if id < 0:
		return out
	for h: Hunter in mine_visible():
		if h.node_id == id:
			var n := label_of(sys(), h)
			out[n] = int(out.get(n, 0)) + 1
	return out


## 浮窗里猎手那一行的写法（地图屏 _hunter_tip：红字名字）；别处再出现的名字只可能是行动预览那一行（看得见、可能够得着，名字去重）
const TIP_LINE := "[color=#d9534f]%s[/color]"


## 名字 [param n] 在浮窗里：猎手行几次、别处几次
static func name_counts(tip: String, n: String) -> Array:
	var line := tip.count(TIP_LINE % n)
	return [line, count_in(tip, n) - line]


## 看得见的猎手名字（去重）
func visible_names() -> Array:
	var out: Array = []
	for h: Hunter in mine_visible():
		var n := label_of(sys(), h)
		if not out.has(n):
			out.append(n)
	return out


## 新浮窗：每个名字的猎手行次数 = 该点看得见的同名个数；别处最多一次，且只能是看得见的名字
func tip_matches(tip: String, id: int) -> bool:
	if id < 0:
		return true
	var want := tip_want(id)
	var vis := visible_names()
	for n in names_all():
		var c := name_counts(tip, n)
		if int(c[0]) != int(want.get(n, 0)) or int(c[1]) > (1 if vis.has(n) else 0):
			return false
	return true


func names_all() -> Array:
	var out: Array = []
	var s := sys()
	if s == null:
		return out
	for k in s.defs:
		var n := Names.of(s.defs[k])
		if n != "" and not out.has(n):
			out.append(n)
	return out


## 多说出来的分两类：[shown_hidden] = 活着、本卡判为看不见的猎手被标出 / 写出（外泄）；[gone] = 那里已经没有活着的同名猎手（残留）。
## 浮窗只查新浮窗（悬停后没动过、没钉住）；旧字另记
func leaks(marks: Array, tip: String) -> Dictionary:
	var hidden: Array = []
	var gone: Array = []
	var want := {}
	for k in mark_keys(mine_marks()):
		want[k] = int(want.get(k, 0)) + 1
	var got := {}
	for k in mark_keys(marks):
		got[k] = int(got.get(k, 0)) + 1
	for k in got:
		if int(got[k]) > int(want.get(k, 0)):
			var parts := String(k).split(":", true, 1)
			var line := "标记多出 %s" % k
			if _alive_unseen(int(parts[0]), parts[1]):
				hidden.append(line)
			else:
				gone.append(line)
	if hover_id >= 0 and fresh and not tip_pinned():
		var tw := tip_want(hover_id)
		var vis := visible_names()
		for n in names_all():
			var c := name_counts(tip, n)
			if int(c[0]) > int(tw.get(n, 0)) or int(c[1]) > (1 if vis.has(n) else 0):
				var line := "浮窗多出 %s（点 %d）" % [n, hover_id]
				if _alive_unseen(hover_id, n):
					hidden.append(line)
				else:
					gone.append(line)
	return {"shown_hidden": hidden, "gone": gone}


## 点 [param node] 上有活着、本卡判为看不见、名字是 [param label] 的猎手
func _alive_unseen(node: int, label: String) -> bool:
	var s := sys()
	if s == null:
		return false
	var seen := mine_visible()
	for h: Hunter in s.hunters:
		if h.alive and h.node_id == node and not seen.has(h) and label_of(s, h) == label:
			return true
	return false


func next_frame(n: int = 1) -> void:
	for i in n:
		f += 1
		for o: Object in [map, view]:
			if o != null and o.has_method("_process"):
				o.call("_process", DT)


## 同帧（动作刚返回）与下一帧各记一行
func both(tag: String) -> Array:
	var a := sample(tag + "·同帧")
	next_frame()
	var b := sample(tag + "·下一帧")
	frames.append(a)
	frames.append(b)
	return [a, b]
#endregion


#region 动作
## 玩家走一步（真实 flow.step_to，叠层看完）
func step_to(id: int) -> bool:
	fresh = false
	var ok := flow.step_to(id)
	settle(flow)
	return ok


## 注入一只猎手到点 [param node]（定义 [param def_id]；隐藏的用照抄 hunter_1 的 HIDDEN 定义），发 changed 让宿主照常刷新
func inject(def_id: StringName, node: int) -> Hunter:
	var s := sys()
	if def_id == HIDDEN_ID and not s.defs.has(HIDDEN_ID):
		var base: HunterDef = s.defs.get(NEAR_ID, null)
		var hd := base.duplicate() as HunterDef
		hd.id = HIDDEN_ID
		hd.visibility = HunterDef.Visibility.HIDDEN
		s.defs[HIDDEN_ID] = hd
	if not s.defs.has(def_id):
		var all := HunterSystem.load_all()
		if all.has(def_id):
			s.defs[def_id] = all[def_id]
	var h := Hunter.new()
	h.uid = 900 + injected.size()
	h.def_id = def_id
	h.node_id = node
	h.home_id = node
	h.cooldown = 99     # 注入的不自己走、不开打（只看显示）
	s.hunters.append(h)
	injected[h.uid] = true
	fresh = false
	s.changed.emit()
	return h


## 挪到 [param node]：[param emit] = 发 changed（宿主的移动在 on_player_step 末尾发一次）
func move(h: Hunter, node: int, emit: bool = true) -> void:
	h.node_id = node
	fresh = false
	if emit:
		sys().changed.emit()


## 离玩家正好 [param d] 步、不是玩家脚下的点；没有返回 -1
func node_at(d: float, avoid: Array = []) -> int:
	var me := run.travel.current_id
	var best := -1
	for id in run.map.node_ids():
		if id == me or avoid.has(id):
			continue
		if is_equal_approx(sys().metric.distance(id, me), d):
			if best < 0 or id < best:
				best = id
	return best
#endregion


#region 情形
## 每个情形各开一局；返回 {name, natural/injected, rows, sensed, notes}
static func run_scene(name: String, make_game: Callable, sd: int) -> Dictionary:
	var p := Mod571Presence.open(make_game, "m571_" + name, sd)
	var out := {"name": name, "seed": sd, "rows": [], "ok": p.run != null}
	if p.run == null:
		p.close()
		return out
	var rows: Array = out["rows"]
	match name:
		"natural":
			out["kind"] = "自然"
			rows.append_array(p._natural())
		"in_out":
			out["kind"] = "注入"
			rows.append_array(p._in_out())
		"cross":
			out["kind"] = "注入"
			rows.append_array(p._cross())
		"stack":
			out["kind"] = "注入"
			rows.append_array(p._stack())
		"removal":
			out["kind"] = "注入"
			rows.append_array(p._removal())
		"service":
			out["kind"] = "注入"
			rows.append_array(p._service())
		"new_map":
			out["kind"] = "注入 + 真实换局"
			rows.append_array(p._new_map(sd))
	out["sensed"] = p.sensed.duplicate(true)
	p.close()
	return out


## 自然：真实猎手，朝它走直到看得见（或走满），再背着它走直到看不见；每步前悬停它所在的点，走完同帧、下一帧、重新悬停各记一行
func _natural() -> Array:
	var rows: Array = []
	rows.append(sample("开局"))
	var phase := "近"
	for i in 24:
		var s := sys()
		var alive := s.alive() if s != null else [] as Array[Hunter]
		if run.is_over():
			break
		var target: Hunter = alive[0] if not alive.is_empty() else null
		if target != null:
			hover(target.node_id)
		var moves: Array = run.travel.available_moves()
		var best := -1
		var bd := 0.0
		for m in moves:
			var d := s.metric.distance(target.node_id, m) if target != null else 0.0
			if target != null and m == target.node_id:
				continue     # 不踩到它脚下（不开打）
			var better := best < 0 or (d < bd if phase == "近" else d > bd)
			if better:
				best = m
				bd = d
		if best < 0:
			break
		step_to(best)
		var pair := both("第 %d 步（%s）" % [i + 1, phase])
		rows.append_array(pair)
		if target != null:
			hover(target.node_id)
			var re := sample("第 %d 步·重新悬停" % (i + 1))
			frames.append(re)
			rows.append(re)
		var seen := not mine_visible().is_empty()
		if phase == "近" and seen:
			phase = "远"
		elif phase == "远" and not seen:
			break
	return rows


## 视野内外往返（注入 NEAR）：距离 3 → 2 → 3 → 1，悬停它脚下的点
func _in_out() -> Array:
	var rows: Array = []
	var a := node_at(3.0)
	var b := node_at(2.0)
	var c := node_at(1.0)
	var h := inject(NEAR_ID, a)
	hover(a)
	rows.append_array(both("放在 3 步外"))
	for pair: Array in [[b, "挪到 2 步（进视野）"], [a, "挪回 3 步（出视野）"], [c, "挪到 1 步"]]:
		move(h, int(pair[0]))
		hover(int(pair[0]))
		rows.append_array(both(String(pair[1])))
	return rows


## 跨点移动（注入 VISIBLE）：悬停 A 并钉住，挪到 B；钉住的旧字单列；再悬停 A、B
func _cross() -> Array:
	var rows: Array = []
	var a := node_at(3.0)
	var nb: Array = run.map.neighbors(a).filter(func(x: int) -> bool: return x != run.travel.current_id)
	var b := int(nb[0]) if not nb.is_empty() else node_at(4.0)
	var h := inject(VISIBLE_ID, a)
	hover(a)
	rows.append_array(both("在 A"))
	pin_tip()
	rows.append(_keep(sample("钉住 A 的浮窗")))
	move(h, b)
	rows.append_array(both("挪到 B（A 的浮窗钉着）"))
	hover(b)
	rows.append(_keep(sample("钉着时悬停 B")))
	unpin_tip()
	hover(a)
	rows.append(_keep(sample("放开后悬停 A")))
	hover(b)
	rows.append(_keep(sample("放开后悬停 B")))
	return rows


## 同点多猎手：VISIBLE、NEAR（2 步内）、隐藏各一只放在同一点
func _stack() -> Array:
	var rows: Array = []
	var a := node_at(2.0)
	inject(VISIBLE_ID, a)
	inject(NEAR_ID, a)
	inject(HIDDEN_ID, a)
	hover(a)
	rows.append_array(both("三只在 2 步外同一点"))
	var far := node_at(3.0)
	for h: Hunter in sys().hunters:
		if injected.has(h.uid) and h.def_id == NEAR_ID:
			move(h, far)
	hover(a)
	rows.append_array(both("NEAR 那只挪到 3 步外"))
	return rows


## 遭遇移除：remove()（宿主战斗外的移除，不发信号）与打赢那条路（alive = false 后发 changed）分开
func _removal() -> Array:
	var rows: Array = []
	var a := node_at(2.0)
	var h1 := inject(VISIBLE_ID, a)
	var h2 := inject(VISIBLE_ID, node_at(3.0, [a]))
	hover(a)
	rows.append_array(both("两只看得见"))
	sys().remove(h1)
	fresh = false
	rows.append_array(both("remove() 第一只（不发信号）"))
	hover(a)
	rows.append(_keep(sample("remove 后重新悬停")))
	map.call("_refresh_hunter_marks")
	rows.append(_keep(sample("remove 后宿主刷新标记")))
	h2.alive = false
	fresh = false
	sys().changed.emit()
	rows.append_array(both("第二只按打赢那样移除（发 changed）"))
	return rows


## 服务关闭：有看得见的猎手时关掉猎手模块，再开
func _service() -> Array:
	var rows: Array = []
	var a := node_at(2.0)
	inject(VISIBLE_ID, a)
	inject(HIDDEN_ID, node_at(1.0))
	hover(a)
	rows.append_array(both("开着"))
	run.set_module_enabled(&"hunters", false)
	fresh = false
	rows.append_array(both("关掉猎手"))
	hover(a)
	rows.append(_keep(sample("关着时悬停")))
	run.set_module_enabled(&"hunters", true)
	fresh = false
	rows.append_array(both("再打开"))
	hover(a)
	rows.append(_keep(sample("打开后悬停")))
	return rows


## 换图：有标记时开下一局（同章同难度另一种子），新地图屏第一帧
func _new_map(sd: int) -> Array:
	var rows: Array = []
	var a := node_at(2.0)
	inject(VISIBLE_ID, a)
	hover(a)
	rows.append_array(both("旧图有标记"))
	var old_marks: Array = (view.get("hunters") as Array).duplicate(true)
	var old_map := map
	var fl := flow
	# 真实换局：这一局结束（被猎手拿下 → 结算屏 → 看完回局外），再从局外开下一局（底屏换成新的地图屏）
	sys().kill_player()
	settle(fl)
	if fl.screen != GameFlow.Screen.META:
		if fl.result != null:
			fl.finish_result()
		else:
			fl.show_meta()
	var ch := run.chapter
	var diff := run.difficulty
	var chars := fl.characters_for(ch)
	detach()
	var nr := fl.begin(ch, null, sd + 1000, [] as Array[int], chars[0] if not chars.is_empty() else null, [], diff)
	if nr == null:
		return rows
	run = nr
	settle(fl)
	if run.phase == RunState.Phase.PICK_SPAWN:
		run.pick_spawn(run.map.entry_ids[0])
	attach(game.call("base"))
	dismiss_pick()
	injected.clear()
	hover_id = -1
	var r := sample("新图第一帧")
	r["old_marks"] = mark_keys(old_marks)
	r["same_screen"] = map == old_map
	r["route"] = "结束 → 局外 → 开局"
	rows.append(_keep(r))
	next_frame()
	rows.append(_keep(sample("新图下一帧")))
	var b := node_at(2.0)
	inject(VISIBLE_ID, b)
	hover(b)
	rows.append_array(both("新图放一只看得见的"))
	return rows


func _keep(r: Dictionary) -> Dictionary:
	frames.append(r)
	return r


static func scenes() -> Array:
	return ["natural", "in_out", "cross", "stack", "removal", "service", "new_map"]
#endregion


#region 汇总
static func summary(r: Dictionary) -> Dictionary:
	var rows: Array = r.get("rows", [])
	var mark_bad: Array = []
	var tip_bad: Array = []
	var old_text: Array = []
	var closed: Array = []
	var pinned: Array = []
	var leak: Array = []
	var stale: Array = []
	var seen_any := false
	for x: Dictionary in rows:
		if not bool(x["marks_ok"]):
			mark_bad.append(x["tag"])
		if bool(x["pinned"]):
			pinned.append(x["tag"])
		elif int(x["hover"]) >= 0 and not bool(x["fresh"]):
			if String(x["tip"]) == "":
				closed.append(x["tag"])
			elif not bool(x["tip_ok"]):
				old_text.append(x["tag"])
		elif not bool(x["tip_ok"]):
			tip_bad.append(x["tag"])
		if not (x["leaks"] as Array).is_empty():
			leak.append("%s：%s" % [x["tag"], "，".join(x["leaks"])])
		if not (x["stale"] as Array).is_empty():
			stale.append("%s：%s" % [x["tag"], "，".join(x["stale"])])
		if not (x["want"] as Array).is_empty():
			seen_any = true
	return {"rows": rows.size(), "mark_bad": mark_bad, "tip_bad": tip_bad, "old_text": old_text, "closed": closed, "pinned": pinned, "leaks": leak, "stale": stale,
		"seen_any": seen_any,
		"sensed_named_hidden": (r.get("sensed", []) as Array).filter(func(s: Dictionary) -> bool: return bool(s["named"]) and not bool(s["seen"])).size()}
#endregion
