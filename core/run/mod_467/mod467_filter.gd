## MOD-467：可计数的临时准入回调。挂到容器的 accept_filter 上，记被问了几次、问过哪些定义；按 [member refuse] 名单拒绝。
## 只是一个对象的方法引用，不持有容器，不进存档。
class_name Mod467Filter
extends RefCounted

var calls := 0
var asked: Array = []
## 拒绝这些定义 id
var refuse: Array = []


func check(def: ItemDef) -> bool:
	calls += 1
	asked.append(String(def.id))
	return not refuse.has(String(def.id))


func bind_to(g: GridInventory) -> void:
	g.accept_filter = check
