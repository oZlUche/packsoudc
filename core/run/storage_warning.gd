## 几件、值多少：撤离清单、离开一个点时的提醒、地图日志都从这里算。
##
## 109（作者定）：087 起地上按点保留，离开不再弹提示；原来的提醒档位（有就提 / 稀有度 / 价值 / 从不）随之删掉
class_name StorageWarning
extends RefCounted


## 一堆东西实际值多少：一摞乘件数，坏了的打折（[method ItemValue.of_in]）。[param board] = 它们摆在哪张棋盘上，装在加价的包里的按包算
static func worth(items: Array, board: ItemContainer = null) -> int:
	var sum := 0
	for inst: ItemInstance in items:
		sum += ItemValue.of_in(inst, board)
	return sum


## 现在撤离带不走的：脚下地上的，加上走过的各个点留着的
static func left_behind(run: RunState) -> Array:
	var out: Array = run.storage.items()
	var stored := NodeStorageModule.of(run)
	if stored != null:
		for id: int in stored.nodes:
			out.append_array(stored.stored_at(id))
	return out


## 一句话：几件（一摞算一件）、值多少、几件稀有以上
static func describe(items: Array) -> String:
	var rare := items.filter(func(i: ItemInstance) -> bool: return i.def.rarity >= 2).size()
	return "%d 件，值 %d 币%s" % [items.size(), worth(items), "，其中 %d 件稀有以上" % rare if rare > 0 else ""]
