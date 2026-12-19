## MOD-583 场景：真实游戏屏（自由模式、自然解锁到进阶九：侵蚀扣体力 + 深 2 层起侵蚀随身道具），关猎手（不拦路）。
## 每个操作：确认前读预览（重复三次）与玩家看得见的文字（地图浮窗 / 事件选项），再执行玩家同一入口，前后对账。
## 自然样例（地图上走一步、连走、休息点选「倒计时 −2」）与人为布置（高价边、改效果副本、压低体力 / 余额、直接原地等待作对照）分列。
## 界面对象由测试 / 工具给的 make_game 造，这里只按方法名调。
class_name Mod583Run
extends RefCounted

const CHAPTER := &"free_mode"
const DIFFICULTY := &"ascension_9"
const SEED := 7

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var ops: Array[Dictionary] = []
var notes: Array[String] = []


## 开一局：自然解锁到进阶九，指定种子出发，取第一个入口；关猎手；[param countdown] 假 = 也关倒计时（要走很多点时）；[param vit] > 0 = 体力抬到这么多
static func open(make_game: Callable, prefix: String, countdown: bool = true, vit: int = 9999) -> Mod583Run:
	var r := Mod583Run.new()
	r.game = make_game.call(prefix)
	r.flow = r.game.get("flow")
	if r.flow.settings != null:
		r.flow.settings.ui_fades = false     # 玩家设置关动画：走一步当场落地（不等跳）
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
		ms.call("pick_spawn", r.run.map.entry_ids[0])
	var lv := LevelModule.of(r.run)
	if lv != null:
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	if ms.get("_level_pick") != null:
		ms.call("_drop_level_pick")
	r.run.set_module_enabled(&"hunters", false)
	if not countdown:
		r.run.set_module_enabled(&"countdown", false)
	if vit > 0 and r.run.vitality != null:
		r.run.vitality.maximum = maxi(r.run.vitality.maximum, vit)
		r.run.vitality.current = vit
	r.notes.append("布置：关猎手%s%s" % ["、关倒计时" if not countdown else "", "、体力抬到 %d" % vit if vit > 0 else ""])
	return r


func close() -> void:
	if game != null and is_instance_valid(game):
		game.call("queue_free")


func map() -> Object:
	return game.call("base")


func ok() -> bool:
	return run != null and Mod583Cost.field(run) != null


## 地图上走一步（玩家点邻点）
func step(to: int) -> bool:
	return bool(map().call("step", to))


## 地图浮窗文字（玩家悬停这个点时看到的）
func hover_text(id: int) -> String:
	var m := map()
	m.call("_update_tooltip", id)
	return String(m.call("tooltip_text"))


## 事件屏上的选项文字（玩家看到的按钮）
func option_texts() -> Array[String]:
	var out: Array[String] = []
	for i in 3:
		game.call("_process", 1.0 / 60.0)     # 进点等着开的那一屏放出来（棋子落地后导演每帧问一次）
	var ov: Object = game.call("overlay")
	if ov != null and ov.has_method("pieces"):     # 休息营地：选项是营地里的物件，悬停看效果字
		for key in (ov.call("pieces") as Array):
			var pc: Object = ov.call("piece", key)
			var tx0 := String(pc.get("effect")) if pc != null else ""
			if tx0.contains(Glossary.COUNTDOWN_WORD):
				out.append(tx0)
	for b in (game as Node).find_children("*", "Button", true, false):
		if (b as Node).is_queued_for_deletion() or not (b as CanvasItem).is_visible_in_tree():
			continue
		var tx := String((b as Object).get("text"))
		if tx.contains(Glossary.COUNTDOWN_WORD):
			out.append(tx)
	return out


## 来回走到侵蚀时钟 [param target]（玩家真实走步；布置）
func clock_to(target: int) -> bool:
	return Mod583Cost.walk_clock_to(run, target, step)


