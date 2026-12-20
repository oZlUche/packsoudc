## MOD-640 工具：科技树页签切换前后【交 k】的有效目标 —— 真实游戏屏：主菜单 → 基地 → 科技页（宿主自己建的面板）。
## 局外存档布置：搬运 3 级、保险箱 2 级（两块背架的前置都点亮），加宽背架 1 级（下一级要熟皮革 3），加高背架 0 级（这一级要熟皮革 2），仓库放熟皮革。
## 每一步记：页签、选中、树上画几个节点、右板【交 k】（文字 / 灰 / 在不在树上）、两块背架的已交、仓库熟皮革数、追踪项、宿主回话；
## 三种按法分列：真实点击（视口按下 + 松开，打在按钮此刻位置）/ 此刻那颗按钮 / 人工调用留住的旧按钮。副本 Mod640Target 在旧按钮按下时拿旧凭据核对，在存档拷贝上交。
## godot --headless --path . --script res://tools/mod_640_tech_tree_submit_target.gd -- --out <md> [--only <场景>]
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const COLS := &"board_cols"     # 加宽背架：1 级 → 2 级要熟皮革 3
const ROWS := &"board_rows"     # 加高背架：0 级 → 1 级要熟皮革 2
const LEATHER := &"tanned_leather"
const STAT := &"stat"
const MECH := &"mechanism"
const BASE_LEVELS := {"hauling": 3, "safe_box": 2, "board_cols": 1, "board_rows": 0}

## 场景 → [说明, 布置（items / deposits / track 叠在 BASE_LEVELS 上）, 步骤]
## 步骤：[pick, 节点] [hold, 名] [tab, 树] [copy, 名]（副本拿旧凭据核对）[old, 名]（人工调旧按钮）[now]（此刻那颗）[reopen] [track, 节点]
const SCENES := {
	"same_item": ["同材料不同需求：选加宽（要 3）留住【交 3】→ 改选加高（要 2）→ 副本核旧凭据 → 人工按旧按钮",
		{"items": {"tanned_leather": 5}},
		[["pick", COLS], ["hold", "cols"], ["pick", ROWS], ["copy", "cols"], ["old", "cols"]]],
	"same_item_now": ["同上，但改选后按此刻右板那颗（玩家看得见的）",
		{"items": {"tanned_leather": 5}},
		[["pick", COLS], ["hold", "cols"], ["pick", ROWS], ["now"], ["copy", "cols"]]],
	"tree_switch": ["切树：选加宽留住按钮 → 换到机制成长（只记切树本身）→ 副本核旧凭据 → 人工按旧按钮",
		{"items": {"tanned_leather": 5}},
		[["pick", COLS], ["hold", "cols"], ["tab", MECH], ["copy", "cols"], ["old", "cols"]]],
	"back_tab": ["切回原页：选加宽留住 → 机制成长 → 属性成长（选中落回缺省节点，不是加宽）→ 副本 → 人工按旧按钮 → 再选加宽按此刻那颗",
		{"items": {"tanned_leather": 5}},
		[["pick", COLS], ["hold", "cols"], ["tab", MECH], ["tab", STAT], ["copy", "cols"], ["old", "cols"], ["pick", COLS], ["now"]]],
	"missing": ["缺料：仓库只有 1 件熟皮革，加宽要 3 → 【交 1】；按此刻那颗；再按留住的旧按钮",
		{"items": {"tanned_leather": 1}},
		[["pick", COLS], ["hold", "cols"], ["now"], ["copy", "cols"], ["old", "cols"]]],
	"last_one": ["最后一件：加高已交 1、仓库 1 件 → 【交 1】；按此刻那颗（交齐、按钮消失）；再按留住的旧按钮",
		{"items": {"tanned_leather": 1}, "deposits": {"board_rows": {"tanned_leather": 1}}},
		[["pick", ROWS], ["hold", "rows"], ["now"], ["copy", "rows"], ["old", "rows"]]],
	"last_one_moved": ["最后一件被别处拿走：仓库 1 件，选加宽留住【交 1】→ 改选加高按此刻那颗（1 件交给加高）→ 副本 → 人工按旧按钮",
		{"items": {"tanned_leather": 1}},
		[["pick", COLS], ["hold", "cols"], ["pick", ROWS], ["now"], ["copy", "cols"], ["old", "cols"]]],
	"reopen": ["重开：追踪加宽；选加宽留住按钮 → 离开基地再进（新面板，选中落回缺省）→ 副本 → 人工按旧按钮 → 新面板选加高按此刻那颗",
		{"items": {"tanned_leather": 5}, "track": "board_cols"},
		[["pick", COLS], ["hold", "cols"], ["reopen"], ["copy", "cols"], ["old", "cols"], ["pick", ROWS], ["now"]]],
}

var out_path := ""
var only := ""
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--only" and i + 1 < args.size():
			only = args[i + 1]
	_go.call_deferred()


