## P07-L2-13 escape at a fixed battle point and the choice before a fight (nothing is saved, no real run is touched):
##     godot --path . --script res://tools/p07/p07_action_choice.gd                  <- open the practice, click by hand, close to exit
##     godot --headless --path . --script res://tools/p07/p07_action_choice.gd -- --replay [--lang=zh|en]
##                                                                                <- auto replay, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_action_choice.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                                                <- same replay, one screenshot per step
##     godot --headless --path . --script res://tools/p07/p07_action_choice.gd -- --table
##                                                                                <- A1's tables (markdown) on stdout
##     godot --headless --path . --script res://tools/p07/p07_action_choice.gd -- --a2
##                                                                                <- A2's tables and L1-16 samples (markdown) on stdout
## Real reads: Andreus' ambush skill (data/characters/andreus.tres), the chapter's flee chance (data/node_rules/*.tres),
## the flee bonus effect, the standard load levels. The snapshots (hero, encounter, stage, chances, hands, cards) are
## samples; so are the practice's map A - E - B, its countdown, its enemy's three items (real item defs) and its seeds.
## Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = the tables were written / every replay step matched, and
## the item uid counter, the global random stream and every file under
## user:// (logs and caches left out) are as before.
extends CliTool

const R := preload("res://core/run/faith/p07_action_choice.gd")
const P := preload("res://core/run/faith/p07_action_choice_practice.gd")
const W := preload("res://ui/game/p07_action_choice_window.gd")

const SEED := 20261218
const ROLE_TEXT := {"andreus": "安德烈乌斯", "marcus": "马库斯", "brutus": "布鲁图斯"}
const KIND_TEXT := {"battle": "普通固定", "elite": "精英固定", "core": "核心", "story": "强制剧情", "search": "搜索遭遇",
	"ambushed": "伏击", "hunter": "猎手"}
const STAGE_TEXT := {"arrive": "初到", "pick": "选物中", "tidy": "整理中", "back": "回原页", "forced": "强制迎战", "done": "已结束"}
const TO_TEXT := {"battle": "开战", "stay": "留在原点", "roll": "成功留点／失败开战", "steal": "成功选物／失手迎战", "step": "退回上一点"}
const MUTEX_NAME := {"flee": "概率逃跑", "free": "免费逃跑"}
const AFTER_TEXT := {"stolen": "本次已偷到（弃置也算）", "steal_miss": "偷取失手", "picking": "选物中", "tidying": "整理中",
	"no_chances": "随机应变 0", "cant_fight": "不能开战", "known_empty": "已知无货", "ended": "开战或离开之后"}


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


const STEPS: Array[String] = ["start", "probe_look", "probe_pay", "steal_pick", "steal_confirm", "take", "tidy_done",
	"tread3", "same_again", "old_page", "steal2", "take2", "drop", "narrow", "menu", "pad_back_menu", "slip_pick",
	"pad_back", "chaos", "save", "walk_b", "load", "again", "free", "swap", "caught", "feint", "marcus", "marcus_fail",
	"blocked", "hidden", "empty", "undo", "restart", "close_window"]

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07ActionChoiceWindow = null
var _opened := false
var _host: Control = null
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _files0 := {}
var _mem := {}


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


static func on(d: Dictionary = {}) -> Dictionary:
	var s := d.duplicate(true)
	s["on"] = true
	return s


## One action as a table cell: name, chance, cost, where it leads; or the reason it is greyed
static func cell(r: Dictionary) -> String:
	if r.is_empty():
		return "—"
	var name := R.text(String(r["id"]))
	if String(r["why"]) != R.X_OK:
		return "%s：%s" % [name, R.text(String(r["why"]))]
	var bits: Array[String] = [name]
	if int(r["pct"]) >= 0:
		bits.append("%d%%" % int(r["pct"]))
	bits.append("免费" if int(r["cost"]) == 0 else "耗 %d" % int(r["cost"]))
	if r.has("left_hp"):
		bits.append("剩 %d" % int(r["left_hp"]))
	return "%s → %s" % [" ".join(bits), TO_TEXT.get(String(r["to"]), r["to"])]


static func cells(d: Dictionary) -> String:
	var out: Array[String] = []
	for r in R.actions(d):
		out.append(cell(r))
	return "<br>".join(out)


