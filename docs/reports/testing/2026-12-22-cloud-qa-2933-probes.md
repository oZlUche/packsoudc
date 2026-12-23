# #2933 副本探针

仅用于对应 SHA 的隔离副本。每段 diff 在项目根目录以 patch -p1 应用。#2795 最后一段应用后将 capture.gd 另存为项目根目录 qa.gd。

## 502f61bce · tests/run/test_move_75.gd

```diff
--- a/tests/run/test_move_75.gd
+++ b/tests/run/test_move_75.gd
@@ -196,0 +197,24 @@
+
+class RejectSecond extends ItemStash:
+	func insert(inst: ItemInstance, at: int = -1, spot: Vector2 = NO_SPOT) -> bool:
+		if item_count() == 1:
+			return false
+		return super.insert(inst, at, spot)
+
+static func run_independent(t: TestCase) -> void:
+	t.begin("QA2924 second rejection")
+	var b := GridInventory.new(Vector2i(5,2),95,true)
+	var g := RejectSecond.new(96,2)
+	var box := _gear_case(1,2,2,2)
+	var other := _gear_case(1,2,1,2)
+	var bridge := ItemInstance.create(_rect_item(&"bridge",2,1))
+	bridge.state["charges"] = 7
+	t.check(b.place(box,Vector2i.ZERO) and b.place(other,Vector2i(3,0)) and b.place(bridge,Vector2i(2,0)), "setup")
+	var before := b.to_dict().duplicate(true)
+	var empty := g.to_dict().duplicate(true)
+	t.check(not GearExpand.commit(b,g,box,false,false),"reject")
+	t.eq(b.to_dict(),before,"board rollback")
+	t.eq(g.to_dict(),empty,"ground rollback")
+	for it in [box,other,bridge]:
+		t.check(b.get_item(it.uid)==it and not g.has_item(it.uid),"unique")
+	print("QA2924 rollback ",b.to_dict()==before," ",g.to_dict()==empty)
```

## 502f61bce · tests/run/test_toss_76.gd

```diff
--- a/tests/run/test_toss_76.gd
+++ b/tests/run/test_toss_76.gd
@@ -91,0 +92,24 @@
+
+class QAContext extends BattleContext:
+	var point := 1
+	func roll(_purpose: String, _lo: int, _hi: int, _need: int = -1) -> int:
+		return point
+
+static func run_qa_threshold(t: TestCase) -> void:
+	t.begin("QA2924 thresholds")
+	for layer in 6:
+		var doubles := 0
+		for point in range(1,101):
+			var ctx := QAContext.new()
+			ctx.point = point
+			var a := TestFight70._spec(1000 * StatMath.ONE, {})
+			a.toss = _toss([6,4,2],layer)
+			ctx.sides.append(CombatantRuntime.from_spec(a,0))
+			ctx.sides.append(CombatantRuntime.from_spec(TestFight70._spec(1000 * StatMath.ONE, {}),1))
+			var hits := []
+			ctx.now = BrutusToss.next_due(ctx)
+			BrutusToss.resolve_due(ctx,func(_target,_side,dmg): hits.append(dmg))
+			if hits.size()==2:
+				doubles+=1
+			t.eq(hits,[12*StatMath.ONE,8*StatMath.ONE] if point<=20*layer else [12*StatMath.ONE],"threshold")
+		print("QA2924 layer ",layer," double ",doubles)
```

## 502f61bce · tests/ui/test_roles_75.gd

```diff
--- a/tests/ui/test_roles_75.gd
+++ b/tests/ui/test_roles_75.gd
@@ -64,0 +65 @@
+		var snapshot := r.board.to_dict().duplicate(true)
@@ -68,0 +70,2 @@
+		t.eq(r.board.to_dict(), snapshot, "QA2924 full board reload")
+		print("QA2924 ",card," reload ",r.board.to_dict()==snapshot)
```

## 1073dd721 · tests/run/test_mod_77_breather_endure.gd

```diff
--- a/tests/run/test_mod_77_breather_endure.gd
+++ b/tests/run/test_mod_77_breather_endure.gd
@@ -126,0 +127,15 @@
+
+static func run_qa_replay(t: TestCase) -> void:
+	t.begin("QA1969")
+	var st := S.fresh(12)
+	S.preset(st,true)
+	S.begin(st,_on(),BOTH,"A","elite",5,2)
+	st=S.round_trip(st)
+	var res := S.settle(st,"A",true)
+	t.eq([res.vit,res.layers_out],[9,3],"after reload")
+	st=S.round_trip(st)
+	S.begin(st,_on(),BOTH,"B","battle",1)
+	var before := st.duplicate(true)
+	t.check(S.settle(st,"A",false).replay,"replayed")
+	t.eq(st,before,"stale opposite outcome during B")
+	print("QA1969 ",res," unchanged=",st==before)
```

## 8995e424b · docs/reports/testing/run-star-09/capture.gd

```diff
--- a/docs/reports/testing/run-star-09/capture.gd
+++ b/docs/reports/testing/run-star-09/capture.gd
@@ -14,2 +13,0 @@
-	await RenderingServer.frame_post_draw
-	print(id, " png=", root.get_texture().get_image().save_png(OUT + id + ".png"))
@@ -73,0 +72,5 @@
+	if not flow.save_and_quit() or not flow.continue_run():
+		quit(7)
+		return
+	s = flow.run
+	print("QA2795 reloaded ",s.star_core.to_dict())
@@ -88 +91 @@
-	var ok := results.size() == 1 and s.star_core.distance._last_ids[0] == "AA"
+	var ok := results == [8] and s.star_core.distance._last_ids[0] == "AA"
```

## #1969 现行定稿对照 · 新建 qa.gd

```gdscript
extends SceneTree
func _initialize() -> void:
	var service = preload("res://core/run/mod_77/mod77_settle.gd")
	for n in [0,2,5]:
		var st = service.fresh()
		st.layers=n
		service.begin(st,Mod77Config.from({}),["03P3"],"f","battle")
		var out = service.play(st,"f","a2_endure_below")
		print("QA1969 ",n," ",out.keys()," ",out.get("my_hp")," ",out.get("my_max")," ",out.get("endure"))
	quit()
```
