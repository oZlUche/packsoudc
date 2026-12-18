extends RefCounted
## MOD-154：图鉴事实与成就授予分开看。真实 GameFlow、真实成就表、真实撤离结算；本层只读资格 + 一次授予（调一次宿主）

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/mod_10/mod10_settle.gd")
const A := preload("res://core/run/mod_154/mod154_awards.gd")
const PREFIX := "mod154_"


static func _flow(c: TestSupport.Content, tag: String, sw: Dictionary = {}) -> GameFlow:
	var f := S.flow(c, PREFIX + tag)
	S.pass_tutorials(f)
	f.achievement_defs = GameFlow.load_achievements()
	f.settings = GameSettings.new()
	f.settle_switch = func(key: String) -> bool: return bool(sw.get(key, true))
	return f


static func _ids(got: Array) -> Array:
	var out: Array = []
	for d in got:
		out.append(String((d as AchievementDef).id))
	return out


static func _req(f: GameFlow, id: String) -> Dictionary:
	return {"id": id, "stamp": A.view(f)["stamp"]}


static func _row(v: Dictionary, id: String) -> Dictionary:
	for r in v["rows"]:
		if String(r["id"]) == id:
			return r
	return {}


static func run_split_view(t: TestCase) -> void:
	t.begin("MOD-154 · 按真实条件分组：图鉴组只有 codex_count / codex_has，其余不依赖；资格只读；原定义列表不因筛选改变")
	var c := GF._content()
	var f := _flow(c, "split", {M.KEY_CODEX: false})
	var sp := A.split(f.achievement_defs)
	t.eq(sp[A.CODEX], ["collector_10"], "图鉴组：收藏家")
	t.eq((sp[A.PLAIN] as Array).size() + 1, f.achievement_defs.size(), "其余都在不依赖组")
	for d in f.achievement_defs:
		t.eq(A.group_of(d), A.CODEX if Mod09Keys.CODEX_KINDS.has(d.kind) else A.PLAIN, "%s 分组按 kind" % d.id)
	var order_before: Array = []
	for d in f.achievement_defs:
		order_before.append(d.id)
	for i in 9:
		f.meta.codex["x%d" % i] = 1
	f.meta.codex["y"] = 1
	f.meta.extractions = 1
	var meta0 := JSON.stringify(f.meta.to_dict())
	var v := A.view(f)
	t.eq(JSON.stringify(f.meta.to_dict()), meta0, "资格只读：局外不动")
	t.eq(f._notes.size(), 0, "资格只读：不攒通知")
	t.eq(String(_row(v, "collector_10")["gate"]), A.PAUSED, "图鉴关：收藏家达成也暂停")
	t.check(bool(_row(v, "collector_10")["met"]), "（条件本身已满足）")
	t.eq(String(_row(v, "first_extract")["gate"]), A.MET, "不依赖图鉴的照常达成")
	var g := A.new()
	var r := g.grant(f, _req(f, "a"))
	t.check(bool(r["match"]), "授予 = 预演（%s）" % [r["got"]])
	t.check(not (r["got"] as Array).has("collector_10"), "图鉴关：收藏家没给")
	var order_after: Array = []
	for d in f.achievement_defs:
		order_after.append(d.id)
	t.eq(order_after, order_before, "宿主筛完原定义列表还原")
	t.check(bool(r["codex_same"]), "授予不动图鉴")
	S.cleanup(PREFIX + "split")


## 开局（标准行装）、背上两份纱布、走一步撤离、真实结算
static func _extract(t: TestCase, c: TestSupport.Content, f: GameFlow, seed_: int, out: Dictionary) -> RunState:
	var kit := GF._loadout(c, &"standard")
	f.begin(c.chapter, kit, seed_, [] as Array[int], null)
	var s := f.run
	if s == null:
		t.check(false, "开局")
		return null
	f.pick_spawn(s.map.entry_ids[0])
	f.step_to(s.map.neighbors(s.map.entry_ids[0])[0])
	S.settle(f)
	for i in 2:
		var inst := ItemInstance.create(c.items.get_def(&"bandage"))
		t.check(s.board.try_add(inst), "背上纱布 %d" % (i + 1))
	var n := 0
	for raw in s.board.items():
		if String((raw as ItemInstance).def.id) == "bandage":
			n += 1
	out["bandages"] = n
	s.force_extract()
	f._settle_run()
	return s


