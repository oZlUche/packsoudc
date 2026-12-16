# P05-7 候选验收与 P07 两线定向

2026-12-16 · [放行与规则](../../collaboration/推进/acceptance.md#p05-ready)

**P05-7 候选通过，尚未合入 main。** P07 仅核对下列候选范围。各分支分开导出，没有在同一版本运行整合局。

## 主线独立运行

Linux，Godot 4.7.1.stable.official.a13da4feb。按下列代码提交导出 project.godot、assets、data、ui、core、tools、tests。独立用户目录，执行 `godot --headless --editor --import` 均退出 0，部分副本复用首份导入缓存后重新导入。无头用 `godot --path . --headless --script`，图形用 `xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --audio-driver Dummy --rendering-driver opengl3 --script`，Mesa llvmpipe。下表筛选串接在 `res://tests/run_tests.gd --` 后。

| 代码 | 模式与筛选 | 实际结果 | 退出码 |
|---|---|---|---:|
| [P05 #1601](https://github.com/oZlUche/packsoudc/commit/50e48a7f66b20db9a9dcd3e85d6ab9188cb25620) | 无头 `/run/test_p05_7_routes` | 1 套 60 项通过 | 0 |
| 同版 | 图形 `/ui/test_p05_smithy_ui /ui/test_p05_transfer_ui` | 2 套 352 项通过 | 0 |
| [L1-16 #1655](https://github.com/oZlUche/packsoudc/commit/8cb0dd292a5362316c4de722683a615e32a7e7f1) | 图形 `/test_p07_encounter_actions` | 核心 129 项通过，界面 55 项中 1 项失败 | 1 |
| [L2-15 #1653](https://github.com/oZlUche/packsoudc/commit/9ca6bb39fe6816f8aa41ba507f3193301764f8cf) | 无头 `/run/test_p07_theft_pool` | 2 套 103 项通过 | 0 |
| 同版 | 图形 `/ui/test_p07_theft_pool` | 1 套 1196 项通过 | 0 |
| [L2-16 #1661](https://github.com/oZlUche/packsoudc/commit/ebf656a23b5b6676ac108697eae6119af6264e5c) | 无头 `/run/test_p07_escape_odds` | 1 套 55 项通过 | 0 |

## P05 的证据与决定

- **亲测 B11 与加工界面**。种子 1005 的杖由仓库 1 到局内 8，战胜两次后撤离，资金 +33、尘不变。种子 5→1005 的自然鸢盾从 flat 1、room 2 到 flat 1、加工 edge 1，重读再出发编译格挡 11。铁匠铺与转移图形定向同版通过。检查 #1601 后续到 `360af4397` 仅文档与证据。
- **引用 B1～B8、B10**。据[检验线同版报告](2026-12-16-qa-b12-50e48.md)，常驻项目复跑，B8 共 126² 对，3590 可报价、11440 异档、846 跨类，无差异。来源实账复跑，短剑不可加工的两支不适用。旧档、回退、信仰物、经济闭环等沿用报告所列未变规则的补充证据，主线未逐项重做。
- **引用 B9**。[进程记录](evidence/2026-12-16-qa-b12-50e48/results.txt)中首次成交后金尘 970/980，重读、重放旧确认仍为一单一件，重新报价才到 940/960 两单两件。写入边界 44 项通过。未模拟写指令中途强杀。
- **引用 B12**。[#1664](https://github.com/oZlUche/packsoudc/pull/1664) 首次定向与相邻副本缺表，两次退出 1，属于导出缺件。补齐后定向 32 套 4934 项、相邻 62 套 8377 项，完整副本全量 470 套 64980 项，均退出 0。核对[逐方法清单](evidence/2026-12-16-qa-b12-50e48/methods.tsv)，2009 项不变、2 项增加、195 项新增、无删除。无报告跳过、未覆盖、脚本错误或静态警告。地图生成、JSON 和无效输入等预期负例已在原报告分类。主线没有重跑全量。
- **图形缺口**。[六档对照](evidence/2026-12-16-qa-b12-50e48/controls.txt)英文大号初始滚动 44，其余 0。取消仍为 1000/1000、0 次，再确认才是 980/990、1 次。六档取消返回焦点为空，[P3 原单](../../collaboration/qa/未解决区/QA-Transfer-Preview.md#focus-followup)保留。#1666 的焦点修订和 main 的 #1657 未计入本次通过范围。

## P07 的代表路线

**一线**。大号设 `PACKSDC_TEXT_SIZE=large`，图形执行 `res://tools/p07/p07_encounter_actions_shot.gd -- <目录> zh`，再换 en，各退出 0。种子 38，走到 26，免费脱身 100% 不掷，留点再战。偷袭实付后「留一手」2/3 → 3/4，六张预览不消耗选择。工具提高生命并授予升级。偷中后付次溜走、失手后禁逃等用注入结果验证，未实接原池。

1600×1000 的中英第 1、3 帧都显示独立次数、逃跑、偷袭，未收进行动菜单。大字号断言报菜单为空，框架虽报跳过和未覆盖均 0，菜单非空才执行的子检查没有运行。见 [QA-Action-Menu](../../collaboration/qa/未解决区/QA-Action-Menu.md)。不据取帧退出码判菜单通过。未复测[保存异常](2026-12-16-qa-escape-save.md)。

**二线选物**。无头 `res://tools/p07/p07_theft_pool.gd -- --a2` 退出 0，同脚本图形大号 `-- --replay --lang=zh` 和 en 各 40 步 0 不符，退出 0。E1 选 11，重读不能改选，次手拿 13 后丢弃，累计 4 格。付次溜走后重遇格数归零，补次样例第三手 40% 失手强制迎战。第 23 步剩 12 和被排除的背包 14。只证演练成员，[原序及混批](../../collaboration/qa/未解决区/QA-Action-Ledger.md#pool-order)待核，未纳入 #1663。固定选种不用于概率统计。

**二线脱身**。无头 `res://tools/p07/p07_escape_odds.gd -- --table` 退出 0。上限 48，单格无探头的 57/58、76/77、105/106 分别为 75/65、65/50、50/50（%）。已有 1 格、负重 50，预计再拿 3 格重 9 到 59，35%。整理不重复加重，另丢重 4 回到 55，仍算 4 格，45%。随机流、物品编号和用户目录对照不变。未验 A2 的实际支付和恢复。

## 日志与限制

图形驱动不支持切换 V-Sync。P05 路线退出有 10758 个 ObjectDB 实例、4170 个资源残留，L1-16 另有[退出记录](../../collaboration/qa/未解决区/QA-Earth-Preview.md#escape-exit)。不以清理日志判定局内增长。当前环境未挂载共享截图目录，运行日志和取帧暂存本机 `/workspace/scratch/p07-1666-followup/<短 SHA>/`，未将图片入库。P07 未跑阶段全量或全分辨率图形。真人体验与实机均待统一验证。
