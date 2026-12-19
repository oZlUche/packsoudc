extends RefCounted
## MOD-519：多次修复提示合并与读取后清理。隔离目录里 append_to / read / consume，宿主读到的样子对照独立账。

const K := preload("res://core/run/mod_519/mod519_keys.gd")
const B := preload("res://core/run/mod_519/mod519_bench.gd")


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "y"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(B.make("off", {K.KEY: false}).own(), {}, "关：独立账不出明细")


static func run_empty(t: TestCase) -> void:
	var b := B.make("empty")
	t.eq(b.append(SaveReport.new()), OK, "空报告：返回 OK")
	t.eq(b.append(B.rep_retype_only()), OK, "只有改节点类型：返回 OK")
	var f := b.files()
	t.eq([f.main, f.prev, f.tmp], [false, false, false], "空报告与只改类型：都不写文件")
	t.eq(B.shape(SaveReport.read(b.path)), b.own(), "读到空 = 独立账空")


static func run_merge(t: TestCase) -> void:
	var b := B.make("merge")
	t.eq(b.append(B.rep_a()), OK, "A 追加")
	var f1 := b.files()
	t.eq([f1.main, f1.prev], [true, false], "第一次：只有主文件")
	var t1: String = f1.text
	t.eq(b.append(B.rep_b()), OK, "B 追加")
	var f2 := b.files()
	t.eq([f2.main, f2.prev, f2.tmp], [true, true, false], "第二次：旧主文件轮换成上一份，无临时文件")
	t.eq(FileAccess.get_file_as_string(AtomicFile.prev_path(b.path)), t1, "上一份 = 只含 A 的那一版")
	var got := B.shape(SaveReport.read(b.path))
	var own := b.own()
	t.eq(B.core(got), own, "读到的合并 = 独立账 %s" % str(own))
	t.eq([own.refunded, own.rehomed, own.dropped, own.unenchanted, own.retyped, own.total], [3, 1, 1, 1, 1, 50], "合并条目：退 3、挪 1、丢 1、摘 1、改类型 1，退款 50")
	t.eq([own.prev_used, own.backup, own.stamp], [true, "run.json.v3.bak", {"saved": "sB", "now": "nA"}], "标记取或，备份与内容标记取最后一个非空")
	t.eq([got.salvage, got.salvage_funds], [0, 0], "仅运行期的打捞与打捞钱不进文件")
	var mem := B.rep_a()
	mem.merge(B.rep_b())
	t.eq(got.summary, mem.summary(), "读回的提示句 = 内存里直接合并的提示句")
	t.check((got.summary as String) != "", "提示句非空")
	var again := B.shape(SaveReport.read(b.path))
	t.eq(again, got, "读两次：结果相同")
	t.eq(b.files(), f2, "读不删文件")
	var c := B.shape(b.consume())
	t.eq(c, got, "消费：读到的 = 读两次的结果")
	var f3 := b.files()
	t.eq([f3.main, f3.prev, f3.tmp], [false, false, false], "消费后：主文件、上一份、临时文件都删了")
	t.eq(B.shape(b.consume()), {"none": true}, "再消费：空")
	t.eq(b.own(), {"none": true}, "独立账：消费后清空")


static func run_corrupt(t: TestCase) -> void:
	var b := B.make("corrupt")
	b.write_raw(b.path, "{not json")
	t.eq(B.shape(SaveReport.read(b.path)), {"none": true}, "主文件坏：读到空")
	t.eq(b.append(B.rep_a()), OK, "坏主文件上追加：OK")
	t.eq(B.core(B.shape(SaveReport.read(b.path))), b.own(), "新主文件 = 只有 A")
	t.eq(FileAccess.get_file_as_string(AtomicFile.prev_path(b.path)), "{not json", "坏的那份轮换成上一份")
	var arr := B.make("array")
	arr.write_raw(arr.path, "[1, 2]")
	t.eq(B.shape(SaveReport.read(arr.path)), {"none": true}, "主文件是数组：读到空")


static func run_prev_only(t: TestCase) -> void:
	var b := B.make("prev_only")
	b.append(B.rep_a())
	b.append(B.rep_b())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(b.path))
	var f := b.files()
	t.eq([f.main, f.prev], [false, true], "主文件没了、上一份在")
	t.eq(B.shape(SaveReport.read(b.path)), {"none": true}, "只剩上一份：读到空（不回退上一份）")
	t.eq(B.shape(b.consume()), {"none": true}, "只剩上一份时消费：空")
	t.eq(b.files().prev, false, "消费仍删掉上一份")


static func run_write_fail(t: TestCase) -> void:
	var b := B.make("fail")
	b.append(B.rep_a())
	var f0 := b.files()
	b.block_tmp()
	var err := b.append(B.rep_b())
	t.check(err != OK, "临时文件位置被占：写失败 %d" % err)
	b.unblock_tmp()
	var f1 := b.files()
	t.eq([f1.main, f1.prev, f1.text], [f0.main, f0.prev, f0.text], "写失败：主文件与上一份原样")
	t.eq(B.core(B.shape(SaveReport.read(b.path))), b.own(), "写失败：仍能读到 A，B 的条目没写进去")
	t.eq(b.own().dropped, 0, "独立账：失败那份不计")
	b.consume()


static func run_tells(t: TestCase) -> void:
	var r := SaveReport.new()
	r.salvaged = true
	var b := B.make("salvaged")
	b.append(r)
	t.eq(B.core(B.shape(SaveReport.read(b.path))), b.own(), "只有放回仓库标记：也写，读回 = 独立账")
	var r2 := SaveReport.new()
	r2.backup = "x.bak"
	r2.stamp_saved = "s"
	var b2 := B.make("backup_only")
	b2.append(r2)
	t.eq(b2.files().main, false, "只有备份名与内容标记：不写（不算要告诉玩家的）")
	b.consume()
