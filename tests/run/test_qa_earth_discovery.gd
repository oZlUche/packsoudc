## QA-Earth-Discovery（fix-02 r1）：改信后的旧战报、同一结果跨场重投、读档坏值与旧页面开关。
## 1B 当前不奉大地时迟到的普通传递不再记「可试用」；改信前已合法记下的机会保留。
## 1D 同一场结果第一次收下时定下战斗标识；之后又打了别的场再重收这一场，沿用原键，不新增事件、不给新机会。
## 1F 局内偏好只认真布尔 true 且与本局 1B 状态一致；1B 状态读档整体校验，坏了按旧档（无试用）。
## 预期照原单手写，不从被测函数生成
extends RefCounted

const E := preload("res://tests/run/test_p07_earth_events.gd")
const Skills := preload("res://tests/run/test_character_skills.gd")


static func _state(faith: String) -> Dictionary:
	return {"save_key": "slot:1", "faith": faith, "discovered": false, "prefer": false, "offerable": false, "run_key": "r1", "past_runs": [],
		"trial_run": "", "offer_window": "", "skipped_window": "", "seen": ["run|r1"]}


static func _transfer(key: String, faith: String = "earth") -> Dictionary:
	return {"save_key": "slot:1", "run_key": "r1", "event_key": key, "source": "battle", "kind": "transfer", "mode": "normal", "faith": faith,
		"settled": true, "to_other": true, "borrowed": false, "gain": 1}


static func _ev(kind: String, key: String, fields: Dictionary) -> Dictionary:
	var e := {"save_key": "slot:1", "run_key": "r1", "event_key": key, "source": "run" if kind == "faith_change" else "pick", "kind": kind}
	e.merge(fields, true)
	return e


static func run_stale_report_after_faith(t: TestCase) -> void:
	t.begin("QA-Earth-Discovery 1B：改信太阳后迟到的大地普通传递不新增试用机会；切回大地下一窗口也不给；改信前已取得的机会保留")
	var s := _state("earth")
	var r := P07EarthDiscovery.advance(s, _ev("faith_change", "faith|1|sun", {"faith": "sun"}))
	s = r["next"]
	r = P07EarthDiscovery.advance(s, _transfer("earth|1|r1|5:9:1|1>2"))
	t.eq(r["reason"], P07EarthDiscovery.REASON_NOT_EARTH, "改信后的旧战报：不认")
	t.eq(bool(r["next"]["offerable"]), false, "不记可试用")
	t.check(not (r["next"]["seen"] as Array).has("earth|1|r1|5:9:1|1>2"), "也不占这个事件键")
	s = r["next"]
	s = P07EarthDiscovery.advance(s, _ev("faith_change", "faith|2|earth", {"faith": "earth"}))["next"]
	t.eq(P07EarthDiscovery.advance(s, _ev("pick_window", "window|pick|1", {"window_key": "pick|1"}))["reason"], P07EarthDiscovery.REASON_NO_OFFER, "切回大地：下一窗口不给")
	# 对照：大地时真实传递 → 可试用；改信再回来照样给
	var c := _state("earth")
	c = P07EarthDiscovery.advance(c, _transfer("earth|1|r1|5:9:1|1>2"))["next"]
	t.eq(bool(c["offerable"]), true, "对照：奉大地时的传递记可试用")
	c = P07EarthDiscovery.advance(c, _ev("faith_change", "faith|1|sun", {"faith": "sun"}))["next"]
	t.eq(bool(c["offerable"]), true, "改信不丢已取得的机会")
	c = P07EarthDiscovery.advance(c, _ev("faith_change", "faith|2|earth", {"faith": "earth"}))["next"]
	t.eq(P07EarthDiscovery.advance(c, _ev("pick_window", "window|pick|1", {"window_key": "pick|1"}))["reason"], P07EarthDiscovery.REASON_OFFER, "切回大地：下一窗口给试用")


## 地图上第 [param nth] 处有敌人的普通战斗点（排除 [param skip]）
static func _battle_nodes(run: RunState) -> Array:
	var out: Array = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"battle" and EnemyKit.has_enemy(n.content):
			out.append(n)
	return out


