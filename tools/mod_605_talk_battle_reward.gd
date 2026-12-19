## MOD-605 工具：野兽战前交谈 —— 真实游戏屏上走进地图战斗，按「交谈」/「开战」，逐次列资格、信号、点、赠物编号与位置、随机流、下一场。
## godot --headless --path . --script res://tools/mod_605_talk_battle_reward.gd -- --out <文件>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SEED := 7
const ENTRY := 1

var out_path := ""
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
	_go.call_deferred()


## make_game.call(prefix, keep)：keep 真 = 不清存档（读档重开）
static func make_game(r: Window) -> Callable:
	return func(prefix: String, keep: bool) -> Object:
		var p := Support.paths(prefix)
		if not keep:
			Support.cleanup(prefix)
		var game = load(GAME).instantiate()
		game.save_path = p["run"]
		game.meta_path = p["meta"]
		game.settings_path = p["settings"]
		r.add_child(game)
		Support.pass_tutorials(game.flow)
		return game


#region 场景（测试与工具共用）：每个返回 {run, rows, extra}
static func _first(r: Mod605Run, beast: bool) -> Dictionary:
	for f in r.fights_near():
		if (String(f["species"]) == "beast") == beast:
			return f
	return {}


## 自然遭遇：起点旁的野兽，按交谈；旧按钮再按、流程入口再交；再走下一场野兽交谈
static func natural(mk: Callable, prefix: String) -> Dictionary:
	var r := Mod605Run.open(mk, prefix, SEED, ENTRY)
	var ex := {}
	var f := _first(r, true)
	ex["target"] = f
	ex["walk"] = r.walk(int(f.get("id", -1)))
	ex["window"] = r.window()
	var old := r.talk_button()
	r.press_talk("自然遭遇 · 交谈")
	r.press_talk("重复 · 旧按钮再按", old)
	r.direct_talk("重复 · 流程入口再交")
	ex["back"] = r.window()
	ex["next"] = next_encounter(r, "下一场 · 交谈")
	return {"run": r, "rows": r.book, "extra": ex}


## 下一场遭遇：回到地图、走相邻第一个没去过的战斗点，记停在哪一屏、对手、按钮；野兽就再交谈一次
static func next_encounter(r: Mod605Run, stage: String) -> Dictionary:
	var back := r.settle()
	var near := r.fights_near()
	var via := -1
	if near.is_empty() and r.run.map.neighbors(r.here()).has(r.entry):
		via = r.entry     # 这一场旁边没有别的战斗：退回起点再找
		r.walk(via)
		r.settle()
		near = r.fights_near()
	if near.is_empty():
		return {"back": back, "via": via, "near": []}
	var f: Dictionary = near[0]
	var wk := r.walk(int(f["id"]))
	var win := r.window()
	if String(f["species"]) == "beast" and bool(win["button"]):
		r.press_talk(stage)
	return {"back": back, "via": via, "near": near, "target": f, "screen": wk["screen"], "pending": wk["pending"], "button": win["button"]}


## 对照：同一局同一场按开战，再走下一场
static func fight(mk: Callable, prefix: String) -> Dictionary:
	var r := Mod605Run.open(mk, prefix, SEED, ENTRY)
	var ex := {}
	var f := _first(r, true)
	ex["walk"] = r.walk(int(f.get("id", -1)))
	ex["window"] = r.window()
	r.press_fight("同一场 · 开战")
	ex["after"] = r.window()
	ex["next"] = next_encounter(r, "下一场 · 交谈")
	return {"run": r, "rows": r.book, "extra": ex}


## 非野兽：起点旁的非野兽（自然遭遇）
static func not_beast(mk: Callable, prefix: String) -> Dictionary:
	var r := Mod605Run.open(mk, prefix, SEED, ENTRY)
	var ex := {}
	var f := _first(r, false)
	ex["target"] = f
	ex["walk"] = r.walk(int(f.get("id", -1)))
	ex["window"] = r.window()
	r.direct_talk("非野兽 · 流程入口硬交")
	return {"run": r, "rows": r.book, "extra": ex}


## 无对应牌：同一场野兽，没拿动物交谈
static func no_card(mk: Callable, prefix: String) -> Dictionary:
	var r := Mod605Run.open(mk, prefix, SEED, ENTRY, false)
	var ex := {}
	var f := _first(r, true)
	ex["walk"] = r.walk(int(f.get("id", -1)))
	ex["window"] = r.window()
	r.direct_talk("无对应牌 · 流程入口硬交")
	return {"run": r, "rows": r.book, "extra": ex}


## 构造：首领（同一场改成核心点）、空池、提交前待战失效（对手换成非野兽 / 点不在了 / 待战清掉），最后正常交一次
static func built(mk: Callable, prefix: String) -> Dictionary:
	var r := Mod605Run.open(mk, prefix, SEED, ENTRY)
	var ex := {}
	var f := _first(r, true)
	ex["walk"] = r.walk(int(f.get("id", -1)))
	ex["window"] = r.window()
	var b := r.talk_button()
	r.with_pending("type", "core", func() -> Variant: return r.press_talk("构造 · 首领（按钮还在）", b))
	r.with_pending("enemy", "raider", func() -> Variant: return r.press_talk("构造 · 提交前对手换成非野兽", b))
	r.with_cleared(func() -> Variant: return r.press_talk("构造 · 提交前待战清掉", b))
	r.with_pending("node", 99999, func() -> Variant: return r.press_talk("构造 · 提交前点不在了", b))
	ex["mid_window"] = r.window()
	r.press_talk("构造之后 · 正常交谈", b)
	return {"run": r, "rows": r.book, "extra": ex}


