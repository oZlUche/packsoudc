## MOD-03 信仰独立开关（docs/collaboration/推进/发布/功能开关与背包决策.md#m03）A1：
## 配置（独立键优先、旧 earth_trial 只作兼容输入、坏值、缺依赖、迁移、未知键）与出发快照；三神试用 8 组；
## 已确认拜访、账号偏好与首次发现不被开关改动；改信预览按快照；关后重开；演练目录每行各按自己的开关。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Hunt := preload("res://tests/run/test_p07_pantheon_play_hunt.gd")
const F := preload("res://core/run/p07/faith_switches.gd")
const PREFIX := "p07_pantheon_play_hunt"
const TRIALS: Array[String] = ["faith.earth.trial", "faith.hunt.trial", "faith.sun.trial"]


static func _switch(f: GameFlow, on: Array) -> void:
	f.settings.earth_trial = false
	for id in F.IDS:
		F.inject(f.settings, id, on.has(id))


## 这一局三项试用的状态是否建了：[大地, 狩猎, 日神]
static func _built(s: RunState) -> Array:
	return [not s.earth_trial.is_empty(), not s.hunt_run.is_empty(), not s.sun_run.is_empty()]


static func run_config(t: TestCase) -> void:
	t.begin("MOD-03 · 配置：默认全关；旧 earth_trial 只作兼容输入（全开）；独立键优先；坏值不启用；缺依赖只停那一项；旧文件迁移一次；未知键保留")
	var st := GameSettings.new()
	var r := F.resolve(st)
	t.check(F.IDS.all(func(id: String) -> bool: return not bool(r[id]["on"])), "默认八项全关（= 现行默认）")
	st.earth_trial = true
	r = F.resolve(st)
	t.check(F.IDS.all(func(id: String) -> bool: return bool(r[id]["on"]) and r[id]["why"] == F.WHY_LEGACY), "只有旧开关：八项按旧含义开，原因 legacy")
	F.inject(st, F.SUN_TRIAL, false)
	F.inject(st, F.HUNT_PRACTICE, "on")
	r = F.resolve(st)
	t.eq([r[F.SUN_TRIAL]["on"], r[F.SUN_TRIAL]["why"], r[F.HUNT_PRACTICE]["on"], r[F.HUNT_PRACTICE]["why"], r[F.EARTH_TRIAL]["on"]], [false, F.WHY_SET, false, F.WHY_BAD, true], "独立键压过旧开关；坏值不启用；其余照旧")
	r = F.resolve(st, {F.DEF_HUNT: false})
	t.eq([r[F.HUNT_TRIAL]["on"], r[F.HUNT_TRIAL]["why"], r[F.EARTH_TRIAL]["on"], r[F.CATALOG]["on"]], [false, F.WHY_MISSING + F.DEF_HUNT, true, true], "缺狩猎定义：只停狩猎，别的不动")
	var old := GameSettings.from_dict({"version": GameSettings.SAVE_VERSION, "earth_trial": true})
	t.eq(old.faith_switches.size(), F.IDS.size(), "旧文件只有 earth_trial：迁移成八个独立键")
	var mixed := GameSettings.from_dict({"version": GameSettings.SAVE_VERSION, "earth_trial": true, "faith_switches": {F.SUN_TRIAL: true, "faith.future": 1}})
	t.eq(mixed.faith_switches, {F.SUN_TRIAL: true, "faith.future": 1}, "有独立键：不再迁移，未知键留着")
	t.eq(GameSettings.from_dict(mixed.to_dict()).faith_switches, mixed.faith_switches, "存读往返")
	t.eq(F.read_snapshot({}, true), {F.EARTH_TRIAL: true, F.EARTH_AVOID: true, F.HUNT_TRIAL: true, F.SUN_TRIAL: true}, "旧远征存档：按出发时的总开关补")
	t.eq(F.report(GameSettings.new()).size(), 8, "开发设置表八行")


