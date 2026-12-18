extends RefCounted
## MOD-156：核心战首胜、存盘与下一张地图解锁。真实 GameFlow、真实章节后继、真实局内 / 局外存档写入与失败

const P01 := preload("res://tests/run/test_p01_first_clear.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const S := preload("res://tests/run/flow_support.gd")
const C := preload("res://core/run/mod_156/mod156_clear.gd")
const RUINS := &"free_mode"
const CLOCK := &"clockwork_hourglass"
const BAD := "user://mod156_missing_dir/x.json"


static func _req(f: GameFlow, id: String, extra: Dictionary = {}) -> Dictionary:
	var r := {"id": id, "stamp": C.status(f)["stamp"]}
	r.merge(extra, true)
	return r


## 开局到核心、打赢但不往下走（不经宿主的检查点）
static func _won(c: TestSupport.Content, id: StringName = RUINS) -> GameFlow:
	var f := P01._fresh(c)
	if id == CLOCK:
		f.meta.grant_unlock(&"main:clockwork_hourglass")
	var n := P01._start(f, id, f.difficulty_of(&"normal"))
	if n == null:
		return null
	f.run.events._settle_won(n, &"core", n.content)
	return f


static func run_status_commit(t: TestCase) -> void:
	t.begin("MOD-156 · 资格只读、一次提交：首胜、实际新增解锁与待提示一次写进局外；重复提交不叠加；同号与旧戳")
	var c := Base._content()
	var f := P01._fresh(c)
	var n := P01._start(f, RUINS, f.difficulty_of(&"normal"))
	t.not_null(n, "到核心")
	var s0 := C.status(f)
	t.eq(String(s0["why"]), C.WHY_NOT_CLEARED, "还没打赢")
	f.run.events._settle_won(n, &"core", n.content)
	var meta0 := MetaSave.to_text(f.meta)
	var s1 := C.status(f)
	t.eq(MetaSave.to_text(f.meta), meta0, "资格只读")
	t.check(bool(s1["eligible"]) and bool(s1["host_eligible"]), "可提交（与宿主资格一致）")
	t.eq([s1["successor"], s1["unlock_key"], s1["will_unlock"], s1["will_prompt"]], ["clockwork_hourglass", "main:clockwork_hourglass", true, true], "原后继、会新增解锁与提示")
	t.check(bool(s1["commit_now"]), "局还没结束：可在局内提交")
	var g := C.new()
	var a := g.commit(f, _req(f, "c1"))
	t.check(bool(a["ok"]), "提交成功")
	t.eq(a["added"], {"cleared": ["free_mode"], "unlocks": ["main:clockwork_hourglass"], "pending": ["clockwork_hourglass"]}, "本次新增")
	var back := P01._reload(c)
	t.eq([P01._ids(back), back.meta.pending_maps], [[RUINS, CLOCK], [CLOCK]], "局外档已写：读回开了沙漏、有提示")
	t.check(FileAccess.file_exists(f.save_path), "局内档先写")
	var b := g.commit(f, _req(f, "c2"))
	t.eq(String(b["why"]), C.WHY_ALREADY, "再提交：已通关")
	t.eq(f.meta.pending_maps, [CLOCK], "不叠加")
	t.check(bool(g.commit(f, {"id": "c1"})["reused"]), "同号：返回第一次")
	t.eq(String(g.commit(f, {"id": "c3", "stamp": s1["stamp"]})["why"]), "stale", "旧戳拒绝")
	t.eq(String(g.commit(f, {})["why"]), "no_id", "无号")
	f.run.dispose()
	S.cleanup(P01.SLOT)


static func run_write_failures(t: TestCase) -> void:
	t.begin("MOD-156 · 局内档写失败不提交；局外档写失败只撤本次（旧提示顺序不动）；修好后重试成功")
	var c := Base._content()
	var f := _won(c)
	if f == null:
		t.check(false, "到核心")
		return
	f.meta.pending_maps.append(&"old_a")
	var unlocks0 := f.meta.unlocks.duplicate()
	var run_path := f.save_path
	var meta_path := f.meta_path
	var g := C.new()
	f.save_path = BAD
	var a := g.commit(f, _req(f, "r1"))
	t.eq(String(a["why"]), "run_write_failed", "局内档没写成")
	t.check(f.meta.core_clears.is_empty() and f.meta.pending_maps == [&"old_a"], "什么都没记")
	f.save_path = run_path
	f.meta_path = BAD
	var b := g.commit(f, _req(f, "r2"))
	t.eq(String(b["why"]), "meta_write_failed", "局外档没写成")
	t.eq(b["undone"]["pending"], ["clockwork_hourglass"], "撤掉的就是本次那条")
	t.eq([f.meta.core_clears, f.meta.unlocks, f.meta.pending_maps], [[] as Array[StringName], unlocks0, [&"old_a"] as Array[StringName]], "只撤本次，旧提示原位")
	f.meta_path = meta_path
	var r := g.commit(f, _req(f, "r3"))
	t.check(bool(r["ok"]), "修好后重试成功")
	t.eq(f.meta.pending_maps, [&"old_a", CLOCK], "旧提示在前，新的接在后")
	f.run.dispose()
	S.cleanup(P01.SLOT)


static func run_no_successor_and_unlocked(t: TestCase) -> void:
	t.begin("MOD-156 · 无后继：只记首胜、不解锁不提示；后继已解锁：记首胜、不重复解锁、不提示")
	var c := Base._content()
	var f := _won(c, CLOCK)
	if f == null:
		t.check(false, "沙漏到核心")
		return
	var s := C.status(f)
	t.eq([s["successor"], s["will_unlock"], s["will_prompt"]], ["", false, false], "沙漏：无后继")
	var a := C.new().commit(f, _req(f, "n1"))
	t.eq(a["added"], {"cleared": ["clockwork_hourglass"], "unlocks": [], "pending": []}, "只记首胜")
	f.run.dispose()
	var g := _won(c)
	g.meta.grant_unlock(&"main:clockwork_hourglass")
	var s2 := C.status(g)
	t.check(bool(s2["eligible"]) and not bool(s2["will_unlock"]), "已有解锁：仍可记首胜，不新增")
	var b := C.new().commit(g, _req(g, "n2"))
	t.eq(b["added"], {"cleared": ["free_mode"], "unlocks": [], "pending": []}, "不重复解锁、不提示")
	g.run.dispose()
	S.cleanup(P01.SLOT)


static func run_lose_after_win(t: TestCase) -> void:
	t.begin("MOD-156 · 首胜后战败：首胜权益保留、撤离才给的不给；无战利品直接结局由局终同一次提交；只提示一次")
	var c := Base._content()
	var d := GameFlow.load_difficulties().filter(func(x: DifficultyDef) -> bool: return x.grants_unlock != &"")[0] as DifficultyDef
	var f := P01._fresh(c)
	var n := P01._start(f, RUINS, d)
	P01._win(f, n)     # 经宿主检查点
	t.eq(f.meta.core_clears, [RUINS], "宿主检查点已记首胜")
	f.run.fail(&"test")
	f.resume()
	var r := C.rights(f)
	t.check(bool(r["first_win"]["core_clear"]) and bool(r["first_win"]["main_unlock"]), "首胜权益保留")
	t.eq(bool(r["extract_only"]["difficulty_unlock:" + String(d.grants_unlock)]), false, "难度解锁（撤离才给）没给")
	t.eq(int(r["extract_only"]["formal_extractions"]), 0, "正式撤离数不涨")
	t.eq(f.meta.pending_maps, [CLOCK], "提示一条")
	f.run.dispose()
	# 无战利品：打赢后不往下走、直接结局 → 局终 _record_core_clear 同一次提交
	var g := _won(c)
	t.check(g.meta.core_clears.is_empty(), "还没提交")
	g.run.fail(&"test")
	g.resume()
	t.eq([g.meta.core_clears, g.meta.pending_maps], [[RUINS] as Array[StringName], [CLOCK] as Array[StringName]], "局终补上首胜与提示")
	t.eq(String(C.new().commit(g, _req(g, "x"))["why"]), C.WHY_ALREADY, "结局后提交：已通关")
	g.run.dispose()
	S.cleanup(P01.SLOT)


static func run_switches_dont_block(t: TestCase) -> void:
	t.begin("MOD-156 · 成就、图鉴、日志全关不挡开图：首胜、解锁、提示照记；资格不读这些开关")
	var c := Base._content()
	var f := _won(c)
	if f == null:
		t.check(false, "到核心")
		return
	f.settle_switch = func(_key: String) -> bool: return false
	var s := C.status(f)
	t.check(bool(s["eligible"]) and bool(s["will_unlock"]), "全关：资格照旧")
	f.run.force_extract()
	f.resume()
	t.eq([f.meta.core_clears, f.meta.pending_maps], [[RUINS] as Array[StringName], [CLOCK] as Array[StringName]], "全关撤离：首胜与提示照记")
	t.check(f.meta.has_unlock(&"main:clockwork_hourglass"), "沙漏解锁")
	t.check(f.meta.achievements.is_empty(), "（成就确实关着）")
	f.run.dispose()
	S.cleanup(P01.SLOT)


static func run_ack_and_restart(t: TestCase) -> void:
	t.begin("MOD-156 · 确认提示：写失败原位放回、旧顺序不变；重复确认拒绝；重启再结算不弹第二次")
	var c := Base._content()
	var f := _won(c)
	if f == null:
		t.check(false, "到核心")
		return
	f.meta.pending_maps.append(&"old_a")
	var g := C.new()
	t.check(bool(g.commit(f, _req(f, "k0"))["ok"]), "提交")
	t.eq(f.meta.pending_maps, [&"old_a", CLOCK], "两条提示")
	var path := f.meta_path
	f.meta_path = BAD
	var a := g.ack(f, _req(f, "k1", {"map": "clockwork_hourglass"}))
	t.eq(String(a["why"]), "meta_write_failed", "确认没写成")
	t.eq(f.meta.pending_maps, [&"old_a", CLOCK], "原位放回")
	f.meta_path = path
	t.check(bool(g.ack(f, _req(f, "k2", {"map": "clockwork_hourglass"}))["ok"]), "重试确认")
	t.eq(f.meta.pending_maps, [&"old_a"], "只剩旧的")
	t.eq(String(g.ack(f, _req(f, "k3", {"map": "clockwork_hourglass"}))["why"]), "not_pending", "重复确认拒绝")
	t.check(f.save(), "存局内档")
	f.run.dispose()
	var h := P01._reload(c)
	t.check(h.continue_run(), "重启续玩（宿主再走检查点）")
	t.eq(h.meta.pending_maps, [&"old_a"], "不弹第二次")
	t.eq(String(C.status(h)["why"]), C.WHY_ALREADY, "资格：已通关")
	t.eq(Mod156Run.dump(h)["mod156"]["cleared"], ["free_mode"], "导出")
	h.run.dispose()
	S.cleanup(P01.SLOT)
