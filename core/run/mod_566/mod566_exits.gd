## MOD-566：倒计时关闭的撤离点，地图屏单一标记、逐点判断与实际能不能撤，三者对照。
## 每个情形用真实 GameFlow.begin_direct 开局、挑第一个入口、钱包加足；倒计时点靠直接拨行动点（不走路、不规划路线）。
## 每一步的提示：原 _on_stepped 按当前剩余判断（剩余恰等于单一标记点的 closes_at 才提示）。
## 每一步对每个撤离点与带 closes_at 的点记：自算是否已关、CountdownModule.extract_closed、钩子、浮窗、站上去能否重开撤离窗、真撤离结果（按同样步骤另开一局重放后撤）。
## 只读宿主，不改关门规则。
class_name Mod566Exits
extends RefCounted

const FREE := "res://data/chapters/free_mode.tres"
const SLICE := "res://data/chapters/slice_ruins.tres"
const RICH := 99999


static func look(cfg: Mod566Config) -> Dictionary:
	return {"why": cfg.why()}


#region 开局与操作
## 开一局：章节（可带改动）、根种子；挑第一个入口、钱包加足
static func open(chapter_path: String, sd: int, closing: Variant = null) -> Dictionary:
	var ch: ChapterDef = (load(chapter_path) as ChapterDef).duplicate() as ChapterDef
	if closing != null:
		ch.closing_extract = bool(closing)
	var flow := GameFlow.new()
	var run := flow.begin_direct(ch, sd)
	run.pick_spawn(run.map.entry_ids[0])
	run.events.wallet.earn(RICH, &"mod566")
	return {"flow": flow, "run": run, "chapter": ch}


static func cd_of(run: RunState) -> CountdownModule:
	return CountdownModule.of(run)


static func paused(run: RunState) -> bool:
	return String(run.module_status(CountdownModule.ID).get("reason", "")) == "paused"


## 把行动点拨到倒计时恰好剩 n（暂停中拨不动，返回 false）
static func set_left(run: RunState, n: int) -> bool:
	var cd := cd_of(run)
	if cd == null or not cd.has_countdown() or paused(run):
		return false
	var clock := run.travel.clock
	for total in range(0, cd.limit() * 2 + 2):
		clock.total = total
		if cd.left() <= n:
			return cd.left() == n
	return false


static func apply(ctx: Dictionary, op: Array) -> String:
	var run: RunState = ctx["run"]
	var cd := cd_of(run)
	match String(op[0]):
		"left":
			return "拨到剩 %d%s" % [int(op[1]), "" if set_left(run, int(op[1])) else "（拨不到）"]
		"advance":
			run.travel.clock.total += int(op[1])
			return "行动点 +%d" % int(op[1])
		"pause":
			run.set_module_enabled(CountdownModule.ID, false)
			return "关倒计时模块"
		"resume":
			run.set_module_enabled(CountdownModule.ID, true)
			return "恢复倒计时模块"
		"erase_marks":
			var n := 0
			for id in run.map.node_ids():
				if run.map.get_node(id).content.has("closes_at"):
					run.map.get_node(id).content.erase("closes_at")
					n += 1
			return "抹掉 %d 个 closes_at" % n
		"remark":
			cd.pause_changed()
			return "原入口 pause_changed 补标"
		"mark":
			run.map.get_node(int(op[1])).content["closes_at"] = int(op[2])
			return "点 %d（%s）写 closes_at %d" % [int(op[1]), run.map.get_node(int(op[1])).type, int(op[2])]
		"new_run":
			var fresh: Dictionary = open(String(op[1]), int(op[2]))
			ctx["flow"] = fresh["flow"]
			ctx["run"] = fresh["run"]
			ctx["chapter"] = fresh["chapter"]
			return "新开一局（种子 %d）" % int(op[2])
	return "未知操作"
#endregion


#region 观察
## 地图屏 _refresh_countdown 的同一算式（单一标记的视图数据）
static func marker(run: RunState) -> Dictionary:
	var cd := cd_of(run)
	var closing := cd.closing_extract_id() if cd != null and cd.has_countdown() else -1
	if closing < 0:
		return {}
	var node := run.map.get_node(closing)
	return {"id": closing, "closed": cd.extract_closed(node), "left": cd.left() - PaidExtracts.closes_at(node), "at": PaidExtracts.closes_at(node)}


## 浮窗里倒计时那一行：已关 / 将关 / 无
static func tip(run: RunState, chapter: ChapterDef, node: MapNode) -> String:
	var text := NodeTooltip.text_for(run, chapter, node)
	if text.contains(UiText.t("node.extract_closed")):
		return "已关"
	var at := PaidExtracts.closes_at(node)
	var cd := cd_of(run)
	if at >= 0 and cd != null and text.contains(UiText.t("node.extract_closes_at") % [at, cd.left() - at]):
		return "将关"
	return "无"


## 要看的点：所有撤离点，加上任何带 closes_at 的点；按 id 排
static func watched(run: RunState) -> Array[int]:
	var out: Array[int] = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"extract" or n.content.has("closes_at"):
			out.append(id)
	out.sort()
	return out


