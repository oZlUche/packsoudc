## 条件：身上有某道具（8-3）。item 为空 = 任何道具都算；tag 给了就只算带这个标签的（083 教程：棋盘上得有武器）；看棋盘、地上或两处
class_name HasItem
extends EventCondition

enum Where { BOARD, STORAGE, BOTH }

@export var item: StringName = &""
@export var tag: StringName = &""
@export var count: int = 1
@export var where: Where = Where.BOTH
## 114：反过来 —— 身上**没有**（不到 count 件）才过。序章一的退路：没拿到匕首就别卡在合成的门上
@export var missing: bool = false
## 事件方案 2026-11-11 §2.6：只算事件拿得走的（[method EventContext.takeable]）。同一选项后面要 [LoseItem] 的必须开（导入器查）
@export var takeable: bool = false
## 312（方案 §5）：赐福版也算这件（[member item] 写原件 id）。只给教学用，扣物的条件别开
@export var family: bool = false
## MAP03-E：这些标签都得带（和 [member tag] 同时生效；「自然」+「素材」= 自然材料）
@export var tags: Array[StringName] = []
## CHAIN-02：这几样里有任意一样就行（空 = 看 [member item]）
@export var any_of: Array[StringName] = []


func check(ctx: EventContext) -> bool:
	if not any_of.is_empty():
		return any_of.any(func(id: StringName) -> bool: return ctx.count_item(id, where, tag, takeable, family, tags) >= maxi(1, count)) != missing
	return (ctx.count_item(item, where, tag, takeable, family, tags) >= maxi(1, count)) != missing


func describe() -> String:
	var what := content_name("items", item) if item != &"" else (UiText.t("cond.tagged_item") % Glossary.tag_name(tag) if tag != &"" else UiText.t("cond.any_item"))
	if not any_of.is_empty():
		var each: Array[String] = []
		for id in any_of:
			each.append(content_name("items", id))
		what = UiText.t("setup.list_sep").join(each)
	elif item == &"" and not tags.is_empty():
		var names: Array[String] = []
		for t in tags:
			names.append(Glossary.tag_name(t))
		what = UiText.t("cond.tagged_item") % UiText.t("cond.tag_join").join(names)
	if missing:
		return UiText.t("cond.lacks_item") % [what, [UiText.t("cond.on_board"), UiText.t("cond.on_ground"), ""][where]]
	return UiText.t("cond.needs_item") % [what, maxi(1, count), [UiText.t("cond.on_board"), UiText.t("cond.on_ground"), ""][where]]
