## MOD-647 各场景（测试与工具共用）：每个场景在一局新开的 [Mod647Run] 上按顺序摆、挪、吃、走，并留阶段行。
class_name Mod647Scenes
extends RefCounted

const POUCH := &"herb_pouch"
const BELT := &"belt_potion"
const RATION := &"ration"


## 开局套装里那份口粮（自然获取）的编号；没有 0
static func kit_ration(m: Mod647Run) -> int:
	for it in m.board().items():
		var i := it as ItemInstance
		if i.def.id == RATION:
			return i.uid
	return 0


## 开局的第一个普通包（皮包）
static func plain_bag(m: Mod647Run) -> int:
	for it in m.board().items():
		var i := it as ItemInstance
		if i.def.is_bag and i.def.bag_target_tags.is_empty():
			return i.uid
	return 0


## A 包对照：普通格（套装口粮，原位吃）→ 非对口包（药水带）→ 对口包（药草囊）→ 先移入再移出 → 对口包里吃行军军粮（有生命上限）
## → 吃下后挪包、再往包里放一份新的看包还照常。同一局里一份份叠上去
static func bags(m: Mod647Run) -> void:
	var pouch := m.put_bag(POUCH)
	var belt := m.put_bag(BELT)
	m.notes.append("A：放药草囊 #%d（%s）、药水带 #%d（%s）" % [pouch, m.where_bag(pouch), belt, m.where_bag(belt)])
	m.snap("A0 什么都没吃", Mod647Run.MANUAL)
	var kit := kit_ration(m)
	m.eat(kit, "A1 普通格：套装口粮在皮包里原位吃", Mod647Run.NATURAL)
	var r2 := m.put_food(RATION, plain_bag(m))
	m.move_into(r2, belt)
	m.eat(r2, "A2 非对口包：口粮从皮包挪进药水带后吃", Mod647Run.MANUAL)
	var r3 := m.put_food(RATION, plain_bag(m))
	m.move_into(r3, pouch)
	m.eat(r3, "A3 对口包：口粮从皮包挪进药草囊后吃", Mod647Run.MANUAL)
	var r4 := m.put_food(RATION, plain_bag(m))
	m.move_into(r4, pouch)
	m.move_into(r4, plain_bag(m))
	m.eat(r4, "A4 移入再移出：进药草囊又挪回皮包后吃", Mod647Run.MANUAL)
	var r5 := m.put_food(&"field_rations", pouch)
	m.eat(r5, "A5 对口包：行军军粮放在药草囊里吃（带生命上限）", Mod647Run.MANUAL)
	var moved := m.move_bag(pouch)
	m.notes.append("A6：药草囊挪到 %s：%s" % [m.where_bag(pouch), "成" if moved else "没成"])
	m.snap("A6 吃下后挪药草囊：已记的倍率不变", Mod647Run.MANUAL)
	var r7 := m.put_food(RATION, pouch)
	m.eat(r7, "A7 挪过的药草囊里再放一份口粮吃", Mod647Run.MANUAL)


## B 同类两份先后吃：先在药草囊里吃一份，真走一步，再在皮包里吃一份 —— 两份各记各的倍率和剩步，明细并成一条
static func two_same(m: Mod647Run) -> void:
	var pouch := m.put_bag(POUCH)
	var a := m.put_food(RATION, pouch)
	m.eat(a, "B1 第一份：药草囊里", Mod647Run.MANUAL)
	var w := m.walk(1)
	m.snap("B2 真走 1 步（收到走完一步 %d 次、行动钟 %d）" % [int(w["steps"]), int(w["clock"])], Mod647Run.NATURAL)
	var b := m.put_food(RATION, plain_bag(m))
	m.eat(b, "B3 第二份：皮包里", Mod647Run.MANUAL)


## C 翻倍取得前后：没翻倍时吃一份（药草囊），取得翻倍，再吃一份（皮包），然后去掉翻倍
static func double(m: Mod647Run) -> void:
	var pouch := m.put_bag(POUCH)
	var a := m.put_food(RATION, pouch)
	m.eat(a, "C1 没翻倍：药草囊里吃一份", Mod647Run.MANUAL)
	m.set_double(true)
	m.snap("C2 取得翻倍（人工造）：先前那份跟着翻", Mod647Run.MANUAL)
	var b := m.put_food(RATION, plain_bag(m))
	m.eat(b, "C3 翻倍中：皮包里再吃一份", Mod647Run.MANUAL)
	var c := m.put_food(&"field_rations", pouch)
	m.eat(c, "C4 翻倍中：药草囊里吃行军军粮", Mod647Run.MANUAL)
	m.set_double(false)
	m.snap("C5 去掉翻倍：三份都回到不翻", Mod647Run.MANUAL)


