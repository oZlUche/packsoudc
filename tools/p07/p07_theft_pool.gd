## P07-L2-15 the theft pool (nothing is saved, no real loot is rolled, no real run is touched):
##     godot --path . --script res://tools/p07/p07_theft_pool.gd                  <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_theft_pool.gd -- --replay [--lang=zh|en]
##                                                                             <- auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_theft_pool.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                             <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_theft_pool.gd -- --table
##                                                                             <- A1's tables (markdown) on stdout
##     godot --headless --path . --script res://tools/p07/p07_theft_pool.gd -- --a2
##                                                                             <- A2's rates, 0-99 samples and route (markdown) on stdout
## Text size: PACKSDC_TEXT_SIZE=small|medium|large.
## Every row is built from isolated copies of real item definitions (built by definition and number, no instance is
## made), locked into a pool with a sample seed; the draws and rolls use the pool's own random numbers.
## Exit 0 = the tables were written (or the replay matched) and the item uid counter, the global random stream and
## every file under user:// (logs and caches left out) are as before.
extends CliTool

const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const R := preload("res://core/run/faith/p07_theft_pool_practice.gd")
const W := preload("res://ui/game/p07_theft_pool_window.gd")

const SEED := 20261222
const BATCH := "s1:R1:m1:E1:loot"
const SAMPLES := 10000


static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table") and not opts.has("a2"):
		_window(opts)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	print(table() if opts.has("table") else table_a2())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func def_of(id: String) -> ItemDef:
	return load("res://data/items/%s.tres" % id) as ItemDef


static func e(id: String, uid: int, extra: Dictionary = {}, batch := BATCH) -> Dictionary:
	return P.entry_of_def(def_of(id), uid, batch, extra)


static func name_of(s: Dictionary, k: String) -> String:
	var en := P.entry(s, k)
	return "%s #%d" % [Names.of(def_of(String(en["id"])), "zh"), int(en["uid"])]


static func names(s: Dictionary, keys: Array) -> String:
	if keys.is_empty():
		return "（无）"
	var out := PackedStringArray()
	for k in keys:
		out.append(name_of(s, String(k)))
	return "、".join(out)


static func table() -> String:
	var lines := PackedStringArray()
	lines.append("# P07-L2-15 原掉落锁定 · A1 表")
	lines.append("")
	_screen(lines)
	_identity(lines)
	_sizes(lines)
	_repeat(lines)
	_counts(lines)
	return "\n".join(lines)


static func _screen(lines: PackedStringArray) -> void:
	lines.append("## 筛选（一份混合的隔离副本，按实例编号锁定）")
	lines.append("|实例|名称|格数|重量|结果|")
	lines.append("|---:|---|---:|---:|---|")
	var rows: Array = [["shortsword", {}], ["salve", {}], ["earth_crystal", {"count": 5}], ["gold_nugget", {}], ["bag_small", {}],
		["ticket_standard", {}], ["commission_letter", {}], ["bengshan", {}], ["bengshan_lesser", {}], ["legion_phalera", {}],
		["forge_token", {}], ["spyglass", {}], ["salve", {"guarded": true}], ["salve", {"src": P.SRC_CHEST}]]
	var entries: Array = []
	for i in rows.size():
		entries.append(e(String(rows[i][0]), i + 1, rows[i][1]))
	var s := P.lock("E1", BATCH, entries, SEED)
	for k in s["order"]:
		var en := P.entry(s, String(k))
		var why := String(en["why"])
		var note := "进池" if why == "" else "不进：" + P.text(why)
		if int(en["count"]) > 1:
			note += "（一摞 %d 个，算一件）" % int(en["count"])
		lines.append("|%d|%s|%d|%d|%s|" % [int(en["uid"]), Names.of(def_of(String(en["id"])), "zh"), int(en["cells"]), int(en["weight"]), note])
	lines.append("")


