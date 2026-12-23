# P04 搜索生成与大地守护阶段复验

[开发 PR #1298](https://github.com/oZlUche/packsoudc/pull/1298) · [Claude 交接](https://github.com/oZlUche/packsoudc/blob/e3886c77d/docs/collaboration/development.md) · [返修要求](../../collaboration/acceptance.md)

被测代码 `75ceba391ccb22060a7e150bb21e8239b00f8c58`。与 PR 头 `e3886c77d` 间只有文档差异。对照[首次交接](2026-12-13-p04-handoff.md)，本次检查 P04-2、P04-3 和 A5 标签修复。开发尚未正式提测。

## 证据与复现

Claude 报告专项 505 项、相邻回归 13,857 项、静态警告 0、两次导入无差异。Codex 使用云端 Linux、Godot 4.7.1.stable.official.a13da4feb，在 Git 归档副本独立执行以下命令。先获取上述提交并设置 GODOT 指向该版本。

```bash
d=$(mktemp -d)
mkdir "$d/src"
git archive 75ceba391ccb22060a7e150bb21e8239b00f8c58 | tar -x -C "$d/src"
cd "$d/src"
export TMPDIR="$d" XDG_DATA_HOME="$d/data" XDG_CONFIG_HOME="$d/config" XDG_CACHE_HOME="$d/cache"
bash tools/test.sh --focus test_p04
d=$(mktemp -d)
export TMPDIR="$d" XDG_DATA_HOME="$d/data" XDG_CONFIG_HOME="$d/config" XDG_CACHE_HOME="$d/cache"
bash tools/test.sh --related test_layering test_unified_resource_node_456 test_search_session test_p03_layout test_safe.gd test_bag_effects test_faith_earth test_blessings
```

| 独立运行 | 结果 | 用例耗时 |
|---|---|---|
| 4 套件，基线 127、规则 162、编译 63、流程 153 | 505 项通过 | 61.068 秒 |
| 9 套件，资源节点、搜索、分层依赖、试摆、保险箱、两组包体、信仰与赐福 | 1,329 项通过 | 37.667 秒 |

两轮退出码均为 0。运行器均报告跳过、未覆盖、脚本错误和非预期 ERROR 为 0。下述条件分支仍会漏检。

## 复验结论

- **A5 原标签问题通过**。编译器先从信仰标签取神 ID。run_earth_guard_real 执行 26 项，种子 5，正式 RunState 选大地，构造来源为搜索的护板，真实入包。大地格挡 4，支柱无邻盾 3，有邻盾时自身 3、邻盾 5，穹顶 2，移回边缘 4，改信太阳后 2。试摆与正式编译对应检查均通过。自然拾取到改信仍需整局证据。
- **A1、A2、A4、A6 部分通过**。正式废墟开关、旧档缺键、旧派生优先、蓝档等权、格挡排除比例、孤王与专业包对照、局内标记存读有定向覆盖。金档四槽专测已分开计数，仍需区分缺一与错误多缺。
- **A3、A10 部分复现**。种子 4 节点 33 第一次搜到孤王，种子 1 节点 40 第一次搜到铆钉挎包，种子 1 节点 21 第三次搜到一条词条的 brass_plating。直接打开种子 1～60 的 search 节点，分别记录两包 8、9 次。未区分材料子类，未实际走图，不能推断普通点掉率或完整撤离可行性。

## 问题与缺口

- **游戏代码，静态发现**。RunState 在搜索打开时设置 extra_ids。NodeEvents 在每次操作前更新材料分类，SearchSession 的普通回退分支仍使用带两包的候选。标准材料点 other_share 为 0.25。要求以指定材料点强制走回退验证两包均不可得，普通点仍能取得。另查试摆详情拼接 trial.search，UiText 缺键会显示键名。两项均待补运行证据。
- **测试问题**。test_p04_flow 存在两处恒真记录。第二次开局重置 UID，+500 前置偏移未生效。重载后物品不存在时跳过比较。出售用例从地面放回未先移除地面引用，随后直接调用成交回调，不能证明真实回购或唯一归属。详见验收页。未见运行器新增故障。
- **预期日志**。未知词条版本 99、非字典词条触发预期告警。ObjectDB、RID、资源及分配器退出提示按已有规则过滤，仍存在。
- **未验证**。A7～A9、A11、A12 尚未完整检查，A10 未闭环。真人观察、图形界面、全量回归、编辑器往返与独立二次导入未做。待新 SHA 复验，正式提测时再跑全量。