static func make_game(r: Window) -> Callable:
	r.size = Vector2i(1600, 900)
	return func(prefix: String) -> Object:
		var p := Support.paths(prefix)
		Support.cleanup(prefix)
		var game = load(GAME).instantiate()
		game.save_path = p["run"]
		game.meta_path = p["meta"]
		game.settings_path = p["settings"]
		r.add_child(game)
		Support.pass_tutorials(game.flow)
		var dir := DirAccess.open(CoachOverlay.DIR)
		if dir != null:
			for f in dir.get_files():
				if f.ends_with(".json") and not game.flow.meta.coach_seen.has(f.get_basename()):
					game.flow.meta.coach_seen.append(f.get_basename())
		return game


#region 场景（测试与工具共用）
static func open(mk: Callable, scene: String) -> Mod640Run:
	var sc: Array = SCENES[scene]
	var setup: Dictionary = (sc[1] as Dictionary).duplicate(true)
	setup["levels"] = BASE_LEVELS.duplicate()
	return Mod640Run.open(mk, "mod640_%s" % scene, setup, [COLS, ROWS], LEATHER)


## 走一步（同步）：[param live] 真 → 点击走视口真实点击（工具在这之前等过帧，按钮已排版）；假 → pressed
static func do_step(r: Mod640Run, st: Array, live: bool) -> Dictionary:
	var what := String(st[0])
	match what:
		"pick":
			r.act("选 %s" % st[1], "pick")
			return r.done(r.pick(st[1], live))
		"tab":
			r.act("页签 %s" % st[1], "tab")
			return r.done(r.tab(st[1], live))
		"hold":
			r.act("留住【%s】" % (r.button(r.item).text if r.button(r.item) != null else "—"), "setup")
			return r.done(r.hold(String(st[1])))
		"now":
			var b := r.button(r.item)
			r.act("按此刻【%s】" % (b.text if b != null else "—"), "now")
			return r.done(r.press(b, live))
		"old":
			var h: Dictionary = r.held.get(String(st[1]), {})
			var b: Variant = h.get("button")
			var valid := is_instance_valid(b)
			var on_screen := valid and (b as Button).is_inside_tree()
			r.act("人工按旧【%s】（%s）" % [(b as Button).text if valid else "—", "按钮已释放" if not valid else ("在屏上" if on_screen else "已不在屏上")], "old")
			var live_try: Variant = null
			if live:
				live_try = r.press(b as Button, true) if valid else "not_on_screen"
			return r.done(r.press_old(String(st[1])), {"live_try": live_try, "old_in_tree": on_screen, "old_freed": not valid})
		"copy":
			r.act("副本核旧凭据 %s" % st[1], "copy")
			var c := r.copy_press(String(st[1]))
			return r.done(c["verdict"]["why"], {"copy": c})
		"reopen":
			r.act("重开科技页", "setup")
			return r.done(r.reopen())
		"track":
			r.act("追踪 %s" % st[1], "setup")
			return r.done(r.flow.track_tech(st[1]))
	return {}


## 测试用：全程同步、按钮按 pressed
static func run_scene(mk: Callable, scene: String) -> Mod640Run:
	var r := open(mk, scene)
	for st: Array in SCENES[scene][2]:
		do_step(r, st, false)
	return r


## 判读：只交一处、拒绝不扣、切树不投料、追踪不变
static func judge(r: Mod640Run) -> Dictionary:
	var one_place := true
	var refuse_clean := true
	var tab_clean := true
	var tracked_same := true
	var first_track := String(r.rows[0]["before"]["tracked"]) if not r.rows.is_empty() else ""
	for row: Dictionary in r.rows:
		var moved := 0
		var sum := 0
		for w in (row["deposit_diff"] as Dictionary):
			if int(row["deposit_diff"][w]) != 0:
				moved += 1
				sum += int(row["deposit_diff"][w])
		one_place = one_place and moved <= 1
		if sum == 0:
			refuse_clean = refuse_clean and int(row["stock_diff"]) == 0
		else:
			refuse_clean = refuse_clean and int(row["stock_diff"]) == -sum
		if ["pick", "tab", "copy", "setup"].has(String(row["kind"])):
			tab_clean = tab_clean and sum == 0 and int(row["stock_diff"]) == 0
		tracked_same = tracked_same and String(row["after"]["tracked"]) == first_track
	return {"one_place": one_place, "refuse_clean": refuse_clean, "tab_clean": tab_clean, "tracked_same": tracked_same, "tracked": first_track}
#endregion


static func _dep(d: Dictionary) -> String:
	return "%d / %d" % [int(d.get(String(COLS), 0)), int(d.get(String(ROWS), 0))]


static func _btn(d: Dictionary) -> String:
	if d.is_empty():
		return "—"
	return "%s%s%s" % [d["text"], "（灰）" if bool(d["disabled"]) else "", "" if bool(d["in_tree"]) else "（不在屏上）"]