static func _identity(lines: PackedStringArray) -> void:
	lines.append("## 同名不同身份（A、B 为两把短剑，C 为小背包）")
	var abc: Array = [e("shortsword", 11), e("shortsword", 12), e("bag_small", 13)]
	var a := P.key_of(BATCH, 11)
	var b := P.key_of(BATCH, 12)
	var sd := SEED
	while P.draw(P.lock("E1", BATCH, abc, sd), 1, 1) != [a]:
		sd += 1
	var s := P.lock("E1", BATCH, abc, sd)
	lines.append("种子 %d（第一手第一件是 A）" % sd)
	lines.append("|步|操作|结果|池里|")
	lines.append("|---:|---|---|---|")
	var n := 0
	var hint := P.mark_preview(s, 1)
	n += 1
	lines.append("|%d|暗记预告|%s|%s|" % [n, P.text("mark") % P.text(String(hint["tier"])), names(s, s["pool"])])
	s = P.see_mark(s)["state"]
	n += 1
	lines.append("|%d|第 1 手候选（一件）|%s|%s|" % [n, names(s, P.draw(s, 1, 1)), names(s, s["pool"])])
	n += 1
	lines.append("|%d|第 1 手候选（两件，有眼力）|%s|%s|" % [n, names(s, P.draw(s, 1, 2)), names(s, s["pool"])])
	n += 1
	lines.append("|%d|再问一次第 1 手|%s（不重抽）|%s|" % [n, names(s, P.draw(s, 1, 2)), names(s, s["pool"])])
	var got := P.take(s, b, 1, 1)
	s = got["state"]
	n += 1
	lines.append("|%d|选 B|拿到 %s|%s（A 留池）|" % [n, name_of(s, b), names(s, s["pool"])])
	n += 1
	lines.append("|%d|再拿 B|%s|%s|" % [n, P.text(String(P.take(s, b, 2, 1)["why"])), names(s, s["pool"])])
	n += 1
	lines.append("|%d|拿 C|%s|%s|" % [n, P.text(String(P.take(s, P.key_of(BATCH, 13), 2, 1)["why"])), names(s, s["pool"])])
	n += 1
	lines.append("|%d|第 2 手候选|%s|%s|" % [n, names(s, P.draw(s, 2, 2)), names(s, s["pool"])])
	lines.append("")
	lines.append("同形不同重与一摞：")
	lines.append("|实例|名称|格数|重量|数量|拿走后记下|")
	lines.append("|---:|---|---:|---:|---:|---|")
	var light := e("salve", 31)
	var heavy := e("salve", 32, {"weight_add": 2})
	var pile := e("earth_crystal", 33, {"count": 5})
	var s3 := P.lock("E2", BATCH, [light, heavy, pile], SEED)
	for en in [light, heavy, pile]:
		var r := P.take(s3, String(en["key"]), 1, 1)["res"] as Dictionary
		lines.append("|%d|%s|%d|%d|%d|%d 格、重 %d、%d 个|" % [int(en["uid"]), Names.of(def_of(String(en["id"])), "zh"), int(en["cells"]),
			int(en["weight"]), int(en["count"]), int(r["cells"]), int(r["weight"]), int(r["count"])])
	lines.append("")


static func _sizes(lines: PackedStringArray) -> void:
	lines.append("## 0、1、2、3 件")
	lines.append("|件数|抽一件|抽两件|抽五件（全部、不重复）|暗记预告|")
	lines.append("|---:|---|---|---|---|")
	for count in [0, 1, 2, 3]:
		var entries: Array = []
		for i in count:
			entries.append(e(["salve", "shortsword", "copper_ingot"][i], 40 + i))
		var s := P.lock("E1", BATCH, entries, SEED)
		var hint := P.mark_preview(s, 1)
		var shown := P.text(String(hint["why"])) if String(hint["tier"]) == "" else P.text(String(hint["tier"]))
		lines.append("|%d|%s|%s|%s|%s|" % [count, names(s, P.draw(s, 1, 1)), names(s, P.draw(s, 1, 2)), names(s, P.draw(s, 1, 5)), shown])
	var hidden := P.lock("E1", BATCH, [e("salve", 50)], SEED)
	lines.append("|1（敌情隐藏）|—|—|—|%s|" % P.text(String(P.mark_preview(hidden, 1, true)["why"])))
	lines.append("")


