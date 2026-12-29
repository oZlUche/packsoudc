## 作者 12-25：事件选项拆成做什么、付出、得到；认不出的原样留着，不丢字
extends RefCounted


static func _texts(list: Array[Dictionary]) -> Array:
	return list.map(func(d: Dictionary) -> String: return d["text"])


static func run_split(t: TestCase) -> void:
	t.begin("事件选项拆栏")
	var d := EventDeal.read("投币（20，机关零件 ×2）", true)
	t.eq([d.title, _texts(d.pay), _texts(d.gain), d.note], ["投币", ["20"], ["机关零件 ×2"], ""], "付钱拿东西")
	d = EventDeal.read("卖掉（+20）")
	t.eq([_texts(d.pay), _texts(d.gain)], [[], ["20"]], "正数是得到")
	d = EventDeal.read("走进去（倒计时 −1，一半得一件稀有以上，一半立刻开打）")
	t.eq([d.title, _texts(d.pay), d.won, d.note], ["走进去", ["1"], ["一半得一件稀有以上"], "一半立刻开打"], "写成句子的：好处和风险分开")
	d.hide_gains()
	t.eq([_texts(d.pay), d.gain.size() + d.won.size(), d.note], [["1"], 0, "一半立刻开打"], "没选过：奖励不写，付出和风险照写")
	d = EventDeal.read("打开来吃（一半对一半：体力加二，或者体力减一）")
	d.hide_gains()
	t.eq(d.note, "可能体力减一", "半句风险单独成句")
	for row: Array in [["关上门（往下一层，倒计时不动）", "往下一层"], ["Close the door (Down one level; no countdown used)", "Down one level"],
			["「跟着慢的那个走。」（直接到相邻的一个没去过的点）", "直接到相邻的一个没去过的点"], ["\"Follow the slow one.\" (To an adjacent unvisited point)", "To an adjacent unvisited point"],
			["「跨过去。」（直接到下一块空地，背包里长 2 格根须）", "直接到下一块空地，背包里长 2 格根须"], ["\"Step over it.\" (To the next clearing; +2 root cells)", "To the next clearing"]]:
		d = EventDeal.read(row[0])
		d.hide_gains()
		t.check(d.note.begins_with(row[1]), "会挪地方的，没选过也写：%s" % row[1])
	d = EventDeal.read("\"Ring the bell.\" (−2 root cells; no roots: Dried Herbs ×2)")
	d.hide_gains()
	t.eq([d.pay.size(), d.note], [0, ""], "减根须是好处，没选过不写")
	var jar: String = (UiText.TEXT["sky.jar"] as Dictionary)["en"]
	t.eq(EventDeal.read("\"Take mine.\" (%s for 2 remedies as rare)" % jar).note, "%s for 2 remedies as rare" % jar, "要交的几样东西不拆散")
	d = EventDeal.read("试一试（60%）")
	t.eq([d.title, d.note], ["试一试（60%）", ""], "短的留在名字后面")
	d = EventDeal.read("离开")
	t.eq([d.title, d.pay.size() + d.gain.size()], ["离开", 0], "没有括号")
	d = EventDeal.read("放上去（交出 ×1，+45）", false, "铁矿石")
	t.eq([_texts(d.pay), _texts(d.gain)], [["铁矿石 ×1"], ["45"]], "只写了几件的补上名字")
	d = EventDeal.read("直接拿走工钱（地板塌了一块：体力 −1，+25）")
	t.eq([d.pay, _texts(d.gain), d.note], [[{"icon": EventDeal.HEART, "text": "1"}], ["25"], "地板塌了一块"], "体力前面的话写在下面")
	d = EventDeal.read("Dig it out. (Standing: Growers +2, League −2)")
	t.eq([_texts(d.pay), _texts(d.gain)], [["League standing −2"], ["Growers standing +2"]], "英文声望两项都认得")
	var price := ChangeMoney.new()
	t.check(not price.spends(), "得钱")
	price.reward_key = &"drug"
	t.check(price.spends(), "按奖励定价的是付钱")
