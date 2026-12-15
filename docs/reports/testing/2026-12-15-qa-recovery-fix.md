# 追索修复定向复测

[#1428](https://github.com/oZlUche/packsoudc/pull/1428#issuecomment-7739058912) 34f27f676，基线 4fcc59b56，索引主线 2f905a207。Godot 4.7.1 headless，独立用户目录。候选结论不覆盖主线合流或阶段放行。

## 独立存档

- 试验开启，free_mode 种子 1，用 _lose_def 在地面生成噬血骨刺并战败。两份独立档各出发三趟，装备信使背囊。抵达后分别直接在地面合成、取进背包再合成。仅取到原件时在地面补一份霜腺，调用 fuse_items，霜牙入包后远程托付。每趟保存、重建流程从盘读回、战败结算。两组第一次均为 picked，同一旧键始终 recovered，后两趟取不到骨刺，局外霜牙始终一件。原报告三件的路径在该组合未再复现。
- 残损档负例是游戏迁移缺陷。按 test_qa_recovery._legacy 造旧胸甲档，保存局外、重建流程、同章出发并走到落点。完整档正常。仅把 item.origin 改成空数组，迁移为 waiting 3，放置后 active 2，取不到物品。两次越界分别来自 normalize 和 on_arrive。另删 uid 仍可领取，身份校验待补。限注入残损旧档，未证明自然坏档或复制。已退回 [Legacy](../../collaboration/qa/未解决区/QA-Recovery-Legacy.md)。
- 棋盘短剑分别留板、在免费撤离点封存，再注入同号胸甲落地，存读后战败。两组均暂缓、留档、局数与入账为零，冲突告警符合预期。配合 run_uid_conflict 复读仍暂缓、消除后只结一次，关闭 [Conflict](../../collaboration/qa/已复测/QA-Loss-Conflict.md)。

## 证据节选

```text
QA bag=false trip=1 got=true recovery=picked old=true status=recovered stored=1
QA bag=false trip=2 got=false recovery= old=true status=recovered stored=1
QA bag=false trip=3 got=false recovery= old=true status=recovered stored=1
QA bag=true trip=1 got=true recovery=picked old=true status=recovered stored=1
QA bag=true trip=2 got=false recovery= old=true status=recovered stored=1
QA bag=true trip=3 got=false recovery= old=true status=recovered stored=1
QA ok placed=placed status=["active", 2] got=true
QA uid placed=placed status=["active", 2] got=true
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
              [0] from_dict (res://core/inventory/item_instance.gd:310)
              [1] normalize (res://core/run/p06/lost_pack.gd:149)
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
              [0] from_dict (res://core/inventory/item_instance.gd:310)
              [1] on_arrive (res://core/run/p06/recovery.gd:153)
QA origin placed=placed status=["active", 2] got=false
QA sealed=false uid=3 held=true saved=true runs=0 credited=0
QA sealed=true uid=3 held=true saved=true runs=0 credited=0
9538.6 ms  47 项  res://tests/run/test_qa_recovery.gd
  2650.7 ms  42 项  res://tests/ui/test_qa_loss_held.gd
跳过 0，未覆盖 0
通过  89 项断言，2 个套件，耗时 13161 ms
```

## 复用与范围

用 tests/run_tests.gd 指定 test_qa_recovery 和 test_qa_loss_held。套件未覆盖上述嵌套残损负例。售卖套件直接移除棋盘物品，真实商店资金、熔铸与写盘失败仍待补验。暂缓提示双语套件通过，三档字号和 3B 合流待验。没有运行真人实机或全量。4.6.3 初跑出现 AltarModule.perks 类型错误，弃用该结果。4.7.1 退出有 ObjectDB 与资源未释放提示，未计入业务断言。
