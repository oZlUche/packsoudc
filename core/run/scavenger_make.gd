## SCAV-MAKE-01 拾荒者【临时拼装】在一局里的部分：现在能不能做、做、后面还有没有休息点、离场时原件去哪。
## 哪些东西能投、蓝图学没学到沿用 `scavenger_blue.gd`，换算沿用 `assembly_quality.gd`，成品本身在 [Makeshift]
extends RefCounted

const Blue := preload("res://core/run/scavenger_blue.gd")
const Quality := preload("res://core/run/assembly_quality.gd")
const Bundle := preload("res://core/run/scavenger_bundle.gd")
const Rules := preload("res://core/run/role_rules.gd")

const CARD := "assemble"

const TEXT := {
	"title": {"zh": "拼装", "en": "Makeshift"},
	"key_tip": {"zh": "用 3 件材料或零件拼装 1 件临时装备，离场时还原为原材料", "en": "Turn three materials or parts into temporary gear. It turns back when you leave."},
	"x_faith": {"zh": "有信仰时不可拼装，已拼装的装备仍可使用", "en": "You can't assemble while following a god. Finished pieces still work."},
	"x_place": {"zh": "仅可在休息点拼装，此处可预览", "en": "You need a rest site to build. Here you can only plan."},
	"x_left": {"zh": "离开休息点后，无法返回此处再次拼装", "en": "This rest site is spent. You left it, so you can't build here."},
	"x_slots": {"zh": "还差 %d 件：%s", "en": "%d more needed: %s"},
	"x_changed": {"zh": "东西变了，再选一次", "en": "Something changed. Pick again."},
	"last_rest": {"zh": "地图上看不到后面还有休息点，要拼趁现在", "en": "No further rest site in sight. This may be your last chance to build."},
	"no_rest": {"zh": "地图上看不到能去的休息点", "en": "No rest site in sight."},
	"near": {"zh": "最近的休息点还有 %d 步", "en": "Nearest rest site: %d steps"},
	"done": {"zh": "做好了：%s，放在脚下", "en": "Done: %s, on the ground here"},
	"make": {"zh": "拼装", "en": "Assemble"},
	"close": {"zh": "关闭", "en": "Close"},
	"clear": {"zh": "全部拿出", "en": "Clear"},
	"empty": {"zh": "空", "en": "Empty"},
	"no_parts": {"zh": "背包里没有能用的材料或零件", "en": "No usable materials or parts in your pack"},
	"result": {"zh": "%d×%d 格，重 %d", "en": "%d×%d cells, weight %d"},
	"vs": {"zh": "现在的%s：%s", "en": "Current %s: %s"},
	"vs_weapon": {"zh": "每击伤害 %s，间隔 %s 秒，每击耗耐 %s", "en": "%s damage per hit, every %ss, %s Stamina"},
	"vs_block": {"zh": "格挡 %s", "en": "Block %s"},
	"vs_armor": {"zh": "护甲 %s", "en": "Armor %s"},
	"vs_none": {"zh": "背包里没有同类装备", "en": "Nothing of this kind in your pack"},
	"armor_now": {"zh": "按现在的生命上限约 %d 点护甲", "en": "about %d armor at your current max Health"},
}


static func tx(key: String) -> String:
	return String(Makeshift.tx(TEXT[key]))


## 学没学到【临时拼装】（有信仰时仍算学到，只是先停着）
static func learned(run: RunState) -> bool:
	var lv := LevelModule.of(run)
	return run != null and run.character_id == &"scavenger" and lv != null and lv.count_of(&"card_scavenger_assemble") > 0


## 学到了几张图样册（只读，看图用；停着的时候照样能看）
static func blueprints(run: RunState) -> Array[String]:
	var lv := LevelModule.of(run)
	return Blue.known(run.run_seed, lv.count_of(&"card_scavenger_book") if lv != null else 0)