static func run_four_combos(t: TestCase) -> void:
	t.begin("MOD-154 · 图鉴 × 成就四组合的真实撤离：计数、点亮、奖励与解锁；同件多份、已有条目、首获；关成就不挡通关与补发难度解锁")
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var found := GF._seed_with(c, &"battle")
	var seed_ := int(found.get("seed", 3))
	var combos := {"on_on": [true, true], "codex_off": [false, true], "ach_off": [true, false], "off_off": [false, false]}
	var res := {}
	for tag in combos:
		var cx: bool = combos[tag][0]
		var ac: bool = combos[tag][1]
		var f := _flow(c, tag, {M.KEY_CODEX: cx, M.KEY_ACHIEVEMENTS: ac})
		for i in 8:
			f.meta.codex["old_%d" % i] = 1     # 已有 8 条（另造的旧记录）
		f.meta.codex["bandage"] = 1     # 纱布已有条目
		var codex_before: Dictionary = f.meta.codex.duplicate()
		var out := {}
		var s := _extract(t, c, f, seed_, out)
		if s == null:
			return
		t.check(f.result != null and f.result.is_extracted(), "%s：撤离结算" % tag)
		t.eq(f.meta.settled_runs.size(), 1, "%s：只结一次（通关不被挡）" % tag)
		t.eq(f.meta.extractions, 1, "%s：撤离计数" % tag)
		if cx:
			t.eq(int(f.meta.codex.get("bandage", 0)), int(codex_before["bandage"]) + int(out["bandages"]), "%s：同件多份（%d 份）→ 纱布逐份计数（已有条目不新点亮）" % [tag, int(out["bandages"])])
			t.check(int(f.last_absorbed.get("lit", 0)) >= 1, "%s：首获的点亮 %d" % [tag, int(f.last_absorbed.get("lit", 0))])
		else:
			t.eq(f.meta.codex, codex_before, "%s：图鉴关 → 旧记录原样、不点亮" % tag)
			t.eq(int(f.last_absorbed.get("lit", -1)), 0, "%s：点亮 0" % tag)
		t.eq(f.meta.has_achievement(&"first_extract"), ac, "%s：第一次回来" % tag)
		t.eq(f.meta.has_unlock(&"ach_first_extract"), ac, "%s：它的解锁" % tag)
		var collector := f.meta.has_achievement(&"collector_10")
		t.eq(collector, cx and ac, "%s：收藏家（图鉴组）" % tag)
		res[tag] = [f.meta.codex.size(), f.meta.achievements.size(), f.meta.unlocks.size()]
		# 之后两项都开回来：只按当时局外算，不补关停期间的图鉴事实
		var size_now := f.meta.codex.size()
		f.settle_switch = func(_key: String) -> bool: return true
		var g := A.new()
		var v := A.view(f)
		var r := g.grant(f, {"id": "after", "stamp": v["stamp"]})
		t.check(bool(r["match"]), "%s：开回来后授予 = 预演 %s" % [tag, r["got"]])
		t.eq(f.meta.codex.size(), size_now, "%s：开回来不补图鉴" % tag)
		t.eq(f.meta.has_achievement(&"collector_10"), cx, "%s：收藏家只在图鉴开着的那局攒够时才有" % tag)
		S.cleanup(PREFIX + tag)
	t.eq(res["on_on"][0], res["ach_off"][0], "成就关不影响图鉴计数")
	t.eq(res["codex_off"][0], res["off_off"][0], "图鉴关：两边一样只剩旧记录")


