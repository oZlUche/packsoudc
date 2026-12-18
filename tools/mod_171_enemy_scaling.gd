## MOD-171：普通敌人与首领的难度加成分离对照（真实 free_mode 开局 + 难度定义 生命 +50% / 耐力 +30% / 首领额外 +40% / 首领速度 −20% 间隔）。
##
##     godot --headless --path . --script res://tools/mod_171_enemy_scaling.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_171_scaling.gd")


func _f(v: Variant) -> String:
	return "%.2f" % float(v)


func _init() -> void:
	var out: Array[String] = ["# MOD-171 普通敌人与首领的难度加成分离（原入口 RunState.stamp_enemy_hp / NodeEvents 倍率 / EnemyKit.spec_of）", "", "## 调用点", ""]
	for k in Mod171Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod171Run.HOST_POINTS[k]])
	out.append_array(["", "## 开关组合", "", "| 开关 | 点 | 生命倍率 | 耐力倍率 | 速度倍率 | 出战生命 | 预览 = 出战 | 敌人 | 强度 |", "|---|---|---|---|---|---|---|---|---|"])
	var c := TestSupport.load_content("free_mode")
	var s := T._start(c, T._diff())
	var m := Mod171Run.attach(s)
	for cfg in [{}, {Mod171Config.BOSS_HP: false}, {Mod171Config.HP: false}, {Mod171Config.STAMINA: false}, {Mod171Config.BOSS_SPEED: false},
			{Mod171Config.HP: false, Mod171Config.STAMINA: false, Mod171Config.BOSS_HP: false, Mod171Config.BOSS_SPEED: false}]:
		m.set_config(cfg)
		for type in [&"battle", &"core"]:
			var n := T._first(s, type)
			var lk := Mod171Scaling.look(s, m.cfg, n.content, type)
			var real := T._real_input(s, n)
			var st := Mod171Scaling.stats_of(s, real)
			var mu: Dictionary = Mod171Scaling._read(real)
			out.append("| %s | %s | %s | %s | %s | %.1f | %s | %s | %s |" % [JSON.stringify(cfg) if not cfg.is_empty() else "全开", type, _f(mu[EnemyKit.HP_MULT]), _f(mu[EnemyKit.STAMINA_MULT]), _f(mu[EnemyKit.SPEED_MULT]),
				StatMath.to_float(int(st.get("spec_max_hp", 0))), "是" if JSON.stringify(st) == JSON.stringify(lk["stats"]) else "否", String(real.get("enemy", "")), str(real.get("strength", ""))])
	s.dispose()
	var path := ""
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	var text := "\n".join(out) + "\n"
	if path != "":
		var fh := FileAccess.open(path, FileAccess.WRITE)
		fh.store_string(text)
	else:
		print(text)
	quit()