## 记一个操作。[param path] / [param wait] 给预览；[param exec] = 玩家的操作；[param visible] = 操作前玩家看得见的文字；[param tag] 分自然 / 人为
func op(name: String, tag: String, path: Array[int], wait: int, visible: String, exec: Callable) -> Dictionary:
	var pre := Mod583Cost.preview(run, path, wait)
	var r := Mod583Cost.run_op(run, pre, exec)
	r["name"] = name
	r["tag"] = tag
	r["visible"] = visible
	r["path"] = path.duplicate()
	r["wait"] = wait
	ops.append(r)
	return r


#region 场景
## A 自然单步：差一步到预警、刚到预警、跨过推进点（侵蚀时钟 first − lead − 2 起）
static func singles(make_game: Callable) -> Mod583Run:
	var r := open(make_game, "m583_single")
	if not r.ok():
		return r
	var m := Mod583Cost.field(r.run).mechanic
	var first := m.first_at_action
	var lead := m.warn_lead_actions
	r.clock_to(first - lead - 2)
	var back := r.run.travel.current_id
	var to := Mod583Cost.partner(r.run)
	for item in [["差一步到预警", first - lead - 2], ["刚到预警", first - lead - 1], ["跨过推进点", first - 1]]:
		r.clock_to(int(item[1]))
		var at := r.run.travel.current_id
		var nxt := to if at == back else back
		var path: Array[int] = [nxt]
		r.op(String(item[0]), "自然", path, 0, r.hover_text(nxt), func() -> bool: return r.step(nxt))
	return r


## 连走三步 vs 分三次各走一步（同起点、同落点、同结算点；侵蚀时钟停在下一推进点前 2）。[param plain] = 路线只取普通点
static func walk(make_game: Callable, split: bool, plain: bool = false) -> Mod583Run:
	var r := open(make_game, ("m583_walk_split" if split else "m583_walk") + ("_plain" if plain else ""))
	if not r.ok():
		return r
	var f := Mod583Cost.field(r.run)
	var m := f.mechanic
	r.clock_to(m.first_at_action + m.interval_actions - 2)
	var path := r.line3(plain)
	if plain:
		r.notes.append("路线只取普通点（战斗 / 搜索 / 岔路 / 精英 / 事件 / 随机），不经过店、休息、撤离：%s" % str(path))
	if path.is_empty():
		r.notes.append("没找到三步远的路")
		return r
	if split:
		for i in path.size():
			var to: int = path[i]
			var one: Array[int] = [to]
			r.op("分次第 %d 步" % (i + 1), "自然（对照）", one, 0, r.hover_text(to), func() -> bool: return r.step(to))
	else:
		var dest: int = path[path.size() - 1]
		var wp: Array = r.map().call("walk_path", dest)
		var wpath: Array[int] = []
		for x in wp:
			wpath.append(int(x))
		r.notes.append("连走路线 %s（地图屏 walk_path）" % str(wpath))
		r.op("连走三步", "自然", wpath, 0, r.hover_text(dest), func() -> bool:
			var went: bool = r.map().call("walk_to", dest)
			while bool(r.map().call("walking")):
				r.map().call("_walk_next")
			r.notes.append("连走停下：脚下 %d，屏 %d，阶段 %d" % [r.run.travel.current_id, int(r.flow.screen), int(r.run.phase)])
			return went)
	return r


## 从脚下往外三步、沿途点先标走过（布置：不触发点事件）。返回 [p1, p2, p3]
func line3(plain: bool = false) -> Array[int]:
	var start := run.travel.current_id
	var prev := {start: -1}
	var queue: Array[int] = [start]
	var depth := {start: 0}
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if int(depth[at]) == 3:
			var out: Array[int] = []
			var b := at
			while b != start:
				out.push_front(b)
				b = int(prev[b])
			for id in out:
				run.travel.mark_visited(id)
			return out
		for nb in MapNavigator.available_moves(run.map, at):
			var it := MapNavigator.resolve_step(run.map, at, nb)
			if it == null or prev.has(nb) or it.action_cost != 1:
				continue
			if plain and not [&"battle", &"search", &"junction", &"elite", &"event", &"random"].has(run.map.get_node(nb).type):
				continue
			prev[nb] = at
			depth[nb] = int(depth[at]) + 1
			queue.append(nb)
	return [] as Array[int]


