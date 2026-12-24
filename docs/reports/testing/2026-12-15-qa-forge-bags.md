# 熔铸恢复复测与背包候选读档

主线 ee70b257c，Godot 4.7.1 headless，按候选分离工程及测试存档。遵循 r2，未重测已停止的旧次数与重建资格。

## [熔铸出牌](../../collaboration/qa/已复测/QA-Forge-Output.md)

#1445 1687ae8cc，按原单种子 1 取回刹那，节点 16 使用真实铸炉屏，匕首、鹿角、刹那入槽，出牌后不取直接退出。两个后续进程独立继续同档。首次只检查后退出，第二次取牌远程托付、保存回菜单、重读战败再读局外。两次均为地面 UID 14，炉已用，输入已扣，附魔来源和本金一致。仓库铸牌一枚，无残留续局。原版对照见[中断证据](2026-12-15-qa-recovery-normal.md)。

```text
QA seed forge chana waiting
QA hearth true
QA forged 1
QA before 16 run-1a27a9d1eef-9e3ed119#000007 14 { "enchant": { "trigger": "metal", "direction": "weapon", "rate": 0, "effect": "bone", "target": "default", "tier": 1, "magnitude": 15, "element": "", "from": ["knife", "antler", "chana"] }, "value": 3, "basis": 446 }
QA restart 16 run-1a27a9d1eef-9e3ed119#000007 used=true inventory=[&"bag_leather", &"bag_leather", &"messenger_pack", &"shortsword", &"salve", &"bandage", &"ration", &"forge_token"] token_in_file=true
QA disk 14 { "enchant": { "trigger": "metal", "direction": "weapon", "rate": 0.0, "effect": "bone", "target": "default", "tier": 1.0, "magnitude": 15.0, "element": "", "from": ["knife", "antler", "chana"] }, "value": 3.0, "basis": 446 } ground=true
QA restart 16 run-1a27a9d1eef-9e3ed119#000007 used=true inventory=[&"bag_leather", &"bag_leather", &"messenger_pack", &"shortsword", &"salve", &"bandage", &"ration", &"forge_token"] token_in_file=true
QA disk 14 { "enchant": { "trigger": "metal", "direction": "weapon", "rate": 0.0, "effect": "bone", "target": "default", "tier": 1.0, "magnitude": 15.0, "element": "", "from": ["knife", "antler", "chana"] }, "value": 3.0, "basis": 446 } ground=true
QA warehouse 1 raw=0 active=false
```

另跑 test_qa_forge_output，33 项通过，含正常返回、满包、连续读档与写盘失败回滚。仅候选通过，不代表已合入 main。

## [新包候选快照](../../collaboration/qa/未解决区/QA-Bag-Save.md)

#1442 b6ab4af23，异常档复现。种子 1、普通点 5，合法名单与三组单项变动见下。draw 为预筛的搜索随机种子和抽取结果，session 为实际 SearchSession.search 返回。只验证会话与存档结构，不推断正常玩家可生成异常档或带出同名物品。

```text
QA valid node=5 tags={ &"messenger_pack": 2, &"sacrifice_box": 2 } chana=false old=false
QA chana node=5 tags={ &"chana": 2, &"messenger_pack": 2, &"sacrifice_box": 2 } chana=true old=false
QA draw 404 [&"arc_coil_core", &"chana"]
QA session [&"arc_coil_core", &"chana"]
QA travelers_old_pack node=5 tags={ &"messenger_pack": 2, &"sacrifice_box": 2, &"travelers_old_pack": 2 } chana=false old=true
QA draw 322 [&"travelers_old_pack", &"great_club"]
QA session [&"travelers_old_pack", &"great_club"]
QA bad node=5 tags={ &"messenger_pack": 4, &"sacrifice_box": 2 } chana=false old=false
```

工具排除：初探漏计遭遇判定消耗的一次随机数，候选预测与会话不符；临时探针修正缩进并对齐首抽后重新核对。仅采用最终会话实测。Godot 退出有资源释放提示，未计为游戏丢物。未做真人实机、最终全量或正数保底修复验收。
