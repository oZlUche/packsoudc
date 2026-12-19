## MOD-515：逐次指定的搜索收获与随机回退。真实 SearchSession + 真实物品库 + 默认搜索规则（遭遇曲线全 0、不接遭遇与替换），
## 节点内容写 search_finds。独立账只读自己写下的清单表：第 k 次有该行、是数组、不 detached、行里有认得的编号 → 指定（按行内次序，未知编号丢掉）；
## 否则回退随机（首轮追加固定件）。随机数：每次都先掷一次遭遇；指定那次不再耗，回退那次再抽物品。
## 对照：同种子、同规则、没有 search_finds 的会话，分清遭遇掷骰与物品抽签。
class_name Mod515Bench
extends RefCounted

var cfg: Dictionary
var items: ItemDatabase = null
var node: MapNode = null
var s: SearchSession = null
var plain: SearchSession = null
var seed_ := 0
var finds: Variant = null
var fixed: Array = []
## 独立账：自己跟着掷的参照随机数（只掷遭遇那一下）
var ref: RandomNumberGenerator = null
## 三件普通 1 格道具（非包、非魔晶石）
var pick: Array[StringName] = []


static func make(p_finds: Variant, p_seed: int, p_detached := false, p_fixed: Array = [], raw: Variant = {}) -> Mod515Bench:
	var b := Mod515Bench.new()
	b.cfg = Mod515Keys.resolve(raw)
	b.items = ItemDatabase.new()
	b.items.load_dir()
	for id in b.items.ids():
		var d := b.items.get_def(StringName(id))
		if d != null and not d.is_bag and d.cell_count() == 1 and d.rarity == 0 and not String(id).contains("crystal"):
			b.pick.append(StringName(id))
			if b.pick.size() >= 3:
				break
	b.seed_ = p_seed
	b.finds = p_finds
	b.fixed = p_fixed
	b.node = MapNode.new()
	b.node.id = 1
	b.node.type = &"search"
	if p_finds != null:
		b.node.content["search_finds"] = p_finds
	b.s = _session(b, b.node, p_detached)
	var other := MapNode.new()
	other.id = 2
	b.plain = _session(b, other, p_detached)
	b.ref = RandomNumberGenerator.new()
	b.ref.seed = p_seed
	return b


static func _session(b: Mod515Bench, n: MapNode, det: bool) -> SearchSession:
	var rules := SearchRules.new()
	rules.encounter_curve = [0.0, 0.0, 0.0] as Array[float]
	var r := RandomNumberGenerator.new()
	r.seed = b.seed_
	var ss := SearchSession.new(n, rules, b.items, r)
	ss.detached = det
	for id in b.fixed:
		ss.fixed_finds.append(StringName(id))
	return ss


## 宿主搜一次（带对照会话一起）
func step() -> Dictionary:
	var k := s.searches_done
	var before := s.haul().item_count()
	var r := s.search()
	var pr := plain.search()
	return {"k": k, "ret": Array(r.get("found", [])).map(func(x: StringName) -> String: return String(x)), "empty": r.is_empty(),
		"last_new": s.last_new.size(), "haul_delta": s.haul().item_count() - before, "node_searches": int(node.content.get("searches", 0)),
		"done": s.searches_done, "found_total": s.found.size(), "exhausted": s.is_exhausted(), "state": s.rng.state,
		"plain_ret": Array(pr.get("found", [])).map(func(x: StringName) -> String: return String(x)), "plain_state": plain.rng.state}


## 独立账：第 k 次应走哪条路、指定出什么
func own(k: int) -> Dictionary:
	if not bool(cfg.on):
		return {}
	var ids: Array = []
	var mode := "random"
	if finds is Array and not s.detached and k < (finds as Array).size() and (finds as Array)[k] is Array:
		for raw_id in (finds as Array)[k]:
			if items.has_def(StringName(String(raw_id))):
				ids.append(String(raw_id))
		if not ids.is_empty():
			mode = "script"
	return {"mode": mode, "ids": ids, "fixed": fixed.map(func(x: Variant) -> String: return String(x)) if mode == "random" and k == 0 else []}


## 参照随机数掷一次遭遇后的状态（指定那次宿主应恰好停在这里）
func ref_after_roll() -> int:
	ref.randf()
	return ref.state


## 参照对齐到宿主（回退随机后参照跟上宿主再接着比）
func sync_ref() -> void:
	ref.state = s.rng.state


## 同状态的无指定会话：节点不写 search_finds，次数与随机数状态拷成宿主眼下的，搜一次 —— 回退随机时宿主应与它逐件相同
func twin_next() -> Dictionary:
	var n := MapNode.new()
	n.id = 3
	n.type = &"search"
	var t := _session(self, n, s.detached)
	t.searches_done = s.searches_done
	t.rng.state = s.rng.state
	var r := t.search()
	return {"ret": Array(r.get("found", [])).map(func(x: StringName) -> String: return String(x)), "state": t.rng.state}
