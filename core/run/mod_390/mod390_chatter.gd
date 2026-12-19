## MOD-390：通用闲话池（原 NpcChatter.open_lines / next_line / recent）。只核算法：自造无角色依赖的句子、本地随机源、隔离的局外存档。
## 逐句列来源（本人 / 通用）、种类、是否情境句、条件、是否进池；每掷一句独立推算放开了几句、可挑集合与掷中哪句，再比原入口与随机状态。
## 不说专属对话、不给道具、不进正式交谈（只调 next_line，不调 talk）；不添加文案。
class_name Mod390Chatter
extends RefCounted


## 临时把通用池换成 [param common] 跑 [param fn]，跑完换回（先让原表载入，免得只剩这一条）
static func with_common(common: NpcDef, fn: Callable) -> Variant:
	NpcChatter.defs()
	var had := NpcChatter._defs.has(NpcDef.COMMON)
	var old: Variant = NpcChatter._defs.get(NpcDef.COMMON)
	if common != null:
		NpcChatter._defs[NpcDef.COMMON] = common
	else:
		NpcChatter._defs.erase(NpcDef.COMMON)
	var out: Variant = fn.call()
	if had:
		NpcChatter._defs[NpcDef.COMMON] = old
	else:
		NpcChatter._defs.erase(NpcDef.COMMON)
	return out


## 合并次序：本人的在前、通用的在后（本人 id 在 NpcDef.IDS 里才并）；逐句列明
static func candidates(def: NpcDef, common: NpcDef, meta: MetaState) -> Array:
	var ctx := NpcChatter.context(meta)
	var rows: Array = []
	var src: Array = []
	for l in def.lines:
		src.append(["own", l])
	if common != null and NpcDef.IDS.has(def.id):
		for l in common.lines:
			src.append(["common", l])
	var order := 0
	for pair in src:
		var l := pair[1] as NpcLine
		if l == null:
			rows.append({"order": order, "id": "", "source": pair[0], "null": true, "in_pool": false})
			order += 1
			continue
		var cond_ok := true
		for c in l.requires:
			if c != null and not c.check(ctx):
				cond_ok = false
		var situ := NpcLine.SITUATIONAL.has(l.kind)
		rows.append({"order": order, "id": String(l.id), "kind": String(l.kind), "source": pair[0], "situational": situ,
			"conditions": l.requires.size(), "open": cond_ok, "in_pool": cond_ok and not situ})
		order += 1
	return rows


## 独立推算这一掷：从放开 0 句起，每次把最旧的一句放出禁用名单，直到有得挑
static func plan(pool_ids: Array, said: Array) -> Dictionary:
	var cap := mini(said.size(), NpcChatter.RECENT)
	for relaxed in range(0, cap + 1):
		var banned: Array = said.slice(said.size() - (cap - relaxed))
		var allowed: Array = []
		for i in pool_ids.size():
			if not banned.has(pool_ids[i]):
				allowed.append(i)
		if not allowed.is_empty():
			return {"relaxed": relaxed, "banned": banned, "allowed": allowed}
	return {"relaxed": cap, "banned": [], "allowed": []}


## 掷一句：独立推算（复制随机状态先掷）→ 原 next_line → 比 id 与掷后随机状态
static func step(def: NpcDef, common: NpcDef, meta: MetaState, rng: RandomNumberGenerator) -> Dictionary:
	var rows := candidates(def, common, meta)
	var pool_ids: Array = []
	for r in rows:
		if bool(r["in_pool"]):
			pool_ids.append(r["id"])
	var said := NpcChatter.recent(meta, def.id)
	var p := plan(pool_ids, said)
	var want := ""
	var probe := RandomNumberGenerator.new()
	probe.seed = rng.seed
	probe.state = rng.state
	if not (p["allowed"] as Array).is_empty():
		want = String(pool_ids[(p["allowed"] as Array)[probe.randi_range(0, (p["allowed"] as Array).size() - 1)]])
	var host_open: Array = with_common(common, func(): return NpcChatter.open_lines(def, meta).map(func(l: NpcLine) -> String: return String(l.id)))
	var got: NpcLine = with_common(common, func(): return NpcChatter.next_line(def, meta, rng))
	var after := NpcChatter.recent(meta, def.id)
	var got_id := String(got.id) if got != null else ""
	return {"said_before": said, "pool": pool_ids, "host_pool": host_open, "pool_same": host_open == pool_ids, "relaxed": int(p["relaxed"]),
		"allowed": (p["allowed"] as Array).map(func(i): return pool_ids[i]), "want": want, "got": got_id, "same": got_id == want and (got != null) == (want != ""),
		"rng_same": probe.state == rng.state or got == null, "said_after": after}


## 连掷 [param n] 句
static func run(def: NpcDef, common: NpcDef, meta: MetaState, rng: RandomNumberGenerator, n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(step(def, common, meta, rng))
	return out


## 存读：局外存档 JSON 往返（只看历史）+ 随机状态记成整数
static func reload_meta(meta: MetaState) -> MetaState:
	return MetaState.from_dict(JSON.parse_string(JSON.stringify(meta.to_dict())), null)


static func look(def: NpcDef, common: NpcDef, meta: MetaState, rng: RandomNumberGenerator, cfg: Variant = {}) -> Dictionary:
	var why := Mod390Config.from(cfg).why()
	if why != "":
		var got: NpcLine = with_common(common, func(): return NpcChatter.next_line(def, meta, rng))
		return {"why": why, "got": String(got.id) if got != null else ""}
	var r := step(def, common, meta, rng)
	r["why"] = ""
	return r
