# Q30 · 同款普通掉落满足必掉时的保护

云端 45，基线 c08b49f73。仅验证原服务，未执行模型稿，未改变游戏。正式准备页辅助设置本图已首胜，普通档第一出生点。沿 tests/ui/test_q30_ruins.gd 与 test_q30_hourglass.gd 的 _trip 到取核心节点，用 EnemyKit.spec_of 只读编译并用节点 loot 种子单独读取 DropResolver.roll。废墟 2、5 分别为守卫和导师，沙漏 5、2 为大钟和监工。大钟 5 的 dropped 含黄铜板、主发条两件、黄铜齿轮一件。两图初次探针只有打印，测试器判未覆盖，补断言后 test_probe45 退出 0，6 项通过（含配装探查）。未打核心或实拾。

## 最小反例

在断网副本 tests/loot/test_q30_rewards_boundary.gd 写入下列夹具。Godot 4.7.1 --headless --editor --import 后执行 --headless --script res://tests/run_tests.gd -- test_q30_rewards_boundary。导入、执行均退出 0。原服务 3 项通过，无脚本错误或负向报错。固定概率仅用于隔离来源，未改正式掉率。

```gdscript
extends RefCounted

static func run_boundary(t: TestCase) -> void:
	t.begin("Q30 guaranteed same item")
	var db := TestSupport.load_content("free_mode", ["events"]).items
	var ctx := LootContext.new()
	ctx.drop_owned_chance = StatMath.ONE
	var rule := DropRule.new()
	var rng := RandomNumberGenerator.new()
	var content := {"items":[{"id":"mainspring"}]}
	for marked in [false,true]:
		if marked:
			content.guaranteed_drops = ["mainspring"]
		rng.seed = 5
		var rolled := DropResolver.roll(content,rule,ctx,db,rng,true)
		print("PROBE guaranteed=",marked," dropped=",rolled.dropped)
		t.eq(rolled.dropped,[&"mainspring"],"same output")
	var old := db.get_def(&"mainspring")
	var new_def := db.get_def(&"brass_gear")
	t.check(ItemValue.of(old) == 30 and ItemValue.of(new_def) == 30 and old.cell_count() == new_def.cell_count() and old.rarity == new_def.rarity, "same value and size")

```

```text
PROBE guaranteed=false dropped=[&"mainspring"]
PROBE guaranteed=true dropped=[&"mainspring"]
```

[原规则](../../../core/loot/drop_resolver.gd#L121) 在概率已给主发条时不追加第二份，标记组的唯一一份必须保留。Pro 首稿此时仍标 owned，赐福把该份移到末尾时也保留 owned。若大钟命中材料，主发条与黄铜齿轮同为蓝、30、单格，可以误换唯一必掉。这是静审反例，未观察到线上物品损失。

首稿路径误写 core/run/drop_resolver.gd，审阅时按实际源码定位。改动超出两个授权函数，还涉及 top_up、_bless_rolled 和 _strip_faith，未附测试。[装袋后还原](../../../core/loot/drop_resolver.gd#L359) 按同 ID 排队回填品质和次数，没有逐份凭据。未验证真实替换、存退、入库或线索。请求明确允许传递来源的函数和无法证明时的排除范围。原版继续生效。