## 站到这个点上，重开入口给不给撤离事件（看完放回原位）
static func reopen(ctx: Dictionary, id: int) -> bool:
	var run: RunState = ctx["run"]
	var was := run.travel.current_id
	run.travel.current_id = id
	var entry: Dictionary = (ctx["flow"] as GameFlow).call("_reopen_entry")
	run.travel.current_id = was
	return int(entry.get("screen", -1)) == GameFlow.Screen.EVENT and entry.get("node") == run.map.get_node(id)


static func observe(ctx: Dictionary) -> Dictionary:
	var run: RunState = ctx["run"]
	var cd := cd_of(run)
	var mk := marker(run)
	var rows: Array = []
	var p := paused(run)
	for id in watched(run):
		var n := run.map.get_node(id)
		var at := PaidExtracts.closes_at(n)
		rows.append({
			"id": id, "type": String(n.type), "fee": PaidExtracts.fee_of(n), "at": at,
			"expect": (not p) and cd != null and cd.has_countdown() and at >= 0 and cd.left() <= at,
			"cd": cd != null and cd.extract_closed(n),
			"hook": run.hooks.extract_closed(n),
			"tip": tip(run, ctx["chapter"], n),
			"marked": int(mk.get("id", -1)) == id,
			"reopen": reopen(ctx, id),
		})
	var heard: Array = []
	if cd != null:
		var grab := func(text: String) -> void: heard.append(text)
		cd.notice.connect(grab)
		cd.call("_on_stepped", run.travel.current_id, &"mod566")     # 原入口按当前剩余判断这一步该不该提示（不走路）
		cd.notice.disconnect(grab)
	return {"heard": heard, "left": cd.left() if cd != null else -1, "limit": cd.limit() if cd != null else 0, "paused": p,
		"clock": run.travel.clock.total, "marker": mk, "rows": rows, "closing_id": cd.closing_extract_id() if cd != null else -1}


## 按同样的步骤另开一局，站到 id 上真撤：撤成了没有、结束原因
static func extract_on(sc: Dictionary, upto: int, id: int) -> Dictionary:
	var ctx := open(sc["chapter"], int(sc["seed"]), sc.get("closing"))
	for k in upto + 1:
		for op: Array in sc["steps"][k]["ops"]:
			apply(ctx, op)
	var run: RunState = ctx["run"]
	if run.map.get_node(id) == null:
		return {"ok": false, "why": "no_node"}
	run.travel.current_id = id
	var before := run.events.wallet.balance
	var ok := run.try_extract()
	return {"ok": ok, "phase": run.phase, "paid": before - run.events.wallet.balance}
#endregion


#region 情形
## 逐步执行，每步观察；行的不一致：自算与模块 / 钩子 / 浮窗 / 重开 / 真撤 对不上；单一标记的偏差另列
static func run_scene(sc: Dictionary) -> Dictionary:
	var ctx := open(sc["chapter"], int(sc["seed"]), sc.get("closing"))
	var steps: Array = []
	for k in (sc["steps"] as Array).size():
		var step: Dictionary = sc["steps"][k]
		var notes: Array = []
		for op: Array in step["ops"]:
			notes.append(apply(ctx, op))
		var ob := observe(ctx)
		var bad: Array = []
		var gaps: Array = []
		for row: Dictionary in ob["rows"]:
			var expect := bool(row["expect"])
			var ext: bool = row["type"] == "extract"
			var got: Dictionary = extract_on(sc, k, int(row["id"])) if ext else {"ok": false, "why": "not_extract"}
			row["extract"] = got
			if bool(row["cd"]) != expect or bool(row["hook"]) != expect:
				bad.append("%d 模块/钩子" % int(row["id"]))
			if int(row["at"]) >= 0 and int(ob["limit"]) > 0 and row["tip"] != ("已关" if expect else "将关"):
				bad.append("%d 浮窗" % int(row["id"]))
			if ext and bool(row["reopen"]) == expect:
				bad.append("%d 重开" % int(row["id"]))
			if ext and bool(got["ok"]) == expect:
				bad.append("%d 真撤" % int(row["id"]))
			if expect and not bool(row["marked"]):
				gaps.append("%d 已关无标记" % int(row["id"]))
			if int(row["at"]) >= 0 and not expect and not bool(row["marked"]) and int(ob["limit"]) > 0 and not bool(ob["paused"]):
				gaps.append("%d 将关无标记" % int(row["id"]))
			if bool(row["marked"]) and not ext:
				gaps.append("%d 标记在非撤离点" % int(row["id"]))
		steps.append({"label": step["label"], "ops": notes, "ob": ob, "bad": bad, "gaps": gaps})
	var first := -1
	for k in steps.size():
		if first < 0 and not (steps[k]["gaps"] as Array).is_empty():
			first = k
	return {"name": sc["name"], "kind": sc["kind"], "note": sc.get("note", ""), "steps": steps, "first_gap": first}