## 现在在这里能不能动手。空串 = 能，否则是 [constant TEXT] 的键
static func why_not(run: RunState) -> String:
	if not learned(run) or run.map == null or run.travel == null:
		return "x_place"
	if run.active_faith_id() != &"" or Rules.rank(run, CARD) == 0:
		return "x_faith"
	var here := run.map.get_node(run.travel.current_id)
	if here == null or run.travel.is_holding() or NodeEvents.effective_type(here) != &"rest" or not run.events.pending_battle.is_empty():
		return "x_place"
	if here.is_visited() and int(here.content.get(NodeEvents.SPENT_AT, -1)) != run.travel.history.size():
		return "x_left"
	return ""


## 三个位置投好了没；[param slots] 是 [method Blue.units] 的行，空位给空表。返回试算（同 [method Makeshift.plan]），没齐 / 不对 = 空表
static func preview(run: RunState, slots: Array, blue: String) -> Dictionary:
	var numbers := Quality.preview(run, slots, blue)
	if numbers.is_empty():
		return {}
	var defs: Array[ItemDef] = []
	for row: Dictionary in slots:
		defs.append((row["owner"] as ItemInstance).def)
	return Makeshift.plan(blue, defs, numbers)


## 做一件：原件从棋盘上拿走、封进成品，成品放在脚下。返回 {why, item}；没做成什么都不动
static func make(run: RunState, slots: Array, blue: String) -> Dictionary:
	var why := why_not(run)
	if why != "":
		return {"why": why, "item": null}
	var data := preview(run, slots, blue)
	var base := run.items.get_def(Makeshift.BASE.get(blue, &""))
	if data.is_empty() or base == null or run.storage == null:
		return {"why": "x_changed", "item": null}
	var parts: Array[ItemInstance] = []
	var parents: Array = []
	var used := {}     # 摞 → 用掉哪几件
	for row: Dictionary in slots:
		var owner: ItemInstance = row["owner"]
		var uid := int(row["uid"])
		parts.append(Bundle.single(owner, uid))
		parents.append(uid)
		(used.get_or_add(owner.uid, []) as Array).append(uid)
	var inst := Makeshift.make(base, data, parts)
	if inst == null or not run.storage.admit(inst):
		return {"why": "x_changed", "item": null}
	run.board.begin_batch()
	for owner_uid: int in used:
		_take(run, run.board.get_item(owner_uid), used[owner_uid])
	run.board.end_batch()
	run.board.touch()
	run.record_source(inst, "makeshift", parents)
	return {"why": "", "item": inst}


## 从一摞里拿走 [param uids]；头一件也被拿走、还有剩的，剩下的原地接着摆
static func _take(run: RunState, owner: ItemInstance, uids: Array) -> void:
	var left: Array = [owner.uid]
	left.append_array(owner.state.get(Bundle.KEY, []))
	left = left.filter(func(u: Variant) -> bool: return not uids.has(int(u)))
	if not left.is_empty() and int(left[0]) == owner.uid:
		Bundle.set_members(owner, left.slice(1))
		return
	if left.is_empty():
		run.board.remove(owner.uid)
		return
	var rest := Bundle.single(owner, int(left[0]))
	Bundle.set_members(rest, left.slice(1))
	var home := BoardStack.lift(run.board, owner)
	if not BoardStack.land(run.board, home, rest):
		run.storage.admit(rest)     # 盘上放不回去就落在脚下，别丢


## 从这里走，地图上看得到的、还能用的下一个休息点有几步；没有 = -1。不算脚下这个
static func next_rest(run: RunState) -> int:
	var best := -1
	if run == null or run.map == null or run.travel == null:
		return best
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	for id: int in dist:
		var node := run.map.get_node(id)
		if id == run.travel.current_id or node == null or node.is_visited() or NodeEvents.shown_type(node) != &"rest":
			continue
		if best < 0 or int(dist[id]) < best:
			best = int(dist[id])
	return best


