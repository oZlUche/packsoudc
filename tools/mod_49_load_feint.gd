## MOD-49 背包负重与假退共用一场闪避对照表（只读，不存档；需 MOD-34 配套副本，不在时只打开场一行与原因）：
##     godot --headless --path . --script res://tools/mod_49_load_feint.gd > table.md
## 一：T24 换轻四份轻步的开场。二：T22 四个事件逐个回执（全开 / 关借势）。三：必闪后第一击掷 44 / 45。
## 四：四键 16 组（开场常驻、层、概率、取样、实损、回耐、E 掷 44 后余层与下击）。退出码 0。
extends SceneTree

const T := preload("res://core/run/faith/p07_trial_loadhide.gd")

const HELD := {"feint": true, "lean": 1, "hide": true, "light": 4}
const BASE := {"stamina": 4, "stamina_max": 10}
const EVENTS: Array = [{"id": "A", "kind": "dot", "loss": 2}, {"id": "B", "kind": "hit", "segments": 3, "loss": 9, "roll": 99},
	{"id": "C", "kind": "undodgeable", "loss": 4}, {"id": "D", "kind": "hit", "loss": 6, "roll": 99}]
const NAMES := {"action.feint": "假退", "dodge.lean": "借势", "dodge.hide": "躲藏", "dodge.light_step": "轻步"}


static func _st() -> Dictionary:
	return Mod49Fight.open("save1", 1, 1, T.swap_light(T.fresh())["state"], HELD, BASE)


static func _run(cfg: Mod49Config, events: Array) -> Dictionary:
	var st := _st()
	var c := Mod49Fight.choose(st, cfg, "feint")
	if bool(c["ok"]):
		st = c["st"]
	var f := Mod49Fight.fix(st, cfg, Mod49Fight.ticket(st, cfg))
	st = f["st"]
	var rows: Array = []
	for ev in events:
		var r := Mod49Fight.send(st, ev)
		st = r["st"]
		rows.append(r["res"])
	return {"fix": f, "st": st, "rows": rows}


static func _off(off: Array) -> String:
	if off.is_empty():
		return "全开"
	var out: Array[String] = []
	for k in off:
		out.append(NAMES[k])
	return "关 " + "、".join(out)


func _init() -> void:
	var out: Array[String] = []
	var cfg := Mod49Config.from({})
	var sv := Mod49Fight.start_of(_st(), cfg)
	out.append_array(["# MOD-49 背包负重与假退共用一场闪避（T24 换轻、四份轻步；T22 事件；耐力 4/10、借势 1 份）", "",
		"## 一、开场（MOD-33）", "", "| 常驻 | 固有层 | 额外层 | 合计层 | 概率 |", "|---|---|---|---|---|",
		"| %d | %d | %d | %d | %d%% |" % [int(sv["hide"]), int(sv["base_layers"]), int(sv["extra_layers"]), int(sv["layers"]), int(sv["pct"])]])
	if not Mod49Keys.present34():
		out.append_array(["", "MOD-34 不在（%s）：以下各节在配套副本里出" % Mod49Keys.WHY_ABSENT])
		print("\n".join(out))
		quit(0)
		return
	for c in [["全开（假退）", []], ["关借势（假退）", ["dodge.lean"]]]:
		var r := _run(Mod49Config.without(c[1]), EVENTS)
		out.append_array(["", "## 二、%s：逐个事件" % c[0], "", "| 事件 | 种类 | 判定 | 取样 | 实损 | 回耐 | 耐力 | 余层 | 余必闪 | 下击 |", "|---|---|---|---|---|---|---|---|---|---|"])
		for x in r["rows"]:
			out.append("| %s | %s | %s | %d | %d | %d | %d/10 | %d | %d | %d%% |" % [x["id"], x["kind"], x["src"], int(x["draws"]), int(x["loss"]),
				int(x["stamina"]), int(x["stamina_now"]), int(x["layers_now"]), int(x["sure_after"]), int(x["next"])])
	var full := _run(cfg, EVENTS)
	out.append_array(["", "## 三、必闪之后的第一击（E 单击，实损 6）", "", "| 掷 | 概率 | 结果 | 取样 | 余层 | 下击 |", "|---|---|---|---|---|---|"])
	for roll in [44, 45]:
		var e := Mod49Fight.send(full["st"], {"id": "E", "kind": "hit", "loss": 6, "roll": roll})
		out.append("| %d | %d%% | %s | %d | %d | %d%% |" % [roll, int(e["res"]["pct"]), "闪过" if bool(e["res"]["dodged"]) else "命中",
			int(e["res"]["draws"]), int(e["res"]["layers_now"]), int(e["res"]["next"])])
	out.append_array(["", "## 四、四键 16 组（想选假退；假退关则普通开战，T22 两击掷 99）", "",
		"| 开关 | 方案 | 常驻 | 层 | 开场 | 取样 | 实损 | 回耐 | E 掷 44 | 余层 | 下击 |", "|---|---|---|---|---|---|---|---|---|---|---|"])
	for mask in 16:
		var off: Array = []
		for i in 4:
			if mask & (1 << i):
				off.append(Mod49Keys.ORDER[i])
		var r := _run(Mod49Config.without(off), EVENTS)
		var s: Dictionary = r["fix"]["res"]
		var draws := 0
		var loss := 0
		var regain := 0
		for x in r["rows"]:
			draws += int(x["draws"])
			loss += int(x["loss"])
			regain += int(x["stamina"])
		var e := Mod49Fight.send(r["st"], {"id": "E", "kind": "hit", "loss": 6, "roll": 44})
		out.append("| %s | %s | %d | %d | %d%% | %d | %d | %d | %s | %d | %d%% |" % [_off(off), "假退" if String(s["choice"]) == "feint" else "普通",
			int(s["hide"]), int(s["layers"]), int(s["pct"]), draws, loss, regain, "闪过" if bool(e["res"]["dodged"]) else "命中",
			int(e["res"]["layers_now"]), int(e["res"]["next"])])
	print("\n".join(out))
	quit(0)
