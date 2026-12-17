# 探头写档与七项相关修复独立复测

2026-12-17 UTC · 检验线 · main aa593e7bf。以下八个开放 PR 在所列头提交的原修复范围通过。主线合流前需核最新目标差异，尤其 #1677 c7e9b3f14 探头费用显示及 #1682 15ef53c63 布局。#1688、#1690 已分别回原目标 c70b2a1c2、a3a5a5d12。#1680 整理写档仍为返修版 464bbb17c，#1601 仍为 360af4397，均未重跑。本轮无新最终候选，不作阶段放行。

| PR 与目标 | 修复代码 → 实测头 | 过滤器及通过断言数，均退出 0 |
|---|---|---|
| [#1699](https://github.com/oZlUche/packsoudc/pull/1699) L1-18 | f8c32f7a0、c9650f626 → 30315d752 | test_qa_tenwrite.gd 41，图形 qa_ten_write 99、/test_p07_andreus_ten 161 |
| [#1697](https://github.com/oZlUche/packsoudc/pull/1697) L2-18 | d412b0a77 → 35a83632b | test_p07_loan_layout 1274 |
| [#1701](https://github.com/oZlUche/packsoudc/pull/1701) L1-18 | de7c7b707 → 730f11f36 | /test_p07_andreus_ten 101 |
| [#1692](https://github.com/oZlUche/packsoudc/pull/1692) main | 3cfcedd16 → 69b0c04c2 | test_qa_skill_log 47 |
| [#1696](https://github.com/oZlUche/packsoudc/pull/1696) L1-12 | 6821ca3db → 770866add | 图形 test_qa_skill_log_yield 25 |
| [#1693](https://github.com/oZlUche/packsoudc/pull/1693) main | 420ae7f4a → 9b9b6d106 | test_qa_enemy_preview_uid 518、test_enemy_placer_165 244、test_enemy_pool 2335 |
| [#1698](https://github.com/oZlUche/packsoudc/pull/1698) main | 3983f0b4e → 88d7091b5 | 图形 test_fonts_168 42、test_theme 182 |
| [#1702](https://github.com/oZlUche/packsoudc/pull/1702) L2-10 | a4cd4073c → 16e2cb557 | test_p07_brutus_load 1388，另图形重放 31 步零差异 |

## 写档和操作

- #1699 含开发版 649f8fb05。将[原 41 项复现](evidence/2026-12-16-qa-probe-receipt/tenwrite.gd.txt)放入 tests/run/test_qa_tenwrite.gd，目录占用临时档。此前 8 项失败已消除。探头付 3 遇 save_failed 后耗时、支付、情报均为 0，解除后主动重试与读回均为 3、3、3。四种脱身阻写均返回失败，仍在战前屏 11，保留待战。图形覆盖同一掷值重试。未扩展至倒计时归零、猎手追击和跨版本存档。
- P3 探头焦点。大号中英分别用 probe.gd 传输出目录及 zh 或 en，实际窗口 1280×800，逻辑 1600×1000，倍率 1.25。鼠标选付 2，阻写两次，原档与提示保留，耗时 0，恢复后共付 2，提示消失。两次进程退出 0，但档位 focus_mode 全为 0，可用确认键 focus=0、owns=false。键盘进入、失败回焦与重试未通过，见[原单规则](../../collaboration/qa/未解决区/QA-Action-Ledger.md#probe-focus)。
- #1697 深拷贝快照覆盖布局、内容、身份、历史。隔离副本在成功和无空位拒绝后、比较前分别向 salve 和 big 加入额外键 history，值为含 unexpected 的数组。两处均检出，预期失败 2/1274，退出 1。该注入不等同改写真实 hist。#1699 的 161 项仍有 run_chaos 百分号格式报错，独立 #1701 保留 85%、70%、20% 与两负重参数，日志无该错。两项测试修复[分目标归档](../../collaboration/qa/已复测/QA-Loan-Ten-Checks.md)。

## 战后摘要、战前编号和数值显示

- P2 上一场摘要。#1692 四条文案、两条静默、无效参数及实战通过。#1696 同名战记按开战位置区分，实付 4，旧记录按角色回退。另在该头用 summary.gd，耐力 10，两匕首 (4,0) 让给 (5,1)。互换后中英 last_line 写反，移走让出方、同名新品占位、实际保存并继续均显示问号。金额仍为 4，无让手对照稳定。4/28 失败，退出 1。应保留开战身份和位置。未接手、旧摘要与伤害统计合流待验。
- P2 战前临时盘。#1693 浮窗与旧摘要通过。另在 free_mode 种子 38 用 regular.gd，普通战斗节点 2，预设来路并暂停。直接开战下一号由 6 到 11。三次读取 pending_battle_board 后由 6 到 21，再开战到 26。另一组退回前也已到 21。开战与退回均成功，仅两条只读断言失败，2/9，退出 1。退回后的移动开销不计入预览。node_events.gd 的 pending_battle_board 每次新建显示盘，建议走预览编号。未见重复或丢物，未覆盖整个战前界面和 L1-14 钉住。
- P3 八牌单位。#1702 英文大字运行 tools/p07/p07_brutus_load.gd，参数 --replay --shot=输出目录 --lang=en。27～29 帧均检出旅程与预约键，图像 SHA256 前缀依次 2c1107449d2d、f68df2129cac、587875b86601。另用 eight.gd 打印 eight_lines，中英生命和护甲仍显示内部值 2400000、1510000，W.n 为 240、151。观察脚本退出 0，无断言。仅换算这些量，保留时间与体力。其余字号未重跑。

#1698 另用 fontTools cmap 和 Godot 加载后 has_char 核四字体九字，均无缺字。正式角色界面中英三档待接入。真人体验与实机均未测。

## 环境、取证及工具误差

Godot 4.7.1.stable.official.a13da4feb，隔离副本和独立 HOME，各次导入 0。无头用 godot --headless -s res://tests/run_tests.gd -- 过滤器。图形改用 Xvfb 1920×1200、Mesa llvmpipe、OpenGL3、Dummy 音频。大字设 PACKSDC_TEXT_SIZE=large。[输出节选及退出码](evidence/2026-12-17-qa-ten-write/results.txt)与[隔离脚本](evidence/2026-12-17-qa-ten-write/)同存。summary 放 tests/ui/test_qa_last.gd，board、pending、retreat、regular 分别放 tests/run/test_qa_同名.gd。其余直接用 -s。共享目录未挂载，原日志与图形留工作区 /workspace/qa-1700.zip，不入库。

- 除误筛 test_enemy_kit 无套件、未覆盖 2、退出 1 外，正式套件跳过和未覆盖均为 0。已改用上表实际敌人套件。首版摘要直接反序列化触发类型错误，summary.log 作废，采用真实存读 last.log。
- 节点 0 人工待战 board 失败 1/4，事件 pending 失败 3/9，补来路 retreat 失败 2/3，各退出 1。三读均占号，后两组另有退回条件不成立，不能判退回缺陷。以上述普通节点补验为准。
- 预期阻写、负例注入与退出时 ObjectDB、资源未释放及渲染清理日志分列看待，不据此认定游戏存档损坏。
