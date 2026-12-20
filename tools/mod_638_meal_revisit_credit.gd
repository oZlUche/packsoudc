## MOD-638 工具：未结事件折返时的餐食消耗与进点信仰计分 —— 真实游戏屏，自由模式种子 9、第 1 个入口（出生在点 4，点 5 = 休息点，点 6 / 14 = 搜索点）。
## 每个场景：出征前锅里摆食材（或空腹），地图屏真实走路，休息点按真实选项「不算用掉」（不结清就走）或休息 + 祷告（结清）；
## 逐次到达记宿主 first_visit、visited 与暂离标记、饱腹、加成、信仰原始事件与 EnterNodeDeed 两种读法、信仰点、计步、探索步、进事件屏次数；
## 副本 Mod638Copy 按本局首次实际到达重算饱腹。自然到达与人工配置（岔路、驱逐）分列。
## godot --headless --path . --script res://tools/mod_638_meal_revisit_credit.gd -- --out <md>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SEED := 9
const ENTRY := 1
const HOME := 4
const REST := 5
const SEARCH := 6
const FORK := 14
const FULL := [&"big_pumpkin"]     # 饱腹 24
const SHORT := [&"beast_haunch"]     # 饱腹 2：两次扣到零

## 场景 → [说明, 锅, 自然 / 布置]
const SCENES := {
	"full": ["带足饱腹：4 → 5「不算用掉」→ 4 → 5「不算用掉」→ 4 → 5，最后在 5 休息 + 祷告结清", FULL, "自然"],
	"hungry": ["空腹：同上（锅空着）", [], "自然"],
	"to_zero": ["饱腹 2：同上折返，看到零那一步与加成", SHORT, "自然"],
	"settle_first": ["先结清：4 → 5 休息 + 祷告 → 4 → 5 → 4 → 5", FULL, "自然"],
	"other_node": ["异点：4 → 5「不算用掉」→ 6（搜索点，「先回地图」）→ 5 → 6", FULL, "自然"],
	"fork": ["岔路：点 14 改成岔路，4 → 5「不算用掉」→ 14 → 5 → 14", FULL, "布置"],
	"expel": ["驱逐取消：4 → 5 进点前挂起再驱逐回 4 → 5 → 4 → 5", FULL, "布置"],
	"new_run": ["换局同编号：4 → 5「不算用掉」→ 4；另开一局同种子同入口，4 → 5 → 4 → 5", FULL, "自然"],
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
static func _out(r: Mod638Run, to_id: int, tag: String) -> void:
	r.step(to_id, tag)
	if not r.leave():
		r.settle()


static func run_scene(mk: Callable, scene: String) -> Mod638Run:
	var sc: Array = SCENES[scene]
	var r := Mod638Run.open(mk, "mod638_%s" % scene, SEED, ENTRY, sc[1])
	match scene:
		"full", "hungry", "to_zero":
			_out(r, REST, "rest")
			r.step(HOME, "home")
			_out(r, REST, "rest")
			r.step(HOME, "home")
			r.step(REST, "rest")
			r.finish_rest()
		"settle_first":
			r.step(REST, "rest")
			r.finish_rest()
			r.step(HOME, "home")
			r.step(REST, "rest")
			r.step(HOME, "home")
			r.step(REST, "rest")
		"other_node":
			_out(r, REST, "rest")
			_out(r, SEARCH, "search")
			_out(r, REST, "rest")
			_out(r, SEARCH, "search")
		"fork":
			r.make_junction(FORK)
			_out(r, REST, "rest")
			r.step(FORK, "fork")
			r.settle()
			_out(r, REST, "rest")
			r.step(FORK, "fork")
			r.settle()
		"expel":
			r.step(REST, "rest", true)
			r.settle()
			_out(r, REST, "rest")
			r.step(HOME, "home")
			_out(r, REST, "rest")
		"new_run":
			_out(r, REST, "rest")
			r.step(HOME, "home")
			r.begin(SEED, ENTRY)
			_out(r, REST, "rest")
			r.step(HOME, "home")
			_out(r, REST, "rest")
	return r


## 汇总：宿主扣了几次、副本扣了几次、最后饱腹、信仰两种读法、行动、进屏
static func judge(r: Mod638Run) -> Dictionary:
	var host_steps := 0
	var copy_steps := 0
	var host_left := -1
	var deed_host := 0
	var deed_actual := 0
	var actions := 0
	var screens := 0
	var faith := 0
	var zero_at := -1
	var fed_lost_at := -1
	for row: Dictionary in r.rows:
		var s: Array = row["satiety"]
		if int(s[0]) > int(s[1]) or (bool((row["grace"] as Array)[0]) and not bool((row["grace"] as Array)[1])):
			host_steps += 1
		if bool((row["copy"] as Dictionary).get("counted", false)):
			copy_steps += 1
		host_left = int(s[1])
		deed_host += int(row["deed"]["host"])
		deed_actual += int(row["deed"]["actual"])
		actions += int(row["actions"])
		screens += int(row["screens"])
		faith += int(row["faith"][1]) - int(row["faith"][0])
		if zero_at < 0 and int(s[1]) == 0 and int(s[0]) > 0:
			zero_at = int(row["k"])
		if fed_lost_at < 0 and bool((row["fed"] as Array)[0]) and not bool((row["fed"] as Array)[1]):
			fed_lost_at = int(row["k"])
	return {"host_steps": host_steps, "copy_steps": copy_steps, "host_left": host_left, "copy_left": r.copy.satiety, "deed_host": deed_host, "deed_actual": deed_actual,
		"actions": actions, "screens": screens, "faith": faith, "zero_at": zero_at, "fed_lost_at": fed_lost_at, "copy_grace": r.copy.carry_grace}


static func _b(v: Variant) -> String:
	return "—" if v == null else ("真" if bool(v) else "假")


static func _buf(d: Dictionary) -> String:
	if d.is_empty():
		return "—"
	return "负重 +%d / 上限 %d；%s" % [int(d["carry"]), int(d["capacity"]), JSON.stringify(d["stat_bonus"]) if not (d["stat_bonus"] as Dictionary).is_empty() else "{}"]
#endregion


func _go() -> void:
	var mk := make_game(root)
	md.append("# MOD-638 未结事件折返时的餐食消耗与进点信仰计分")
	md.append("")
	md.append("真实游戏屏：自由模式种子 %d、第 %d 个入口（出生在点 %d，点 %d = 休息点，点 %d = 搜索点）。出征前食堂开张、锅里摆食材（布置），出征时宿主自己把这锅带进局。" % [SEED, ENTRY, HOME, REST, SEARCH])
	md.append("EnterNodeDeed 现有信仰数据里没有一位带它，本表按缺省 20 / 1 单独算，「宿主」= 按 first_visit 原样，「实际首到」= 未结事件再入算再踩。")
	md.append("")
	var tbl: Array[String] = ["| 场景 | 来源 | 宿主扣饱腹次数 | 副本扣次数 | 宿主剩 | 副本剩 | 宿主第几步到零 | 第几步加成失效 | 进点信仰（宿主 / 实际首到） | 信仰点变化 | 行动 | 进事件屏 |", "|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var detail: Array[String] = []
	for sc: String in SCENES:
		if only != "" and sc != only:
			continue
		var r := run_scene(mk, sc)
		var j := judge(r)
		tbl.append("| %s | %s | %d | %d | %d | %d | %s | %s | %d / %d | %d | %d | %d |" % [sc, SCENES[sc][2], j["host_steps"], j["copy_steps"], j["host_left"], j["copy_left"],
			str(j["zero_at"]) if int(j["zero_at"]) > 0 else "—", str(j["fed_lost_at"]) if int(j["fed_lost_at"]) > 0 else "—", j["deed_host"], j["deed_actual"], j["faith"], j["actions"], j["screens"]])
		detail.append("### %s（%s）" % [sc, SCENES[sc][2]])
		detail.append("")
		detail.append("%s。布置：%s" % [SCENES[sc][0], "；".join(r.adjust)])
		detail.append("")
		detail.append("| # | 到 | 局 | 宿主首访 | 取消 | 走前 visited / 暂离 | 走后 visited / 暂离 | 饱腹 | 吃饱 | 宽限 | 加成（后） | 副本 | 信仰类 | 原始事件 | 进点分 宿主 / 实际 | 信仰点 | 行动 / 累计 | 探索步 | 进屏 / 事件 | 随机不变 | 屏 |")
		detail.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
		for row: Dictionary in r.rows:
			var bf: Dictionary = row["before"]
			var af: Dictionary = row["after"]
			var cp: Dictionary = row["copy"]
			detail.append("| %d | %d | %s | %s | %s | %s/%s | %s/%s | %d→%d | %s→%s | %s→%s | %s | %s %s 剩 %d | %s | %s | %d / %d | %d→%d | %d / %d | %d→%d | %d / %d | %s | %s |" % [row["k"], row["node"], String(row["run"]).right(6),
				_b(row["host_first"]), _b(row["cancelled"]), _b(bf["visited"]), _b(bf["revisit"]), _b(af["visited"]), _b(af["revisit"]),
				int(row["satiety"][0]), int(row["satiety"][1]), _b(row["fed"][0]), _b(row["fed"][1]), _b(row["grace"][0]), _b(row["grace"][1]), _buf(row["buffs"][1]),
				cp["why"], "扣" if bool(cp.get("counted", false)) else "不扣", int(cp.get("satiety", -1)), row["faith_kind"], JSON.stringify(row["payload"]),
				int(row["deed"]["host"]), int(row["deed"]["actual"]), int(row["faith"][0]), int(row["faith"][1]), int(row["actions"]), int(row["clock"]),
				int(row["exploration"][0]), int(row["exploration"][1]), int(row["screens"]), int(row["pendings"]), _b(row["rng_same"]), row["screen"]])
		if not r.acts.is_empty():
			detail.append("")
			detail.append("事件选择：" + "；".join(r.acts.map(func(a: Dictionary) -> String: return "点 %d「%s」%s 行动 %d 饱腹 %d visited %s" % [int(a["node"]), a["option"], "成" if a["ok"] else "没成", int(a["actions"]), int(a["satiety"]), _b(a["state"]["visited"])])))
		detail.append("")
		r.close()
		await _frames(2)
	md.append("## 总表")
	md.append("")
	md.append_array(tbl)
	md.append("")
	md.append("## 宿主入口")
	md.append("")
	for h: Dictionary in Mod638Run.HOST_POINTS:
		md.append("- `%s`：%s" % [h["at"], h["use"]])
	md.append("")
	md.append("## 详细")
	md.append("")
	md.append_array(detail)
	Support.cleanup("mod638")
	var text := "\n".join(md) + "\n"
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	else:
		print(text)
	quit(0)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
