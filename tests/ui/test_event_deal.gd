## 作者 12-25：事件选项拆成做什么、付出、得到；认不出的原样留着，不丢字
extends RefCounted


static func _texts(list: Array[Dictionary]) -> Array:
	return list.map(func(d: Dictionary) -> String: return d["text"])


static func test_split(t: TestCase) -> void:
	t.begin("事件选项拆栏")
	var d := EventDeal.read("投币（20，机关零件 ×2）", true)
	t.eq([d.title, _texts(d.pay), _texts(d.gain), d.note], ["投币", ["20"], ["机关零件 ×2"], ""], "付钱拿东西")
	d = EventDeal.read("卖掉（+20）")
	t.eq([_texts(d.pay), _texts(d.gain)], [[], ["20"]], "正数是得到")
	d = EventDeal.read("走进去（倒计时 −1，一半得一件稀有以上，一半立刻开打）")
	t.eq([d.title, _texts(d.pay), d.note], ["走进去", ["1"], "一半得一件稀有以上，一半立刻开打"], "认不出的写在下面")
	d = EventDeal.read("试一试（60%）")
	t.eq([d.title, d.note], ["试一试（60%）", ""], "短的留在名字后面")
	d = EventDeal.read("离开")
	t.eq([d.title, d.pay.size() + d.gain.size()], ["离开", 0], "没有括号")
