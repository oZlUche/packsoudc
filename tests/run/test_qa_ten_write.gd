## QA-Action-Ledger#ten-write（L1-18 探头与趁乱脱身的写档）：写档没成功就不算 ——
## 探头：整局退回付之前（时间、倒计时、洞察、已探、站位都回去），地图重建并带上没付成的那一次；撤去挡写后再付才算，只算一次。
## 趁乱脱身：次数账、十牌记录（判定、出过手）、待战放回原样，不回地图、不开战；撤去挡写后原样再按，按同一掷真正执行一次，之后回放。
## 构造部分（明写）：持牌直接写进本趟的无信记录；趁乱脱身成败两侧各取一个让取样落在那一侧的本局种子（取样只由种子、敌人、遭遇号定）。
extends RefCounted

const E := preload("res://tests/run/test_p07_encounter_actions.gd")
const S := preload("res://tests/run/test_p07_theft_settlement.gd")
const TT := preload("res://tests/run/test_p07_andreus_ten.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")


## 挡写 = 在写档要用的临时文件位置放一个空目录（上一次没撤掉的先撤，免得连累同前缀的别的套件）
static func _block(t: TestCase, f: GameFlow) -> String:
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.save_path))
	if DirAccess.dir_exists_absolute(tmp):
		DirAccess.remove_absolute(tmp)
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "挡住局内档的写入")
	return tmp


static func _unblock(t: TestCase, tmp: String) -> void:
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去挡写")


static func _disk(f: GameFlow) -> RunState:
	return RunSave.read(f.run.items, f.run.enemies, f.run.sets, f.save_path)


## 探头会动到的：时间、已探、洞察、站位
static func _probe_state(run: RunState, tid: int) -> Array:
	var tgt := run.map.get_node(tid)
	return [run.travel.clock.total, P07AndreusTen.probe_paid(run, tgt), P07AndreusTen.insight(run, tgt), run.travel.current_id]


static func run_probe_save_fail(t: TestCase) -> void:
	t.begin("QA-Action-Ledger · L1-18 探头：写档失败 = 没付，整局退回付之前；地图重建带上那一次；撤去挡写后再付才算，只算一次")
	var c := TT._content()
	var f := E._begin(c, &"andreus", true)
	if f == null:
		t.check(false, "开得了局")
		return
	TT._hold(f.run, ["01S3"])
	var tri := TT._triple(f.run)
	if tri.is_empty():
		t.check(false, "找得到 X—A—T")
		return
	TT._put_at(f, tri[1])
	var tid := (tri[2] as MapNode).id
	t.check(f.save(), "站到旁边先存一次")
	var old := f.run
	var before := _probe_state(f.run, tid)
	t.eq([int(before[1]), int(before[2])], [0, 0], "付之前：没探、洞察 0")
	var tmp := _block(t, f)
	t.eq(f.ten_probe(tid, 2), P07AndreusTen.X_SAVE, "写档失败：不报付了")
	t.check(f.run != old and f.run != null, "整局换成付之前那一份")
	t.eq(_probe_state(f.run, tid), before, "时间、已探、洞察、站位都回到付之前")
	t.eq(P07AndreusTen.probe_why(f.run, f.run.map.get_node(tid), 2), "", "还能付（不算补买）")
	t.eq([f.screen, bool(f.last_payload.get("rebuild", false)), f.last_payload.get("probe_failed", {})],
		[GameFlow.Screen.MAP, true, {"target": tid, "n": 2}], "回地图、整页重建，带上没付成的目标和点数")
	var disk := _disk(f)
	t.check(disk != null and _probe_state(disk, tid) == before, "盘上仍是付之前")
	t.eq(f.ten_probe(tid, 2), P07AndreusTen.X_SAVE, "仍挡着再付：照样没付")
	t.eq(_probe_state(f.run, tid), before, "照样原样（不连扣两次时间）")
	_unblock(t, tmp)
	t.eq(f.ten_probe(tid, 2), "", "撤去后再付：付了")
	var now := _probe_state(f.run, tid)
	t.eq([int(now[0]) - int(before[0]), int(now[1]), int(now[2])], [2, 2, 2], "只走 2 步的时间、已探 2、洞察 2")
	t.eq(P07AndreusTen.probe_why(f.run, f.run.map.get_node(tid), 1), P07AndreusTen.X_PROBED, "之后不能补买")
	disk = _disk(f)
	t.check(disk != null and _probe_state(disk, tid) == now, "盘上也付了")