static func _repeat(lines: PackedStringArray) -> void:
	lines.append("## 固定种子重复")
	var entries: Array = [e("shortsword", 61), e("salve", 62), e("arrows", 63), e("copper_ingot", 64), e("bandage", 65)]
	var s := P.lock("E1", BATCH, entries, SEED)
	lines.append("|手|第一次|再锁一次|读回后|")
	lines.append("|---:|---|---|---|")
	var again := P.lock("E1", BATCH, entries, SEED)
	var back := P.read_back(s)
	for h in range(1, 6):
		lines.append("|%d|%s|%s|%s|" % [h, names(s, P.draw(s, h, 2)), "相同" if P.draw(again, h, 2) == P.draw(s, h, 2) else "不同",
			"相同" if P.draw(back, h, 2) == P.draw(s, h, 2) else "不同"])
	lines.append("")


static func _counts(lines: PackedStringArray) -> void:
	lines.append("## 多种子频数（第一手抽一件，种子 0～%d，样本 %d）" % [SAMPLES - 1, SAMPLES])
	for group in [[["shortsword", 11], ["shortsword", 12], ["salve", 13]],
			[["shortsword", 61], ["salve", 62], ["arrows", 63], ["copper_ingot", 64], ["bandage", 65]]]:
		var entries: Array = []
		for pair in group:
			entries.append(e(String(pair[0]), int(pair[1])))
		var counts := {}
		var s0 := P.lock("E1", BATCH, entries, 0)
		for sd in SAMPLES:
			var k := String(P.draw(P.lock("E1", BATCH, entries, sd), 1, 1)[0])
			counts[k] = int(counts.get(k, 0)) + 1
		lines.append("|实例|名称|次数|占比|应为|")
		lines.append("|---:|---|---:|---:|---:|")
		for k in s0["order"]:
			var c := int(counts.get(k, 0))
			lines.append("|%d|%s|%d|%.1f%%|%.1f%%|" % [int(P.entry(s0, String(k))["uid"]), Names.of(def_of(String(P.entry(s0, String(k))["id"])), "zh"),
				c, 100.0 * c / SAMPLES, 100.0 / entries.size()])
		lines.append("")


