# 12 月 17 日 · 生食对照、身家与实收测试清理、园丁开关

从 main `e522b9e12` 核至 `29d7e57a5`。[主线移交](2026-12-17-role-switches.md) · [各进程日志及导入摘要](evidence/2026-12-17-qa-roast-wealth/results.txt)。Linux Godot 4.7.1.stable.official.a13da4feb，medium，四套隔离副本，各进程独立 HOME。先 `--headless --import`，再 `--headless -s res://tests/run_tests.gd -- 筛选词`。全部进程退出 0，套件跳过及自报未覆盖均为 0。退出日志异常见下。证据目录脚本去掉 .txt 后仅在隔离目录复现，项目分别命名为 g07、g14、g15、g21，额外 gd 放对应 tests/run。

## MOD-07

[#1825](https://github.com/oZlUche/packsoudc/pull/1825) `2bd06c5dc`。相较移交的 `1ba9257d4`，自比已移除，放置仍未检查。

- 原 `test_mod_07_run` 67 项通过，184 行警告 UID 3 重复。trace.py 单取 run_food_roast 加观察，15 项通过。关烤制局已有肉 UID 3，另开局后两件 UID 分别为 2、3，放入结果 true、false。关烤制局按 3 查到旧件，两个 can_eat 虽均为 false，第二件并未放上。单烤、全烤拒绝断言保留。
- `test_qa_roast` 140 项通过。依次独立开局，meal 均关，仅切 run.roast。遍历本版全部 21 种原料生肉，另加蜜瓜与短剑。两组均先确认放置成功且按 UID 找到同一实例。蜜瓜可吃，实扣一次，再吃无效。生肉及短剑预期拒绝，实际拒绝且整局序列化与实物身份不变。建议原测按局分开建件、断言放置与身份，补正反结果和实际扣件。未见实物丢失。
- A2 新增 `test_mod_07_map test_mod_07_camp` 32 + 46 项通过，包括开局拒绝不扣款、地图两次续玩和营地开关。退出残留 30743 实例、3875 资源。clean.py 仅在相应断言后释放临时局，筛选 `test_qa_clean_` 同 78 项、无退出异常。建议原线补清理。

## MOD-15

[#1824](https://github.com/oZlUche/packsoudc/pull/1824) `b0fa88021` 与 L1-14 分开运行。后者使用远端 collab/p07-l1-14-enemy-wealth-r1 的 `77c255f0d0eeaf833e0f1560827997256c9f7ea9`。简报和主线报告所写第十位 9 无法取回，实际为 0。仅将候选 core/run/mod_15 和 MOD-15-evidence/test_mod_15_l114_probe.gd.txt 去后缀带入 L1-14 对照。

执行 repeat.py、wealth.py，在各副本运行 `--headless -s <对应的 loop14.gd 或 loop15.gd> -- test_qa_wealth`，分别设 CLEAN=0 和 1。每进程同套件三轮，每轮第三帧检查 G._start 弱引用，清理组逐一 dispose，第五帧采样。两组均保留全部断言。

| 版本 | 每轮存活 | 每组断言 | 原组对象数 | 原组退出实例 / 资源 | 清理组三轮对象数 |
|---|---|---|---|---|---|
| L1-14 身家 | 2/2 | 13 × 3 | 17226 → 27738 → 38250 | 35906 / 4368 | 均 2499 |
| L1-15 实收 | 9/9 | 54 × 3 | 54058 → 101392 → 148726 | 146378 / 4374 | 均 2509 |

清理组退出均无异常。建议在原套件与对照探针清理所有临时局，包括同种子对照与旧档局。证据限测试生命周期，不外推实局泄漏，不改结算支付。

## 园丁与合流

[#1823](https://github.com/oZlUche/packsoudc/pull/1823) 合回 L2-11 的 `df490239a` 与已验头 `538297f20` 树一致。[#1832](https://github.com/oZlUche/packsoudc/pull/1832) MOD-21 `c4e32c076` 继承该修复，新增适配层 `test_mod_21_garden` 78 项通过。`test_qa_taste21` 38 项通过。构造普通 honeydew 分别占首种或第三种，交叉开关移种、尝鲜，不合资格时借接枝入囊，两次读回后比较预览、实得和持牌。八组仅首种且双开得 3，其余均 0。固定路线可达性不据此推断。

[#1822](https://github.com/oZlUche/packsoudc/pull/1822) `7c6152570` 仅补 T39 开发自测，快速层退出 1，独占子窗与 bake 警告沿原记录，不重复跑。T36、T38、T39 合流仍须核亲采。MOD-04 主线已裁定正式续玩跟共享设置、回放跟快照，旧版本 0 按 v1 解释，清理仅限明确指定的未装载键。

本轮未验最终合流、阶段全量、图形、真人或实机。未修改玩法或原测试，未放行阶段。