static func table() -> String:
	var parts: Array[String] = ["# P07-L2-13 固定战点逃跑与行动选择 · A1 表", roles_table(), stages_table(), hands_table(),
		chaos_table(), mutex_table(), off_table(), card_table(), reasons_table()]
	return "\n\n".join(parts)


static func roles_table() -> String:
	var rows: Array[String] = ["## 角色 × 遭遇（初到，候选开，随机应变 3/3，敌人 200 生命已显示）", "|遭遇|安德烈乌斯|马库斯 / 布鲁图斯|",
		"|---|---|---|"]
	var base := R.chapter_flee("standard")
	for kind in R.KINDS:
		rows.append("|%s|%s|%s|" % [KIND_TEXT[kind], cells(on({"kind": kind})),
			cells(on({"kind": kind, "role": "marcus", "has_skill": false, "flee_base": base}))])
	rows.append("")
	rows.append("标准章节逃跑基础 %d%%（data/node_rules/standard.tres），当前修正 0。搜索遭遇、伏击、猎手沿用各自原流程，页上没有新增按钮。" % roundi(base * 100.0))
	return "\n".join(rows)


static func stages_table() -> String:
	var rows: Array[String] = ["## 安德烈乌斯在普通固定战点（持 01S4 假退、01S5 趁乱脱身）", "|阶段|本次已偷|随机应变|可选与禁用|",
		"|---|---:|---:|---|"]
	var samples := [[R.ST_ARRIVE, 0, 3], [R.ST_ARRIVE, 0, 0], [R.ST_PICK, 1, 2], [R.ST_TIDY, 1, 2], [R.ST_BACK, 1, 2],
		[R.ST_BACK, 1, 0], [R.ST_FORCED, 0, 2], [R.ST_FORCED, 1, 1], [R.ST_DONE, 1, 1]]
	for c in samples:
		var d := on({"stage": c[0], "stolen": c[1], "cells": c[1], "enemy_hands": c[1] if c[0] != R.ST_FORCED else c[1] + 1,
			"left": c[2], "cards": ["01S4", "01S5"], "weight": 20})
		rows.append("|%s|%d|%d/3|%s|" % [STAGE_TEXT[c[0]], c[1], c[2], cells(d)])
	return "\n".join(rows)


static func hands_table() -> String:
	var rows: Array[String] = ["## 同一敌人的第几手偷取（踩点只抬第二手）", "|手序|基础|踩点 1|踩点 3|踩点 3 · 有洞察|", "|---:|---:|---:|---:|---:|"]
	for h in range(1, 7):
		rows.append("|%d|%d%%|%d%%|%d%%|%d%%|" % [h, R.steal_pct(h), R.steal_pct(h, 1), R.steal_pct(h, 3), R.steal_pct(h, 3, true)])
	rows.append("")
	rows.append("以 0～99 取样，低于百分数成功：95% 时 94 成、95 败。再次接敌按该敌人已用手序续算，例如首次偷到一件后溜走，回来第一手是该敌人第二手 70%。")
	return "\n".join(rows)


static func chaos_table() -> String:
	var rows: Array[String] = ["## 01S5 趁乱脱身（负重上限 48，按标准负重档位判级）", "|整理后负重|档位|累计 1 格|2～3 格|4 格以上|1 格 · 有探头|",
		"|---:|---|---:|---:|---:|---:|"]
	var names := ["轻装", "吃力", "超重及以上"]
	for w in [57, 58, 76, 77, 105, 106]:
		rows.append("|%d|%s|%d%%|%d%%|%d%%|%d%%|" % [w, names[R.load_row(w, 48, true)], R.chaos_pct(1, w, 48, true, false),
			R.chaos_pct(2, w, 48, true, false), R.chaos_pct(4, w, 48, true, false), R.chaos_pct(1, w, 48, true, true)])
	rows.append("|关闭负重|吃力|%d%%|%d%%|%d%%|%d%%|" % [R.chaos_pct(1, 0, 48, false, false), R.chaos_pct(2, 0, 48, false, false),
		R.chaos_pct(4, 0, 48, false, false), R.chaos_pct(1, 0, 48, false, true)])
	rows.append("")
	rows.append("不耗随机应变，零次也能试；只在本次已偷到并整理回原页后可选；失败立即开战。")
	return "\n".join(rows)