func _go() -> void:
	var mk := make_game(root)
	md.append("# MOD-640 科技树页签切换前后【交 k】的有效目标")
	md.append("")
	md.append("真实游戏屏：主菜单 → 基地 → 科技页（宿主建的面板，1600×900）。两棵可进入的树：属性成长 / 机制成长（机制只花见识，不收材料）。")
	md.append("布置（局外存档）：搬运 3 级、保险箱 2 级，加宽背架 1 级（2 级要熟皮革 3），加高背架 0 级（1 级要熟皮革 2）；仓库熟皮革按场景放。")
	md.append("工具里选节点、页签、按此刻那颗 = 视口真实点击（等帧排版后按下 + 松开打在按钮此刻位置）；「人工按旧」= 对留住的旧按钮直接发 pressed（工具先试一次真实点击，记在「真实点旧按钮」列）。")
	md.append("已交列 = 加宽 / 加高；库存 = 仓库熟皮革件数。")
	md.append("")
	var tbl: Array[String] = ["| 场景 | 只交一处 | 拒绝不扣 | 切树 / 选中本身不投料 | 追踪不变 | 宿主人工按旧：交给谁 | 副本核旧凭据 |", "|---|---|---|---|---|---|---|"]
	var detail: Array[String] = []
	for sc: String in SCENES:
		if only != "" and sc != only:
			continue
		var r := open(mk, sc)
		await _frames(4)
		for st: Array in SCENES[sc][2]:
			do_step(r, st, true)
			await _frames(4)
		var j := judge(r)
		var old_to := "—"
		var copy_why := "—"
		for row: Dictionary in r.rows:
			if String(row["kind"]) == "old":
				var dd: Dictionary = row["deposit_diff"]
				old_to = "加宽 +%d、加高 +%d" % [int(dd[String(COLS)]), int(dd[String(ROWS)])]
			if String(row["kind"]) == "copy":
				var c: Dictionary = row["copy"]
				copy_why = "%s（宿主此刻选中 %s，副本可交 %d，拷贝上交 %d）" % [c["verdict"]["why"] if String(c["verdict"]["why"]) != "" else "通过", c["verdict"].get("host_target", ""), int(c["verdict"]["k"]), int(c["result"]["done"])]
		tbl.append("| %s | %s | %s | %s | %s | %s | %s |" % [sc, _yn(j["one_place"]), _yn(j["refuse_clean"]), _yn(j["tab_clean"]), _yn(j["tracked_same"]) + ("（%s）" % j["tracked"] if String(j["tracked"]) != "" else ""), old_to, copy_why])
		detail.append("### %s" % sc)
		detail.append("")
		detail.append("%s。%s" % [SCENES[sc][0], "；".join(r.adjust)])
		detail.append("")
		detail.append("| # | 动作 | 类 | 返回 | 真实点旧按钮 | 页签 | 选中（前 → 后） | 树上节点 | 右板按钮（前 → 后） | 已交 加宽 / 加高（前 → 后） | 库存 | 追踪 | 宿主回话 | 发 changed |")
		detail.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
		for row: Dictionary in r.rows:
			var bf: Dictionary = row["before"]
			var af: Dictionary = row["after"]
			detail.append("| %d | %s | %s | %s | %s | %s → %s | %s → %s | %d | %s → %s | %s → %s | %d → %d | %s | %s | %d |" % [row["k"], row["label"], row["kind"], str(row["ret"]), str(row.get("live_try", "")) if row.get("live_try") != null else "",
				bf["tree"], af["tree"], bf["selected"], af["selected"], int(af["nodes"]), _btn(bf["button"]), _btn(af["button"]), _dep(bf["deposits"]), _dep(af["deposits"]),
				int(bf["stock"]), int(af["stock"]), af["tracked"] if String(af["tracked"]) != "" else "—", String(af["said"]).replace("|", "/") if String(af["said"]) != "" else "—", int(row["changed"])])
		for row: Dictionary in r.rows:
			if String(row["kind"]) == "copy":
				detail.append("")
				detail.append("副本：凭据 %s；核对 %s；拷贝上交后 %s" % [JSON.stringify(r.held[String(row["label"]).split(" ")[1]]["ticket"]), JSON.stringify(row["copy"]["verdict"]), JSON.stringify(row["copy"]["result"])])
		detail.append("")
		r.close()
		await _frames(2)
	md.append("## 总表")
	md.append("")
	md.append_array(tbl)
	md.append("")
	md.append("## 宿主入口")
	md.append("")
	for h: Dictionary in Mod640Run.HOST_POINTS:
		md.append("- `%s`：%s" % [h["at"], h["use"]])
	md.append("")
	md.append("## 逐步")
	md.append("")
	md.append_array(detail)
	Support.cleanup("mod640")
	var text := "\n".join(md) + "\n"
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	else:
		print(text)
	quit(0)


static func _yn(v: Variant) -> String:
	return "是" if bool(v) else "否"


func _frames(n: int) -> void:
	for i in n:
		await process_frame
