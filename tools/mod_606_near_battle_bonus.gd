## MOD-606 工具：亲近自然 —— 真实游戏屏上沿同一路线走，逐步列加成、提示、NEAR_KEY，战斗点列预览、开战初始生命上限、清除与下一场。
## godot --headless --path . --script res://tools/mod_606_near_battle_bonus.gd -- --out <文件>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
## 自由模式种子 12、起点 1：1 → 11 商店 → 2 搜索 → 11 → 10 战斗（flame_wolf）→ 9 宝箱 → 10 → 18 休息 → 11 → 12 战斗
const SEED := 12
const ENTRY := 1
const SHOP := 11
const SEARCH := 2
const FIGHT_A := 10
const FIGHT_B := 12
const REST := 18
const CHEST := 9
## 自然的随机点：种子 7 起点 4 → 5 搜索 → 14 随机
const R_SEED := 7
const R_ENTRY := 4
const R_SEARCH := 5
const R_RANDOM := 14

var out_path := ""
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
	_go.call_deferred()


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


#region 场景（测试与工具共用）
static func _go_on(r: Mod606Run, id: int, stage: String) -> Dictionary:
	var row := r.step(id, stage)
	if not bool(row["pending_battle"]):
		row["left"] = r.settle()
	return row


## 同一路线：商店、搜索各第一次进，回头经过商店，进战斗打一场；走宝箱点、休息点，再经过商店打第二场
static func route(mk: Callable, prefix: String, card: String) -> Dictionary:
	var r := Mod606Run.open(mk, prefix, SEED, ENTRY, card)
	_go_on(r, SHOP, "商店 · 第一次")
	_go_on(r, SEARCH, "搜索 · 第一次")
	_go_on(r, SHOP, "商店 · 再经过")
	_go_on(r, FIGHT_A, "战斗 A")
	r.act("fight", "战斗 A · 开战")
	r.settle()
	_go_on(r, CHEST, "宝箱点 · 第一次")
	_go_on(r, FIGHT_A, "战斗 A · 打完再经过")
	_go_on(r, REST, "休息点 · 第一次")
	_go_on(r, SHOP, "商店 · 打完再经过")
	_go_on(r, FIGHT_B, "战斗 B（连着第二场）")
	r.act("fight", "战斗 B · 开战")
	r.settle()
	return {"run": r}


## 战前只预览就退回：攒的值留着，再攒一点，回来开战
static func retreat(mk: Callable, prefix: String) -> Dictionary:
	var r := Mod606Run.open(mk, prefix, SEED, ENTRY, "near")
	_go_on(r, SHOP, "商店 · 第一次")
	_go_on(r, FIGHT_A, "战斗 A")
	r.act("retreat", "战斗 A · 只预览就退回")
	r.settle()
	_go_on(r, SEARCH, "搜索 · 第一次")
	_go_on(r, SHOP, "商店 · 再经过")
	_go_on(r, FIGHT_A, "战斗 A · 再踩")
	r.act("fight", "战斗 A · 开战")
	r.settle()
	return {"run": r}


## 交谈跳过战斗：攒的值留到下一场
static func skip(mk: Callable, prefix: String) -> Dictionary:
	var r := Mod606Run.open(mk, prefix, SEED, ENTRY, "near", true)
	_go_on(r, SHOP, "商店 · 第一次")
	_go_on(r, FIGHT_A, "战斗 A（野兽）")
	r.act("talk", "战斗 A · 交谈跳过")
	r.settle()
	_go_on(r, SHOP, "商店 · 再经过")
	_go_on(r, FIGHT_B, "战斗 B")
	r.act("fight", "战斗 B · 开战")
	r.settle()
	return {"run": r}


## 构造：搜索点改成名义随机、实为战斗（内容抄战斗 A）
static func planted(mk: Callable, prefix: String) -> Dictionary:
	var r := Mod606Run.open(mk, prefix, SEED, ENTRY, "near")
	_go_on(r, SHOP, "商店 · 第一次")
	var keep := r.plant_random_fight(SEARCH, FIGHT_A)
	r.notes.append("构造：点 %d（原 %s）改成名义随机点，揭开结果预写为战斗，敌人抄点 %d" % [SEARCH, keep["type"], FIGHT_A])
	_go_on(r, SEARCH, "构造 · 名义随机实为战斗")
	r.act("fight", "构造点 · 开战")
	r.settle()
	return {"run": r}


