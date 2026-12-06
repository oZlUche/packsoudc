## 后果：进容器屏搜（搜索点的「要不要搜」是事件，搜本身是会话，6.2）
class_name OpenSearch
extends EventOutcome

## 456：资源点上这一次搜哪一种（材料点种类 id）；空 = 照这个点现在的（普通搜索点不看）
@export var kind: String = ""


func apply(ctx: EventContext) -> void:
	ctx.open_search = true
	ctx.search_kind = kind


func describe() -> String:
	return "搜索"