static func mutex_table() -> String:
	var rows: Array[String] = ["## 互斥：什么之后关掉什么", "|之后|关掉|显示原因|", "|---|---|---|"]
	for m in R.MUTEX:
		var names: Array[String] = []
		for id in m[1]:
			names.append(String(MUTEX_NAME.get(String(id), R.text(String(id)))))
		rows.append("|%s|%s|%s|" % [AFTER_TEXT[m[0]], "、".join(names), R.text(String(m[2]))])
	rows.append("")
	rows.append("另：偷袭与假退迎战都是一次就开战的选择，不能并用；溜走与趁乱脱身并列，不替玩家花次数；概率逃跑失败直接开战，不给第二次选择。")
	return "\n".join(rows)


static func off_table() -> String:
	var rows: Array[String] = ["## 开关关闭保留旧页（对照）", "|情形|关闭|开启|", "|---|---|---|"]
	var samples := [["安德烈乌斯 · 普通 · 有上一步", {}], ["安德烈乌斯 · 普通 · 无上一步", {"prev_step": false}],
		["安德烈乌斯 · 精英 · 无上一步", {"kind": "elite", "prev_step": false}],
		["马库斯 · 普通 · 无上一步", {"role": "marcus", "has_skill": false, "prev_step": false}],
		["安德烈乌斯 · 核心", {"kind": "core"}], ["安德烈乌斯 · 猎手", {"kind": "hunter"}]]
	for c in samples:
		rows.append("|%s|%s|%s|" % [c[0], cells(c[1]), cells(on(c[1]))])
	return "\n".join(rows)


static func card_table() -> String:
	var rows: Array[String] = ["## 卡内核对方法", "|核对|预期|实际|", "|---|---|---|"]
	var marcus := on({"role": "marcus", "has_skill": false})
	var add := func(what: String, want: String, got: String) -> void:
		rows.append("|%s|%s|%s%s|" % [what, want, got, "" if want == got else "（不符）"])
	add.call("普通敌人 200 生命，基础偷袭", "剩 140", "剩 %d" % int(R.action(on(), R.A_AMBUSH)["left_hp"]))
	var steal_ok := String(R.action(on(), R.A_STEAL)["why"]) == "" and R.actions(on({"known_empty": false})) == R.actions(on())
	add.call("普通固定战点偷取，掉落未知", "可请求，不暗示空池", "可请求，不暗示空池" if steal_ok else "不符")
	add.call("普通、精英无上一步", "可逃", "可逃" if String(R.action(on({"prev_step": false, "kind": "elite"}), R.A_FREE)["why"]) == "" and String(R.action(on({"prev_step": false}), R.A_FREE)["why"]) == "" else "不可")
	for pair in [[0.0, "50%"], [0.2, "70%"], [0.6, "95%"], [-0.7, "0%"]]:
		var m := marcus.duplicate()
		m["flee_bonus"] = pair[0]
		var bonus := roundi(float(pair[0]) * 100.0)
		add.call("其他角色 50%% 加修正 %s%d" % ["+" if bonus >= 0 else "-", absi(bonus)], pair[1], "%d%%" % int(R.action(m, R.A_FLEE)["pct"]))
	add.call("安德烈乌斯未偷，随机应变 0", "100% 免费", "%d%% %s" % [int(R.action(on({"left": 0}), R.A_FREE)["pct"]), "免费" if int(R.action(on({"left": 0}), R.A_FREE)["cost"]) == 0 else "收费"])
	var blocked := on({"fight_why": "x"})
	var blocked_m := marcus.duplicate()
	blocked_m["fight_why"] = "x"
	add.call("不能开战", "概率逃跑禁、免费逃跑可", "%s、%s" % ["概率逃跑禁" if String(R.action(blocked_m, R.A_FLEE)["why"]) == R.X_CANT_FIGHT else "概率逃跑可",
		"免费逃跑可" if String(R.action(blocked, R.A_FREE)["why"]) == "" else "免费逃跑禁"])
	add.call("核心、强制剧情", "禁用", "禁用" if String(R.action(on({"kind": "core"}), R.A_FREE)["why"]) == R.X_CORE and String(R.action(on({"kind": "story"}), R.A_FREE)["why"]) == R.X_STORY else "可用")
	var same := true
	for kind in R.OWN_FLOW:
		var d := on({"kind": kind})
		var off := d.duplicate()
		off["on"] = false
		same = same and R.actions(d) == R.actions(off)
	add.call("搜索、伏击、猎手", "无新增按钮", "无新增按钮" if same else "有新增")
	return "\n".join(rows)