## 关于休息点该提醒的一句：能动手时只在后面没有了才说；不能动手时说最近的在哪
static func rest_note(run: RunState) -> String:
	var steps := next_rest(run)
	if why_not(run) == "":
		return tx("last_rest") if steps < 0 else ""
	return tx("near") % steps if steps >= 0 else tx("no_rest")


## 背包里现在最好的一件同类装备写成一行，和预览对着看；配件、特殊装备没有可比的 = 空串
static func compare(run: RunState, blue: String) -> String:
	if blue in [Makeshift.CHARM, Makeshift.RELIC]:
		return ""
	var tag := &"shield" if blue == Makeshift.BUCKLER else &"armor" if blue == Makeshift.VEST else &"ranged" if blue == Makeshift.BOW \
		else &"two_hand" if blue == Makeshift.CLEAVER else &"one_hand"
	var best: ItemInstance = null
	var most := -1.0
	for it: ItemInstance in run.board.items():
		if it.def.combat == null or not it.def.has_tag(tag) or it.is_benched():
			continue
		var s := _sheet(it.def)
		var score := float(s["damage"]) / maxf(0.01, float(s["seconds"])) if Makeshift.is_weapon(blue) else float(s["block" if tag == &"shield" else "armor"])
		if score > most:
			most = score
			best = it
	if best == null:
		return tx("vs_none")
	var sheet := _sheet(best.def)
	var line := tx("vs_block") % TextTemplate.num(sheet["block"]) if tag == &"shield" else tx("vs_armor") % TextTemplate.num(sheet["armor"]) if tag == &"armor" \
		else tx("vs_weapon") % [TextTemplate.num(sheet["damage"]), TextTemplate.num(sheet["seconds"]), TextTemplate.num(sheet["stamina"])]
	return tx("vs") % [Names.of_item(best), line]


static func _sheet(def: ItemDef) -> Dictionary:
	var stats := def.combat.base_stats
	var out := {"damage": float(stats.get("damage", 0.0)), "block": float(stats.get("block", 0.0)), "armor": float(stats.get("max_armor", 0.0)),
		"seconds": AdjacencyProfile.tempo_of(def), "stamina": 0.0}
	for r in def.combat.rules:
		if r.trigger != null and r.trigger.is_self_driven():
			for c in r.costs:
				if c is ResourceCost and (c as ResourceCost).resource_key == BattleStats.RES_STAMINA:
					out["stamina"] += (c as ResourceCost).amount
	return out


## 开场护甲折成几点（小盾牌、护甲才有；其余 0）
static func armor_points(run: RunState, data: Dictionary) -> int:
	var slot := 0 if data["blue"] == Makeshift.VEST else 1 if data["blue"] == Makeshift.BUCKLER else -1
	if slot < 0:
		return 0
	return roundi(StatMath.to_float(run.compile_player(true).base.total_of(BattleStats.MAX_HP)) * float(data["values"][slot]) / 100.0)


## 离场：成品本身不带走，封着的原件按成品的下场各自结算 —— 撤离且在棋盘上 = 原样带回；战败时在生效的匣里 = 保住；其余 = 丢了。
## 每件只有这一处入账。[param actual] = 这一局里所有的东西
static func settle(state: RunState, r: RunResult, actual: Array, extracted: bool, boxed: Dictionary) -> void:
	for inst: ItemInstance in actual:
		if not Makeshift.is_product(inst):
			continue
		for part in Makeshift.members(inst, state.items):
			var target := "lost"
			if extracted and state.board.has_item(inst.uid):
				target = "carried"
			elif boxed.has(inst.uid) and MetaState.keeps(part.def):
				target = "sacrificed"
			var row: Dictionary = state.item_sources.get(str(part.uid), {"source": "found"}).duplicate(true)
			row["target"] = target
			r.destinations[part.uid] = row
			match target:
				"carried":
					r.carried.append(part)
					r.value += ItemValue.of_in(part, null)
					r.loot_net += ItemValue.net_in(part, null)
				"sacrificed":
					r.sacrifice_items.append(part)
				_:
					r.lost_items.append(part)