static func _at_of(sc_chapter: String, sd: int, closing: Variant = null) -> Dictionary:
	var ctx := open(sc_chapter, sd, closing)
	var run: RunState = ctx["run"]
	var cd := cd_of(run)
	var exits: Array[int] = []
	for id in run.map.node_ids():
		if run.map.get_node(id).type == &"extract":
			exits.append(id)
	exits.sort()
	var plain := -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"search" and not run.map.entry_ids.has(id) and id != run.travel.current_id:
			if plain < 0 or id < plain:
				plain = id
	return {"closing": cd.closing_extract_id(), "at": PaidExtracts.closes_at(run.map.get_node(cd.closing_extract_id())) if cd.closing_extract_id() >= 0 else -1,
		"exits": exits, "limit": cd.limit(), "plain": plain}


static func scenes(sd: int, other_sd: int) -> Array:
	var info := _at_of(FREE, sd)
	var at := int(info["at"])
	var c := int(info["closing"])
	var exits: Array = info["exits"]
	var other := -1
	for e in exits:
		if int(e) != c:
			other = int(e)
	var out: Array = []
	var crit := func() -> Array:
		return [{"label": "剩 %d（临界前一步）" % (at + 1), "ops": [["left", at + 1]]},
			{"label": "剩 %d（恰到 closes_at）" % at, "ops": [["left", at]]},
			{"label": "剩 %d（过线一步）" % (at - 1), "ops": [["left", at - 1]]},
			{"label": "剩 1", "ops": [["left", 1]]}]
	out.append({"name": "当前章节原图", "kind": "正式", "chapter": FREE, "seed": sd,
		"note": "free_mode 根种子 %d，倒计时 %d，标记点 %d（closes_at %d），撤离点 %s" % [sd, int(info["limit"]), c, at, str(exits)], "steps": crit.call()})
	out.append({"name": "关模块再恢复", "kind": "正式", "chapter": FREE, "seed": sd,
		"note": "临界前一步关倒计时模块，暂停中走 5 行动点，恢复后再走",
		"steps": [{"label": "剩 %d" % (at + 1), "ops": [["left", at + 1]]},
			{"label": "关模块", "ops": [["pause"]]},
			{"label": "暂停中 +5", "ops": [["advance", 5]]},
			{"label": "恢复", "ops": [["resume"]]},
			{"label": "恢复后 +1", "ops": [["advance", 1]]},
			{"label": "恢复后再 +1", "ops": [["advance", 1]]}]})
	out.append({"name": "换图", "kind": "正式", "chapter": FREE, "seed": sd,
		"note": "种子 %d 过线后，同一 GameFlow 新开种子 %d 的一局" % [sd, other_sd],
		"steps": [{"label": "种子 %d 剩 %d" % [sd, at - 1], "ops": [["left", at - 1]]},
			{"label": "新开种子 %d" % other_sd, "ops": [["new_run", FREE, other_sd]]},
			{"label": "新局剩 1", "ops": [["left", 1]]}]})
	out.append({"name": "正式配置·章节不关门", "kind": "正式", "chapter": SLICE, "seed": sd,
		"note": "slice_ruins（closing_extract = false）原配置", "steps": [{"label": "开局", "ops": []}, {"label": "剩 1", "ops": [["left", 1]]}]})
	out.append({"name": "缺标记", "kind": "构造", "chapter": FREE, "seed": sd,
		"note": "抹掉图上全部 closes_at，再走原入口 pause_changed 补标",
		"steps": [{"label": "抹掉标记后剩 %d" % (at - 1), "ops": [["erase_marks"], ["left", at - 1]]},
			{"label": "补标", "ops": [["remark"]]},
			{"label": "补标后剩 1", "ops": [["left", 1]]}]})
	out.append({"name": "缺标记·章节不关门", "kind": "构造", "chapter": FREE, "seed": sd, "closing": false,
		"note": "free_mode 复制一份把 closing_extract 改关；图上没有标记，补标入口也不标",
		"steps": [{"label": "开局", "ops": []}, {"label": "补标", "ops": [["remark"]]}, {"label": "剩 1", "ops": [["left", 1]]}]})
	if other >= 0:
		var later := at + 10
		out.append({"name": "手绘多标记·两个撤离点", "kind": "构造", "chapter": FREE, "seed": sd,
			"note": "另一个撤离点 %d 也写 closes_at %d（比 %d 早关）" % [other, later, c],
			"steps": [{"label": "写标记、剩 %d" % (later + 1), "ops": [["mark", other, later], ["left", later + 1]]},
				{"label": "剩 %d" % later, "ops": [["left", later]]},
				{"label": "剩 %d" % (at - 1), "ops": [["left", at - 1]]}]})
	out.append({"name": "手绘多标记·非撤离点在前", "kind": "构造", "chapter": FREE, "seed": sd,
		"note": "id 更小的搜索点 %d 写 closes_at %d" % [int(info["plain"]), at + 5],
		"steps": [{"label": "写标记、剩 %d" % (at + 6), "ops": [["mark", info["plain"], at + 5], ["left", at + 6]]},
			{"label": "剩 %d" % (at + 5), "ops": [["left", at + 5]]},
			{"label": "剩 %d" % (at - 1), "ops": [["left", at - 1]]}]})
	return out
#endregion