static func reasons_table() -> String:
	var rows: Array[String] = ["## 禁用原因（中英）", "|键|中文|English|", "|---|---|---|"]
	for k in R.REASONS:
		rows.append("|`%s`|%s|%s|" % [k, R.text(k, "zh"), R.text(k, "en")])
	for k in ["note_roll", "note_stay"]:
		rows.append("|`%s`|%s|%s|" % [k, R.text(k, "zh"), R.text(k, "en")])
	return "\n".join(rows)


#region A2 tables
static func table_a2() -> String:
	var parts: Array[String] = ["# P07-L2-13 固定战点逃跑与行动选择 · A2 表", flow_table(), request_table(), record_table(),
		second_table(), probe_table(), others_table()]
	return "\n\n".join(parts)


static func _page_cell(p: P07ActionChoicePractice) -> String:
	var bits: Array[String] = []
	for r in R.actions(p.snapshot()):
		bits.append(cell(r))
	return "<br>".join(bits)


static func _res_text(r: Variant) -> String:
	if r is Dictionary:
		var d: Dictionary = r
		var head := "重发：" if bool(d.get("replay", false)) else ""
		if not bool(d["ok"]):
			return "%s拒绝（%s）" % [head, String(d["why"])]
		if String(d.get("act", "")) == "probe":
			return "%s观察 %d" % [head, int(d["n"])]
		var roll := "取样 %d／%d%%" % [int(d["roll"]), int(d["pct"])] if int(d["roll"]) >= 0 else ("必成" if int(d["pct"]) >= 100 else "%d%%" % int(d["pct"]))
		return "%s%s，%s，%s%s" % [head, R.text(String(d["act"])), roll, d["outcome"], "，得 %s" % d["got"] if String(d["got"]) != "" else ""]
	return "完成" if String(r) == "" else "拒绝（%s）" % String(r)


static func flow_table() -> String:
	var rows: Array[String] = ["## 主路线（种子 %d，安德烈乌斯持 01S4、01S5、01S3；地图 A—E—B，从 A 进入 E，倒计时 %d，原有负重 %d/48）" % [P.SEED, P.COUNTDOWN, P.CARRY],
		"|步|操作|结果|阶段|随机应变|本次已偷|倒计时|本页|", "|---:|---|---|---|---:|---:|---:|---|"]
	var p := P.open({"cards": ["01S4", "01S5", "01S3"]})
	var steps := [["probe", 2], ["req", R.A_STEAL], ["take"], ["back"], ["req", R.A_STEAL], ["take"], ["back"],
		["drop", "c"], ["req", R.A_CHAOS], ["walk", "B"], ["walk", "E"], ["req", R.A_FREE], ["again"], ["swap"]]
	var n := 0
	for s in steps:
		n += 1
		var res: Variant = null
		match String(s[0]):
			"probe":
				res = p.probe(int(s[1]), "o%d" % n, p.ver())
			"req":
				res = p.request(String(s[1]), "q%d" % n, p.ver())
			"take":
				res = p.take()
			"back":
				res = p.tidy_done()
			"drop":
				res = p.drop(String(s[1]))
			"walk":
				res = p.walk(String(s[1]))
			"again":
				res = p.rechallenge()
			"swap":
				res = p.swap_enemy()
		var pg := p.page()
		rows.append("|%d|%s|%s|%s%s|%d/%d|%d|%d|%s|" % [n, " ".join(s.map(func(x: Variant) -> String: return str(x))), _res_text(res),
			STAGE_TEXT.get(String(pg["stage"]), pg["stage"]), " · 已脱身，敌人仍在" if bool(pg["stay"]) else "", int(pg["left"]), int(pg["cap"]),
			int(pg["stolen"]), int(pg["countdown"]), _page_cell(p)])
	rows.append("")
	rows.append("物品：a 银块（1 格，重 3）、b 墓碑碎块（1 格，重 4）、c 铜油灯（2 格，重 4），真实物品定义。偷到哪一件由演练种子决定（L2-15 交正式选物）。")
	return "\n".join(rows)


