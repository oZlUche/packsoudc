## AREA-01：小型区域开不开、还差几趟（账是 [member MetaState.side_waits]，没去过不写键）
class_name SideAreas
extends RefCounted


static func is_side(chapter: ChapterDef) -> bool:
	return chapter != null and chapter.side_area != null


## 主图该有的那些（天候、整图专精、首领与难度进度……）这一章算不算
static func advances(chapter: ChapterDef) -> bool:
	return not is_side(chapter) or chapter.side_area.advances_main


## 入口条件到了没有。[param all_open] = 设置里的「全部解锁」
static func found(meta: MetaState, chapter: ChapterDef, all_open: bool = false) -> bool:
	if not is_side(chapter):
		return true
	var need := chapter.side_area.requires_core
	return all_open or (Pace.open(meta, "side_areas") and (need == &"" or (meta != null and meta.core_clears.has(need))))


## 还要完成几次主图出征才又开（0 = 现在就能去）
static func wait(meta: MetaState, chapter: ChapterDef) -> int:
	return maxi(0, int(meta.side_waits.get(String(chapter.id), 0))) if meta != null and is_side(chapter) else 0


static func open(meta: MetaState, chapter: ChapterDef, all_open: bool = false) -> bool:
	return found(meta, chapter, all_open) and wait(meta, chapter) == 0


## 一趟结束了（胜负都算；一步没走的不算）：去的是小型区域就重新数，去的是主图就都少一趟
static func after_run(meta: MetaState, chapter: ChapterDef, steps: int) -> void:
	if meta == null or chapter == null or steps <= 0:
		return
	if is_side(chapter):
		if chapter.side_area.reopen_after > 0:
			meta.side_waits[String(chapter.id)] = chapter.side_area.reopen_after
		return
	if chapter.main_role == &"":
		return
	for id: String in meta.side_waits.keys():
		meta.side_waits[id] = int(meta.side_waits[id]) - 1
		if int(meta.side_waits[id]) <= 0:
			meta.side_waits.erase(id)
