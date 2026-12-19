## MOD-585 证据表：godot --headless --path . --script res://tools/mod_585_gift_pool_eligibility.gd -- --out <文件.md> [--seeds 2,6]
## 真实游戏屏的流程层，标准出装、自由模式、自然之神。列赠物池逐件（可抽 / 排除原因）、各赠物牌资格与概率、
## 自然出现、替换候选、人为缺数据（只这一局副本）、反复只读前后指纹
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const P := preload("res://core/run/mod_585/mod585_pool.gd")

var out_path := ""
var seeds: Array = [2, 6]
var lines: PackedStringArray = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--seeds" and i + 1 < args.size():
			seeds = Array(args[i + 1].split(",")).map(func(x: String) -> int: return int(x))
	_go.call_deferred()


func _open(prefix: String, sd: int, pantheon: bool = true) -> Array:
	var p := Support.paths(prefix)
	Support.cleanup(prefix)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	Support.pass_tutorials(game.flow)
	game.flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	return [game, Mod585Run.open(game.flow, sd, pantheon)]


func _close(pr: Array, prefix: String) -> void:
	(pr[1] as Mod585Run).close()
	(pr[0] as Node).free()
	Support.cleanup(prefix)


func w(s: String = "") -> void:
	lines.append(s)


static func short(cid: String) -> String:
	return cid.replace("god_nature_", "").replace("level_", "")


func _pools(run: RunState) -> void:
	for kind in [&"herb", &"ingredient", &"seed"]:
		var it := P.items(run, kind)
		var ok: Array = (it["ok"] as Array).map(func(e: Dictionary) -> String: return "%s（%d）" % [e["id"], e["r"]])
		w("- **%s** 可抽 %d 件（= NatureGifts.pool：%s）：%s" % [kind, ok.size(), "是" if bool(it["same"]) else "否", "、".join(ok) if not ok.is_empty() else "无"])
		var special := 0
		for e in it["out"]:
			if String(e["why"]).begins_with("特殊道具"):
				special += 1
			else:
				w("  - 排除 %s（%d）：%s" % [e["id"], e["r"], e["why"]])
		if special > 0:
			w("  - 另有 %d 件特殊道具（赐福版 *_nature 等）不进随机来源" % special)
	var nat := P.items(run, &"nature")
	var why_n := {}
	for e in nat["out"]:
		why_n[e["why"]] = int(why_n.get(e["why"], 0)) + 1
	w("- **nature**（收获、采摘、交谈用）可抽 %d 件；排除按原因：%s" % [(nat["ok"] as Array).size(), JSON.stringify(why_n)])


