# 12 月 18 日 · 套装与教程复测、续玩核查

[原单](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-2050) · main a69b806ac · 宿主 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `c26bccbeba6293a0fb0361b7a7066acdd4849a8a`。两修复分别回 collab/mod-10-settle-r1，未组合、未合并。Godot 4.7.1.stable.official.a13da4feb，按候选 SHA 分目录，每进程独立 HOME 和 XDG 数据、配置、缓存。下列套件均跳过 0、未覆盖 0，范围限过滤项。开发方全量不计入本轮。

## P0 MOD-160 · [#2066](https://github.com/oZlUche/packsoudc/pull/2066) `a2a90e96d15b57861eac5e3c7e6a8f3bc76d24b7`

[脚本及原始日志](evidence/2026-12-18-qa-sets-claim-resume/sets.txt)。原单编译与结算独立通过。标准装具 free_mode 种子 1 从 1 到 13，开、关、追踪器置空均有预览和实编译，胜 1 负 0。另用战包与两件测试武器，分别不附规则和附刀规则，每组初始及两轮存续后复核。开启时计两件，伤害 160000、被动条一项，附规则时生效一条。关闭或无追踪器时伤害 110000、被动及规则均无，战包等非套装效果保留。六组均实际获胜，九进程关闭战斗追踪，退出 0。

- 单套 86 项，混跑 6 套 605 项（含前套），均退出 0。混跑含坏 JSON、未来档和重复结算负例。独立缓存探针同进程六次取回相同标准资源且清单不变。
- 独立缓存探针与原 host 开追踪关套装对照均在打印结果后退出 **134**。后者已写胜场。沿[前次退出线索](2026-12-18-qa-sets-tutorial-issue.md)继续跟进，不计为进程通过，未定位退出根因。缓存复核限候选 _trip，独立 setsqa 构造装具每组独立进程。

## P1 MOD-161 · [#2077](https://github.com/oZlUche/packsoudc/pull/2077) `5029018d3ed39d37ba9a8b535c1723028b41e93c`

[脚本及原始日志](evidence/2026-12-18-qa-sets-claim-resume/claim.txt)。按主线欠件答复分项通过。独立运行本头 113 项和原单 tutorialqa，均退出 0。空库或少 salve 整段不发不记，恢复定义再领一次。开场拒绝、营地跳过写失败后内存和原档均为零，重试 250 金、9 件含两盒 salve。通关写失败保留局档及进行中标记，续玩再结算 100 金、3 件含一盒，两次回读稳定。缺件及写失败告警为主动注入。

- 原探针直接读 MetaSave 不执行迁移，缺件通关显示仍欠。另由本头套件核迁移入口，固定清单在有通关凭据的可写档补一次，只读、已领、旧版、仍缺定义不补，补领写失败退回可重试。现用章节均未开带回抵扣。构造开关后带回 salve，旧局可重算只补刀和绷带，无凭据保持欠账。
- 未扩到 new_run 开局写失败、有局档营地跳过、其他结算整体回滚。

## MOD-171 · [#2065](https://github.com/oZlUche/packsoudc/pull/2065) `c554a8cb3e36deb2f829cd1785e96b525a0799f9`

[续玩探针、套件及日志](evidence/2026-12-18-qa-sets-claim-resume/resume.txt)。同 #1838 的宿主代码，候选新增独立模块。free_mode 种子 4242，构造普通生命 +50%、耐力 +30%、首领生命 +40%、速度 +20%。保存后两次独立新建 GameFlow.continue_run，宿主首领生命/速度输入从 1.4/1.25 变成 1/1。地图核心生命倍率 2.1，调用 _battle_at 捕获战前输入仅 1.5，spec_max_hp 从 8820000 降至 6300000，普通战两边均 2156250。另两次加载后显式 attach + resume，恢复 1.4/1.25 和核心 2.1。两探针、100 项套件均退出 0，含预览、章节例外和临时敌人。速度只确认输入丢失，未证明实战攻速变化。真实存续后指定节点调用战前入口，未自然走至核心或打完。建议接续玩时统一恢复四项后复核，未认定正式接入。

## MOD-183 · [#2080](https://github.com/oZlUche/packsoudc/pull/2080) `c1e0f9e561e288c924fae14f1e1405e915503384`

[会话对照](evidence/2026-12-18-qa-sets-claim-resume/resume.txt) · [输入探针](evidence/2026-12-18-qa-sets-claim-resume/keys.txt)。商店收起后仍有 current_shop，可立即重开。两次写读后均无活动会话，屏幕 MAP、目标空、不可直接返回。宿主存前同步节点货架，未见活动会话序列化及恢复，不能据此认定库存丢失。搜索对照读回是 loot。直接在搜索和商店叠层调 reopen_node 均返回 true，候选拒绝 not_map。逻辑探针退出 0。

种子 1，6→17 商店，游戏场景投递 N。直接投到未处理输入阶段可触发同屏信号并替换叠层。完整输入路径没有重开，收起对照也未成功，不能判定玩家可以重复打开。搜索场景停在事件屏，未计为搜索输入通过。首稿 key183 未等叠层到达即调用空对象，超时 124，属探针故障。固定帧率后五稿退出 0。保留退出时资源、RID、ObjectDB 清理日志及旧输入 API 警告。未核鼠标和真实设备。

## 复跑

证据按每个 ===== 文件名分段，将 gd 段放到对应副本根目录。各命令前缀为 timeout 135 godot --headless --path <副本>，关闭 core dump。2065、2080 先 --import（均 0）。

```
2066 -s res://tests/run_tests.gd -- test_qa_mod10_sets_compile
2066 -s res://tests/run_tests.gd -- test_qa_mod10_sets_compile test_mod_10 test_mod_08_items_a2 test_unified_tutorial_b test_game_flow
2066 -s res://host.gd -- <on|off|missing>    # 原 g1838/host.gd 只跑 off 对照
2066 -s res://setsqa.gd -- <on|off|missing> <plain|rule>
2066 -s res://cache66.gd
2077 -s res://tests/run_tests.gd -- test_qa_tutorial_claim
2077 -s res://tutorialqa.gd
2065 -s res://tests/run_tests.gd -- test_mod_171_scaling
2065 -s res://<q171|hp>.gd
2080 -s res://q183.gd
2080 -s res://key183.gd
2080 --fixed-fps 60 -s res://keyfix.gd
2080 --fixed-fps 30 -s res://<keys|input|unhandled|fullkey>.gd
```

未跑阶段全量、全套自动图形、真人或实机。未放行阶段。#2056 已合回 #1825 a5596d99e，比较修复头无文件差异，未重跑。
