## 拾荒者在一局里的专属部分（报告 478）。这里先放 SCAV-MOVE-01 的【拆东补西】【物尽其用】，其余的还在 role_rules.gd
class_name ScavengerRun
extends RoleRun

const Roles := preload("res://core/run/role_rules.gd")
const Transfer := preload("res://core/run/salvage_transfer.gd")

## 平时拆不了的装备（不在 [code]Roles.SALVAGE[/code] 里）也能取词条；【物尽其用】按品类留零件，照已有几件的拆法
const PARTS := {
	"weapon": [&"metal_clasp", &"link_pin"],
	"shield": [&"metal_clasp", &"metal_clasp"],
	"armor": [&"metal_clasp"],
}


func faith_changed(run: RunState) -> void:
	MovedAffix.suspend(run.board, run.active_faith_id() != &"")


## 有这张牌，而且没被信仰停用
static func open(run: RunState) -> bool:
	return run != null and run.character_id == &"scavenger" and run.phase == RunState.Phase.ON_MAP and run.board != null and Roles.rank(run, "transfer") > 0


## 身上自己的、没锁没固定的装备
static func _mine(run: RunState, it: ItemInstance) -> bool:
	return it != null and run.board.get_item(it.uid) == it and not it.def.is_bag and it.stack_count() == 1 and not it.is_stone() and not it.is_pinned() \
		and not it.is_locked_by_player() and not run.board.is_locked(it.uid) and not run._merchant_owns(it.uid)


## 放弃这件，词条能怎么移到 [param target] 上（[method Transfer.preview] 的行）
static func options(run: RunState, source: ItemInstance, target: ItemInstance) -> Array[Dictionary]:
	if not open(run) or not _mine(run, source) or not _mine(run, target):
		return []
	return Transfer.preview(source, target, run.items, parts_of(source.def), Roles.rank(run, "retain"))


static func parts_of(def: ItemDef) -> Array:
	return Roles.SALVAGE[def.id] if Roles.SALVAGE.has(def.id) else PARTS.get(AffixTransfer.category_of(def), [])


## 能取词条的装备：至少有一种移法
static func sources(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if not open(run):
		return out
	for it: ItemInstance in run.board.items():
		if not ItemAffixes.of(it).is_empty() and run.board.items().any(func(to: ItemInstance) -> bool: return not options(run, it, to).is_empty()):
			out.append(it)
	return out


## 移入前后这件的那项数值（放在现在的位置上算）：[前, 后]；不参战的是空
static func numbers(run: RunState, target: ItemInstance, option: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var key := _key(target, option)
	var old := MovedAffix.of(target)
	for step in 2:
		if step == 1:
			MovedAffix.put(target, int(option["target_index"]), String(option["gain"]["id"]), int(option["gain"]["value"]))
		var item := run.compile_player(true).item_of(target.uid)
		if item != null:
			out.append(item.stats.total_int_of(key))
	if old.is_empty():
		target.state.erase(MovedAffix.KEY)
	else:
		target.state[MovedAffix.KEY] = old
	return out


## 一种移法写成一行：「放进空位：伤害 +1　伤害 12 → 13」
static func option_text(run: RunState, target: ItemInstance, option: Dictionary) -> String:
	var covered: Dictionary = option["covered"]
	var gain := String(option["gain"]["text"])
	var text := UiText.t("move.free") % gain if covered.is_empty() else UiText.t("move.cover") % [String(covered["text"]), gain]
	var n := numbers(run, target, option)
	if n.size() == 2:
		text += UiText.t("move.numbers") % [Glossary.stat_name(_key(target, option)), n[0], n[1]]
	return text


## 这件的词条加在哪项战斗属性上
static func _key(target: ItemInstance, option: Dictionary) -> StringName:
	return ItemAffixes.STATS[ItemAffixes.stat_for(target.def, String((option["after"] as Dictionary)["src"]))]


## 真的移：原件没了，不给产物；【物尽其用】中了就在脚下留一件零件。留哪件跟着局种和这件走，读档重来一样。
## 返回 {ok, part}，part = 留下的那件（没有是 null）
static func take(run: RunState, source_uid: int, target_uid: int, source_index: int, target_index: int) -> Dictionary:
	var out := {"ok": false, "part": null}
	if not open(run):
		return out
	var source := run.board.get_item(source_uid)
	var target := run.board.get_item(target_uid)
	for row in options(run, source, target):
		if int(row["source_index"]) != source_index or int(row["target_index"]) != target_index:
			continue
		var part := _kept_part(run, source, row)
		if part != null and not run.storage.admit(part):
			return out
		if run.board.remove(source_uid) == null:
			if part != null:
				run.storage.remove(part.uid)
			return out
		if part != null:
			run.record_source(part, "salvage", [source_uid])
		MovedAffix.put(target, target_index, String(row["gain"]["id"]), int(row["gain"]["value"]))
		run.board.touch()
		return {"ok": true, "part": part}
	return out


static func _kept_part(run: RunState, source: ItemInstance, row: Dictionary) -> ItemInstance:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:retain:%d" % [run.run_seed, source.uid])
	if rng.randi_range(1, 100) > int(row["chance"]):
		return null
	var parts: Array = row["parts"]
	return ItemInstance.create(run.items.get_def(parts[rng.randi_range(0, parts.size() - 1)]))