static func request_table() -> String:
	var rows: Array[String] = ["## 一次确认只发一手（给 L1-16 的请求判定样例）", "|情形|请求|结果|状态变化|", "|---|---|---|---|"]
	var p := P.open()
	var v0 := p.ver()
	var r1 := p.request(R.A_STEAL, "x", v0)
	rows.append("|首次确认|偷取 · 请求 x · 页 %d|%s|版本 %d → %d，随机应变 3 → %d|" % [v0, _res_text(r1), v0, p.ver(), int(p.page()["left"])])
	var before := p.to_dict()
	var r2 := p.request(R.A_STEAL, "x", v0)
	rows.append("|同一请求再发（连点、重发）|偷取 · 请求 x · 页 %d|%s|%s|" % [v0, _res_text(r2), "无" if p.to_dict() == before else "有变"])
	var r3 := p.request(R.A_FIGHT, "y", v0)
	rows.append("|旧页面上的新请求|开战 · 请求 y · 页 %d|%s|%s|" % [v0, _res_text(r3), "无" if p.to_dict() == before else "有变"])
	var r4 := p.request(R.A_FIGHT, "z", p.ver())
	rows.append("|选物中按开战|开战 · 请求 z · 当前页|%s|%s|" % [_res_text(r4), "无" if p.to_dict() == before else "有变"])
	var e := P.open({"empty": true})
	var ev := e.ver()
	var r5 := e.request(R.A_STEAL, "e", ev)
	rows.append("|敌人身上没有合格物|偷取 · 请求 e|%s|不扣次、不取样；此后偷取灰显「%s」|" % [_res_text(r5), R.text(R.X_EMPTY)])
	var m := P.open({"role": "marcus", "fight_why": "no_weapon"})
	var r6 := m.request(R.A_FLEE, "f", m.ver())
	rows.append("|不能开战时的概率逃跑|逃跑 · 请求 f|%s|不取样、不扣|" % _res_text(r6))
	var back := p.round_trip()
	var r7 := back.request(R.A_STEAL, "x", v0)
	rows.append("|读档后旧请求再到|偷取 · 请求 x|%s|按存档里的结果回答，不重掷|" % _res_text(r7))
	return "\n".join(rows)


static func record_table() -> String:
	var rows: Array[String] = ["## 按敌人保留、按遭遇刷新", "|操作后|接敌次|敌人|敌人身上|该敌人手数|已观察|本次已偷|免费逃跑|下一手|随身|",
		"|---|---:|---:|---|---:|---:|---:|---|---:|---|"]
	var p := P.open({"cards": ["01S3"]})
	_record_row(rows, p, "初到")
	p.probe(1, "o", p.ver())
	p.request(R.A_STEAL, "h1", p.ver())
	p.take()
	p.tidy_done()
	_record_row(rows, p, "观察 1、偷到一件、回原页")
	p.request(R.A_SLIP, "s", p.ver())
	_record_row(rows, p, "溜走（留在 E）")
	p = p.round_trip()
	_record_row(rows, p, "存档后读回")
	p.rechallenge()
	_record_row(rows, p, "再次挑战")
	p.request(R.A_FREE, "f", p.ver())
	p.walk("A")
	p.walk("E")
	_record_row(rows, p, "免费逃跑、走到 A、走回 E")
	p.request(R.A_FREE, "f2", p.ver())
	p.swap_enemy()
	_record_row(rows, p, "免费逃跑后换一个敌人")
	return "\n".join(rows)


static func _record_row(rows: Array[String], p: P07ActionChoicePractice, what: String) -> void:
	var e := p.enemy()
	var pg := p.page()
	var free := p.row(R.A_FREE)
	rows.append("|%s|%d|%d|%s|%d|%d|%d|%s|%d%%|%s|" % [what, int(pg["no"]), int(e["inst"]), ",".join(e["pool"]), int(e["hands"]),
		int(e["probed"]), int(pg["stolen"]), "—" if free.is_empty() else ("可" if String(free["why"]) == "" else R.text(String(free["why"]))),
		R.steal_pct(int(e["hands"]) + 1), ",".join(pg["carried"])])