#region A2 tables
const ROUTE: Array = [
	["start", []],
	["face1", [["face", ["E1"]]]],
	["mark_on", [["toggle", ["marks"]]]],
	["hint", [["mark_now", []]]],
	["eye_on", [["toggle", ["eye"]]]],
	["steal1", [["steal_now", []]]],
	["same", [["resend_same", []]]],
	["save", [["save_now", []]]],
	["pick_b", [["pick_offer", [1]]]],
	["load", [["load_now", []]]],
	["pick_b2", [["pick_offer", [1]]]],
	["pick_other", [["pick_again", [true]]]],
	["steal2", [["steal_now", []]]],
	["pick_a", [["pick_offer", [0]]]],
	["drop", [["drop_now", []]]],
	["slip", [["leave_now", []]]],
	["face1b", [["face", ["E1"]]]],
	["hint_used", [["mark_now", []]]],
	["no_left", [["steal_now", []]]],
	["refill", [["refill", []]]],
	["steal3", [["steal_now", []]]],
	["after_miss", [["steal_now", []]]],
	["win1", [["win_now", []]]],
	["face2", [["face", ["E2"]]]],
	["eye_off", [["toggle", ["eye"]]]],
	["e2_1", [["steal_now", []], ["pick_offer", [0]]]],
	["case3", [["toggle", ["case"]], ["toggle", ["case"]], ["toggle", ["case"]]]],
	["insight", [["toggle", ["insight"]]]],
	["e2_2", [["steal_now", []], ["pick_offer", [0]]]],
	["e2_3", [["steal_now", []], ["pick_offer", [0]]]],
	["e2_4", [["steal_now", []], ["pick_offer", [0]]]],
	["e2_5", [["steal_now", []], ["pick_offer", [0]]]],
	["e2_empty", [["steal_now", []]]],
	["leave2", [["leave_now", []]]],
	["face3", [["face", ["E3"]]]],
	["e3_hint", [["mark_now", []]]],
	["hidden_on", [["toggle", ["hidden"]]]],
	["e3_hint2", [["mark_now", []]]],
	["e3_steal", [["steal_now", []]]],
	["close_window", []],
]
## After each step: [chances left, stage, items still in the pool of the enemy faced]
const EXPECT := {
	"start": [3, "none", -1], "face1": [3, "page", 3], "mark_on": [3, "page", 3], "hint": [3, "page", 3], "eye_on": [3, "page", 3],
	"steal1": [2, "page", 3], "same": [2, "page", 3], "save": [2, "page", 3], "pick_b": [2, "page", 2], "load": [2, "page", 3],
	"pick_b2": [2, "page", 2], "pick_other": [2, "page", 2], "steal2": [1, "page", 2], "pick_a": [1, "page", 1], "drop": [1, "page", 1],
	"slip": [0, "done", 1], "face1b": [0, "page", 1], "hint_used": [0, "page", 1], "no_left": [0, "page", 1], "refill": [9, "page", 1],
	"steal3": [8, "forced", 1], "after_miss": [8, "forced", 1], "win1": [8, "won", 1], "face2": [8, "page", 5], "eye_off": [8, "page", 5],
	"e2_1": [7, "page", 4], "case3": [7, "page", 4], "insight": [7, "page", 4], "e2_2": [6, "page", 3], "e2_3": [5, "page", 2],
	"e2_4": [4, "page", 1], "e2_5": [3, "page", 0], "e2_empty": [3, "page", 0], "leave2": [2, "done", 0], "face3": [2, "page", 0],
	"e3_hint": [2, "page", 0], "hidden_on": [2, "page", 0], "e3_hint2": [2, "page", 0], "e3_steal": [2, "page", 0],
}
const STEP_TEXT := {
	"start": "开始", "face1": "面对 E1", "mark_on": "带上暗记", "hint": "看暗记", "eye_on": "带上眼力", "steal1": "偷取第 1 手",
	"same": "同一请求再发", "save": "存档（选物中）", "pick_b": "选第二件（B）", "load": "读档", "pick_b2": "读档后再选 B",
	"pick_other": "同一手改选另一件", "steal2": "偷取第 2 手", "pick_a": "选第一件", "drop": "丢掉刚拿的", "slip": "溜走",
	"face1b": "再面对 E1", "hint_used": "再看暗记", "no_left": "次数为零时偷取", "refill": "次数补满（样本）", "steal3": "偷取第 3 手",
	"after_miss": "失手后再偷", "win1": "打赢 E1", "face2": "面对 E2（五件）", "eye_off": "去掉眼力", "e2_1": "第 1 手并选物",
	"case3": "踩点三份", "insight": "目标有洞察", "e2_2": "第 2 手并选物", "e2_3": "第 3 手并选物", "e2_4": "第 4 手并选物",
	"e2_5": "第 5 手并选物", "e2_empty": "池空再偷", "leave2": "溜走", "face3": "面对 E3（只有禁物）", "e3_hint": "看暗记（空池）",
	"hidden_on": "敌情隐藏", "e3_hint2": "看暗记（隐藏）", "e3_steal": "偷取（空池）", "close_window": "关窗",
}
const WIN2PRAC := {"face": "face", "leave_now": "leave", "win_now": "win", "steal_now": "steal", "mark_now": "mark",
	"pick_again": "pick_again", "drop_now": "drop_last", "resend_same": "resend_same", "save_now": "save", "load_now": "load_saved",
	"refill": "refill", "zero": "zero"}
const TOGGLES := {"eye": "toggle_eye", "case": "next_case", "insight": "toggle_insight", "marks": "toggle_mark", "hidden": "toggle_hidden"}


## The item a pick key means: the [param n]-th of the open steal's offer
static func offer_key(p: P07TheftPoolPractice, n: int) -> String:
	var s := p.cur()
	var h := H.open_hand(s)
	if h == 0:
		h = int(s["hand"])
	var offer: Array = H.hand_rec(s, h).get("offer", [])
	return String(offer[n]) if n < offer.size() else ""


static func run_prac(p: P07TheftPoolPractice, calls: Array) -> Array:
	var res: Array = []
	for c in calls:
		var m := String(c[0])
		var args: Array = c[1]
		match m:
			"toggle":
				p.call(String(TOGGLES[String(args[0])]))
				res.append(null)
			"pick_offer":
				res.append(p.pick(offer_key(p, int(args[0]))))
			_:
				res.append(p.callv(String(WIN2PRAC[m]), args))
	return res


static func _pool_n(p: P07TheftPoolPractice) -> int:
	return P.pool_size(p.cur()) if p.facing() != "" else -1


