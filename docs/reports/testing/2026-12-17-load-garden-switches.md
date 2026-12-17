# 12 月 17 日 · 负重与园丁开关

[设计与接线决定](../../collaboration/推进/acceptance.md#marcus-return-gear) · [模块任务](../../collaboration/推进/发布/模块化核查与分批改造.md#m20) · [检验线另测](2026-12-17-qa-roast-wealth.md)

## 主线独立复跑

Linux Godot 4.7.1.stable.official.a13da4feb，medium。各自导出对应提交的 core、ui、project.godot、data、assets、tools 和 tests，隔离 HOME、XDG_DATA_HOME，复用导入缓存。各跑 `godot --headless --import`、`godot --headless --script res://tests/run_tests.gd -- <过滤词>` 和 `godot --headless --script res://tools/<工具>`。两次导入无错误警告。各套件自报跳过和未覆盖均 0，仅限本次筛选。

| 原候选与被测头 | 过滤词 | 断言 | 工具 | 导入、套件、工具退出码 |
|---|---|---:|---|---|
| [#1831](https://github.com/oZlUche/packsoudc/pull/1831) [815466ccf](https://github.com/oZlUche/packsoudc/commit/815466ccf901237cd639b45fe485ea4539ee898d)，代码 20258de65 | test_mod_20 | 51 | mod_20_load.gd | 0 / 0 / 0 |
| [#1832](https://github.com/oZlUche/packsoudc/pull/1832) [c4e32c076](https://github.com/oZlUche/packsoudc/commit/c4e32c0767dbd51a5f5e0a4dc7c45bf63f6ee89a)，代码 7504c1e12 | test_mod_21 | 78 | mod_21_garden.gd | 0 / 0 / 0 |

## MOD-20 旧版负重

[移动适配](https://github.com/oZlUche/packsoudc/blob/815466ccf901237cd639b45fe485ea4539ee898d/core/run/mod_20/mod20_move.gd)按关闭项去掉请求。以原四牌自动挑牌，途中与终点各存读一次。表内为耗时 / 付金，carry 含一段、light 含三段构造长路。

| 路线 | 全开 | 关 03P2 | 关 03S1 | 关 03S2 | 全关 |
|---|---|---|---|---|---|
| carry | 6 / 4 | 6 / 4 | 10 / 0 | 6 / 4 | 10 / 0 |
| light | 12 / 7 | 12 / 10 | 16 / 3 | 13 / 4 | 18 / 0 |

light 关轻装后疾走由一次变两次，多付 3 金。此为演练自动策略。仅关 03P1 时 carry 仍是 6 / 4，战斗点 2 的盾由 24 变 0。容量 64 的 31、32、51、52、64、155 重量档分别给 0、8、8、16、24、24，关闭该来源后均为 0。[新版复审稿](https://github.com/oZlUche/packsoudc/pull/1833)已经重定义部分同号牌，旧版结果不覆盖新版。

## MOD-21 园丁

[园丁适配](https://github.com/oZlUche/packsoudc/blob/c4e32c0767dbd51a5f5e0a4dc7c45bf63f6ee89a/core/run/mod_21/mod21_garden.gd)以同一起点普通点构造红莓果，搜 n3 后存读，接枝、吃自然蜜瓜及莓果，买蜜柚借地，首战后读回两次，再吃赠品与两种来源的蜜柚后进第二战。

| 条件 | 经验 | 两战盾 |
|---|---:|---|
| 全开 | 6 | 9 → 3 |
| 关尝鲜 | 0 | 9 → 3 |
| 关移种 | 3 | 9 → 3 |
| 仅借地 | 0 | 9 → 6 |
| 仅接枝 | 0 | 6 → 3 |
| 全关 | 0 | 6 → 6 |

各组余金 18。买入件经借地可入囊，自带同名件不计，两者均无经验。赠品接枝也无经验。禁用请求返回 disabled 属预期拒绝。本轮未发现新的玩法或工具故障。普通点样本为构造，未声明固定地图可取得。检验线另核亲采的 38 项未计入本次 129 项。

两个候选都在调用期间暂时过滤持牌。后续由一线在正式服务只读筛选，再核真实扣费、存读与战斗。未验合流、全量、图形、真人或实机，不作阶段放行。