static func run_rereceive_after_other_battle(t: TestCase) -> void:
	t.begin("QA-Earth-Discovery 1D：先收 A、再打 B 收 B、再重投 A —— A 沿用原键，不新增事件、不改 1B 状态；B 照常有自己的键")
	var s := E._setup(81, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局、摆两面盾")
		return
	var run: RunState = s["run"]
	P07EarthTrial.start(run, 1, null)
	var nodes := _battle_nodes(run)
	t.check(nodes.size() >= 2, "地图上至少两处战斗点（%d）" % nodes.size())
	if nodes.size() < 2:
		run.dispose()
		return
	var na: MapNode = nodes[0]
	var won_a := run.events.fight_content(na, &"battle", na.content)
	var lb_a: Dictionary = run.events.last_battle
	var got_a := P07EarthEvents.receive(run, 1, lb_a, won_a)
	t.eq(got_a.size(), 1, "A 一条传递")
	if got_a.size() != 1:
		run.dispose()
		return
	var key_a := String(got_a[0]["key"])
	P07EarthTrial.on_battle(run, got_a)
	var nb: MapNode = nodes[1]
	var won_b := run.events.fight_content(nb, &"battle", nb.content)
	var got_b := P07EarthEvents.receive(run, 1, run.events.last_battle, won_b)
	t.eq(got_b.size(), 1, "B 一条传递")
	var key_b := String(got_b[0]["key"]) if got_b.size() == 1 else ""
	t.check(key_b != key_a and key_b != "", "B 的键和 A 不同")
	P07EarthTrial.on_battle(run, got_b)
	var ledger := run.earth_events.duplicate(true)
	var trial := run.earth_trial.duplicate(true)
	var again := P07EarthEvents.receive(run, 1, lb_a, won_a)
	t.eq(again.map(func(e: Dictionary) -> String: return String(e["key"])), [key_a], "重投 A：还是 A 的原键")
	t.eq(run.earth_events, ledger, "不新增事件")
	P07EarthTrial.on_battle(run, again)
	t.eq(run.earth_trial, trial, "交给 1B：认得是重复，状态不变")
	run.dispose()


static func run_load_bad_values(t: TestCase) -> void:
	t.begin("QA-Earth-Discovery 1F：局内偏好非布尔、与本局 1B 状态不一致、窗口键不是字符串都不凭空给「选用」；1B 状态坏了按旧档")
	var trial := {"discovered": true, "prefer": true}
	t.eq(P07EarthMemory.load_pref({"prefer": true, "offer": "pick|1", "skipped": "", "joined": false}, trial),
		{"prefer": true, "offer": "pick|1", "skipped": "", "joined": false}, "对照：合法偏好照读")
	for bad in [1, "true", 1.0, [true]]:
		t.eq(P07EarthMemory.load_pref({"prefer": bad}, trial), {}, "prefer = %s（非布尔）：当没开" % JSON.stringify(bad))
	t.eq(P07EarthMemory.load_pref({"prefer": true}, {"discovered": true, "prefer": false}), {}, "本局开局时没开偏好：当没开")
	t.eq(P07EarthMemory.load_pref({"prefer": true}, {"discovered": false, "prefer": false}), {}, "本局开局时没发现：当没开")
	t.eq(P07EarthMemory.load_pref({"prefer": true}, {}), {}, "没有本局状态：当没开")
	var odd := P07EarthMemory.load_pref({"prefer": true, "offer": 3, "skipped": ["pick|1"], "joined": "yes"}, trial)
	t.eq([odd["offer"], odd["skipped"], odd["joined"]], ["", "", false], "窗口键、选用不是该有的类型：清空，不让旧邀请生效")
	# 1B 状态
	var good := _state("earth")
	t.eq(P07EarthTrial.load_state(good), good, "对照：合法 1B 状态照读")
	var cases := {
		"prefer 不是布尔": func(x: Dictionary) -> void: x["prefer"] = 1,
		"没发现却开了偏好": func(x: Dictionary) -> void: x["prefer"] = true,
		"试用局不是本局": func(x: Dictionary) -> void: x["trial_run"] = "r0",
		"窗口键不是字符串": func(x: Dictionary) -> void: x["offer_window"] = 7,
		"事件键重复": func(x: Dictionary) -> void: x["seen"] = ["a", "a"],
		"缺档键": func(x: Dictionary) -> void: x.erase("save_key"),
	}
	for name in cases:
		var bad := good.duplicate(true)
		(cases[name] as Callable).call(bad)
		t.eq(P07EarthTrial.load_state(bad), {}, "%s：按旧档（无试用）" % name)
	# 真读档：存档里偏好写成 1、本局状态没开偏好 → 读回没有偏好快照
	var s := E._setup(102, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	P07EarthTrial.start(run, 1, null)
	var d := run.to_dict()
	d["earth_pref"] = {"prefer": 1, "offer": "pick|1", "skipped": "", "joined": true}
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(d)), run.chapter, run.items, run.enemies)
	t.check(back != null and not back.earth_trial.is_empty(), "读回：本局 1B 状态在")
	t.eq(back.earth_pref if back != null else {"x": 1}, {}, "读回：存档里多写的偏好不生效")
	t.check(back != null and not P07EarthTrial.active(back), "读回：没有凭空加入")
	# 存档里偏好写成 true，但本局 1B 状态（出发时快照）没开偏好 → 也不生效
	d["earth_pref"] = {"prefer": true, "offer": "pick|1", "skipped": "", "joined": true}
	var back2 := RunState.from_dict(JSON.parse_string(JSON.stringify(d)), run.chapter, run.items, run.enemies)
	t.check(back2 != null and not bool(back2.earth_trial.get("prefer", false)), "读回：本局状态没开偏好")
	t.eq(back2.earth_pref if back2 != null else {"x": 1}, {}, "读回：与本局状态不一致的偏好不生效")
	t.check(back2 != null and not P07EarthTrial.active(back2), "读回：没有凭空加入（二）")
	if back2 != null:
		back2.dispose()
	run.dispose()