## 自然的随机点与资源点
static func natural_random(mk: Callable, prefix: String) -> Dictionary:
	var r := Mod606Run.open(mk, prefix, R_SEED, R_ENTRY, "near")
	_go_on(r, R_SEARCH, "搜索 · 第一次")
	var row := _go_on(r, R_RANDOM, "随机点")
	if bool(row["pending_battle"]):
		r.act("fight", "随机点揭成战斗 · 开战")
		r.settle()
	return {"run": r}


static func scenarios() -> Array:
	return [
		["同一路线 · 亲近自然（35）", func(mk: Callable, p: String) -> Dictionary: return route(mk, p, "near")],
		["同一路线 · 升级（70）", func(mk: Callable, p: String) -> Dictionary: return route(mk, p, "near_up")],
		["同一路线 · 无牌", func(mk: Callable, p: String) -> Dictionary: return route(mk, p, "none")],
		["战前只预览就退回", retreat],
		["交谈跳过战斗", skip],
		["自然的随机点（种子 7）", natural_random],
		["构造 · 名义随机实为战斗", planted],
	]
#endregion


func _go() -> void:
	var mk := make_game(root)
	w("# MOD-606 亲近自然：首次到访加成与下一战消耗")
	w()
	w("真实游戏屏（game.tscn），地图屏 step 走；战前屏 start_battle 开战、flow.retreat_battle 退回、flow.smite(talk) 交谈。生命上限 = 编出来的玩家 max_hp_int；开战用的 = last_battle 的玩家。")
	var i := 0
	for sc in scenarios():
		i += 1
		var res: Dictionary = (sc[1] as Callable).call(mk, "mod606tool%d" % i)
		var r: Mod606Run = res["run"]
		w()
		w("## %d. %s" % [i, sc[0]])
		w()
		for n in r.notes:
			w("- %s" % n)
		w()
		w("| 步 | 点 | 名义 → 实际 | 第一次 | 判断 | 该加 | NEAR_KEY | 提示 | 停在 | 核对 |")
		w("|---|---|---|---|---|---|---|---|---|---|")
		for s: Dictionary in r.steps:
			w("| %s | %d | %s → %s | %s | %s | %+.0f | %.0f → %.0f | %s | %s | %s |" % [s["stage"], int(s["to"]), s["nominal"], s["effective"], _yn(bool(s["first"])),
				Mod606Near.text(String(s["expect"]["why"])), float(s["expect"]["gain"]), float(s["near_before"]), float(s["near_after"]),
				" / ".join(s["lines"]) if not (s["lines"] as Array).is_empty() else "—", s["screen"], "一致" if bool(s["ok_gain"]) and bool(s["ok_line"]) else "不符"])
		for f: Dictionary in r.fights:
			var pv: Dictionary = f["preview"]
			w()
			w("- **%s**（%s，返回 %s，战前屏信仰按钮 %s）：战前预览两次 %s（对照编译不含攒值 %d，差 %d），预览前后 NEAR_KEY %.0f → %.0f；开战用 %s；战斗结束信号 %d 次；之后 NEAR_KEY %.0f（键还在 %s），再编一份 %d；停在 %s" % [f["stage"], f["how"], str(f["ret"]), str(f["options"]),
				str(pv["max_hp"]), int(pv["without"]), int(pv["diff"]), float(pv["near_before"]), float(pv["near_after"]),
				str(f["used_max"]) if int(f["used_max"]) >= 0 else "没开战", int(f["finished"]), float(f["near_after"]), _yn(bool(f["key_after"])), int(f["after_max"]), f["screen"]])
		r.close()
		await process_frame
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
	else:
		print("\n".join(md))
	quit()


func w(s: String = "") -> void:
	md.append(s)


static func _yn(b: bool) -> String:
	return "是" if b else "否"