static func _a2_results(p: P07TheftPoolPractice, rs: Array) -> String:
	var bits := PackedStringArray()
	for r in rs:
		if r != null:
			bits.append(_a2_result(p, r))
	return "；".join(bits) if not bits.is_empty() else "完成"


static func _a2_result(p: P07TheftPoolPractice, r: Variant) -> String:
	if not (r is Dictionary):
		return "完成"
	var d := r as Dictionary
	var res: Dictionary = d.get("res", {})
	if bool(res.get("replay", false)):
		return "同一请求，回原结果"
	if not bool(d.get("ok", false)):
		return "未执行：" + W.why_text(String(d.get("why", "")))
	if res.has("hit"):
		var line := "第 %d 手 %d%%，取样 %d：%s" % [int(res["hand"]), int(res["pct"]), int(res["roll"]), "偷到" if bool(res["hit"]) else "失手，强制迎战"]
		if bool(res["hit"]):
			line += "，候选 " + names(p.cur(), res["offer"])
		return line
	if res.has("tier"):
		return P.text("mark") % P.text(String(res["tier"]))
	if bool(res.get("dropped", false)):
		return "丢掉 %s（不回池）" % name_of(p.cur(), String(res["key"]))
	if res.has("key"):
		return "拿到 " + name_of(p.cur(), String(res["key"]))
	if res.has("loot"):
		return "原物剩下 %d 件按原样结算" % int(res["loot"])
	if res.has("pay"):
		return "离开，付 %d" % int(res["pay"])
	return "完成"


static func table_a2() -> String:
	var out := PackedStringArray()
	out.append("# P07-L2-15 按手偷取与眼力选物 · A2 表")
	out.append("")
	out.append("## 成功率（第几手 × 踩点份数；踩点只改第二手）")
	out.append("|手|无牌|踩点 1|踩点 2|踩点 3|踩点 1 有洞察|踩点 2 有洞察|踩点 3 有洞察|")
	out.append("|---:|---:|---:|---:|---:|---:|---:|---:|")
	for h in range(1, 7):
		out.append("|%d|%d%%|%d%%|%d%%|%d%%|%d%%|%d%%|%d%%|" % [h, H.pct(h, 0, false), H.pct(h, 1, false), H.pct(h, 2, false), H.pct(h, 3, false),
			H.pct(h, 1, true), H.pct(h, 2, true), H.pct(h, 3, true)])
	out.append("")
	out.append("## 0～99 取样（低于成功率为成功）")
	out.append("|情形|成功率|成功的最大取样|失败的最小取样|0～99 中成功个数|")
	out.append("|---|---:|---|---|---:|")
	for c in [["无牌第二手", H.pct(2, 0, false)], ["三份踩点、无洞察的第二手", H.pct(2, 3, false)], ["三份踩点、有洞察的第二手", H.pct(2, 3, true)],
			["第五手", H.pct(5, 0, false)]]:
		var p := int(c[1])
		var n := 0
		for roll in 100:
			if H.lands(p, roll):
				n += 1
		out.append("|%s|%d%%|%d %s|%d %s|%d|" % [String(c[0]), p, p - 1, "成" if H.lands(p, p - 1) else "败", p, "成" if H.lands(p, p) else "败", n])
	out.append("")
	var pr := R.open()
	out.append("## 演练路线（远征 R1，地图 m1；E1 三件合格物加小背包，E2 五件，E3 只有禁物；样本种子 E1 %d、E2 %d）" % [int(pr.seeds["E1"]), int(pr.seeds["E2"])])
	out.append("|步|操作|结果|次数|阶段|池里|本场原始格数|")
	out.append("|---:|---|---|---:|---|---:|---:|")
	for i in ROUTE.size():
		var step := String(ROUTE[i][0])
		if step == "close_window":
			continue
		var r := run_prac(pr, ROUTE[i][1])
		var cells := P.taken_cells(pr.cur(), int(pr.enc.get("no", 0))) if pr.facing() != "" else 0
		out.append("|%d|%s|%s|%d|%s|%s|%d|" % [i + 1, String(STEP_TEXT[step]), _a2_results(pr, r) if not r.is_empty() else "完成", pr.left, W.TEXT["stage_" + pr.stage()]["zh"],
			str(_pool_n(pr)) if _pool_n(pr) >= 0 else "—", cells])
	out.append("")
	out.append("## 交接")
	var s := pr.pool("E1")
	var snap := H.snapshot(s)
	out.append("- 给 L2-14：`P07TheftPoolHand.for_ledger(结果)` = 手序、命中与否、是否空池；选物后 `for_pick(状态, 结果)` = 拿到哪件、原始格数")
	out.append("- 给 L1-17：`P07TheftPoolHand.snapshot(状态, 踩点份数, 有无洞察)`；E1 打完时：下一手第 %d 手，剩 %d 件（%s），共 %d 手" % [int(snap["next_hand"]),
		(snap["remaining"] as Array).size(), names(s, (snap["remaining"] as Array).map(func(row): return row["key"])), (snap["hands"] as Array).size()])
	var settled := P.settle(s)
	out.append("- 给 L1-17：打赢后 `P07TheftPool.settle(状态)` = 原批次去掉已拿走的实例，按原去向结算；E1：%s" % names(s, settled.map(func(row): return row["key"])))
	out.append("- 给 L2-16：`P07TheftPool.taken_cells(状态, 遭遇号)`；E1 第 1 次遭遇 %d 格（丢掉的也算），第 2 次 %d 格" % [P.taken_cells(s, 1), P.taken_cells(s, 2)])
	return "\n".join(out)
