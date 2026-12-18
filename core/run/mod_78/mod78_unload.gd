## MOD-78 A2：03S4 卸货单独开关。背包里选定一件后按趟（章）、物品标识（货键 + 物品 id）与布局版本（这一趟取放的次数 + 携带顺序）
## 绑定；每场开打时先核开关与绑定，再用原 [method P07BrutusLoad.unload_why] 经原 [method P07BrutusLoadFight.plan_of] 复核。
## 关着、坏值、服务不在、换趟、换件、卸下、布局改过或原规则不认 → 只跳过卸货（s4 为空，与原版「没选」一致），照常开战。
## 样例限制：原演练的货只有货键、没有实例编号；同名货卸下再捡回算新布局，绑定失效，不自动换绑。
## 盾、大件格挡、03P3 与格数、负重、战后携带全按原规则；本层不改原演练记录。
class_name Mod78Unload
extends RefCounted

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const M := preload("res://core/run/faith/p07_brutus_load_maps.gd")
const F := preload("res://core/run/faith/p07_brutus_load_fight.gd")

const OK := ""
const NO_PICK := "no_pick"           # 没选（或旧档没有绑定证据）
const TRIP := "trip"                 # 绑定是别的趟（章）选的
const LAYOUT := "layout"             # 选定后背包取放过（含同名货卸下再捡回）
const UNKNOWN := "unknown"           # 不是原演练的货键

const LAYOUT_ACTS := ["open", "drop", "pick", "chapter"]


static func new_state() -> Dictionary:
	return {"v": 1, "bind": {}}


## 这一趟的标识（原演练一章 = 一趟）
static func trip_of(p: P07BrutusLoadPractice) -> String:
	return "c%d" % p.chapter()


## 布局版本：这一趟起改过背包的次数（开局、卸下、捡起、换章）+ 携带顺序
static func layout_of(p: P07BrutusLoadPractice) -> String:
	var n := 0
	for row in p.record["log"]:
		if LAYOUT_ACTS.has(String((row as Dictionary).get("act", ""))):
			n += 1
	var keys: Array[String] = []
	for k in p.carried():
		keys.append(String(k))
	return "r%d|%s" % [n, ",".join(keys)]


## 选卸哪件（只读判定：不行就什么也不写）。{ok, why, bind}
static func choose(p: P07BrutusLoadPractice, cfg: Mod78Config, st: Dictionary, key: String) -> Dictionary:
	if not cfg.on(Mod78Keys.UNLOAD):
		return {"ok": false, "why": cfg.why(Mod78Keys.UNLOAD), "bind": {}}
	if not M.GOODS.has(key):
		return {"ok": false, "why": UNKNOWN, "bind": {}}
	var why := R.unload_why(p.held(), M.good(key), p.carried())
	if why != R.W_OK:
		return {"ok": false, "why": why, "bind": {}}
	var bind := {"trip": trip_of(p), "key": key, "id": String(M.good(key)["id"]), "layout": layout_of(p)}
	st["bind"] = bind
	return {"ok": true, "why": OK, "bind": bind.duplicate()}


## 取消选择
static func clear(st: Dictionary) -> void:
	st["bind"] = {}


## 开打前核绑定（只读）。{s4: 能卸的货键或空, why}
static func check(p: P07BrutusLoadPractice, cfg: Mod78Config, st: Dictionary) -> Dictionary:
	var b: Dictionary = st.get("bind", {}) if st.get("bind") is Dictionary else {}
	var key := String(b.get("key", ""))
	if not cfg.on(Mod78Keys.UNLOAD):
		return {"s4": "", "why": cfg.why(Mod78Keys.UNLOAD), "pick": key}
	if key == "":
		return {"s4": "", "why": NO_PICK, "pick": ""}
	if not M.GOODS.has(key) or String(b.get("id", "")) != String(M.good(key)["id"]):
		return {"s4": "", "why": UNKNOWN, "pick": key}
	if String(b.get("trip", "")) != trip_of(p):
		return {"s4": "", "why": TRIP, "pick": key}
	if String(b.get("layout", "")) != layout_of(p):
		return {"s4": "", "why": LAYOUT, "pick": key}
	return {"s4": key, "why": OK, "pick": key}


## 开场计划（锁定这一场）：绑定通过后用原 plan_of 复核；原规则不认（unload_why）也只跳过卸货。
## [param opts]: layers（03P3）、cap、m20（[Mod20Config]，持牌先按它去掉关着的牌）
static func start(p: P07BrutusLoadPractice, cfg: Mod78Config, st: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var held := _held(p, opts)
	var c := check(p, cfg, st)
	var picks := {"s4": String(c["s4"]), "layers": int(opts.get("layers", 0))}
	var cap := int(opts.get("cap", p.cap()))
	var plan := F.plan_of(p.carried().duplicate(), held, picks, cap)
	var why := String(c["why"])
	if String(c["s4"]) != "" and String(plan["s4_why"]) != R.W_OK:
		why = String(plan["s4_why"])
		picks["s4"] = ""
		plan = F.plan_of(p.carried().duplicate(), held, picks, cap)
	var out := plan.duplicate(true)
	out["m78"] = {"pick": String(c["pick"]), "s4": String(picks["s4"]), "skip": why, "trip": trip_of(p), "layout": layout_of(p)}
	out["locked"] = true
	return out


## 用这份演练的携带与持牌真打一场原场景（敌人、时长取 [param scene]）；卸货按 [method start] 的复核。
## 不改原演练：携带、格数、负重战后不变
static func fight(p: P07BrutusLoadPractice, cfg: Mod78Config, st: Dictionary, scene: String, opts: Dictionary = {},
		seed_value: int = F.SEED) -> Dictionary:
	var plan := start(p, cfg, st, opts)
	var tune := {"carried": p.carried().duplicate(), "held": _held(p, opts), "s4": String(plan["m78"]["s4"]),
		"layers": int(opts.get("layers", 0)), "cap": int(opts.get("cap", p.cap()))}
	var out := F.play(scene, tune, seed_value)
	out["m78"] = plan["m78"]
	return out


## 原 A2 场景（样例只有货键：场景的 s4 即选定）：开着 = 原版；关着 / 失效 = s4 为空，其余照原场景
static func play(scene: String, cfg: Mod78Config, tune: Dictionary = {}, seed_value: int = F.SEED) -> Dictionary:
	var t := tune.duplicate()
	var row := F.row_of(scene)
	var pick := String(t.get("s4", row.get("s4", "")))
	var skip := OK if pick != "" else NO_PICK
	if not cfg.on(Mod78Keys.UNLOAD):
		skip = cfg.why(Mod78Keys.UNLOAD)
		t["s4"] = ""
	var out := F.play(scene, t, seed_value)
	if skip == OK and String(out["plan"]["s4_why"]) != R.W_OK:
		skip = String(out["plan"]["s4_why"])
	out["m78"] = {"pick": pick, "s4": String(t.get("s4", pick)), "skip": skip}
	return out


static func _held(p: P07BrutusLoadPractice, opts: Dictionary) -> Array:
	var held: Array = p.held()
	var m20: Variant = opts.get("m20", null)
	if m20 is Mod20Config:
		held = (m20 as Mod20Config).filter(held)
	return held