static func run_grant_once(t: TestCase) -> void:
	t.begin("MOD-154 · 一次授予：同号只调一次宿主；旧戳拒绝；再授予无新增；提示不重入；全部解锁不计")
	var c := GF._content()
	var f := _flow(c, "once")
	var rr := RunResult.new()
	rr.outcome = &"extracted"
	rr.chapter_id = c.chapter.id
	rr.value = 350
	rr.loot_net = 350
	rr.boss_cleared = true
	rr.battles_won = 4
	f.meta.absorb(rr)
	var v := A.view(f)
	t.check((v["will"] as Array).has("first_extract") and (v["will"] as Array).has("boss_slayer"), "预演：%s" % [v["will"]])
	var g := A.new()
	var a := g.grant(f, {"id": "g1", "stamp": v["stamp"]})
	t.check(bool(a["ok"]) and bool(a["match"]), "授予 = 预演 %s" % [a["got"]])
	t.eq(a["new_achievements"], a["got"], "新成就就是授予的那几枚")
	t.check((a["new_unlocks"] as Array).has("ach_first_extract"), "解锁跟着来")
	t.eq(int(a["notes_added"]), (a["got"] as Array).size(), "一枚一句提示")
	var b := g.grant(f, {"id": "g1", "stamp": v["stamp"]})
	t.check(bool(b["reused"]), "同号：返回第一次")
	t.eq(f._notes.size(), int(a["notes_added"]), "同号不重入提示")
	t.eq(String(g.grant(f, {"id": "g2", "stamp": v["stamp"]})["why"]), "stale", "旧戳拒绝")
	var n := f.take_notes().size()
	t.eq(n, int(a["notes_added"]), "提示取走一次")
	var c2 := g.grant(f, _req(f, "g3"))
	t.eq(c2["got"], [], "再授予：没有新增")
	t.eq(int(c2["notes_added"]), 0, "不再攒提示")
	t.eq(String(g.grant(f, {})["why"]), "no_id", "无号")
	f.meta.extractions = 3
	f.settings.unlock_all = true
	var v2 := A.view(f)
	t.eq(String(_row(v2, "extract_3")["gate"]), A.UNLOCK_ALL, "全部解锁：不计")
	t.eq(g.grant(f, _req(f, "g4"))["got"], [], "全部解锁：不授予")
	f.settings.unlock_all = false
	t.eq(g.grant(f, _req(f, "g5"))["got"], ["extract_3"], "关掉再授予：老手")
	S.cleanup(PREFIX + "once")


static func run_relogin_and_backfill(t: TestCase) -> void:
	t.begin("MOD-154 · 重新登录：存档往返后再授予无新增、成就不丢；关成就时补发难度解锁照常")
	var c := GF._content()
	var f := _flow(c, "relog")
	f.meta.extractions = 1
	var g := A.new()
	var first := g.grant(f, _req(f, "r1"))
	t.check((first["got"] as Array).has("first_extract"), "先拿到第一次回来")
	MetaSave.write(f.meta, f.meta_path)
	var f2 := _flow(c, "relog_b")
	f2.meta_path = f.meta_path
	f2.meta = MetaSave.read(c.items, f.meta_path, c.meta_rules)
	t.check(f2.meta.has_achievement(&"first_extract"), "读回：成就还在")
	var again := A.new().grant(f2, _req(f2, "r2"))
	t.eq(again["got"], [], "重新登录：不重复给")
	t.eq(String(_row(A.view(f2), "first_extract")["gate"]), A.DONE, "资格：done")
	# 关成就：补发难度解锁照常
	var diffs := GameFlow.load_difficulties()
	var d: DifficultyDef = null
	for x in diffs:
		if x.grants_unlock != &"":
			d = x
			break
	if d == null:
		t.check(false, "没有带解锁的难度")
		return
	var f3 := _flow(c, "relog_c", {M.KEY_ACHIEVEMENTS: false})
	f3.difficulties = diffs
	f3.meta.extractions = 2
	f3.meta.history.append({"outcome": "extracted", "difficulty": String(d.id)})
	var v3 := A.view(f3)
	t.eq(String(_row(v3, "first_extract")["gate"]), A.OFF, "成就关：off")
	var r3 := A.new().grant(f3, {"id": "r3", "stamp": v3["stamp"]})
	t.eq(r3["got"], [], "成就关：不授予")
	t.check((r3["new_unlocks"] as Array).has(String(d.grants_unlock)), "成就关：难度解锁照补（%s）" % d.grants_unlock)
	t.check(not f3.meta.has_achievement(&"first_extract"), "成就没记")
	var d3 := Mod154Run.dump(f3)
	t.eq((d3["mod154"]["rows"] as Array).size(), f3.achievement_defs.size(), "导出每枚一行")
	S.cleanup(PREFIX + "relog")
	S.cleanup(PREFIX + "relog_b")
	S.cleanup(PREFIX + "relog_c")
