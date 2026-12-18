## MOD-243：状态转化 / 复制的按目标对照（真实中毒 / 剧毒 / 寒冷 / 麻痹，原 ConvertStatus.apply）。
##
##     godot --headless --path . --script res://tools/mod_243_status_transfer.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/battle/test_mod_243_convert.gd")
const S := preload("res://tests/battle/test_status_synergy.gd")


func _line(name: String, prep: Callable, eff: ConvertStatus) -> Array[String]:
	var s := T._setup()
	var rc: RuleContext = s["rc"]
	prep.call(rc)
	var res := Mod243Convert.run(rc, eff)
	var out: Array[String] = []
	for r in res["rows"]:
		out.append("| %s | %s | %s→%s ×%s%s | %d（保底 %d） | %d | %d | %d | %d | %d → %d / %d → %d | %s | %s |" % [name, "自己" if int(r["side"]) == 0 else "对手",
			String(r["from"]), String(r["to"]), str(r["ratio"]), "（复制）" if bool(r["copy"]) else "", int(r["have"]), int(r["guard"]),
			int(r["requested"]), int(r["removable"]), int(r.get("removed", 0)), int(r.get("added", 0)),
			int(r["have"]), int(r.get("from_after", 0)), int(r["to_before"]), int(r.get("to_after", 0)),
			" ".join([String(r["why"]), String(r.get("note", ""))]).strip_edges() if String(r["why"]) + String(r.get("note", "")) != "" else "—",
			", ".join(r["suspect"]) if not (r["suspect"] as Array).is_empty() else "—"])
	if res["rows"].is_empty():
		out.append("| %s | — | — | — | — | — | — | — | — | — | — |" % name)
	var bad := Mod243Convert.check(res)
	if not bad.is_empty():
		out.append("| ↑ 对账差 | %s |||||||||" % ", ".join(bad))
	return out


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var poison := T._b("poison")
	var out: Array[String] = ["# MOD-243 状态转化、复制和保底层数", "",
		"每行一个目标。请求 = 有 × 比例四舍五入、至少 1；可扣 = 保底以上；扣 / 加取这一下发出的 status_unstacked(converted) / status_stacked 事件。不改比例、不加状态。", "",
		"| 情形 | 目标 | 转化 | 有 | 请求 | 可扣 | 实扣 | 实加 | 源 / 新状态 前 → 后 | 原因 | 疑似差异 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
	out.append_array(_line("低比例", func(rc: RuleContext) -> void: T._give(rc, 1, "poison", 3), T._cv("poison", "virulent", 0.1)))
	out.append_array(_line("取整 4.5", func(rc: RuleContext) -> void: T._give(rc, 1, "poison", 3), T._cv("poison", "virulent", 1.5)))
	out.append_array(_line("同源同目标", func(rc: RuleContext) -> void: T._give(rc, 1, "poison", 3), T._cv("poison", "poison")))
	out.append_array(_line("缺源", func(_rc: RuleContext) -> void: pass, T._cv("poison", "virulent")))
	out.append_array(_line("系统层", func(rc: RuleContext) -> void: rc.battle.sides[1].apply_buff(S._buff("decay_like", 0, true), 2, 0), T._cv("decay_like", "virulent")))
	out.append_array(_line("全部保底", func(rc: RuleContext) -> void: rc.battle.sides[1].guard_buff(rc.battle, poison, 3), T._cv("poison", "virulent")))
	out.append_array(_line("部分保底", func(rc: RuleContext) -> void:
		T._give(rc, 1, "poison", 5)
		rc.battle.sides[1].guard_buff(rc.battle, poison, 2), T._cv("poison", "virulent")))
	out.append_array(_line("复制 ×0.5", func(rc: RuleContext) -> void: T._give(rc, 1, "poison", 4), T._cv("poison", "virulent", 0.5, true)))
	out.append_array(_line("复制带保底", func(rc: RuleContext) -> void: rc.battle.sides[1].guard_buff(rc.battle, poison, 4), T._cv("poison", "virulent", 1.0, true)))
	out.append_array(_line("双方", func(rc: RuleContext) -> void:
		T._give(rc, 0, "poison", 2)
		T._give(rc, 1, "poison", 3)
		rc.battle.sides[0].guard_buff(rc.battle, poison, 1), T._cv("poison", "virulent", 1.0, false, CombatEffect.Target.BOTH)))
	out.append_array(_line("转成元素印过反应", func(rc: RuleContext) -> void:
		T._give(rc, 1, "virulent", 3)
		T._give(rc, 1, "chill", 1), T._cv("virulent", "numb")))
	out.append("")
	out.append("部分保底那行：原 apply 用全部层数（have）算新层，只扣掉了保底以上的部分 —— 中毒留 2、剧毒仍加 5。复制不看保底，全部在保底里也照样按全部复制。两处都照原规则跑，单列请 Codex 定，没改。")
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()
