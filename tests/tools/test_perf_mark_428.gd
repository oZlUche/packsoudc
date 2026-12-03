## 报告 428 第 7 条：测速记号 [PerfMark]（性能探针给切屏分段用）—— 关着什么也不记；
## 开着时套着的段，里层从外层扣掉，各段加起来不超过最外层的总时长
extends RefCounted


static func run(t: TestCase) -> void:
	t.begin("428 · 测速记号：关着不记；套着的段里层从外层扣掉，各段加起来就是最外层那一段")
	PerfMark.reset(false)
	PerfMark.begin()
	PerfMark.end(PerfMark.SAVE)
	t.eq(PerfMark.spent, {}, "关着：什么也不记")
	PerfMark.reset(true)
	var t0 := Time.get_ticks_usec()
	PerfMark.begin()
	OS.delay_usec(2000)
	PerfMark.begin()
	OS.delay_usec(3000)
	PerfMark.end(PerfMark.LOAD)
	PerfMark.begin()
	OS.delay_usec(1000)
	PerfMark.end(PerfMark.SAVE)
	PerfMark.begin()
	OS.delay_usec(1000)
	PerfMark.end(PerfMark.LOAD)
	PerfMark.end(&"outer")
	var whole := Time.get_ticks_usec() - t0
	var spent := PerfMark.spent.duplicate()
	PerfMark.end(&"extra")
	t.eq(PerfMark.spent, spent, "没有开着的段时多收一次：不记")
	PerfMark.reset(false)
	t.eq(PerfMark.spent, {}, "关掉：清空")
	var load_us := int(spent.get(PerfMark.LOAD, 0))
	var save_us := int(spent.get(PerfMark.SAVE, 0))
	var outer_us := int(spent.get(&"outer", 0))
	t.check(load_us >= 4000, "同名的两段加在一起（%d 微秒）" % load_us)
	t.check(save_us >= 1000, "存盘那一段（%d 微秒）" % save_us)
	t.check(outer_us >= 2000, "外层只算自己的（%d 微秒）" % outer_us)
	t.check(load_us + save_us + outer_us <= whole, "三段加起来不超过从头到尾的 %d 微秒：里层没有在外层里再算一遍" % whole)
