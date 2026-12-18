## MOD-230：摆法变化与邻接增益的实际去向，对照 [method BattleCompiler._apply_adjacency]（给予格 / 受益格两路）
## 与 [method BattleCompiler._lit_neighbors]（真实过滤、旋转、同件多格去重、不参战与休眠视为不在）。
## 只读：同一份实物棋盘与编译输入，按编译器第 1 步与第 5 步的规则列出普通邻接的每条连线（给予与受益分开），
## 交按来源 / 目标 UID 查询的结果；另编两套摆法比属性与附加规则。装载（晶石）、套装、参战标记编辑不在这里。
## 明细开关只去连线明细，编译与邻接本身不受影响（这里本来就不改编译）。
class_name Mod230Neighbors
extends RefCounted


## 编译器第 1 步：参战的件与休眠的件（同 [method BattleCompiler.compile]）
static func fighters_of(board: GridInventory, inp: CompileInput) -> Dictionary:
	var active := inp.faith if not inp.wild else &""
	var fighters: Array[int] = []
	var dormant := {}
	for it in board.items():
		var item := it as ItemInstance
		if item.def == null or board.acts_as_bag(item.def) or item.is_benched():
			continue
		if not inp.skip_tags.is_empty() and item.def.has_any_tag(inp.skip_tags):
			continue
		if not inp.wild and FaithState.is_dormant(item.def, active):
			if FaithState.keeps_base_layer(item.def):
				pass
			elif not FaithState.keeps_combat_when_dormant(item.def):
				continue
			else:
				dormant[item.uid] = true
		fighters.append(item.uid)
	fighters.sort()
	var social: Array[int] = []
	for uid in fighters:
		if not dormant.has(uid) and not inp.wild:
			social.append(uid)
	return {"fighters": fighters, "dormant": dormant.keys(), "social": social, "faith": active}


## 普通邻接的每条连线：{from, to, kind: grant|receive, mods, rules}；from = 给的那件，to = 得的那件
static func edges(board: GridInventory, inp: CompileInput) -> Array:
	var f := fighters_of(board, inp)
	var social: Array[int] = f["social"]
	var in_fight := {}     # 编译器的 stats 键 = 全部参战件（休眠的也在）
	for uid in f["fighters"]:
		in_fight[uid] = true
	var out: Array = []
	for uid in social:
		var holder := board.get_item(uid)
		var profile: AdjacencyProfile = GrowthProfile.adjacency_of(holder)
		if profile == null:
			continue
		if profile.has_grant():
			for other in BattleCompiler._lit_neighbors(board, holder, profile.grant_cells, profile.grant_filter, profile.grant_filter_all, f["faith"]):
				if in_fight.has(other):
					out.append({"from": uid, "to": other, "kind": "grant", "mods": profile.grant_mods.size(),
						"rules": profile.grant_rules.filter(func(r: AbilityRule) -> bool: return r != null).size(), "linked": true})
		if not profile.receive_cells.is_empty() and profile.has_receive():
			for other in BattleCompiler._lit_neighbors(board, holder, profile.receive_cells, profile.receive_filter, [] as Array[StringName], f["faith"]):
				# 受益：属性按点亮的邻居数计（不论参不参战），规则每个邻居一份，连线只连参战的
				out.append({"from": other, "to": uid, "kind": "receive", "mods": profile.receive_mods.size(),
					"rules": profile.receive_rules.filter(func(r: AbilityRule) -> bool: return r != null).size(), "linked": in_fight.has(other)})
	return out


## 按来源 / 目标查：{by_from: {uid: [to...]}, by_to: {uid: [from...]}, count}
static func view(board: GridInventory, inp: CompileInput, cfg: Variant = null) -> Dictionary:
	var key := Mod230Keys.resolve(cfg)
	var es := edges(board, inp)
	var out := {"count": es.size(), "assist": bool(key["on"]), "assist_why": String(key["why"]), "by_from": {}, "by_to": {}, "edges": []}
	if not bool(key["on"]):
		return out
	for e in es:
		(out["by_from"].get_or_add(int(e["from"]), []) as Array).append(int(e["to"]))
		(out["by_to"].get_or_add(int(e["to"]), []) as Array).append(int(e["from"]))
	out["edges"] = es
	return out


## 一件编完的属性（键 → 总值）与附加规则条数
static func item_facts(spec: CombatantSpec) -> Dictionary:
	var out := {}
	for ci in spec.active_items():
		var c := ci as CompiledItem
		var st := {}
		for k in c.stats.keys():
			st[String(k)] = c.stats.total_of(k)
		var linked: Array = c.linked_uids.duplicate()
		linked.sort()
		out[c.source_uid] = {"stats": st, "rules": c.rules.size(), "linked": linked}
	return out


## 两套摆法：连线与每件属性 / 规则的差
static func compare(a: GridInventory, b: GridInventory, inp: CompileInput, cfg: Variant = null) -> Dictionary:
	var fa := item_facts(BattleCompiler.compile(a, inp))
	var fb := item_facts(BattleCompiler.compile(b, inp))
	var changed: Array = []
	for uid in fa:
		if not fb.has(uid) or fb[uid] != fa[uid]:
			changed.append(uid)
	for uid in fb:
		if not fa.has(uid):
			changed.append(uid)
	changed.sort()
	return {"a": view(a, inp, cfg), "b": view(b, inp, cfg), "changed": changed, "facts_a": fa, "facts_b": fb}
