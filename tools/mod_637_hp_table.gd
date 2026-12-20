## MOD-637 表：数据扫描 + 逐步来源（无加成 → 体魄 → 强健 → 吃烤肉 → 吃口粮 → 暂停 → 再开 → 走步到期）+ 每步一场的开场与战后。
## 用法：godot --headless --path . --script res://tools/mod_637_hp_table.gd -- <out.md>
extends SceneTree

const H := preload("res://core/run/mod_637/mod637_hp_sources.gd")
const P := preload("res://tools/mod_637_hp_probe.gd")

var _lines: Array[String] = []
var _run: RunState = null
var _foe: CombatantSpec = null


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out := args[0] if not args.is_empty() else "user://mod_637_table.md"
	var got := P.open(root)
	var flow: GameFlow = got[1]
	_run = flow.run
	_foe = P.foe(_run)
	var s := H.scan(flow.items, _run.buff_defs)
	_lines.append_array(["# MOD-637 生命上限来源", "", "## 数据扫描（%d 件道具、%d 个局内 buff）" % [int(s["scanned"]["items"]), int(s["scanned"]["run_buffs"])], "",
		"| 类 | id | 生命上限 | 持续 / 方式 |", "|---|---|---|---|"])
	for f in s["foods"]:
		_lines.append("| 食物（吃下，基线加算修饰） | %s | %s | %d 步 |" % [f["id"], _sg(float(f["max_hp"])), int(f["steps"])])
	for b in s["buffs"]:
		_lines.append("| 局内 buff（折进基值） | %s | %s %s | 整局 |" % [b["id"], b["mode"], _sg(float(b["amount"]))])
	_lines.append_array(["", "## 逐步（真实开局 game.tscn 自由模式种子 9「进攻」；食物放包为【构造】、吃与走步为真；牌与暂停、剩 1 步为【直接置位】）", "",
		"| 步 | 可见值（预览编译） | 角色基线 | 牌 加 / 乘% | 饭 | 食物（剩步） | 独立单次期望 | 编译基线 基值 / 加算（定点） | 生命池定点 | 开场 / 战后 [当前, 上限] |",
		"|---|---|---|---|---|---|---|---|---|---|"])
	_row("无加成")
	P.give_card(_run, &"card_hp_flat")
	_row("【直接置位】体魄")
	P.give_card(_run, &"card_hp_pct")
	_row("【直接置位】强健")
	P.eat(_run, &"roast_meat_2")
	_row("吃烤肉（中）")
	P.eat(_run, &"field_rations")
	_row("吃行军口粮")
	for _i in 3:
		H.compiled(_run, true)
	_row("预览编译 3 次后")
	var food := FoodModule.of(_run)
	food.paused = true
	_row("【直接置位】饱食暂停")
	P.step(_run)
	_row("暂停中走一步")
	food.paused = false
	_row("再开")
	for e in food.entries:
		e["left"] = 1
	_row("【直接置位】两份都只剩 1 步")
	P.step(_run)
	_row("走一步（到期）")
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(_lines) + "\n")
	f.close()
	P.close(got[0])
	print("mod_637: wrote ", out)
	quit(0)


func _row(what: String) -> void:
	var b := H.breakdown(_run)
	var c := H.compiled(_run)
	var fz := H.fight(c["spec"], _foe, 9)
	var foods: Array = (b["food"] as Array).map(func(x): return "%s %s（%d）%s" % [x["id"], _sg(float(x["hp"])), int(x["left"]), "暂停" if x.get("paused", false) else ""])
	_lines.append("| %s | %d | %s | %s / %s | %s | %s | %d | %d / %d | %d（%d） | %s / %s |" % [what, int(c["max_hp"]), _sg(float(b["base"])).trim_prefix("+"), _sg(float(b["card_flat"])), _sg(float(b["card_pct"])), _sg(float(b["meal_flat"])),
		", ".join(foods) if not foods.is_empty() else "—", H.expected(b, float(c["items_hp"])), int(c["base_raw"]), int(c["flat_raw"]), int(c["pool_raw"]), int(c["pool"]), str(fz["initial"]), str(fz["final"])])


static func _sg(v: float) -> String:
	var t := str(int(v)) if is_equal_approx(v, roundf(v)) else "%.2f" % v
	return ("+" + t) if v >= 0.0 else t
