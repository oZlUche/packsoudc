# P07 · 接枝线索 A1 和马库斯调序 A2

2026-12-16 · [推进决定](../../collaboration/推进/acceptance.md#graft-marcus) · 主线独立验证

| 任务 | 提交与对照 | 范围 |
|---|---|---|
| [L1-11](../../collaboration/推进/发布/P07-L1-11.md) [#1605](https://github.com/oZlUche/packsoudc/pull/1605) | [`e251d672a9785aacc5da34d5343d87f4be86cb3c`](https://github.com/oZlUche/packsoudc/commit/e251d672a9785aacc5da34d5343d87f4be86cb3c)，对照 `3c2bc9731` 及引入接枝模块后的 `04230a71b` | 药物线索与试用预览可继续。重开选牌的回调待核。不含实际转移 |
| [L2-09](../../collaboration/推进/发布/P07-L2-09.md) [#1604](https://github.com/oZlUche/packsoudc/pull/1604) | [`7c24e98b6d34157a3f64aa99a9f30e30b97ca222`](https://github.com/oZlUche/packsoudc/commit/7c24e98b6d34157a3f64aa99a9f30e30b97ca222)，对照 [A1](2026-12-16-marcus-formation-a1.md) 及 `997e20e20` | 调序与演练窗通过开发交接，不代表正式角色开放 |

按开发分支代码提交核验。两份工作记录在检查时尚未更新到上述提交。简报后补时按差异接续。

## 复现

从每个 SHA 单独导出 core、ui、assets、data、project.godot、tests 与 tools。Linux 独立 HOME，Godot `4.7.1.stable.official.a13da4feb`。在各项目根目录执行，两次导入与定向日志均单独核对。

| 版本 | 命令 | 退出码与结果 |
|---|---|---|
| 各自 | `godot --headless --import` | 各 0，无导入报错 |
| 接枝 | `godot --headless -s res://tests/run_tests.gd -- /test_p07_nature_graft_run` | 0，28 条规则与 29 条流程断言通过，跳过 0，有退出残留 |
| 布阵 | `godot --headless -s res://tests/run_tests.gd -- /test_p07_marcus_formation` | 0，布局 94、调序 122、界面 1186，共 1402 项通过，跳过 0 |
| 布阵 | `godot --headless -s res://tools/p07/p07_marcus_formation.gd -- --table` | 0，复算首战和第五战，分列应返与实返 |

## 接枝

核对[战斗线索](https://github.com/oZlUche/packsoudc/blob/e251d672a9785aacc5da34d5343d87f4be86cb3c/core/run/p07/p07_nature_graft_run_clue.gd)、[试用状态](https://github.com/oZlUche/packsoudc/blob/e251d672a9785aacc5da34d5343d87f4be86cb3c/core/run/p07/p07_nature_graft_run.gd)及宿主调用。自然规则结算后按本笔实际恢复产生的新生判门槛。额定 10、实回 3 只计 3 层，预计留 2 转 1。5 层留 3 转 2。满血、只恢复 1 不出线索，先回 1 再回 10 仍可取第二笔。对照无观察规则的同场战果和随机抽取。30 组与二线演练一致只说明两个入口一致，持续回复和免疫仍按 [QA-Nature-Graft](../../collaboration/qa/未解决区/QA-Nature-Graft.md) 限定。

[流程夹具](https://github.com/oZlUche/packsoudc/blob/e251d672a9785aacc5da34d5343d87f4be86cb3c/tests/ui/test_p07_nature_graft_run_flow.gd#L16-L50)用种子 38、出生点 7、奉自然，直接调用战点并补足升级经验。真实战斗与选牌面板实际执行，未从地图逐格走到目标。首战 4.5 秒药物额定与实回均 45，新生 45，预览为 23 自留、22 让出。跳过保留三张牌和随机流，同次重开不再附，下次接受后试用状态写盘，改信清除。检查了状态反序列化与关闭开关时不写键，未验完整进程重启。接受仅记录试用，未验 A2 接收、发现及跨趟兑现。

## 马库斯

核对[结算差异](https://github.com/oZlUche/packsoudc/blob/7c24e98b6d34157a3f64aa99a9f30e30b97ca222/core/run/faith/p07_marcus_formation_effect.gd)、[选牌](https://github.com/oZlUche/packsoudc/blob/7c24e98b6d34157a3f64aa99a9f30e30b97ca222/core/run/faith/p07_marcus_formation_cards.gd)、[场景](https://github.com/oZlUche/packsoudc/blob/7c24e98b6d34157a3f64aa99a9f30e30b97ca222/core/run/faith/p07_marcus_formation_practice.gd)和演练窗。使用实际物品和战斗推进，敌人、第五战军功、低耐及满耐等为演练输入，追加、反击和拦首击含替身。无正式局写入。

| 核对项 | 实测对照 |
|---|---|
| 02P1 整队、02P3 换阵 | 首战分别返 4 × 3 = 12 和 3 × 2 = 6，原布局最终耐力均为 125.8。满耐样例整队应返 12、实返 1.6。12 耐无回复时同持两牌实返 15，自主出手从 3 到 7，伤害从 20 到 52 |
| 02S3 错开 | 手斧延 0.5 秒，首战实返 3.2，第五战返 3。短剑延 1 秒分别返 4 和 3.75。首战手斧少一次出手，总伤 196.78 降至 188.51 |
| 02S4 接力 | 首战手斧再短剑总伤 204.78，比 196.78 多 8。反序无加成。A→A→B 与只延后短剑均为 184.6。选后取下手斧同场有无牌均为 99.36 |
| 边界和选位 | 追加、反击、同刻就绪、被拦、5/6 秒边界及重复操作纳入定向用例。六级至三十级五位，布局趟 02P2/P4/S1/S2，调序趟 02P1/P3/S3/S4，各混一张通用。八个 ID 在无牌、未启用、启用表中均有对照，差集为空 |

## 自动图形与日志

Xvfb 1920×1200，Mesa llvmpipe，设置 `LIBGL_ALWAYS_SOFTWARE=1`，`PACKSDC_TEXT_SIZE` 分取 small、medium、large，语言分取 zh、en，输出目录逐组隔离。下列命令使用 `godot --path . --rendering-driver opengl3 --audio-driver Dummy` 开头。

- 接枝追加 `-s res://tools/p07/p07_nature_graft_run_shot.gd -- <目录> <语言>`。
- 布阵追加 `-s res://tools/p07/p07_marcus_formation.gd -- --replay --lang=<语言> --shot=<目录>`。

- **布阵。** 中英三档共六组，每组退出 0、21 步零差异、20 张图，末步关窗只校验状态。回放核对物品编号、全局随机流和用户文件。抽看中文大号缺耐、接力落空、时限、满位和英文大号错开、满位。日志仅见软件图形环境的垂直同步警告。
- **接枝。** 中英三档六组各四帧、各退出 0。战记均定位到第 59 行，BOX 和 ACTIVE 均为 true。抽看中文大号四帧与英文大号战记和选牌。英文同一笔出现 Rebirth 与 Renewal 两种名称，背景图例有中文，交 [QA-Nature-Graft](../../collaboration/qa/未解决区/QA-Nature-Graft.md)。
- **运行中错误。** 接枝每组第三帧重开后选首张牌时均报一次 `Lambda capture at index 0 was freed`，随后可看到已接受状态。按 [QA-Brute-Delay](../../collaboration/qa/未解决区/QA-Brute-Delay.md) 并单，未确认真实点击影响。此路径保留，不作无错通过。
- **退出日志。** 接枝无头残留 16115 个 ObjectDB 实例、5127 个资源，图形 12099～12132 个实例、每组 6241 个资源，伴随纹理与着色器等清场错误。另有垂直同步提示。见 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。未证明运行中持续增长。

本轮未跑完整回归，未验正式入口合流。真人体验与实机验证留待统一进行。
