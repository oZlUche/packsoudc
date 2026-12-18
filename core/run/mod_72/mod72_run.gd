## MOD-72 存读与接线点：只多存 "mod72" 一键 {version, keys (开关原样), state (背包 + 预设 + 阶段)}。
## 旧状态没有 mod72 = 全开、没有预设（出战目标全空，被动照常）；预设缺字段原样读回，查询时记 old_save。
class_name Mod72Run
extends RefCounted

const KEY := "mod72"

const HOST_POINTS := [
	{"at": "run bag screen: write the preset / edit the bag (only while in the bag)", "use": "Mod72Flow.write(st, picks) / Mod72Flow.bag_do(st, op, key, at, rot)"},
	{"at": "bag screen preview: which slots still point at their item", "use": "Mod72Flow.look(st, cfg) (Mod72Preset.check)"},
	{"at": "fight start (auto opening)", "use": "Mod72Flow.start(st, cfg) once, then Mod72Flow.fight(st); Mod72Flow.end(st) after"},
	{"at": "run save", "use": "Mod72Run.save(cfg, st) / Mod72Run.restore(d)"},
]


static func save(cfg: Mod72Config, st: Dictionary) -> Dictionary:
	return {KEY: {"version": Mod72Keys.VERSION, "cfg": cfg.to_dict(), "state": _plain(st)}}


## [config, state]（state 为空 = 旧档）
static func restore(d: Dictionary) -> Array:
	var raw: Variant = d.get(KEY, null)
	if not (raw is Dictionary):
		return [Mod72Config.from({}), {}]
	var cfg := Mod72Config.from_dict((raw as Dictionary).get("cfg", {}) if (raw as Dictionary).get("cfg") is Dictionary else {})
	var st: Dictionary = (raw as Dictionary).get("state", {}) if (raw as Dictionary).get("state") is Dictionary else {}
	return [cfg, _back(st)]


## 经 JSON 往返一次（读档真实情况：整数会变浮点）
static func round_trip(cfg: Mod72Config, st: Dictionary) -> Array:
	return restore(JSON.parse_string(JSON.stringify(save(cfg, st))))


## 存时：开打中的冻结快照、目标一起存（读回后这一场照旧）；plan 只是预览，不存
static func _plain(st: Dictionary) -> Dictionary:
	var out := st.duplicate(true)
	out.erase("plan")
	var t: Dictionary = out.get("tune", {})
	if t.has("moves"):
		var mv := {}
		for k in t["moves"]:
			var row: Array = t["moves"][k]
			mv[k] = [[(row[0] as Vector2i).x, (row[0] as Vector2i).y], int(row[1])]
		t["moves"] = mv
	return out


static func _back(st: Dictionary) -> Dictionary:
	if st.is_empty():
		return st
	var out := st.duplicate(true)
	var b: Dictionary = out.get("bag", {})
	for f in ["trip", "rev", "fight"]:
		if b.has(f):
			b[f] = int(b[f])
	var sw: Dictionary = b.get("swaps", {})
	for k in sw:
		sw[k] = int(sw[k])
	var t: Dictionary = out.get("tune", {})
	if t.has("moves"):
		var mv := {}
		for k in t["moves"]:
			var row: Array = t["moves"][k]
			mv[k] = [Vector2i(int(row[0][0]), int(row[0][1])), int(row[1])]
		t["moves"] = mv
	if t.has("fight"):
		t["fight"] = int(t["fight"])
	out["fights"] = int(out.get("fights", 0))
	out["plan"] = {}
	return out