## 趁乱脱身会动到的：次数账与停留点、十牌记录、待战、所在屏
static func _chaos_state(f: GameFlow) -> Array:
	var run := f.run
	return [run.encounter_actions.duplicate(true), run.andreus_ten.duplicate(true), run.events.pending_battle.duplicate(true), f.screen]


## 偷到、拿走、回原页；本局种子换成让这一掷落在 [param go] 那一侧的（找不到 = null）
static func _ready_page(c: TestSupport.Content, go: String) -> GameFlow:
	var f := S._at_point(c, TT.SPOILS)
	if f == null:
		return null
	var run := f.run
	TT._hold(run, ["01S5"])
	var res := f.steal(f.steal_view())
	if not bool(res.get("ok", false)) or (res.get("offer", []) as Array).is_empty():
		return null
	f.steal_pick(String(res["offer"][0]))
	f.take_all_loot()
	var v := f.chaos_view()
	if String(v["why"]) != "":
		return null
	var k := P07AndreusTen.key_of(run, S._node(f))
	for s in range(1, 400):
		if T.lands(int(v["pct"]), T.roll_of(T.fresh(k, s), int(v["enc"]))) == (go == T.GO_STAY):
			run.run_seed = s
			return f
	return null


static func run_chaos_save_fail(t: TestCase) -> void:
	t.begin("QA-Action-Ledger · L1-18 趁乱脱身：写档失败 = 没判，次数账、十牌记录、待战放回，不回地图不开战；撤去后原样再按同一掷真正执行一次")
	var c := TT._content()
	for go in [T.GO_STAY, T.GO_FIGHT]:
		var f := _ready_page(c, go)
		t.not_null(f, "%s：偷到、拿走、回原页" % go)
		if f == null:
			continue
		var node := S._node(f)
		var v := f.chaos_view()
		t.check(f.save(), "%s：先存一次（盘上待战）" % go)
		var before := _chaos_state(f)
		var tmp := _block(t, f)
		var res := f.chaos_escape(v)
		var r1 := int(res["roll"])
		t.eq([bool(res["ok"]), String(res["why"]), String(res["go"]), bool(res["replay"])], [false, P07AndreusTen.X_SAVE, "", false],
			"%s：写档失败，不报成功" % go)
		t.eq(_chaos_state(f), before, "%s：次数账、十牌记录、待战、页面都放回原样" % go)
		t.eq([f.screen, String(f.chaos_view()["why"])], [GameFlow.Screen.PREBATTLE, ""], "%s：仍在战前屏、这一页还能按" % go)
		var disk := _disk(f)
		t.check(disk != null and not disk.events.pending_battle.is_empty() and not (disk.andreus_ten.get("chaos", {}) as Dictionary).has(
			P07AndreusTen.key_of(disk, node)), "%s：盘上仍待战、没有这一次判定" % go)
		var again := f.chaos_escape(v)
		t.eq([bool(again["ok"]), String(again["why"]), int(again["roll"])], [false, P07AndreusTen.X_SAVE, r1], "%s：仍挡着再按：照样没判" % go)
		t.eq(_chaos_state(f), before, "%s：照样原样" % go)
		_unblock(t, tmp)
		var ok := f.chaos_escape(v)
		t.eq([bool(ok["ok"]), String(ok["go"]), int(ok["roll"]), bool(ok["replay"])], [true, go, r1, false],
			"%s：撤去后原样再按：同一掷（%d 对 %d%%），真正执行一次" % [go, r1, int(ok["pct"])])
		if go == T.GO_STAY:
			t.eq([f.screen, P07EncounterActions.stay_node(f.run) == node, f.run.events.pending_battle.is_empty()],
				[GameFlow.Screen.MAP, true, true], "留点：回地图、站在原点、待战清掉")
			disk = _disk(f)
			t.check(disk != null and disk.events.pending_battle.is_empty() and int(disk.encounter_actions.get("stay", -1)) == node.id,
				"盘上也留点了")
		else:
			t.check(f.run.events.pending_battle.is_empty() or f.screen != GameFlow.Screen.PREBATTLE, "开战：立刻开打")
		var rep := P07AndreusTen.chaos(f.run, v)
		t.eq([bool(rep["replay"]), int(rep["roll"]), String(rep["go"])], [true, r1, go], "%s：之后同一确认：回放首次结果" % go)
		var tries: Dictionary = ((f.run.andreus_ten.get("chaos", {}) as Dictionary).get(P07AndreusTen.key_of(f.run, node), {}) as Dictionary).get(
			"tries", {})
		t.eq(tries.size(), 1, "%s：只判了一次" % go)
