# 托付、求饶、分标、改点与安德烈乌斯牌面定向复测

2026-12-16 · 检验线 · Godot `4.7.1.stable.official.a13da4feb`，Linux，按候选分别导出开发副本并隔离 HOME。接续 main `d4c86ced8`。判定限下表版本，未合并开发或修复分支。

| 原单与修复 PR | 修前 | 代码 | 实测 PR 头 | 修复分支 |
|---|---|---|---|---|
| [托付混堆 #1516](https://github.com/oZlUche/packsoudc/pull/1516) | 523f707e8 | 834a50b54 | 8e19b64bc | fix/QA-Entrust-Stack |
| [求饶读档 #1541](https://github.com/oZlUche/packsoudc/pull/1541) | 7fee1063b | 0f8e2ad56 | d0227b0b8 | fix/ransom-save-more |
| [狩猎分标 #1547](https://github.com/oZlUche/packsoudc/pull/1547) | 57b1586ef | 08957b722 | baebff8ee | fix/QA-Hunt-Pending-Key |
| [改点 #1582](https://github.com/oZlUche/packsoudc/pull/1582) | 41b8b2dbc | b38a23470 | b8ddd4ef6 | fix/retype-enemy-keys |
| [改星重放 #1588](https://github.com/oZlUche/packsoudc/pull/1588) | 3f210f26f | 3f7141591 | db50da936 | fix/QA-Star-Reroll-Replay |
| [先手准备和假退 #1592](https://github.com/oZlUche/packsoudc/pull/1592) | 34bb7febf | af5089b7e | eb2cb373c | fix/QA-Faithless-Scout-Prep |
| [佯退选件 #1594](https://github.com/oZlUche/packsoudc/pull/1594) | 34bb7febf | 29c2db41c | 27b171243 | fix/QA-Pick-Style-Feint |

前三项各只改一份生产脚本。对照副本保留修复方新增测试，分别还原基线的 `ui/game/safe_screen.gd`、`core/run/run_state.gd`、`core/run/p07/p07_hunt_run.gd`。保留原套件，额外探针在隔离副本运行。修复方自测未计入下列数字。

## 结论与复现

| 检查 | 修前失败 / 断言数 | 候选通过 / 套件数 | 判定 |
|---|---|---|---|
| [托付](../../collaboration/qa/已复测/QA-Entrust-Stack.md) | 16 / 40 | 153 / 3 | 原单定向通过 |
| 信使临时组合 | 沿用[原复现](2026-12-15-qa-entrust-stack.md) | 94 / 2 | 含信使，单列 |
| [求饶](../../collaboration/qa/已复测/QA-Ransom-Save-More.md) | 3 / 10 | 224 / 3 | 原单定向通过 |
| [分标](../../collaboration/qa/已复测/QA-Hunt-Pending-Key.md) | 4 / 8 | 147 / 4 | 原单定向通过 |
| [改点](../../collaboration/qa/未解决区/QA-Star-Reroll.md) | 3 / 10 | 1522 / 6 | 原字段和掉落样本通过，二次改点为构造 |
| [选牌](../../collaboration/qa/未解决区/QA-Faithless-Scout.md) | 沿用[原图](2026-12-16-feint-scavenger-choices.md) | 101 / 3 | 牌面与截图辅助分项验收，#1592 未含同名修复 |
| 佯退同名选件 | 沿用原图，另见 #1592 同基线对照 | 109 / 3 | 行列、焦点和实例核对通过 |

表内四次修前负例退出 1。各候选和临时组合退出 0，测试器跳过 0、未覆盖计数 0，无 SCRIPT ERROR。测试器只统计已选套件，范围外事项见下文。

### 托付格

1. 用原套件种子 1 及补测种子 60，定位免费撤离点。关窗交出 5 颗大地结晶，重开后放 3 颗。先验封存堆可拖至 (2, 2) 且不能取回。预览、直接提交及 DragLayer 双向落点均不合堆，按 UID 和实际读回实例查数量。背包拖入和地面预览、直接合堆提交均未改变封存数。两堆未封存的 2 颗仍可叠为 4。
2. 撤回草稿，保存续局，触发超时失败。5 颗仍封存，3 颗在背包、结算去向 lost，实际仓库增量 5。拖放取消时曾报原位占用后自动装填，未造成数量或封存归属异常，未要求坐标复原。
3. 单支无信使，条件分支未执行。在 #1503 `65d63a944` 的独立副本仅替换为 #1516 的 `safe_screen.gd` 并带入两份测试。信使先交出 4 颗，再走上述路径，入库增量 9。未提交该组合。跨章、手动拆堆与正式合流待验。

### 求饶与狩猎

- 安德烈乌斯对猎手逃跑失败再落败，天平合并两笔。体力 2 时存档读回拒付，两次各扣 1，结局为猎手。另一分路按报价 72 支付，再次提交被拒，合计只扣 72，体力 2 不变。现行普通单笔随角色套件核验。将副本移除 battle_scale，构造有无 more 两种输入，写入生命、耐力、回复 20 / 9 / 2，首次读回 70 / 18 / 4，重新序列化再读仍相同，报价和战败来源保留。未包含 L1-04 合流的 fl_event。
- 分标覆盖构造整数和地图生成的敌人。受控设置待战，正常样本节点 38，主标 armor、副标 tempo。JSON 单读和双读均保留，开战锁定并消费预约，战后清除。换敌、换点、待战消失、旧标识不匹配均未沿用。未核旧标识重选界面及 #1536、#1544 合流。

### 改点与掉落

种子 76，大地信仰。测试定位到节点 6，放入 EnemyPlacer 生成的 cave_bear 内容和节点保底，领取驻扎并通过腰带使用扎营，JSON 读回。修前休息点仍有 bear_paw，修后为空。再直接调用旧 AltarReshapeNodePerk 改回战斗，二次读回后以同一随机序列调用 DropResolver.roll。新敌人均为 butcher，修前掉落 serrated_arrows、toad_leg 和 bear_paw，修后只有前两项，节点保底字段保留。修前副本还原 enemy_placer.gd 和 node_events.gd，只跑独立探针。

大地现行 active_perks 无该改造构件，见 [test_altar.gd](https://github.com/oZlUche/packsoudc/blob/b8ddd4ef6/tests/run/test_altar.gd#L202-L206)。腰带为生产入口，节点位置、魔兽配置及二次改点受控。未证实普通玩家能走完该链，未跑自然战斗及拾取入包。

### 改星工具的负例

以 `PACKSDC_TEXT_SIZE=small|medium|large` 分别设置字号，执行 `godot --headless --debug --script res://tools/p07/p07_star_reroll.gd -- --replay --lang=zh`，再换 en。六组各 24 步、0 不符、退出 0，无脚本或格式错误。本次调试重放未见两条同名警告，未替代独立静态扫描。

中文大号对照仅换回旧工具。第 6 步产生格式错误，汇总仍成功且退出 0。修后在 battle_only 的 _show 后一次只改变一个输入。左栏整句替换为 wrong、清空、增加 target_keys[1]、注入 push_error 各得到 1 不符、退出 1。额外目标负例含临时按钮退出残留。第五组把矛盾后缀追加到正确提示，仍成功退出 0，故[退回原单](../../collaboration/qa/未解决区/QA-Star-Reroll.md)。这是工具遗漏，未观察到正常游戏产生矛盾提示。未做改星图形重放与键盘焦点验收。

### 佯退与选牌图形

用 Xvfb 1920 × 1200、Mesa llvmpipe，按上文字号和语言选择，执行以下命令。#1592 两个脚本各跑中英三档，#1594 仅跑第二个脚本中英大号。共 14 次退出 0，无脚本错误。[50 张图的尺寸和 SHA-256](evidence/2026-12-16-qa-candidate-recheck/frames.txt)随报告提交。共享目录未挂载，原图和原始日志随本次工作区交付 `/workspace/qa-2026-12-16-recheck.zip`，未入库。

```bash
godot --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_andreus_feint_run_shot.gd -- "$out" "$lang"
godot --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_andreus_feint_run_feint_shot.gd -- "$out" "$lang"
```

种子 38，脚本控制升级至 6 级。#1592 的四张专属牌有图和类型，选牌与战前抽查未见出生点提示，未复现普通出发残留。同名短剑仍无位置。#1594 大号图分别标明第 1 行第 1 列、第 3 行第 2 列，当前项唯一深底。自动测试在战前选择第二把，焦点回第一把后确认对象不变。移走第二把后拒绝，挪位重开位置更新，偷袭为零时开战事件只含所选 UID。未做自然升级、真实鼠标悬停、连续键盘导航及 #1594 小中号图形核验。两个修复互不包含，待合流复核。

## 证据与限制

- [定向套件及退出码](evidence/2026-12-16-qa-candidate-recheck/suites.txt)按各组日志首行的过滤词运行 `godot --headless --script res://tests/run_tests.gd -- …`。#1592 和 #1594 也用此入口。隔离副本中复制原测试再按[探针差异](evidence/2026-12-16-qa-candidate-recheck/probes.diff.txt)调整副本，原测试不动。[扎营探针](evidence/2026-12-16-qa-candidate-recheck/test_review_camp.gd.txt)放入副本 tests/run 并去掉 .txt。[重放第 6 步与汇总](evidence/2026-12-16-qa-candidate-recheck/star.txt)含修前、六组正例、五组负例。
- [导入摘要](evidence/2026-12-16-qa-candidate-recheck/import.txt)保留 #1541 和 #1547 初次导入时 ObjectDB 快照目录创建错误，导入均退出 0。运行套件前单独建立用户目录，实际保存续局成功。无头退出有 ObjectDB、资源、PagedAllocator 和 RID 清理日志。软件图形环境不支持切换 V-Sync，收尾有纹理、着色器、RenderingServer 和资源清理错误。未据此推断运行期持续泄漏。
- [P05-7](../../collaboration/推进/P05-7.md) 的 #1388 仍为已复测的 `4f5caab9f`，上次移交只涵盖第五批返修，未收到唯一最终合流交件。B12、阶段静态和全量检查待该版本。P06 跨版专项仍按原单暂缓。真人和实机均未测，未作阶段放行。