static func second_table() -> String:
	var rows: Array[String] = ["## 第二手按快照显示（同一份快照给规则与页面，页面不另行折算）", "|踩点份数|无洞察|有洞察（观察 2 层）|", "|---:|---:|---:|"]
	for tread_n in range(0, 4):
		var a := P.open({"tread": tread_n})
		a.request(R.A_STEAL, "h", a.ver())
		a.take()
		a.tidy_done()
		var b := P.open({"tread": tread_n, "cards": ["01S3"]})
		b.probe(2, "o", b.ver())
		b.request(R.A_STEAL, "h", b.ver())
		b.take()
		b.tidy_done()
		rows.append("|%d|%d%%|%d%%|" % [tread_n, int(a.row(R.A_STEAL)["pct"]), int(b.row(R.A_STEAL)["pct"])])
	return "\n".join(rows)


static func probe_table() -> String:
	var rows: Array[String] = ["## 观察确认前看到什么（看不花，付了才扣）", "|倒计时|观察|倒计时之后|洞察|敌方首击|已知出口最短路|提醒|",
		"|---:|---:|---:|---:|---|---:|---|"]
	for cd in [9, 7]:
		var p := P.open({"cards": ["01S3"], "countdown": cd})
		for n in [1, 2, 3]:
			var look := p.probe_look(n)
			rows.append("|%d|%d|%d|%d → %d|%.1f → %.1f 秒|%d|%s|" % [cd, n, int(look["after"]), int(look["insight"]), int(look["insight_after"]),
				float(look["first"]), float(look["first_after"]), int(look["way_out"]), "倒计时不够走到出口" if bool(look["short"]) else "—"])
	rows.append("")
	rows.append("每个敌人只能观察一次，偷后不能补；首击、出口路程与倒计时为样本，正式数据由 L1-18 接入。")
	return "\n".join(rows)


static func others_table() -> String:
	var rows: Array[String] = ["## 其他角色与失败", "|样本|操作|结果|之后|", "|---|---|---|---|"]
	for sd in [P.SEED, 20261217]:
		var m := P.open({"role": "marcus", "seed": sd})
		var r := m.request(R.A_FLEE, "f", m.ver())
		rows.append("|马库斯 · 种子 %d|逃跑|%s|%s|" % [sd, _res_text(r), "留在 E，敌人仍在" if bool(m.page()["stay"]) else "开战，不给第二次选择"])
	var c := P.open({"seed": 20261217, "cards": ["01S4", "01S5"]})
	c.request(R.A_STEAL, "h1", c.ver())
	c.take()
	c.tidy_done()
	var r2 := c.request(R.A_STEAL, "h2", c.ver())
	rows.append("|安德烈乌斯 · 种子 20261217|第二手偷取|%s|%s|" % [_res_text(r2), _page_cell(c)])
	var z := P.open({"cards": ["01S5"], "left": 1})
	z.request(R.A_STEAL, "h1", z.ver())
	z.take()
	z.tidy_done()
	rows.append("|随机应变用完|偷一手后|随机应变 0/3|%s|" % _page_cell(z))
	return "\n".join(rows)
#endregion


#region replay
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
	_w = P07ActionChoiceWindow.open(_host)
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
		if _i >= STEPS.size():
			_end()
			return true
		_do(STEPS[_i])
		if _shot == "" or STEPS[_i] == "close_window":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < STEPS.size():
		var path := "%s/p07_l213_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before, nothing written or added)" % _files0.size(), user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _key_on(keys: Dictionary, k: String) -> bool:
	var b: Variant = keys.get(k, null)
	return b != null and is_instance_valid(b) and not (b as Button).disabled


