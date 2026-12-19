## MOD-593 工具：自然之神战后两条结算（收获读终局剩下的新生、初种读逐条累计的新生）各自推导，对照宿主实际。
## godot --headless --path . --script res://tools/mod_593_renewal_settlement.gd -- --out <文件>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const P := preload("res://core/run/faith/perks/nature_cycle_perk.gd")

var out_path := ""
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
	_go.call_deferred()


## [game, Mod593Run]
static func open(r: Window, prefix: String, sd: int, cards: Array) -> Array:
	var p := Support.paths(prefix)
	Support.cleanup(prefix)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	r.add_child(game)
	Support.pass_tutorials(game.flow)
	game.flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	return [game, Mod593Run.open(game.flow, sd, cards)]


static func shut(pair: Array, prefix: String) -> void:
	(pair[1] as Mod593Run).close()
	(pair[0] as Node).free()
	Support.cleanup(prefix)


## 构造日志的各档（在 [HARVEST, SEED] 那一局上依次跑；每档先重设初种）
static func built_cases(m: Mod593Run) -> void:
	m.set_seed(0, 60)
	m.built("刚好过档：终局 40 / 累计 40，初种 60 + 40 = 100", 40, [40])
	m.set_seed(0, 60)
	m.built("差一层：终局 39 / 累计 39，初种 60 + 39 = 99", 39, [39])
	m.set_seed(0, 0)
	m.built("多档：终局 85（两件）/ 累计 250（初种只进一阶）", 85, [85, 165], [165])
	m.set_seed(0, 0)
	m.built("清掉后再叠：加 30 清 30 再加 25，终局 25 / 累计 55", 25, [30, 25], [30])
	m.set_seed(0, 0)
	m.built("对手同名状态：我方 10，对手新生 50", 10, [10], [], 50, [50])
	m.set_seed(1, 0, true)
	m.built("等着选（幼芽）：这一场累计 50 不进", 0, [50], [50])
	m.set_seed(2, 480)
	m.built("新蕊 480 + 30 ≥ 500：硕果直接给", 0, [30], [30])


func _go() -> void:
	w("# MOD-593 战后收获与初种的两条结算")
	w()
	w("流程层真实一局：标准出装、自由模式、万神院奉自然之神、关猎手；牌直接记进 taken（布置）。收获 = 终局我方身上剩下的新生；初种 = 逐条状态事件里我方新生累计加的层数。")
	var nat := [
		["自然战斗 · 收获 + 初种 + 回春 + 护佑", 7, [P.REJUV, P.REJUV, P.REJUV, P.HARVEST, P.SEED, P.GUARD]],
		["自然战斗 · 升级收获 + 初种 + 回春", 7, [P.REJUV, P.REJUV, P.REJUV, P.HARVEST, P.HARVEST_UP, P.SEED]],
		["自然战斗 · 收获、无初种（对照）", 7, [P.REJUV, P.REJUV, P.REJUV, P.HARVEST]],
	]
	w()
	w("## 自然战斗")
	for i in nat.size():
		var pre := "m593_nat_%d" % i
		var pair := open(root, pre, int(nat[i][1]), nat[i][2])
		var m: Mod593Run = pair[1]
		if m.run != null:
			m.natural(String(nat[i][0]))
		_block(String(nat[i][0]), m)
		shut(pair, pre)
	w()
	w("## 构造日志（单列）")
	var sets := [
		["普通收获 + 初种", [P.HARVEST, P.SEED]],
		["升级收获 + 初种", [P.HARVEST, P.HARVEST_UP, P.SEED]],
		["普通收获、无初种（对照）", [P.HARVEST]],
	]
	for i in sets.size():
		var pre := "m593_built_%d" % i
		var pair := open(root, pre, 7, sets[i][1])
		var m: Mod593Run = pair[1]
		if m.run != null:
			built_cases(m)
		_block(String(sets[i][0]), m)
		shut(pair, pre)
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	else:
		print("\n".join(md))
	quit(0)


func w(s: String = "") -> void:
	md.append(s)


func _block(title: String, m: Mod593Run) -> void:
	w()
	w("### " + title)
	w()
	for n in m.notes:
		w("- " + n)
	for op: Dictionary in m.ops:
		var pred: Dictionary = op["pred"]
		var f: Dictionary = pred["final"]
		var s: Dictionary = pred["stream"]
		var h: Dictionary = pred["harvest"]
		var sd: Dictionary = pred["seed"]
		var c: Dictionary = op["cmp"]
		var a: Dictionary = op["after"]
		w("- **%s**（%s%s）" % [op["name"], op["tag"], "，点 %d、%s、%.1f 秒" % [int(op["node"]), "赢" if bool(op["won"]) else "输", float(op["duration"])] if op.has("node") else ""])
		w("  - 两种层数：终局我方新生 %d、对手新生 %d、对手枯萎 %d；逐条我方加 %d（%d 条）、减 %d，对手同名加 %d；清掉 %d" % [int(f["me_renewal"]), int(f["foe_renewal"]),
			int(f["foe_wither"]), int(s["me_up"]), int(s["events"]), int(s["me_down"]), int(s["foe_up"]), int(pred["cleared"])])
		w("  - 收获（%s，每 %d 层）：读终局 %d → %d 件，差 %d 层到下一件" % [h["card"], int(h["every"]), int(h["renewal"]), int(h["count"]), int(h["short"])])
		w("  - 初种：%s；第 %d 阶、%d / %d%s，这一场 +%d → %s：第 %d 阶、%d、等着选 %s，过档丢掉 %d" % ["有" if bool(sd["has"]) else "没有", int(sd["stage"]), int(sd["pts"]), int(sd["need"]),
			"（等着选）" if bool(sd["choice"]) else "", int(sd["gained"]), sd["kind"], int(sd["stage_after"]), int(sd["pts_after"]), _yn(bool(sd["choice_after"])), int(sd["lost"])])
		var where: Array[String] = []
		for g: Dictionary in op["gifts"]:
			where.append("%s（稀有度 %d，%s）" % [g["def"], int(g["r"]), g["at"]])
		w("  - 实际：赠物 %d 件 %s；赠物计数 +%d；结算后 第 %d 阶、%d、等着选 %s（下一战继承）" % [int(c["gifts"]), "、".join(where) if not where.is_empty() else "", int(c["gift_n"]),
			int(a["stage"]), int(a["pts"]), _yn(bool(a["choice"]))])
		w("  - 收获件数 = 推导：%s；初种 = 推导：%s" % [_yn(bool(c["harvest_ok"])), _yn(bool(c["seed_ok"]))])
		if op.has("look"):
			var lk: Dictionary = op["look"]
			w("  - 结算前反复推导三次：一致 %s、状态不动 %s、存档不动 %s" % [_yn(bool(lk["same"])), _yn(bool(lk["state_same"])), _yn(bool(lk["save_same"]))])


static func _yn(b: bool) -> String:
	return "是" if b else "否"
