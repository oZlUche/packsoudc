## MOD-149 普通战斗金币按场次结算的对照表（真敌人 / 掉落 / 经济规则；合成图：出生点连一个战斗点，走上去打一场）：
##     godot --headless --path . --script res://tools/mod_149_battle_coins.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_149/mod149_battle_coins.gd")
const T := preload("res://tests/run/test_mod_149_battle_coins.gd")
const SEED := 20261849


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


## 一行：建图、[param before] 改一处、走上去打一场、[param after] 再做一件事；列最后一场的账
static func _row(tag: String, before: Callable, after: Callable, cfg: Dictionary = {}, strong: bool = true,
		wallet: bool = true) -> String:
	var save_uid := ItemInstance._next_uid
	var w: Object = T._world(cfg, strong, 400, wallet)
	before.call(w)
	var loot: Array = T._fight_once(w)
	after.call(w)
	var ev: Mod149BattleCoins = w.get("events")
	var rows: Array = ev.rows_at(1)
	var r: Dictionary = rows[rows.size() - 1]
	var bal := "—"
	if w.get("wallet") != null:
		bal = str((w.get("wallet") as Wallet).balance)
	var line := "| %s | %d | %s | %d | %d | %s | %s | %d | %d |" % [tag, rows.size(), "赢" if bool(r["won"]) else "输",
		int(r["expected"]), int(r["paid"]), bal, String(r["why"]) if String(r["why"]) != "" else "—", ev.dups, loot.size()]
	ItemInstance._next_uid = save_uid
	return line


static func table() -> String:
	var rows: Array[String] = ["| 情形 | 场数 | 胜负 | 应付 | 实付 | 钱包 | 原因 | 重复通知 | 掉落件数 |",
		"|---|---|---|---|---|---|---|---|---|"]
	var none := func(_w: Object) -> void: pass
	var again := func(w: Object) -> void:
		var ev: Mod149BattleCoins = w.get("events")
		ev._pay_battle_reward(w.get("node"), (w.get("node") as MapNode).content)
	var second := func(w: Object) -> void:
		var ev: Mod149BattleCoins = w.get("events")
		ev._fight(w.get("node"), &"battle", (w.get("node") as MapNode).content)
	var zero := func(w: Object) -> void:
		var ev: Mod149BattleCoins = w.get("events")
		var free := ev.economy.duplicate() as EconomyRules
		free.reward_base = 0
		free.reward_per_strength = 0
		ev.economy = free
	var event := func(w: Object) -> void: (w.get("wallet") as Wallet).earn(37, &"event")
	rows.append(_row("普通胜利", none, none))
	rows.append(_row("重复胜利通知", none, again))
	rows.append(_row("同点第二场", none, second))
	rows.append(_row("停金币", none, none, {Q.KEY: false}))
	rows.append(_row("停金币后再通知", none, again, {Q.KEY: false}))
	rows.append(_row("打输", none, none, {}, false))
	rows.append(_row("零奖励", zero, none))
	rows.append(_row("缺钱包", none, none, {}, true, false))
	rows.append(_row("事件先给 37", event, none))
	return "\n".join(rows)
