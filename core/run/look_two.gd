## TECH-TREE-02 定搜：普通搜索点上，下一次搜之前先定下两份、看到各是哪一类，挑一类搜。
##
## 两份的内容写进 `node.content["look_two"]`，跟着图存：读档不变，遇敌、被猎手打断后挑好的那份还在。
## 一份有好几件，说的是最值钱那件的类别；两份都有的不算（[method own_part]）。每个点一次；没挑的那份就此作废。
## 选项是照原事件现合成的（同 [method NodeEvents.resource_variant]），要的东西全写在 id 里，读档按 id 重做。
class_name LookTwo
extends RefCounted

## {"sets": [[id…], [id…]], "kinds": [类别, 类别], "pick": 挑了第几份（-1 = 还没挑）, "taken": 搜到手了}
const KEY := "look_two"
## `<原事件 id>@look:ask=<剩几次>`，或 `<原事件 id>@look:0=<类别>,1=<类别>`
const SUFFIX := "@look:"
const ASK := "ask"


static func state_of(node: MapNode) -> Dictionary:
	var d: Variant = node.content.get(KEY, null) if node != null else null
	return d as Dictionary if d is Dictionary else {}


## 两份是不是同一类
static func same_kind(d: Dictionary) -> bool:
	return String(d["kinds"][0]) == String(d["kinds"][1])


## 只有普通搜索点能用：资源点、材料点、精英宝箱、写死了东西的点都不行；有打听好了还没搜到的东西时也先不看
static func allowed(ev: NodeEvents, node: MapNode) -> bool:
	if node == null or NodeEvents.effective_type(node) != &"search" or ResourceNodes.is_resource(node) or ChestPlacer.is_elite(node):
		return false
	if node.content.has("search_finds") or not ev.search_kind_of(node).is_empty():
		return false
	var tip: Variant = node.content.get(SearchSession.TIP_KEY, null)
	return not tip is Dictionary or bool((tip as Dictionary).get("found", false))


## 这个点上的搜索事件该给玩家看成什么样：能看就多一项「先看两样」，看过了就把「搜索」换成按类别搜
static func variant(ev: NodeEvents, node: MapNode, def: EventDef) -> EventDef:
	if def == null or String(def.id).contains(SUFFIX) or not ev.has_plain_search(def):
		return def
	var d := state_of(node)
	var tail := ""
	if d.is_empty():
		var left := ev.hooks.look_left()
		if left <= 0 or not allowed(ev, node):
			return def
		tail = "%s=%d" % [ASK, left]
	elif bool(d["taken"]):
		return def
	else:
		var only := int(d["pick"])
		if only < 0 and same_kind(d):
			only = 0
		var parts: Array[String] = []
		for i in 2:
			if only < 0 or i == only:
				parts.append("%d=%s" % [i, d["kinds"][i]])
		tail = ",".join(parts)
	var made := ev.def_by_id(StringName(String(def.id) + SUFFIX + tail))
	return made if made != null else def


## 按 id 合成并登记进 [member NodeEvents.extra_defs]；原事件找不到 = 不合成
static func build(ev: NodeEvents, id: StringName) -> void:
	var parts := String(id).split(SUFFIX)
	var base: EventDef = ev.event_defs.get(StringName(parts[0]), null)
	if base == null or parts.size() < 2:
		return
	var made := base.duplicate() as EventDef
	made.id = id
	var opts: Array[EventOption] = []
	for raw in base.options:
		var o := raw as EventOption
		if not o.outcomes.any(func(x: EventOutcome) -> bool: return x is OpenSearch):
			opts.append(o)
			continue
		for part in parts[1].split(",", false):
			var kv := part.split("=")
			var step := LookTwoStep.new()
			var c := o.duplicate() as EventOption
			var outcomes: Array[EventOutcome] = [step]
			if kv[0] == ASK:
				opts.append(o)     # 照常搜那一项留着
				step.event = base.id
				c.label = _ask_label("zh", kv[1])
				c.labels = {"en": _ask_label("en", kv[1])}
			else:
				step.pick = int(kv[0])
				outcomes.append_array(o.outcomes)
				c.label = NodeEvents.search_label(o.label, "zh", kind_name(kv[1], "zh"), "look.kind")
				var labels := {}
				for lang in o.labels:
					labels[lang] = NodeEvents.search_label(String(o.labels[lang]), String(lang), kind_name(kv[1], String(lang)), "look.kind")
				c.labels = labels
			c.outcomes = outcomes
			opts.append(c)
	made.options = opts
	ev.extra_defs[id] = made


static func _ask_label(lang: String, left: String) -> String:
	return String(UiText.TEXT["look.ask"][lang]) % left


static func kind_name(kind: String, lang: String) -> String:
	var tag := TagRegistry.get_def(StringName(kind))
	return Names.pick(tag.display_names, tag.display_name, lang) if tag != null else kind


## 定下两份，写在 [param node] 上，每份在节点副本上另开一个会话抽。抽不出来返回 false
static func draw(run: RunState, node: MapNode) -> bool:
	var sets: Array = []
	for i in 2:
		var session := run.look_session(node)
		var rng := _rng(node, "look:%d" % i)
		var bless := _rng(node, "look_bless:%d" % i)
		var sr := session.rules
		session.rng = rng
		session.substitute = func(ids: Array[StringName]) -> Array[StringName]:
			return run.events.hooks.bless_substitute(ids, sr.bless_chance, sr.bless_chance_active, bless)
		var got := session.draw_look()
		if got.is_empty():
			return false
		sets.append(got.map(func(id: StringName) -> String: return String(id)))
	var kinds: Array = [lead_kind(own_part(sets[0], sets[1]), run.items), lead_kind(own_part(sets[1], sets[0]), run.items)]
	node.content[KEY] = {"sets": sets, "kinds": kinds, "pick": -1, "taken": false}
	return true


static func _rng(node: MapNode, tag: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s" % [node.content_seed, tag])
	return rng


## 这一份里另一份没有的那几件：跟着点走的包、种子、纸符挑哪份都拿得到，不拿来定类别。没有自己的东西就照整份算
static func own_part(mine: Array, other: Array) -> Array[StringName]:
	var rest := other.duplicate()
	var own: Array[StringName] = []
	for id: String in mine:
		if rest.has(id):
			rest.erase(id)
		else:
			own.append(StringName(id))
	if own.is_empty():
		own.assign(mine.map(func(id: String) -> StringName: return StringName(id)))
	return own


## 一份里稀有度最高（同档看价钱）那件的类别标签
static func lead_kind(ids: Array[StringName], items: ItemDatabase) -> String:
	var best: ItemDef = null
	for id in ids:
		var d := items.get_def(id)
		if best == null or d.rarity > best.rarity or (d.rarity == best.rarity and ItemValue.of(d) > ItemValue.of(best)):
			best = d
	for tag in best.tags:
		if TagRegistry.category_of(tag) == TagRegistry.KIND and not TagRegistry.is_internal(tag):
			return String(tag)
	return "valuable"


static func choose(node: MapNode, i: int) -> void:
	var d := state_of(node)
	if not d.is_empty() and int(d["pick"]) < 0:
		d["pick"] = i


## 搜的时候交出挑好的那一份，只交一次；没有返回空
static func take(node: MapNode, items: ItemDatabase) -> Array[StringName]:
	var out: Array[StringName] = []
	var d := state_of(node)
	if d.is_empty() or bool(d["taken"]) or int(d["pick"]) < 0:
		return out
	d["taken"] = true
	for raw in d["sets"][int(d["pick"])]:
		var id := StringName(String(raw))
		if items.get_def(id) != null:
			out.append(id)
	return out
