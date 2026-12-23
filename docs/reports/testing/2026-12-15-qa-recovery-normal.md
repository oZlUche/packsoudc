# 追索装备处置与跨局重建资格

Godot 4.7.1 无头，独立用户目录，main 52fb9fbb8。比较 #1436 a761afec4 与 #1428 852c2e87e。前者含重建资格和追索旧实现，后者含取回修复、无重建判定。没有拼接分支。[通知主线及修复线](https://github.com/oZlUche/packsoudc/pull/1436#issuecomment-7740620766) · [返修交接](https://github.com/oZlUche/packsoudc/pull/1428#issuecomment-7740661503)

## 复现及结论

使用测试仓库预置装备和辅料，试验开启，free_mode，第一趟种子 1。通过 begin 带入、run.fail 触发战败、resume 结算，按图寻路、拾取。每次处置后 save，新流程 continue_run 再败，再从磁盘读取局外登记及资格。未改写追索键、状态或次数。战败用逻辑入口触发，未模拟致死战斗、真人操作或重建交易。

- 大魔导杖，后三趟种子 1005，商店 37 转移到商人棋盘、同步成交、离店。#1436 同键三次卖出各 180，战败后局外资金始终零，不据此宣称局外赚到 540。只成交一次、后两趟不取直接战败仍 eligible。名单外 armor_piercer 同样可复售但 not_allowed。#1428 首卖即终止，后两次未取仍 recovered。
- 刹那，后续种子 1 各带匕首、鹿角，背信使背囊，在 16 用铸炉屏 put_in、forge、take_token、to_map，远程托付产物。#1436 仓库铸牌递增至三枚，原件获得资格。#1428 只有一枚。直接远程托付刹那两版均入库一次，旧键关闭，#1436 occupied。
- 熔铸另有独立丢物。出牌槽生成后读取自动档，炉已熄、原件与铸牌均不在容器。#1428 另以独立进程退出再启动，复核同键与存档文本。详见 [Output](../../collaboration/qa/未解决区/QA-Forge-Output.md)。
- 预期负例与工具限制。独一刹那被商店拒绝，初探脚本误期望成功，舍弃该成交尝试。劣化刹那自动移入商店失败，未确认原因，不记缺陷。Godot 退出有对象及资源释放提示。临时探针部分退出码受兜底 quit(2) 影响，以明确写出的读盘结果为据。未覆盖普通托付点的新版本回归、写盘失败及最终合流。

## 证据节选

end 各列为动作、趟次、重读钱包、结算判断、是否原键、状态、余次、该定义局外数量、局外资金。verdict 为原键匹配、定义、资格和原因。autosave 为炉已用、仍持有原件、仍持有铸牌。

### a761afec4

```text
QA seed sale grand_magus_staff waiting
QA sale  180
QA wallet 80 -> 260
QA end ["sale", 1, 260, "left", true, "waiting", 2, 0, 0]
QA verdict [true, "grand_magus_staff", false, "recoverable"]
QA sale  180
QA wallet 80 -> 260
QA end ["sale", 2, 260, "left", true, "waiting", 1, 0, 0]
QA verdict [true, "grand_magus_staff", false, "recoverable"]
QA sale  180
QA wallet 80 -> 260
QA end ["sale", 3, 260, "left", true, "expired", 0, 0, 0]
QA verdict [true, "grand_magus_staff", true, "eligible"]
QA next sale closed false
QA seed sale grand_magus_staff waiting
QA sale  180
QA wallet 80 -> 260
QA end ["sale", 1, 260, "left", true, "waiting", 2, 0, 0]
QA verdict [true, "grand_magus_staff", false, "recoverable"]
QA skip 2 waiting 1
QA skip verdict recoverable
QA skip 3 expired 0
QA skip verdict eligible
QA next sale closed false
QA seed forge chana waiting
QA hearth true
QA forged 1
QA autosave true false false
QA remote forge_token <null>
QA end ["forge", 1, 0, "left", true, "waiting", 2, 1, 0]
QA verdict [true, "chana", false, "recoverable"]
QA hearth true
QA forged 1
QA autosave true false false
QA remote forge_token <null>
QA end ["forge", 2, 0, "left", true, "waiting", 1, 2, 0]
QA verdict [true, "chana", false, "recoverable"]
QA hearth true
QA forged 1
QA autosave true false false
QA remote forge_token <null>
QA end ["forge", 3, 0, "left", true, "expired", 0, 3, 0]
QA verdict [true, "chana", true, "eligible"]
QA next forge closed false
QA seed remote chana waiting
QA remote chana <null>
QA end ["remote", 1, 0, "picked", true, "recovered", 2, 1, 0]
QA verdict [true, "chana", false, "occupied"]
QA no pickup remote 1 closed
QA next remote closed false
```

### 852c2e87e

```text
QA seed sale grand_magus_staff waiting
QA sale  180
QA wallet 80 -> 260
QA end ["sale", 1, 260, "picked", true, "recovered", 2, 0, 0]
QA no pickup sale 1 closed
QA next sale closed false
QA seed sale grand_magus_staff waiting
QA sale  180
QA wallet 80 -> 260
QA end ["sale", 1, 260, "picked", true, "recovered", 2, 0, 0]
QA skip 2 recovered 2
QA skip 3 recovered 2
QA next sale closed false
QA seed forge chana waiting
QA hearth true
QA forged 1
QA autosave true false false
QA remote forge_token <null>
QA end ["forge", 1, 0, "picked", true, "recovered", 2, 1, 0]
QA no pickup forge 1 closed
QA next forge closed false
QA seed remote chana waiting
QA remote chana <null>
QA end ["remote", 1, 0, "picked", true, "recovered", 2, 1, 0]
QA no pickup remote 1 closed
QA next remote closed false
```

### 852c2e87e 两个进程

```text
QA seed forge chana waiting
QA hearth true
QA forged 1
QA before 16 run-1a27a60d2bb-d024001f#000007 14
QA restart 16 run-1a27a60d2bb-d024001f#000007 used=true inventory=[&"bag_leather", &"bag_leather", &"messenger_pack", &"shortsword", &"salve", &"bandage", &"ration"] token_in_file=false
QA after picked recovered
```

## 修复复测

沿前次异常样本，Legacy 完整记录正常，其余拒绝。Trail 独立读盘对照及 test_qa_rebuild_trail 37 项通过。扣次合法不代表处置正确，实际处置问题沿 Identity 跟进。

### Legacy 与 Trail

```text
QA ok placed=placed status=["active", 2] got=true
QA uid placed=closed status=["active", -1] got=false
QA origin placed=closed status=["active", -1] got=false
QA seq placed=closed status=["active", -1] got=false
QA key placed=closed status=["active", -1] got=false
QA state placed=closed status=["active", -1] got=false
QA bengshan ["run-a", "run-b", "run-c"] expired { "eligible": true, "reason": "eligible" }
QA bengshan ["run-a", "run-a", "run-a"] unconfirmed { "eligible": false, "reason": "not_final" }
QA bengshan ["", "", ""] unconfirmed { "eligible": false, "reason": "not_final" }
QA bengshan ["a", "b"] unconfirmed { "eligible": false, "reason": "not_final" }
QA bengshan [1.0, 2.0, 3.0] unconfirmed { "eligible": false, "reason": "not_final" }
```