## 休息点「倒计时 −2」（玩家在事件屏选的那项）vs 对照：同一刻直接原地等两次各 1（不是玩家能选的入口）
static func rest(make_game: Callable, split: bool) -> Mod583Run:
	var r := open(make_game, "m583_rest_split" if split else "m583_rest")
	if not r.ok():
		return r
	var f := Mod583Cost.field(r.run)
	var probe := r.nearest(&"rest")
	if probe.is_empty():
		r.notes.append("图上没有走得到的休息点")
		return r
	var p0: Array[int] = probe
	var c0 := int(ActionPreview.of(r.run, p0).get(ActionPreview.ACTIONS, p0.size()))
	r.clock_to(f.mechanic.first_at_action + f.mechanic.interval_actions - 2 - c0)     # 到了休息点离下一推进点差 1～2
	var target := r.nearest(&"rest")
	for id in target.slice(0, target.size() - 1):
		r.run.travel.mark_visited(id)
	for id in target:
		r.step(id)
	var dest: int = target[target.size() - 1]
	r.notes.append("休息点 %d，路线 %s，到时侵蚀时钟 %d（下一推进点 %d）" % [dest, str(target), Mod583Cost.eclock(r.run), f.next_at_action])
	var pick := r.wait_option()
	if pick.is_empty():
		r.notes.append("休息事件没有原地耗时的选项（屏 %d）" % int(r.flow.screen))
		return r
	var texts := r.option_texts()
	var idx := int(pick["index"])
	var n := int(pick["actions"])
	var vis := " / ".join(texts)
	if split:
		var none: Array[int] = []
		r.op("对照：原地等 1", "人为（直接调用）", none, 1, vis, func() -> bool:
			r.run.travel.wait(1)
			return true)
		r.op("对照：再等 1", "人为（直接调用）", none, 1, "", func() -> bool:
			r.run.travel.wait(1)
			return true)
	else:
		var none2: Array[int] = []
		r.op("休息选「倒计时 −%d」" % n, "自然", none2, n, vis, func() -> bool: return bool(r.flow.choose_event(idx)))
	return r


## 事件屏上耗时最多的那一项：{index, actions}
func wait_option() -> Dictionary:
	var def := run.events.pending_event()
	if def == null:
		return {}
	var best := {}
	for i in def.options.size():
		for o in (def.options[i] as EventOption).outcomes:
			if o is PassTime and bool(run.events.option_state(i)["ok"]):
				if best.is_empty() or (o as PassTime).actions > int(best["actions"]):
					best = {"index": i, "actions": (o as PassTime).actions}
	return best


## 最近的某类点（路上只穿普通点，终点是那类）：[路线]
func nearest(kind: StringName) -> Array[int]:
	var start := run.travel.current_id
	var prev := {start: -1}
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if at != start and run.map.get_node(at).type == kind:
			var out: Array[int] = []
			var b := at
			while b != start:
				out.push_front(b)
				b = int(prev[b])
			return out
		for nb in MapNavigator.available_moves(run.map, at):
			if not prev.has(nb) and MapNavigator.resolve_step(run.map, at, nb) != null:
				prev[nb] = at
				queue.append(nb)
	return [] as Array[int]


## 人为高价边：一步 25 点（侵蚀时钟 first − 1 起，一次跨三个推进点）；再一步 60 点到终局；终局后再走一步
static func costly(make_game: Callable) -> Mod583Run:
	var r := open(make_game, "m583_costly", false)
	if not r.ok():
		return r
	var m := Mod583Cost.field(r.run).mechanic
	r.clock_to(m.first_at_action - 1)
	var back := r.run.travel.current_id
	var to := Mod583Cost.partner(r.run)
	for item in [["高价边一步 25", 25], ["高价边一步 60 到终局", 60], ["终局后再走一步", 1]]:
		var at := r.run.travel.current_id
		var nxt := to if at == back else back
		Mod583Cost.price_edge(r.run, nxt, int(item[1]))
		var path: Array[int] = [nxt]
		r.op(String(item[0]), "人为高价边", path, 0, r.hover_text(nxt), func() -> bool: return r.step(nxt))
	r.notes.append("高价边：脚下与邻点那条路的行动点改 25 / 60 / 1（真实图上改，测试安排）")
	return r