#endregion


#region window and replay
var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07TheftPoolWindow = null
var _opened := false
var _host: Control = null
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _files0 := {}


func _window(opts: Dictionary) -> void:
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = Vector2i(1600, 900)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


func _open() -> void:
	_uid0 = ItemInstance._next_uid
	_files0 = user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07TheftPoolWindow.open(_host)
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))


## Click sounds off / back on (they draw from the global random stream)
func _mute(quiet: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not quiet)


func tick(_delta: float) -> bool:
	if _host == null:
		return false
	if not _opened:
		_opened = true
		_open()
		return false
	if not _replay:
		return false
	_frames += 1
	var gap := 10 if _shot != "" else 2
	if _frames % gap == 1:
		if _i >= ROUTE.size():
			_end()
			return true
		_do(_i)
		if _shot == "" or String(ROUTE[_i][0]) == "close_window":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < ROUTE.size():
		var path := "%s/p07_l215_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, String(ROUTE[_i][0])]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before, nothing written or added)" % _files0.size(), user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", ROUTE.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _key_on(keys: Dictionary, k: String) -> bool:
	var b: Variant = keys.get(k, null)
	return b != null and is_instance_valid(b) and not (b as Button).disabled


func _do(i: int) -> void:
	var w := _w
	var step := String(ROUTE[i][0])
	print("%02d %s" % [i + 1, step])
	if step == "close_window":
		w.close_window()
		_expect("closed", w.is_closed())
		return
	var pool_before := _pool_n(w.practice)
	var offer_before: Array = []
	if w.practice.facing() != "":
		offer_before = H.hand_rec(w.practice.cur(), int(w.practice.cur()["hand"])).get("offer", []).duplicate()
	var last: Variant = null
	for c in ROUTE[i][1]:
		if String(c[0]) == "pick_offer":
			last = w.pick(offer_key(w.practice, int(c[1][0])))
		else:
			last = w.callv(String(c[0]), c[1])
	var p := w.practice
	var want: Array = EXPECT[step]
	_expect("Wits %d, stage %s, %d in the pool" % [want[0], want[1], want[2]], p.left == int(want[0]) and p.stage() == String(want[1]) and _pool_n(p) == int(want[2]))
	var lt := w.list_text()
	var rt := w.report_text()
	var res: Dictionary = (last as Dictionary).get("res", {}) if last is Dictionary else {}
	match step:
		"start":
			_expect("marked practice only", w._badge.text == W.tx("badge") and w.title == W.tx("title"))
		"face1":
			_expect("the page: steal at 100%, leave for free", lt.contains(H.rate_text(p.cur(), 0, false, W.lang())) and _key_on(w.steal_keys, "steal") and w.enc_keys.has("leave"))
		"hint":
			_expect("the mark hints at the first item's size", String(res.get("tier", "")) == String(P.entry(p.cur(), String(P.draw(p.cur(), 1, 1)[0]))["tier"]))
		"steal1":
			_expect("landed at 100%: two shown (Eye for Loot), the first is the hinted one", bool(res.get("hit", false)) and (res["offer"] as Array).size() == 2 and String(res["offer"][0]) == String(P.draw(p.cur(), 1, 1)[0]) and w.offer_keys.size() == 2)
		"same":
			_expect("the same request: the same result, nothing paid", w.message == W.tx("m_replay"))
		"pick_b":
			_expect("B taken, A still in the pool", P.pool_size(p.cur()) == 2 and P.remaining(p.cur()).map(func(row): return row["key"]).has(offer_before[0]))
		"load":
			_expect("loaded while picking: the same two shown again", w.offer_keys.size() == 2 and H.hand_rec(p.cur(), 1)["offer"] == offer_before)
		"pick_other":
			_expect("the other one: refused, already picked", w.message == W.tx("m_no") % H.text(H.X_PICKED, W.lang()))
		"steal2":
			_expect("second steal at 70% lands; the one not taken shows up again", int(res.get("pct", 0)) == 70 and bool(res.get("hit", false)) and (res["offer"] as Array).size() == 2)
		"drop":
			_expect("dropped: not back in the pool, its cells still count", pool_before == _pool_n(p) and rt.contains(W.tx("dropped").strip_edges()))
		"slip":
			_expect("slipping away after a theft: 1 Wit", p.left == 0)
		"face1b":
			_expect("E1 again: the third steal at 40%", H.next_hand(p.cur()) == 3 and lt.contains(H.rate_text(p.cur(), 0, false, W.lang())))
		"hint_used":
			_expect("the mark gives nothing after the first steal", w.message == W.tx("m_no") % P.text(P.X_USED, W.lang()))
		"no_left", "e2_empty", "e3_steal":
			_expect("refused and nothing paid", not bool((last as Dictionary).get("ok", true)))
			if step == "e3_steal":
				_expect("checked empty: now the page says so", P.known_empty(p.cur()) and lt.contains(H.text(H.X_EMPTY, W.lang())))
		"steal3":
			_expect("the third steal (40%) is caught: nothing taken, only the fight", not bool(res.get("hit", true)) and pool_before == _pool_n(p) and lt.contains(W.tx("forced")))
		"after_miss":
			_expect("after being caught: no more steals", w.message == W.tx("m_no") % W.tx("x_forced"))
		"win1":
			_expect("won: the original loot less what was taken (#12 still in the pool, the bag #14 never was)", _uids(p.won_loot) == [12, 14] and rt.contains(W.tx("g_won")))
		"case3", "insight":
			_expect("the page shows Case the Mark's second-hand rate", lt.contains(H.rate_text(p.cur(), p.case_n, p.insight, W.lang())) and H.next_hand(p.cur()) == 2)
		"e2_2":
			_expect("second steal at 95% (three Case the Mark, insight)", int(res.get("hand", 0)) == 2 and p.log_lines.back()[0] == "pick" and int(H.hand_rec(p.cur(), 2)["pct"]) == 95)
		"e2_4", "e2_5":
			_expect("the floor: 10%, landed", int(H.hand_rec(p.cur(), int(p.cur()["hand"]))["pct"]) == 10 and bool(H.hand_rec(p.cur(), int(p.cur()["hand"]))["hit"]))
			if step == "e2_5":
				_expect("the last one taken: now the page says nothing is left", P.known_empty(p.cur()) and lt.contains(H.text(H.X_EMPTY, W.lang())))
		"face3":
			_expect("a new enemy starts at its first steal; before a request its empty pool looks like any other", H.next_hand(p.cur()) == 1 and not lt.contains(H.text(H.X_EMPTY, W.lang())) and _key_on(w.steal_keys, "steal"))
		"e3_hint", "e3_hint2":
			_expect("empty or hidden: the same 'shows nothing'", w.message == W.tx("m_no") % P.text(P.X_UNSEEN, W.lang()))
	_expect("the history lists every change", not w.hist_lines().is_empty() or step in ["start"])
#endregion


static func _uids(rows: Array) -> Array:
	var out: Array = []
	for row in rows:
		out.append(int((row as Dictionary)["uid"]))
	return out
