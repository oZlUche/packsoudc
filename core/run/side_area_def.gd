## AREA-01：小型区域（[member ChapterDef.side_area]）。写了这一份的章节不是主图：进不进得去、隔几趟再开、推不推进度都写在这里。
## 判断在 [SideAreas]
class_name SideAreaDef
extends Resource

## 行动钟走完、人自己回营地时的结算原因（东西都带回来，算成功撤离）
const HOME := &"side_home"

## 要先击败过这张主图的核心
@export var requires_core: StringName = &""
## 去过一次以后，再完成几次主图出征才又开
@export var reopen_after: int = 3
## 推不推进主图、难度和首领进度
@export var advances_main: bool = false
## 行动钟走完时回营地（不写 = 和主图一样算行动失败）
@export var clock_returns_home: bool = true
