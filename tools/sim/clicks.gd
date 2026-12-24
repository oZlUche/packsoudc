## CLICKS-01：一趟要点几下。同一个机器人（[code]encumbrance_sim.gd[/code]）走完一张图，每出现一屏记一笔，按 [constant COST] 折成点几下、拖几下
##   godot --headless --path . --script res://tools/sim/clicks.gd -- <局数> [从第几局起] [规模，默认 medium]
extends "res://tools/sim/encumbrance_sim.gd"

## 每一屏最少点几下：[改前, 改后]。`n` = 这一屏里有几件东西。拿东西都按最省的手法（【全部拾取】、双击）算，自己摆位置的拖动不算
## 搜索改后的 1 = 【都拿，再搜】，它连下一屏的「再搜一次」一起点了；押着赌注、背包要整理的照旧走原来那几下
const COST := {
	"走一段路": [1, 1], "搜索点：搜不搜": [1, 1], "搜索：拿东西、收起": [2, 1], "再搜一次还是离开": [1, 0], "翻遍了、被赶跑了（只有离开）": [1, 0],
	"有人来了：迎战还是逃跑": [1, 1], "战前：开战": [1, 1], "战斗：跳到结尾、继续": [2, 2], "战利品：拿东西、收起": [2, 1], "升级选牌": [1, 1],
	"地上还有东西，走不走": [1, 1], "事件：选一项": [1, 1], "事件结果：继续": [1, 1], "事件结果：每件双击进包": [1, 0],
	"给了东西的弹窗": [1, 1], "休息点": [1, 1], "撤离点": [1, 1], "宝箱、架子、商店等": [1, 1],
}

var seen := {}
var _popped := true


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 6
	var from := int(args[1]) if args.size() > 1 else 0
	var size := StringName(args[2]) if args.size() > 2 else &"medium"
	c = TestSupport.load_content("free_mode", ["buffs", "events", "faiths", "recipes", "loadouts", "characters", "hunter_defs", "difficulties", "meta_rules"])
	var kit: LoadoutDef = c.loadouts.filter(func(l: LoadoutDef) -> bool: return l.id == &"standard")[0]
	real_fights = true
	for i in range(from, from + runs):
		var who: CharacterDef = c.characters.filter(func(x: CharacterDef) -> bool: return x.id == [&"marcus", &"brutus", &"andreus"][i % 3])[0]
		rng.seed = 5000 + i
		_popped = true
		var got := _one_run(size, who, kit, 1000 + i * 7919)
		print("RUN %d steps %s %s nodes %s" % [i, got.get("steps"), got.get("why"), got.get("nodes")])
	var sum := [0.0, 0.0]
	var keys := seen.keys()
	keys.sort_custom(func(x: String, y: String) -> bool: return seen[x] * COST[x][0] > seen[y] * COST[y][0])
	print("| 哪一屏 | 一趟几回 | 改前几下 | 改后几下 | 一趟省几下 |\n|---|---:|---:|---:|---:|")
	for k: String in keys:
		var times := float(seen[k]) / runs
		sum[0] += times * COST[k][0]
		sum[1] += times * COST[k][1]
		print("| %s | %.1f | %d | %d | %.1f |" % [k, times, COST[k][0], COST[k][1], times * (COST[k][0] - COST[k][1])])
	print("合计：改前 %.0f 下，改后 %.0f 下，少 %.0f%%" % [sum[0], sum[1], (1.0 - sum[1] / sum[0]) * 100.0])
	quit()


func _add(key: String, n := 1) -> void:
	if n <= 0:
		return
	seen[key] = int(seen.get(key, 0)) + n


func _settle(f: GameFlow) -> void:
	if not f.run.has_meta(&"clicks"):
		f.run.set_meta(&"clicks", true)
		LevelModule.of(f.run).gifted.connect(func(_i: ItemInstance, _g: bool) -> void: _add("给了东西的弹窗"))
	if _popped:
		_add("走一段路")     # 点远处的点会连着走，中间没弹东西就是一下
	_popped = GameFlow.is_overlay(f.screen)
	super(f)
	if f.run == null or f.run.is_over():
		_popped = true
		return
	var lv := LevelModule.of(f.run)
	while lv != null and lv.pending() > 0 and lv.pick(0) != &"":
		_add("升级选牌")
	_add("给了东西的弹窗", f.run.change_news.size())
	f.run.change_news.clear()
	if f.run.storage.item_count() > 0:
		_add("地上还有东西，走不走")


func _settle_one(f: GameFlow) -> void:
	_add(_name(f))
	super(f)


func _name(f: GameFlow) -> String:
	match f.screen:
		GameFlow.Screen.PREBATTLE:
			return "战前：开战"
		GameFlow.Screen.BATTLE:
			return "战斗：跳到结尾、继续"
		GameFlow.Screen.LOOT:
			return "战利品：拿东西、收起"
		GameFlow.Screen.SEARCH:
			return "搜索：拿东西、收起"
		GameFlow.Screen.EVENT:
			var def := f.run.events.pending_event()
			if def == null:
				var d: Dictionary = f.last_payload.get("detail", {})
				if d.is_empty():
					return "休息点"     # 歇完了营地还开着
				_add("事件结果：每件双击进包", (d.get("items", []) as Array).size())
				return "事件结果：继续"
			match String(def.id):
				"search_default":
					return "搜索点：搜不搜"
				"search_again":
					return "再搜一次还是离开"
				"search_done", "search_destroyed":
					return "翻遍了、被赶跑了（只有离开）"
				"search_encounter":
					return "有人来了：迎战还是逃跑"
				"rest_default":
					return "休息点"
				"extract_default":
					return "撤离点"
			return "事件：选一项"
	return "宝箱、架子、商店等"
