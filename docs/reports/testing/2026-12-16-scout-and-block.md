# P07 · 藏身、探头与双盾有效格挡

2026-12-16 · 主线独立验收 · [设计回复与接入决定](../../collaboration/推进/acceptance.md#scout-block)

**1V 部分通过。** 同一摆法下，探头漏算了藏身。**L1-02 核心通过。** 大字号战后展示需补核。两个分支各自导出，未合并。以下为候选开发判断，未进行整阶段放行。

## 版本与复跑方法

Linux，Godot `4.7.1.stable.official.a13da4feb`。分别在临时内存盘用 git archive 导出指定提交，HOME、TMPDIR、XDG_DATA_HOME、XDG_CONFIG_HOME、XDG_CACHE_HOME 隔离。每项跑两套。四次均退出 0，报告跳过 0、未覆盖 0，共 1,164 项断言通过。该统计只对应所选套件。

| 交件及实际被测版本 | 主线执行 | 断言 |
|---|---|---|
| [#1527](https://github.com/oZlUche/packsoudc/pull/1527) `2a4d9c97ea6bd89cf6e0cc1963006c0b5b061662` | `bash tools/test.sh --focus /test_p07_faithless_scout` | 486 |
| 同一候选，原选牌 | `godot --headless --path . --script res://tests/run_tests.gd -- /test_p07_faithless_choice` | 499 |
| [#1528](https://github.com/oZlUche/packsoudc/pull/1528) `d82b3d9e5c07f259cf916780f0f5875b5d232c99` | `bash tools/test.sh --focus /test_p07_earth_block` | 78 |
| 同一候选，拖动落点 | `godot --headless --path . --script res://tests/run_tests.gd -- /test_p07_1u_earth_drag` | 101 |

核对 1T `623894f38` → 1V 的选牌钩子、窗口、演练与测试，及 1R `f56dd6229` 引入 1U 后 `7c3270e22` → L1-02 的取层、落点、试用、战报、工具和测试。对应交件头 `8aa83e474`、`b7a66b2b4` 相比受测版本均无文档外差异。

图形用 Xvfb、OpenGL 3、Dummy 音频，`PACKSDC_TEXT_SIZE=small/medium/large` 各跑 zh 和 en。以下命令在各自工程根目录执行，替换语言与输出目录。独立生成并抽看关键帧，环境无共享截图目录，链接指向开发方同步骤证据，未重复提交图片。

```sh
godot --headless --path . --script res://tools/p07/p07_faithless_scout.gd -- --table=/tmp/table.md
godot --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_faithless_scout.gd -- --replay --lang=zh --shot=/tmp/scout-zh
godot --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_earth_block_shot.gd -- /tmp/block-zh zh
```

## 1V · 已复现的预测差异

[交接](https://github.com/oZlUche/packsoudc/blob/8aa83e4742b1c908f8568e23c178ed91a8d84ddf/docs/collaboration/推进/工作中/claude-2/P07-1V.md) · [记录表](https://github.com/oZlUche/packsoudc/blob/8aa83e4742b1c908f8568e23c178ed91a8d84ddf/docs/collaboration/推进/工作中/claude-2/P07-1V-evidence/table.md) · [开发回放](https://github.com/oZlUche/packsoudc/blob/8aa83e4742b1c908f8568e23c178ed91a8d84ddf/docs/collaboration/推进/工作中/claude-2/P07-1V-evidence/replay.md)。重新生成表格退出 0，逐字节一致。六组图形每组 19 帧、20 步、退出 0，工具均报 0 不符。

1. 自由模式种子 7，明确无信的安德烈乌斯演练，左包留 2×3 空位。6 级选藏身、12 级选探头，选神射手。取消不花时间。确认后倒计时 60→59，偷袭仍有 3 次。本人 0.9 秒先出手，四秒内未缺耐。
2. [第 9 步](https://github.com/oZlUche/packsoudc/blob/8aa83e4742b1c908f8568e23c178ed91a8d84ddf/docs/collaboration/推进/工作中/claude-2/P07-1V-evidence/p07_1v_zh_medium_09_peek.jpg)显示首次掉血 1.0 秒。紧接着[第 10 步](https://github.com/oZlUche/packsoudc/blob/8aa83e4742b1c908f8568e23c178ed91a8d84ddf/docs/collaboration/推进/工作中/claude-2/P07-1V-evidence/p07_1v_zh_medium_10_fight.jpg)同一摆法开战，第一下 8 点被完全抵消，首次实际掉血在 2.0 秒。**新测例与回放都接受了这组矛盾的数值。** 两步都使用确定性试演，不能归因于随机偏差。保留无藏身基准，修订付费预测与跨步骤对照。交 [QA-Faithless-Scout](../../collaboration/qa/未解决区/QA-Faithless-Scout.md)。
3. 对照反序、只选探头与全通用。无藏身首次掉血 1.0 秒，全通用不能探。填一格只剩跨包空区时不生效。两个有效空区也只抵一次。18 全挡、19 留 1、持续伤害先到不消耗藏身。毒蛇同刻两段，第二段使首次掉血仍为 1.6 秒。原估算重访、存读不再付，换摆法提示变化；到期负例按预期失败，不揭晓结果。

选牌、格子、等待、倒计时及战斗规则使用游戏服务。身份、物品、换章和到期输入为构造，藏身按命中序列事后计算，未进实战。演练检查原样例、物品编号、全局随机与 user:// 文件集合不变，初始文件数为 0。未测真实猎手移动、体力耗尽、已有档、正式战前入口及全部随机目标和隐藏阶段边界。八张牌中 01P3、01S3 为本次新增，01P2、01S2 沿用 1T，余四张仅展示。

## L1-02 · 分配和实际减伤分别验证

[交接](https://github.com/oZlUche/packsoudc/blob/b7a66b2b4909ecebeb9e015376df57bf70cae7f7/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-02-earth-block.md)。六组图形每组 4 帧，退出 0，均找到明细与试摆入口并完成两次摆放。

- A1　4 和 7 两面盾交换来源，层值 5、8 → 4、9 时最高 8→9；8、5 → 7、6 时最高 8→7。实际第三盾为 9，加入后 5、8、9 → 4、9、9，最高 9→9。对照候选提示和重新编译的战斗取层。并列样本已核，未将其算作独占最高的 10 点样本。
- A2　种子 38，真实拖动铆接护板显示 9→8，取消后战斗。[英文大号战后明细](https://github.com/oZlUche/packsoudc/blob/b7a66b2b4909ecebeb9e015376df57bf70cae7f7/docs/reports/testing/evidence/2026-12-16-p07-l1-02-earth-block/p07_l1_02_en_large_2_after_battle.jpg)中钢圆盾层 8→9，实挡 51 次共 276 点；护板层 4→5，未触发。面板已与时间轴及继续卷轴左侧局部相交，未测点击。无受击及缺归属旧记录使用构造用例。[中文大号试用](https://github.com/oZlUche/packsoudc/blob/b7a66b2b4909ecebeb9e015376df57bf70cae7f7/docs/reports/testing/evidence/2026-12-16-p07-l1-02-earth-block/p07_l1_02_zh_large_3_invite.jpg)显示当前 9、采用后 10。借用双盾练习为 8→9，数值不混用。
- 缺口　全场无抵挡独立实战、带加固或破绽、休眠换位再战及合流 1F 选用提议，分别交 [QA-Earth-Facts](../../collaboration/qa/未解决区/QA-Earth-Facts.md) 与 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。

## 日志、引用与合流

两次定向脚本 SCRIPT ERROR 与非预期 ERROR 计数为 0。双盾无头退出有资源残留，六次图形退出均见纹理、RID、5,193 项资源仍在使用及 RenderingServer 空值日志。保留为工具收尾待核，未据此判断玩法失败。

[修复提案 #1530](https://github.com/oZlUche/packsoudc/blob/45ce2b024a760ec308d871a7125cd4964df37ef5/docs/collaboration/推进/2026-12-16-claude-QA-Faithless-Choice.md) `9fbddaa9e` 和 1V 共改 1T 基类与窗口。在隔离 Git 对象库运行 `git merge-tree --write-tree --name-only 2a4d9c97e 9fbddaa9e` 退出 0，共同祖先 `623894f38`，无文本冲突。未改任何开发分支，未运行组合版，未验修复。由检验线核对行为与焦点。

开发方另报 1V 较早版 `2f5d17819` 快速档 61,623 项、L1-02 较早版 `0ff147959` 全量 63,003 项，两次均退出 **1**。开发方列有独占窗口、bake 警告及当时双盾新增的两条警告，后者据报已处理。上述数字不作本轮全量结论。真人、实机、触屏与手柄均留待统一验证。