## 构造：空池（自然系道具全锁）按交谈
static func empty_pool(mk: Callable, prefix: String) -> Dictionary:
	var r := Mod605Run.open(mk, prefix, SEED, ENTRY)
	var ex := {}
	var f := _first(r, true)
	ex["walk"] = r.walk(int(f.get("id", -1)))
	r.with_empty_pool(func() -> Variant:
		ex["window"] = r.window()
		return r.press_talk("构造 · 空池交谈"))
	return {"run": r, "rows": r.book, "extra": ex}


## 关闭重开：叠层收不收得起、存档读档后停回战前屏，再交谈
static func reopen(mk: Callable, prefix: String) -> Dictionary:
	var r := Mod605Run.open(mk, prefix, SEED, ENTRY)
	var ex := {}
	var f := _first(r, true)
	ex["walk"] = r.walk(int(f.get("id", -1)))
	ex["window"] = r.window()
	ex["hide"] = r.try_hide()
	ex["reopen"] = r.reopen()
	ex["window2"] = r.window()
	r.press_talk("读档重开 · 交谈")
	return {"run": r, "rows": r.book, "extra": ex}


static func scenarios() -> Array:
	return [
		["自然遭遇 · 交谈、重复提交、下一场", natural],
		["对照 · 同一场开战", fight],
		["非野兽（自然遭遇）", not_beast],
		["无对应牌", no_card],
		["构造 · 首领与提交前失效", built],
		["构造 · 空池", empty_pool],
		["关闭重开（读档）", reopen],
	]
#endregion


func _go() -> void:
	var mk := make_game(root)
	w("# MOD-605 野兽战前交谈：资格、跳过战斗与实收赠物")
	w()
	w("真实游戏屏（game.tscn）：自由模式种子 %d、起点 %d，万神院选自然之神。按钮 = 战前屏 perk_option=talk 的那个 Button；交谈 = 按钮 pressed；开战 = 战前屏 start_battle。" % [SEED, ENTRY])
	var i := 0
	for sc in scenarios():
		i += 1
		var res: Dictionary = (sc[1] as Callable).call(mk, "mod605tool%d" % i)
		var r: Mod605Run = res["run"]
		w()
		w("## %d. %s" % [i, sc[0]])
		w()
		for n in r.notes:
			w("- %s" % n)
		var ex: Dictionary = res["extra"]
		for k in ex:
			w("- %s：%s" % [k, _c(ex[k])])
		for row: Dictionary in res["rows"]:
			_row(row)
		r.close()
		await process_frame
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
	else:
		print("\n".join(md))
	quit()


func _row(row: Dictionary) -> void:
	var j: Dictionary = row["judge"]
	var d: Dictionary = row["delta"]
	var p: Dictionary = row["plan"]
	var pr: Dictionary = p.get("predict", {})
	w()
	w("- **%s**（%s）：%s 点 %d · %s · 敌人 %s；资格 %s（宿主给 %s）；窗口按钮 有 %s / 看得见 %s / 灰 %s；提交前判断 %s%s" % [row["stage"], row["how"], row["screen_before"], int(row["node"]),
		row["type"], row["enemy"], Mod605Talk.text(String(row["why"])), _yn(bool(row["host"])), _yn(bool(row["window"]["button"])), _yn(bool(row["window"]["visible"])),
		_yn(bool(row["window"]["disabled"])), p["path"], "（%s）" % Mod605Talk.text(String(p["why"])) if String(p["why"]) != "" else ""])
	if not pr.is_empty():
		w("  - 预测：池 %d 件（各档 %s），第 %d 次给，抽到 %s" % [int(pr["pool"]), str(pr["tiers"]), int(pr["n"]), pr["def"] if String(pr["def"]) != "" else "无"])
	var sig: Array[String] = []
	for s: Dictionary in row["heard"]:
		sig.append(String(s["sig"]))
	w("  - 结果：返回 %s → %s；信号 %s；点用过 %s→%s；待战清掉 %s；赠物次数 %+d；talk_last %s；地上新增 %s；随机流 %s；物品编号 %d→%d" % [str(row["ret"]), row["screen_after"],
		", ".join(sig) if not sig.is_empty() else "无", _yn(bool(row["visited_before"])), _yn(bool(row["visited_after"])), _yn(bool(d["pending_cleared"])), int(d["gift_n"]),
		d["talk_last"] if String(d["talk_last"]) != "" else "—", str(d["new_ground"]), ", ".join(d["streams"]) if not (d["streams"] as Array).is_empty() else "不动",
		int(row["before"]["next_uid"]), int(row["after"]["next_uid"])])
	for g: Dictionary in row["gifts"]:
		w("  - 赠物：编号 %d %s，%s第 %d 个、摆放点 %s（通知说地上 %s）" % [int(g["uid"]), g["def"], g["at"], int(g["index"]), str(g["spot"]), _yn(bool(g["says_ground"]))])
	w("  - 核对（%s）：%s" % [j["path"], "一致" if bool(j["ok"]) else "；".join(j["fails"])])


func w(s: String = "") -> void:
	md.append(s)


static func _c(v: Variant) -> String:
	return str(v).replace("\n", " ")


static func _yn(b: bool) -> String:
	return "是" if b else "否"
