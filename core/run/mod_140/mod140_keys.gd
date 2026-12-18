## MOD-140：本卡两个独立键。未写 = 开；非布尔 = invalid，只停这一项。
class_name Mod140Keys
extends RefCounted

## 自动全拿（拾取窗「全拿」）。关了单拿照常
const TAKE_ALL := &"loot.take_all"
## 事件赠礼发到地上（EventContext.items_given 的交付）。关了只停赠礼，普通掉落（尸体 / 搜索收获）照常
const GIFT := &"loot.gift"

const ORDER: Array[StringName] = [TAKE_ALL, GIFT]