## D 轴层数：酒放药草囊里、开着翻倍吃 —— 轴层数只按定义，不乘 1.25 也不乘 2
static func axes(m: Mod647Run) -> void:
	var pouch := m.put_bag(POUCH)
	m.set_double(true)
	var a := m.put_food(&"ale", pouch)
	m.eat(a, "D1 麦酒在药草囊里、翻倍中吃", Mod647Run.MANUAL)
	var b := m.put_food(&"ale", plain_bag(m))
	m.eat(b, "D2 再一杯在皮包里吃：轴层数两份相加", Mod647Run.MANUAL)
	var c := m.put_food(RATION, pouch)
	m.eat(c, "D3 同时一份口粮（药草囊、翻倍）：数值放大、轴不动", Mod647Run.MANUAL)


## E 到期：吃两份，真走图直到都过期，每步一行
static func expiry(m: Mod647Run, max_steps: int = 16) -> void:
	var pouch := m.put_bag(POUCH)
	var a := m.put_food(RATION, pouch)
	m.eat(a, "E0 药草囊里吃一份口粮", Mod647Run.MANUAL)
	var b := m.put_food(&"ale", plain_bag(m))
	m.eat(b, "E0 皮包里吃一杯麦酒", Mod647Run.MANUAL)
	for i in max_steps:
		if m.food.entries.is_empty():
			break
		var w := m.walk(1)
		m.snap("E%d 真走 1 步（走完一步 %d 次、行动钟 %d）" % [i + 1, int(w["steps"]), int(w["clock"])], Mod647Run.NATURAL)
		if int(w["steps"]) == 0:
			m.notes.append("E：第 %d 步没走成" % (i + 1))
			break


## F 预览不消耗：吃了一份之后，看战前预估（预览编译）、真编译、明细各两遍，宿主状态指纹不变
## 返回 [[名目, 前, 后], …]
static func preview(m: Mod647Run) -> Array:
	var pouch := m.put_bag(POUCH)
	var a := m.put_food(RATION, pouch)
	m.eat(a, "F0 药草囊里吃一份", Mod647Run.MANUAL)
	var b := m.put_food(RATION, pouch)
	var out: Array = []
	var f0 := m.fingerprint()
	m.run.compile_player(true)
	m.run.compile_player(true)
	out.append(["预览编译两遍", f0, m.fingerprint()])
	var f1 := m.fingerprint()
	m.run.compile_player(false)
	out.append(["开战编译一遍", f1, m.fingerprint()])
	var f2 := m.fingerprint()
	m.food.rows()
	m.food.rows()
	out.append(["明细行两遍", f2, m.fingerprint()])
	m.notes.append("F：包里还放着一份没吃的口粮 #%d（%s），三样看完还在：%s" % [b, m.where(b), "是" if m.board().get_item(b) != null else "否"])
	m.snap("F1 看完：份数、剩步、编译差不变", Mod647Run.MANUAL)
	return out


## G 拒绝不吞件：地上的口粮、不能吃的绷带、已经吃掉的那件再吃一次 —— 宿主都返回空，件还在原处，份数和吃过几次不变
## 返回 [[名目, 吃前在哪, 吃后在哪, 返回空?, 份数前, 份数后, 吃过前, 吃过后], …]
static func refuse(m: Mod647Run) -> Array:
	var out: Array = []
	var ground := ItemInstance.create(m.run.items.get_def(RATION), 0)
	m.run.storage.admit(ground)
	out.append(_try(m, "地上的口粮", ground))
	var bandage: ItemInstance = null
	for it in m.board().items():
		if (it as ItemInstance).def.id == &"bandage":
			bandage = it
	out.append(_try(m, "棋盘上的绷带（不能吃）", bandage))
	var kit := kit_ration(m)
	var inst := m.board().get_item(kit)
	m.eat(kit, "G0 先正常吃掉套装口粮", Mod647Run.NATURAL)
	out.append(_try(m, "已吃掉的那件再吃一次", inst))
	m.snap("G1 三次拒绝之后", Mod647Run.MANUAL)
	return out


static func _try(m: Mod647Run, what: String, inst: ItemInstance) -> Array:
	if inst == null:
		return [what, "找不到", "找不到", false, 0, 0, 0, 0]
	var n0 := m.food.entries.size()
	var e0 := m.food.eaten_total
	var w0 := m.where(inst.uid)
	var got := m.food.eat(inst)
	return [what, w0, m.where(inst.uid), got.is_empty(), n0, m.food.entries.size(), e0, m.food.eaten_total]
