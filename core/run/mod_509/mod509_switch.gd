## MOD-509：环图换规模（apply_scale）后写回的字段，与读数时按 scale() 再夹一次的有效值、生成器实际读到的值对照。
## 换规模按编号找规模（scale_by_id），读数按当前环数找第一个覆盖的规模（scale），两者可能不是同一个。
## 独立在纯数据上复算：环数夹取、出发点数、高危区片数范围、软上限、撤离间距；多次来回切换时分清「本轮夹取」与「历史截断」。
## 各环预算（节点数）不重算（见 MOD-499），只记环数。只读，不改宿主：换规模都在深拷贝上做，原配置逐项核不变。
class_name Mod509Switch
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const FIELDS := ["entry", "zone", "soft"]


#region 情形
static func scenes() -> Array:
	return [
		{"name": "小型下界", "steps": [["small", 4]]},
		{"name": "小型环数超上界", "steps": [["small", 9]]},
		{"name": "中型环数低于下界", "steps": [["medium", 2]]},
		{"name": "大型环数超上界", "steps": [["large", 20]]},
		{"name": "缺编号", "init": {"entry": 4, "zone": 2}, "steps": [["huge", 7]]},
		{"name": "无匹配规模", "scales": ["small"], "init": {"entry": 7, "zone": 5, "soft": 9}, "steps": []},
		{"name": "无匹配后换进小型", "scales": ["small"], "init": {"entry": 7, "zone": 5, "soft": 9}, "steps": [["small", 4]]},
		{"name": "覆盖重叠", "scales": ["small", "wide"], "init": {"entry": 5, "zone": 3, "soft": 7}, "steps": [["wide", 5]]},
		{"name": "覆盖重叠换到不重叠处", "scales": ["small", "wide"], "init": {"entry": 5, "zone": 3, "soft": 7}, "steps": [["wide", 7]]},
		{"name": "缺 zone_spec", "init": {"spec": false, "zone": 2, "soft": 5}, "steps": [["medium", 7]]},
		{"name": "自动值", "init": {"zone": -1, "soft": -1, "gap": -1}, "steps": [["medium", 7]]},
		{"name": "显式覆盖越界", "init": {"entry": 9, "zone": 9, "soft": 1, "gap": 10}, "steps": [["medium", 7]]},
		{"name": "显式片数在范围内", "init": {"zone": 2, "soft": 5, "gap": 2}, "steps": [["medium", 6]]},
		{"name": "中小来回", "init": {"entry": 4, "zone": 3, "soft": 6}, "steps": [["medium", 6], ["small", 4], ["medium", 6]]},
		{"name": "小大来回", "init": {"entry": 2, "zone": 1, "soft": 3}, "steps": [["small", 5], ["large", 9], ["small", 5]]},
		{"name": "大中小大", "init": {"entry": 3, "zone": 4, "soft": 9}, "steps": [["large", 10], ["medium", 8], ["small", 4], ["large", 10]]},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


static func _wide() -> MapScaleProfile:
	return MapScaleProfile.make(&"wide", "宽", Vector2i(5, 8), Vector2i(4, 6), Vector2i(2, 3), Vector2i(5, 8), Vector2i(1, 2),
		{"5": [35, 40], "6": [45, 50], "7": [58, 66], "8": [74, 84]}, 6, {"rest": 0.5, "shop": 0.5})


## 章节配置深拷贝，按情形改初值与规模表
static func make(s: Dictionary) -> RingMapConfig:
	var src: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	var c: RingMapConfig = src.duplicate(true)
	if s.has("scales"):
		var keep: Array[MapScaleProfile] = []
		for id: String in s["scales"]:
			if id == "wide":
				keep.append(_wide())
			else:
				for p in c.scales:
					if String(p.id) == id:
						keep.append(p)
		c.scales = keep
	var i: Dictionary = s.get("init", {})
	c.entry_count = int(i.get("entry", c.entry_count))
	c.zone_count = int(i.get("zone", c.zone_count))
	c.zone_soft_cap = int(i.get("soft", c.zone_soft_cap))
	c.extract_min_distance = int(i.get("gap", c.extract_min_distance))
	if not bool(i.get("spec", true)):
		c.zone_spec = null
	return c
#endregion


#region 纯数据
static func profs_of(c: RingMapConfig) -> Array:
	var out: Array = []
	for p in c.scales:
		if p != null:
			out.append({"id": String(p.id), "rings": [p.rings.x, p.rings.y], "entries": [p.entries.x, p.entries.y],
				"zones": [p.zones.x, p.zones.y], "size": [p.zone_size.x, p.zone_size.y], "gap": p.extract_gap})
	return out


static func state_of(c: RingMapConfig) -> Dictionary:
	return {"rings": c.ring_count(), "entry": c.entry_count, "zone": c.zone_count, "soft": c.zone_soft_cap,
		"gap": c.extract_min_distance, "spec": c.zone_spec != null}


static func _clamp(v: int, r: Array) -> int:
	return clampi(v, int(r[0]), int(r[1]))


static func _in(v: int, r: Array) -> bool:
	return v >= int(r[0]) and v <= int(r[1])
#endregion


#region 独立计算
static func my_by_id(profs: Array, id: String) -> Dictionary:
	for p: Dictionary in profs:
		if String(p["id"]) == id:
			return p
	return {}


static func my_cover(profs: Array, rings: int) -> Dictionary:
	for p: Dictionary in profs:
		if _in(rings, p["rings"]):
			return p
	return {}


## 换规模：编号找不到 = 不动；环数夹进范围；出发点数夹；片数、软上限是显式（≥0）才夹；撤离间距不动
static func my_apply(st: Dictionary, profs: Array, id: String, rc: int) -> Dictionary:
	var p := my_by_id(profs, id)
	var out := st.duplicate()
	if p.is_empty():
		return out
	out["rings"] = _clamp(rc, p["rings"])
	out["entry"] = _clamp(int(st["entry"]), p["entries"])
	if int(st["zone"]) >= 0:
		out["zone"] = _clamp(int(st["zone"]), p["zones"])
	if int(st["soft"]) >= 0:
		out["soft"] = _clamp(int(st["soft"]), p["size"])
	return out


## 读数：按当前环数第一个覆盖的规模再夹一次
static func my_read(st: Dictionary, profs: Array) -> Dictionary:
	var p := my_cover(profs, int(st["rings"]))
	var out := {"scale": String(p.get("id", ""))}
	out["entries"] = _clamp(int(st["entry"]), p["entries"]) if not p.is_empty() else int(st["entry"])
	if p.is_empty() or not bool(st["spec"]):
		out["zone_range"] = [0, 0]
	elif int(st["zone"]) < 0:
		out["zone_range"] = (p["zones"] as Array).duplicate()
	else:
		var fixed := _clamp(int(st["zone"]), p["zones"])
		out["zone_range"] = [mini(int(p["zones"][0]), fixed), fixed]
	if p.is_empty():
		out["soft_cap"] = 0
	else:
		out["soft_cap"] = int(p["size"][1]) if int(st["soft"]) < 0 else _clamp(int(st["soft"]), p["size"])
	out["gap"] = int(st["gap"]) if int(st["gap"]) >= 0 else int(p.get("gap", 0))
	return out


## 每个可写字段这一步之后是什么情况：保留 / 本轮夹取 / 历史截断 / 自动
static func my_kinds(intent: Dictionary, after: Dictionary, prof: Dictionary) -> Dictionary:
	var out := {}
	var ranges := {"entry": "entries", "zone": "zones", "soft": "size"}
	for f: String in FIELDS:
		var want := int(intent[f])
		var v := int(after[f])
		if f != "entry" and want < 0:
			out[f] = "自动"
		elif v == want:
			out[f] = "保留"
		elif not prof.is_empty() and not _in(want, prof[ranges[f]]) and v == _clamp(want, prof[ranges[f]]):
			out[f] = "本轮夹取"
		else:
			out[f] = "历史截断"
	return out
#endregion


#region 原入口
static func _snap(c: RingMapConfig) -> String:
	var rings: Array = []
	for r in c.rings:
		rings.append([String(r.kind), r.slots, r.node_count])
	return str([state_of(c), rings, c.scales.size()])


static func host_read(c: RingMapConfig) -> Dictionary:
	var p := c.scale()
	var zr := c.zone_count_range()
	return {"scale": String(p.id) if p != null else "", "entries": c.effective_entry_count(), "zone_range": [zr.x, zr.y],
		"soft_cap": c.effective_zone_soft_cap(), "gap": c.effective_extract_gap()}


## 生成器单轮 build（种子固定），记它第一次读到的四个值；没被读到的不记
static func gen_reads(c: RingMapConfig, sd: int) -> Dictionary:
	var spy := Mod509Spy.of(c)
	var gen := RingMapGenerator.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var g := gen.build(spy, rng)
	return {"reads": spy.reads, "built": g != null, "note": gen.build_note,
		"entries": g.entry_ids.size() if g != null else -1, "zones": g.zones.size() if g != null else -1}


static func run_scene(s: Dictionary) -> Dictionary:
	var c := make(s)
	var profs := profs_of(c)
	var intent := state_of(c)
	var st := intent.duplicate()
	var bad: Array = []
	var rows: Array = []
	var cur: RingMapConfig = c
	var steps: Array = s["steps"]
	if steps.is_empty():
		steps = [["", -1]]
	for step: Array in steps:
		var id := String(step[0])
		var before := _snap(cur)
		var nxt: RingMapConfig = cur
		var applied := id != ""
		if applied:
			nxt = cur.duplicate(true)
			nxt.apply_scale(StringName(id), int(step[1]))
			st = my_apply(st, profs, id, int(step[1]))
		if _snap(cur) != before:
			bad.append("%s：原配置被改" % id)
		var got := state_of(nxt)
		if str(got) != str(st):
			bad.append("%s 写回：原 %s，独立 %s" % [id, got, st])
		var changed: Array = []
		var prev := state_of(cur)
		for k: String in ["rings", "entry", "zone", "soft", "gap"]:
			if int(prev[k]) != int(got[k]):
				changed.append(k)
		var rd := host_read(nxt)
		var mine := my_read(st, profs)
		if str(rd) != str(mine):
			bad.append("%s 读数：原 %s，独立 %s" % [id, rd, mine])
		var gr := gen_reads(nxt, 5091)
		for k: String in gr["reads"]:
			if str(gr["reads"][k]) != str(mine[k]):
				bad.append("%s 生成器读 %s：%s，独立 %s" % [id, k, gr["reads"][k], mine[k]])
		var by := my_by_id(profs, id)
		var kinds := my_kinds(intent, got, by)
		var read_clamp: Array = []
		if int(mine["entries"]) != int(got["entry"]):
			read_clamp.append("entry")
		if int(got["soft"]) >= 0 and int(mine["soft_cap"]) != int(got["soft"]):
			read_clamp.append("soft")
		if int(got["zone"]) >= 0 and bool(got["spec"]) and int(mine["zone_range"][1]) != int(got["zone"]):
			read_clamp.append("zone")
		rows.append({"id": id, "rc": int(step[1]), "found": not by.is_empty(), "state": got, "changed": changed,
			"read": rd, "by_id": String(by.get("id", "")), "gen": gr, "kinds": kinds, "read_clamp": read_clamp})
		cur = nxt
	return {"name": s["name"], "intent": intent, "rows": rows, "bad": bad}


## 正式开局路径：MapSource.resolve(种子, 规模)；章节资产前后不变，图上出发点、高危区片数、环数与独立推算一致
static func real(id: String, sd: int) -> Dictionary:
	var ch: Resource = load(CHAPTER)
	var ms: MapSource = ch.get("map_source")
	var c: RingMapConfig = ms.generator_config
	var before := _snap(c)
	var profs := profs_of(c)
	var p := my_by_id(profs, id)
	var st := my_apply(state_of(c), profs, id, int(p["rings"][0]))
	var mine := my_read(st, profs)
	var g := ms.resolve(sd, StringName(id))
	var bad: Array = []
	if _snap(c) != before:
		bad.append("章节资产被改")
	if g == null:
		return {"id": id, "seed": sd, "made": false, "mine": mine, "rings": int(st["rings"]), "error": ms.last_error, "bad": bad}
	var rings := (g.layout_meta.get("ring_slots", {}) as Dictionary).size()
	if rings != int(st["rings"]):
		bad.append("环数：图 %d，独立 %d" % [rings, int(st["rings"])])
	if g.entry_ids.size() != int(mine["entries"]):
		bad.append("出发点：图 %d，独立 %d" % [g.entry_ids.size(), int(mine["entries"])])
	var zr: Array = mine["zone_range"]
	if g.zones.size() < int(zr[0]) or g.zones.size() > int(zr[1]):
		bad.append("高危区 %d 不在 %s" % [g.zones.size(), zr])
	return {"id": id, "seed": sd, "made": true, "mine": mine, "rings": rings, "entries": g.entry_ids.size(), "zones": g.zones.size(),
		"skipped": int(g.layout_meta.get("zones_skipped", 0)), "bad": bad}
#endregion


static func look(cfg: Mod509Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod509Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run_scene(s))
	return {"rows": rows, "real": [real("small", 5092), real("medium", 5093), real("large", 5094)]}
