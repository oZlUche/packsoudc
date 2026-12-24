# 无头测试与断言审查

在仓库根目录执行。使用项目约定的 Godot 4.7.1，必要时用环境变量 `GODOT` 指定可执行文件。并行运行时为每一轮设置独立的 `TMPDIR` 和用户数据目录，静态警告收集器使用不同的 `WARN_PORT`。

**先看改动在哪一层，再决定跑不跑**，见[改动分层](../../../AGENTS.md#test-tiers)。文档、显示、内容三层不跑套件；功能层用 L1；底层用 L2；L3 只由整合线程给含底层改动的一批跑，和每日巡检跑。

| 层级 | 命令示例 | 用途 |
|---|---|---|
| L0 | `bash tools/test.sh --smoke` | 快速检查测试统计、主题、局内回调和存档迁移 |
| L1 | `bash tools/test.sh --focus test_p01_first_clear` | 单个过滤词。旧写法 `bash tools/test.sh test_p01_first_clear` 仍有效 |
| L2 | `bash tools/test.sh --related test_p00_baseline test_p01_first_clear test_theme.gd` | 多词取并集，重合套件只跑一次 |
| L3 | `bash tools/test.sh` 或 `bash tools/test.sh --full` | 默认回归，执行全部自动发现的套件和静态警告检查 |
| L4 | `bash tools/test.sh --deep` | 完整回归上追加样本。削箭种子从 1–29 扩到 1–300，资源点种类和禁用选择分别从 1–8、1–6 扩到 1–40 |

过滤词按文件路径或包含 `t.begin(` 的源码行匹配，忽略大小写，命中后整份套件执行。每个词都要命中。所有层级保留导入、脚本加载、内容一致性、脚本错误及意外引擎错误检查。跑了哪一级，就看哪一级的退出码。已有的 `SKIP_WARNINGS=1` 只供无法采集时排障，使用后须注明缺项。

## 如何读结果

- 看命令最后的退出码。单看断言成功行无法发现后续的引擎日志和静态检查问题。
- `$TMPDIR/godot_suite_stats.json` 记录测试运行器的总耗时、失败、跳过、缺口和全部套件。未指定目录时用 `/tmp`。同一目录下次会覆盖。按 `path` 和 `methods` 的键比较前后执行集合，检查每个变化的方法。总断言数随样本变化。
- `usec` 累加该套件逻辑与场景树方法的执行微秒数，排除帧间等待。终端列最慢五个。脚本异常和未登记的引擎错误由外层脚本从 `godot_tests.log` 单独统计，JSON 仅描述进程内的断言结果。
- `t.skip("原因")` 仅用于确实可选的场景。必测前提不成立用 `t.uncovered("缺少的前提")`，报告缺口并失败。两者都不增加通过数。没有可执行方法、方法零断言且无说明、整轮零断言都会失败。
- 若同一个方法内有多个分支，每个必测分支要自己验证前提。运行器无法推断某个提前返回是否合理。作者内容可能为空时，保留全部实际数据遍历，并用受控正例验证效果。可在临时副本里关掉该效果，确认测试会红。

## 哪些值应该固定

| 来源 | 处理 |
|---|---|
| 设计约定 | 保留独立预期，例如普通与进阶等级集合、首杀开放顺序、提示的双语文案、主题覆写上限。改规则时连同验收依据一起审查 |
| 历史样本 | 保持 P00 只读样本和独立账目。不要用当前实现重新生成期望来消除差异 |
| 可变内容与内部布局 | 按地图 ID、选中态、物品 UID、守恒关系核对。只有顺序本身属于规格时才校验固定位置 |
| 随机流程 | 保留可复现种子及覆盖范围。检查边界、分布或逐次结果，并确认真的命中了目标情形 |

`tests/tools/test_runner_health.gd` 对常见单行恒真和简单变量自比做静态检查。复杂表达式、多行代码、空循环和同源期望还要结合运行记录与人工审查。

## 验证改动前后的执行范围

分别把两次完整运行的统计保存为 `before.json`、`after.json`，再执行下面的检查。方法改名、拆分、合并也会列出，需核对去向。逐项检查计数变化，不能用新增断言抵消丢失的方法。

```bash
python3 - before.json after.json <<'PY'
import json
import sys

def load_methods(path):
    with open(path, encoding="utf-8") as file:
        data = json.load(file)
    methods = {(s["path"], name): count
               for s in data["suites"] for name, count in s["methods"].items()}
    assert methods and sum(methods.values()) == data["checks"], path
    return methods

before, after = map(load_methods, sys.argv[1:])
for key in sorted(before.keys() | after.keys()):
    if before.get(key) != after.get(key):
        print(*key, before.get(key), "→", after.get(key))
sys.exit(int(not before.keys() <= after.keys()))
PY
```
