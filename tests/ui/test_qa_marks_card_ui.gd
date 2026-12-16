## QA-Faithless-Scout (L1-08 card faces, after #1545 / #1579): every wired own card of Andreus shows art in its medallion
## and says Passive / Active under its name, in both languages. Before, Marks (01P4) and Rush (01S1) had an empty circle
extends RefCounted

const KINDS := {"01P2": ["常驻", "Passive"], "01P4": ["常驻", "Passive"], "01S1": ["主动", "Active"], "01S2": ["主动", "Active"]}


static func frame_marks_card_faces(t: TestCase, _root: Window) -> void:
	t.begin("QA-Faithless-Scout L1-08 · 专属牌面：谈判、暗记、抢先一步、讨个价的圆章都有图，名字下写常驻 / 主动；中英两语")
	t.eq(P07FaithlessRun.WIRED, ["01P2", "01P4", "01S1", "01S2"] as Array[String], "这条分支接好的四张专属牌")
	var lang := UiText.lang
	for l in ["zh", "en"]:
		UiText.lang = l
		for cid in P07FaithlessRun.WIRED:
			var card := P07FaithlessRunCards.make(cid, func() -> void: pass)
			var icon := card.find_child("Icon", true, false) as TextureRect
			var kind := card.find_child("Kind", true, false) as Label
			var want: Array = KINDS.get(cid, ["?", "?"])
			t.eq([icon != null and icon.texture != null, kind.text if kind != null else ""], [true, want[0] if l == "zh" else want[1]],
				"%s %s：圆章有图，写%s" % [l, cid, want[0]])
			t.eq(icon.mouse_filter if icon != null else -1, Control.MOUSE_FILTER_IGNORE, "%s %s：图不接鼠标（点牌照常）" % [l, cid])
			card.free()
	UiText.lang = lang