## 对照：同一起点、同样 25 点，用 1 点的来回步走完（落点和结算次数本来就不同）
static func costly_split(make_game: Callable) -> Mod583Run:
	var r := open(make_game, "m583_costly_split", false)
	if not r.ok():
		return r
	var m := Mod583Cost.field(r.run).mechanic
	r.clock_to(m.first_at_action - 1)
	var before := Mod583Cost.snap(r.run)
	var rec := Mod583Cost.Rec.new()
	rec.start(r.run)
	r.clock_to(m.first_at_action - 1 + 25)
	rec.stop()
	var after := Mod583Cost.snap(r.run)
	r.ops.append({"name": "同 25 点分成来回步", "tag": "自然（对照）", "before": before, "after": after, "events": rec.events, "pre": {}, "rows": [] as Array[Dictionary], "visible": "", "path": [], "wait": 0, "ok": true})
	return r


## 截断与概率：改效果副本（金币流失开、一半机会、每次 10、不限终局；体力压到 1、余额压到 5），高价边 30 一步进深 1 层的点
static func edge_cases(make_game: Callable) -> Mod583Run:
	var r := open(make_game, "m583_edge", false, 0)
	if not r.ok():
		return r
	Mod583Cost.own_mechanic(r.run, func(mm: ErosionMechanic) -> void:
		for e in mm.effects:
			if e is ErodeDrainMoney:
				var d := e as ErodeDrainMoney
				d.enabled = true
				d.only_total = false
				d.chance = 0.5
				d.amount = 10)
	var m := Mod583Cost.field(r.run).mechanic
	r.clock_to(m.first_at_action - 1)
	r.run.vitality.current = 1
	r.run.wallet.balance = 5
	r.notes.append("截断与概率：侵蚀机制换副本（金币流失开、chance 0.5、每次 10、不限终局）；体力压到 1、余额压到 5（测试安排）")
	var back := r.run.travel.current_id
	var to := Mod583Cost.partner(r.run)
	var nxt := to if r.run.travel.current_id == back else back
	Mod583Cost.price_edge(r.run, nxt, 13)
	var path: Array[int] = [nxt]
	r.op("截断与概率：一步 13 进深 1 层", "人为（改效果 + 压余额）", path, 0, r.hover_text(nxt), func() -> bool: return r.step(nxt))
	return r
#endregion


## 随机命中与到上限损毁：放两件可侵蚀的道具上棋盘（一件先记 2 / 3 层），高价边 25 一步进深 2 层的点
static func items_hit(make_game: Callable, worn_only: bool = false) -> Mod583Run:
	var r := open(make_game, "m583_items_worn" if worn_only else "m583_items", false)
	if not r.ok():
		return r
	var placed: Array[String] = []
	for item_id in ([&"ale"] if worn_only else [&"ale", &"antidote_kit"]):
		var def := r.run.items.get_def(item_id)
		if def == null:
			continue
		var inst := ItemInstance.create(def)
		if r.run.board.try_add(inst, true):
			placed.append("%s#%d" % [item_id, inst.uid])
			if placed.size() == 1:
				ItemErosion.add(inst)
				ItemErosion.add(inst)
	r.notes.append("随机命中：棋盘上放 %s（第一件先记 2 / 3 层，再中一次就毁）（测试安排）" % ", ".join(placed))
	var m := Mod583Cost.field(r.run).mechanic
	r.clock_to(m.first_at_action - 1)
	var back := r.run.travel.current_id
	var to := Mod583Cost.partner(r.run)
	var nxt := to if r.run.travel.current_id == back else back
	Mod583Cost.price_edge(r.run, nxt, 25)
	var path: Array[int] = [nxt]
	r.op("随机命中：一步 25 进深 2 层", "人为（高价边 + 放道具）", path, 0, r.hover_text(nxt), func() -> bool: return r.step(nxt))
	return r