func _audit(run: RunState) -> void:
	var a := P.audit(run)
	w("| 牌 | 类别 | 资格 | 不出的原因 | 池 | 结论 | 落到各档概率（0..4） | 下一件预测（即时牌） | 什么时候给 | 另有作用 |")
	w("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	for cid in a:
		var e: Dictionary = a[cid]
		var gp: Array = (e["dist"]["got_p"] as Array).map(func(x: float) -> String: return "%.3f" % x) if not bool(e["by_tier"]) and String(e["class"]) != P.NONE else ["—"]
		w("| %s %s | %s | %s | %s | %d | %s | %s | %s | %s | %s |" % [e["name"], short(String(cid)), e["class"], "有" if bool(e["eligible"]) else "无",
			"、".join(e["why"]) if not (e["why"] as Array).is_empty() else "—", int(e["pool"]), e["verdict"], " / ".join(gp), e["next"] if String(e["next"]) != "" else "—",
			e["when"] if String(e["when"]) != "" else "—", e["also"] if String(e["also"]) != "" else "—"])
	w()
	w("牌面完整文字：")
	for cid in a:
		w("- %s：%s" % [a[cid]["name"], String(a[cid]["text"]).replace("\n", " ")])


func _rows(rs: Array) -> void:
	w("| 步 | 方式 | 等级 | 摆的牌 | 选 | 资格 | 池 | 结论 | 预测 | 实际赠物（uid 名 档 落点） | 赠物计数 | 地面 | 背包 | 选牌签 | 结果 |")
	w("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	var i := 0
	for r in rs:
		i += 1
		var g: Array = (r["gifts"] as Array).map(func(x: Dictionary) -> String: return "%d %s %d %s" % [x["uid"], x["def"], x["r"], x["at_end"]])
		w("| %d | %s | %d | %s | %s | %s | %s | %s | %s | %s | +%d | %+d | %+d | +%d | %s |" % [i, r["how"], r["level"], "、".join((r["offer"] as Array).map(func(c: String) -> String: return short(c))),
			short(String(r["card"])), ("有" if bool(r["eligible"]) else "无") if bool(r["gift_card"]) else "—", str(r["pool"]) if int(r["pool"]) >= 0 else "—",
			r["verdict"] if String(r["verdict"]) != "" else "—", r["predict"] if String(r["predict"]) != "" else "—", "；".join(g) if not g.is_empty() else "无",
			int(r["gift_n"]), int(r["ground"]), int(r["board"]), int(r["draws"]), r["outcome"]])


func _go() -> void:
	w("# MOD-585 赠物牌候选与可抽集合")
	w()
	w("自由模式（不讲解）、标准出装、奉自然之神、种子 %s。概率照 NatureGifts.roll 现算，预测用 rng_for 同一种子式但不加 gift_n。" % ", ".join(seeds.map(func(x: int) -> String: return str(x))))
	var plan: Array = seeds.map(func(x: int) -> Array: return [x, true])
	plan.append([int(seeds[0]), false])
	for pl in plan:
		var sd := int(pl[0])
		var pr := _open("m585_tool_%d" % sd, sd, bool(pl[1]))
		var m: Mod585Run = pr[1]
		w()
		w("## 种子 %d%s · 开局赠物池" % [sd, "" if bool(pl[1]) else "（对照：存档没开信仰，开局后强设自然之神）"])
		w()
		w("万神院已到：%s；万神院选神：%s；faith_open：%s；开局信仰 %s；由这里强设：%s" % ["是" if m.pantheon else "否", "成功" if m.chose else "—", "是" if m.faith_open else "否", String(m.run.selected_faith), "是" if m.forced else "否"])
		w()
		_pools(m.run)
		w()
		w("## 种子 %d%s · 开局各赠物牌" % [sd, "" if bool(pl[1]) else "（对照）"])
		w()
		if bool(pl[1]):
			_audit(m.run)
		else:
			var a := P.audit(m.run)
			w("（只列和上面不同的）培育：池 %d、%s；育种：%s" % [int(a[&"god_nature_sow"]["pool"]), a[&"god_nature_sow"]["verdict"], "、".join(a[&"god_nature_breed"]["why"])])
		w()
		w("## 种子 %d%s · 自然出现（真实 offer，有赠物牌挑赠物牌，否则第一张）" % [sd, "" if bool(pl[1]) else "（对照）"])
		w()
		_rows(m.natural(5))
		_close(pr, "m585_tool_%d" % sd)
	var rp := _open("m585_tool_rep", int(seeds[0]))
	var mr: Mod585Run = rp[1]
	w()
	w("## 种子 %d · 替换候选（欠一次普通选牌时把摆的牌换成这一张，宿主 pick 照走）" % int(seeds[0]))
	w()
	for cid in [&"god_nature_herb_sense", &"god_nature_food_sense", &"god_nature_sow", &"god_nature_harvest", &"god_nature_seed", &"god_nature_talk", &"god_nature_breed"]:
		mr.replace(cid)
	_rows(mr.book)
	_close(rp, "m585_tool_rep")
	var lk := _open("m585_tool_lock", int(seeds[0]))
	var ml: Mod585Run = lk[1]
	var locked := ml.lock_kind(&"herb")
	w()
	w("## 人为缺数据（只这一局副本）")
	w()
	w("A. 道具表副本锁上药材 %s，再换上药材感知：" % ", ".join(locked))
	w()
	ml.replace(&"god_nature_herb_sense")
	_rows(ml.book)
	_close(lk, "m585_tool_lock")
	var wz := _open("m585_tool_w", int(seeds[0]))
	var mw: Mod585Run = wz[1]
	mw.set_weights(&"god_nature_food_sense", [0, 0, 0, 0, 0])
	var af: Dictionary = P.audit(mw.run)[&"god_nature_food_sense"]
	mw.set_weights(&"god_nature_herb_sense", [0, 0, 0, 0, 1])
	var ah: Dictionary = P.audit(mw.run)[&"god_nature_herb_sense"]
	w()
	w("B. 牌表副本：食材感知 w0..w4 全 0（核对：%s，总权重 %.1f）；药材感知只 w4 = 1（核对：%s，够不到 %s）：" % [af["verdict"], float(af["dist"]["total"]), ah["verdict"], ", ".join(ah["dist"]["zero"])])
	w()
	mw.replace(&"god_nature_food_sense")
	mw.replace(&"god_nature_herb_sense")
	_rows(mw.book)
	_close(wz, "m585_tool_w")
	var ra := _open("m585_tool_ro_a", int(seeds[0]))
	var rb := _open("m585_tool_ro_b", int(seeds[0]))
	var ma: Mod585Run = ra[1]
	var mb: Mod585Run = rb[1]
	var f0 := P.fingerprint(ma.run)
	for i in 3:
		P.audit(ma.run)
	var f1 := P.fingerprint(ma.run)
	var xa := ma.natural(5, 3)
	var xb := mb.natural(5, 0)
	var same := xa.size() == xb.size()
	for i in mini(xa.size(), xb.size()):
		same = same and xa[i]["offer"] == xb[i]["offer"] and xa[i]["card"] == xb[i]["card"] and xa[i]["gift_n"] == xb[i]["gift_n"] \
			and (xa[i]["gifts"] as Array).map(func(g: Dictionary) -> String: return String(g["def"])) == (xb[i]["gifts"] as Array).map(func(g: Dictionary) -> String: return String(g["def"]))
	w()
	w("## 反复只读")
	w()
	w("- 开局核三遍前后：draws %d → %d，gift_n %d → %d，存档哈希 %d → %d，相同：%s" % [f0["draws"], f1["draws"], f0["gift_n"], f1["gift_n"], f0["save"], f1["save"], "是" if f0 == f1 else "否"])
	w("- 每次选牌前核三遍 vs 不核，五步摆牌、所选、赠物、计数逐条相同：%s" % ("是" if same else "否"))
	_close(ra, "m585_tool_ro_a")
	_close(rb, "m585_tool_ro_b")
	var text := "\n".join(lines) + "\n"
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	else:
		print(text)
	quit()
