## FOE-EVEN-01：给每名普通、精英敌人找一个份量 —— 生命和主武器伤害同乘一个数，让他当普通时玩家平均剩 67%、当精英时剩 42% 左右
## （两样都当的取中间，精英那边胜率不到 65% 时算得更重）。只找不写，结果给 foe_even 复量。
## godot --headless --path . --script res://tools/sim/foe_tune.gd -- <敌人 id，逗号隔开> <每套几场> <输出.json>
extends "res://tools/sim/foe_even.gd"

const AIM := {"battle": 0.67, "elite": 0.42}
const LOW := 0.55
const HIGH := 1.73
const STEPS := 5


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var c := TestSupport.load_content("free_mode", ["carry"])
	var me := _fighters(c)
	var out := {}
	for id: String in a[0].split(","):
		var where := {}     # 档 → 头一张有他的图
		for pool_id: String in POOLS:
			var pool := ContentPaths.load_asset("enemy_pools", pool_id) as EnemyPool
			for e: EnemyPoolEntry in pool.entries:
				for type: String in TIERS:
					if String(e.enemy) == id and not where.has(type) and (e.node_types.is_empty() or e.node_types.has(StringName(type))):
						where[type] = pool
		var def := c.enemies.enemy(StringName(id))
		var stock := def.base_stats.duplicate()
		var lo := log(LOW)
		var hi := log(HIGH)
		var tried: Array = []
		for k in STEPS:
			var s := exp((lo + hi) * 0.5) if k > 0 else 1.0
			def.base_stats = stock.duplicate()
			def.base_stats["max_hp"] = float(stock["max_hp"]) * s
			var off := 0.0
			var note := {"s": snappedf(s, 0.01)}
			for type: String in where:
				var row := _measure(c, where[type], StringName(id), TIERS[type], int(a[1]), me, s)
				off += float(row["left"]) - float(AIM[type])
				if type == "elite":
					off += minf(0.0, float(row["win"]) - 0.65)
				note[type] = "%.0f/%.0f" % [row["win"] * 100, row["left"] * 100]
			tried.append(note)
			if absf(off) < 0.03 * where.size():
				break
			if off > 0.0:
				lo = log(s)
			else:
				hi = log(s)
		def.base_stats = stock
		out[id] = tried
		print("%s %s" % [id, JSON.stringify(tried)])
	var f := FileAccess.open(a[2], FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	quit()