static func run_eight(t: TestCase) -> void:
	t.begin("MOD-03 A1 · 三神试用 8 组：每组只建开着的那几项，和单开那一项时一样；快照存读不变；中途改设置这一局不变；账号偏好与发现不动")
	var c := Hunt._content()
	var solo := []
	for i in 3:
		var f := Hunt._flow(c, false)
		_switch(f, [TRIALS[i]])
		var s := Hunt._depart(f, c, 41)
		solo.append(_built(s)[i] if s != null else false)
		Support.cleanup(PREFIX)
	t.check(solo.all(func(b: bool) -> bool: return b), "单开：大地、狩猎、日神各自建了试用状态")
	var bad := []
	for mask in 8:
		var on := []
		for i in 3:
			if mask & (1 << i):
				on.append(TRIALS[i])
		var f := Hunt._flow(c, false)
		_switch(f, on)
		var shares := [f.meta.earth_share.duplicate(true), f.meta.hunt_share.duplicate(true), f.meta.sun_share.duplicate(true)]
		var s := Hunt._depart(f, c, 41)
		if s == null:
			bad.append([mask, "start"])
			continue
		var want := [mask & 1 != 0, mask & 2 != 0, mask & 4 != 0]
		var got := _built(s)
		var snap := TRIALS.map(func(id: String) -> bool: return s.faith_on(id))
		_switch(f, [])     # 中途全关
		var after := TRIALS.map(func(id: String) -> bool: return s.faith_on(id))
		var back := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), c.chapter, c.items, c.enemies, c.sets)
		var same := back != null and TRIALS.all(func(id: String) -> bool: return back.faith_on(id) == s.faith_on(id))
		var shares_after := [f.meta.earth_share, f.meta.hunt_share, f.meta.sun_share]
		if got != want or snap != want or after != want or not same or shares_after != shares:
			bad.append([mask, got, snap, after, same])
		Support.cleanup(PREFIX)
	t.eq(bad, [], "8 组：只建开着的、快照与存读一致、中途改设置不影响这一局、账号偏好不动")


static func run_visit_and_reopen(t: TestCase) -> void:
	t.begin("MOD-03 A1 · 狩猎已确认拜访：关掉狩猎试用只续这一次；关大地、日神不影响狩猎；关后重开下一趟再建")
	var c := Hunt._content()
	var f := Hunt._flow(c, false)
	_switch(f, [F.HUNT_TRIAL])
	t.check(f.visit_god(Hunt.HUNT), "确认拜访狩猎")
	_switch(f, [F.EARTH_TRIAL, F.SUN_TRIAL])
	t.eq(f.faith_ready(), [Hunt.HUNT] as Array[StringName], "关狩猎试用：只续本档这次拜访")
	var s := Hunt._depart(f, c, 81)
	t.check(s != null and P07HuntRun.mine(s) and not s.faith_on(F.HUNT_TRIAL), "照原承诺带分标（快照里狩猎试用是关的）")
	t.check(s != null and not s.earth_trial.is_empty(), "大地试用照自己的开关（开着）")
	if s != null:
		Hunt._settle(f, s)
	t.check(f.meta.temples.has(Hunt.HUNT) and f.meta.visiting == &"", "结清拜访")
	_switch(f, [])
	var s2 := Hunt._depart(f, c, 82)
	t.check(s2 != null and _built(s2) == [false, false, false], "全关：下一趟什么都不建")
	if s2 != null:
		Hunt._settle(f, s2)
	_switch(f, TRIALS)
	var s3 := Hunt._depart(f, c, 83)
	t.check(s3 != null and TRIALS.all(func(id: String) -> bool: return s3.faith_on(id)) and not s3.earth_trial.is_empty(), "重开：下一趟按新配置再建")
	Support.cleanup(PREFIX)


static func run_catalog(t: TestCase) -> void:
	t.begin("MOD-03 A1 · 演练入口：三神各行按自己的演练开关；其余角色行归目录一项；全关不给目录；试用开关不影响演练")
	var c := Hunt._content()
	var f := Hunt._flow(c, false)
	var ids := func() -> Array: return P07PantheonPlay.rows(f).map(func(r: Dictionary) -> StringName: return r["id"])
	_switch(f, [])
	t.check(not P07PantheonPlay.open(f) and not P07PantheonGroups.open(f), "全关：不给目录")
	_switch(f, [F.HUNT_PRACTICE])
	t.eq(ids.call(), [P07PantheonPlay.HUNT], "只开狩猎演练：目录只有狩猎")
	_switch(f, [F.SUN_PRACTICE, F.EARTH_TRIAL, F.HUNT_TRIAL])
	t.eq(ids.call(), [P07PantheonPlay.SUN], "试用开关不带出演练行")
	_switch(f, [F.CATALOG])
	t.check(not (ids.call() as Array).has(P07PantheonPlay.EARTH) and not (ids.call() as Array).has(P07PantheonPlay.HUNT) and P07PantheonGroups.open(f), "只开其余角色：三神行都不列，目录照开")
	_switch(f, [F.EARTH_PRACTICE, F.HUNT_PRACTICE, F.SUN_PRACTICE, F.CATALOG])
	var all_ids: Array = ids.call()
	t.check(all_ids.has(P07PantheonPlay.EARTH) == f.faith_switch(F.EARTH_PRACTICE) and all_ids.has(P07PantheonPlay.HUNT) and all_ids.has(P07PantheonPlay.SUN), "全开：三神行都在（大地要盾与示例牌在）")
	t.check(not f.earth_avoid_open(), "暂避关着：万神院不给「下次暂避」")
	Support.cleanup(PREFIX)