func _do(step: String) -> void:
	var w := _w
	print("%02d %s" % [_i + 1, step])
	match step:
		"start":
			_expect("marked practice only", w._badge.text == W.tx("badge") and w.title == W.tx("title"))
			_expect("Andreus arriving: flee free, steal 100 %, ambush shows 140 left, Wits 3/3", w.list_text().contains(W.tx("chances") % [3, 3, 0])
				and _key_on(w.act_keys, R.A_FREE) and w.practice.row(R.A_STEAL)["pct"] == 100 and int(w.practice.row(R.A_AMBUSH)["left_hp"]) == 140)
		"probe_look":
			w.look_probe(2)
			_expect("the look: countdown 9 → 7, first move 1.2 → 2.0 s, way out 6; nothing paid", w.list_text().contains(W.tx("probe_line") % [2, 9, 7, 1.2, 2.0, 6]) and int(w.practice.page()["countdown"]) == 9)
		"probe_pay":
			w.probe_now()
			_expect("paid: countdown 7, insight 2", int(w.practice.page()["countdown"]) == 7 and int(w.practice.snapshot()["insight"]) == 2)
		"steal_pick":
			w.choose(R.A_STEAL)
			_expect("the confirm panel: 1 Wit (3 → 2), 100 %, where it leads; nothing sent", w.list_text().contains(W.tx("cf_cost") % [W.tx("cost") % 1, 3, 2]) and int(w.practice.page()["left"]) == 3)
		"steal_confirm":
			w.confirm()
			_mem["got"] = String(w.practice.page()["got"])
			_expect("one hand: an item to take", w.practice.stage() == R.ST_PICK and _key_on(w.pick_keys, "take"))
		"take":
			w.take_now()
			_expect("taken, tidying", w.practice.stage() == R.ST_TIDY and _key_on(w.pick_keys, "back"))
		"tidy_done":
			w.tidy_done()
			_expect("back on the page: stolen 1, Wits 2/3, steal again 70 %, slip away 100 % for 1, fight; no free escape; ambush greyed",
				w.list_text().contains(W.tx("chances") % [2, 3, 1]) and w.practice.row(R.A_STEAL)["pct"] == 70 and _key_on(w.act_keys, R.A_SLIP)
				and int(w.practice.row(R.A_SLIP)["cost"]) == 1 and _key_on(w.act_keys, R.A_FIGHT) and not w.act_keys.has(R.A_FREE) and not _key_on(w.act_keys, R.A_AMBUSH))
		"tread3":
			w.set_tread(3)
			_expect("three 踩点 with insight: the second hand shows 95 (from the snapshot)", w.practice.row(R.A_STEAL)["pct"] == 95 and w.report_text().contains("95"))
		"same_again":
			var left := int(w.practice.page()["left"])
			w.resend_same()
			_expect("the same confirm again: the same result, nothing paid", w.message.begins_with(W.tx("m_replay").split("%")[0]) and int(w.practice.page()["left"]) == left)
		"old_page":
			var before := w.practice.to_dict()
			w.resend_old()
			_expect("a confirm from the older page: refused, nothing changed", w.message == W.tx("m_stale") and w.practice.to_dict() == before)
		"steal2":
			w.choose(R.A_STEAL)
			w.confirm()
			_expect("the second hand at 95 lands", w.practice.stage() == R.ST_PICK)
		"take2":
			w.take_now()
			w.tidy_done()
			_expect("stolen 2, Wits 1/3", w.list_text().contains(W.tx("chances") % [1, 3, 2]))
		"drop":
			var cells_now := int(w.practice.page()["cells"])
			w.drop_now(String(_mem["got"]))
			_expect("dropped: the free escape does not come back, the cells stay counted", not w.act_keys.has(R.A_FREE) and int(w.practice.page()["cells"]) == cells_now)
		"narrow":
			w.toggle_opt("narrow")
			_expect("narrow: steal and ambush folded into one menu key", _key_on(w.menu_keys, "menu") and not w.act_keys.has(R.A_STEAL) and _key_on(w.act_keys, R.A_SLIP))
		"menu":
			w.toggle_menu()
			_expect("the menu open: steal inside", w.act_keys.has(R.A_STEAL))
		"pad_back_menu":
			w.go_back()
			_expect("the pad's back closes the menu", not bool(w.st["menu"]) and not w.is_closed())
		"slip_pick":
			w.choose(R.A_SLIP)
			_expect("slip away: the confirm panel with the line under it", w.list_text().contains(R.text("note_stay", w_lang())))
		"pad_back":
			w.go_back()
			_expect("the pad's back cancels: nothing paid", String(w.st["sel"]) == "" and int(w.practice.page()["left"]) == 1)
		"chaos":
			w.choose(R.A_CHAOS)
			var pct := int(w.practice.row(R.A_CHAOS)["pct"])
			w.confirm()
			_expect("01S5 at %d %%: free, got away, the enemy stays" % pct, bool(w.practice.page()["stay"]) and int(w.practice.page()["left"]) == 1 and w.list_text().contains(W.tx("stay_line")))
		"save":
			w.save_now()
			_mem["saved"] = w.practice.to_dict()
			_expect("saved", w.message == W.tx("m_saved"))
		"walk_b":
			w.walk_now("B")
			_expect("walked to B: one countdown", String(w.practice.page()["pos"]) == "B" and int(w.practice.page()["countdown"]) == 6)
		"load":
			w.load_saved()
			_expect("read back: on E again, got away, countdown 7", w.practice.to_dict() == _mem["saved"] and int(w.practice.page()["countdown"]) == 7)
		"again":
			w.again_now()
			_expect("challenge again: a new encounter, flee free again, the third hand 40 %, no second watch", int(w.practice.page()["no"]) == 2
				and _key_on(w.act_keys, R.A_FREE) and w.practice.row(R.A_STEAL)["pct"] == 40 and w.probe_keys.is_empty())
		"free":
			w.choose(R.A_FREE)
			w.confirm()
			_expect("flee: free, got away", bool(w.practice.page()["stay"]) and int(w.practice.page()["left"]) == 1)
		"swap":
			w.swap_now()
			_expect("another enemy: its first hand 100 %, its own items", w.practice.row(R.A_STEAL)["pct"] == 100 and w.practice.enemy()["pool"].size() == 3)
		"caught":
			w.pick_route("caught")
			_expect("caught on the second hand: fight or feint only", w.practice.stage() == R.ST_FORCED and _key_on(w.act_keys, R.A_FIGHT)
				and _key_on(w.act_keys, R.A_FEINT) and not _key_on(w.act_keys, R.A_SLIP) and w.list_text().contains(R.text(R.X_FORCED, w_lang())))
		"feint":
			w.choose(R.A_FEINT)
			w.confirm()
			_expect("feint back into the fight", w.practice.stage() == R.ST_DONE and String(w.practice.page()["outcome"]) == R.A_FEINT)
		"marcus":
			w.pick_route("marcus")
			_expect("Marcus at 50 %: rolled 43, got away", bool(w.practice.page()["stay"]) and w.message == W.tx("m_stay_roll") % [R.text(R.A_FLEE, w_lang()), 50, 43])
		"marcus_fail":
			w.pick_route("marcus_fail")
			_expect("Marcus: rolled 83, into the fight, no second choice", w.message == W.tx("m_fail_roll") % [R.text(R.A_FLEE, w_lang()), 50, 83] and not _key_on(w.act_keys, R.A_FLEE))
		"blocked":
			w.toggle_opt("blocked")
			_expect("the fight cannot start: Marcus' try greyed, nothing rolled", not _key_on(w.act_keys, R.A_FLEE) and w.list_text().contains(R.text(R.X_CANT_FIGHT, w_lang())) and w.st["acts"].is_empty())
		"hidden":
			w.toggle_opt("blocked")
			w.set_role("andreus")
			w.toggle_opt("hidden")
			w.choose(R.A_AMBUSH)
			_expect("a hidden enemy: the ambush says three tenths, no health", w.list_text().contains(R.text("cut", w_lang())) and not w.list_text().contains(R.text("left_hp", w_lang()) % 140))
		"empty":
			w.pick_route("empty")
			_expect("an enemy with nothing: nothing spent, steal greyed", w.message == W.tx("m_empty") and int(w.practice.page()["left"]) == 3 and not _key_on(w.act_keys, R.A_STEAL))
		"undo":
			w.undo()
			_expect("undone: steal open again", _key_on(w.act_keys, R.A_STEAL))
		"restart":
			w.restart()
			_expect("started over", int(w.practice.page()["left"]) == 3 and (w.st["acts"] as Array).is_empty())
		"close_window":
			w.close_window()
			_expect("closed", w.is_closed())


func w_lang() -> String:
	return "en" if _lang == "en" else "zh"
#endregion
