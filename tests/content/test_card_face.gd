## 升级牌说明拆成时机、效果、数字（作者 12-25：先写效果，再写大数字）
extends RefCounted


static func _say(text: String) -> Array[String]:
	var out: Array[String] = []
	for b in CardFace.parse(text):
		match String(b.kind):
			"row":
				out.append("%s|%s|%s%s" % [b.name, b.base, b.value, b.unit])
			"pair":
				out.append("%s=%s" % [b.name, b.text])
			"tiers":
				out.append("tiers %d" % b.list.size())
			_:
				out.append("%s:%s" % [b.kind, b.text])
	return out


## 没有数字的牌：[正文放大几倍, 拆成几块]
static func _big(text: String) -> Array:
	var blocks := CardFaceText._punch(CardFace.parse(text))
	return [CardFaceText._prose_scale(blocks), blocks.size()]


static func run_face(t: TestCase) -> void:
	t.begin("升级牌说明 · 效果在前、数字在后")
	t.eq(_say("开战时，每只宠物每层提供 6 点护甲。"), ["when:开战时", "每只宠物每层提供护甲||+6"], "作者举的例子")
	t.eq(_say("休息或扎营每恢复 1 点体力，下一场开战时获得生命上限 10% 的护甲，可以累计。"), ["when:休息或扎营每恢复 1 点体力", "下一场开战时获得护甲|生命上限|10%", "note:可以累计"], "按什么算单列，条件里的数不放大")
	t.eq(_say("拆分时，有 20% / 35% / 50% 的概率多得一件零件。"), ["when:拆分时", "多得一件零件|概率|20% / 35% / 50%"], "概率")
	t.eq(_say("每连续猜中一手，武器直接伤害 +4 个百分点，不设上限。"), ["when:每连续猜中一手", "武器直接伤害||+4个百分点", "note:不设上限"], "补充在后")
	t.eq(_say("从动件被带动时，耐力消耗每层 −8%。"), ["when:从动件被带动时", "耐力消耗每层||−8%"], "「耐力消耗」不当成付出")
	t.eq(_say("兽栏外的宠物，重量减半。"), ["text:兽栏外的宠物，重量减半"], "没有数字的整句留着")
	t.eq(_say("武器出手时，轮流用上。\n主食：返还耐力 30%\n蔬菜：伤害变成护甲 20%"), ["when:武器出手时", "text:轮流用上", "主食=返还耐力 30%", "蔬菜=伤害变成护甲 20%"], "分支")
	t.eq(_say("那里的武器主属性提高：\n铜 10% / 银 15% / 金 20%"), ["text:那里的武器主属性提高", "tiers 3"], "有名字的几档")
	t.eq(_say("When you attack, all damage +10%."), ["when:When you attack", "All damage||+10%"], "英文")
	t.eq(_big("兽栏外的宠物，重量减半。"), [1.8, 2], "没有数字：短的后半句单独放大")
	t.eq(_big("机关匣左边的从动区加宽一列，或加高一行。"), [1.3, 1], "「或……」是补充，不拆开，整句放大")
	t.eq(_big("每只宠物每层提供 6 点护甲。"), [0.0, 1], "有数字的不归这里管")
