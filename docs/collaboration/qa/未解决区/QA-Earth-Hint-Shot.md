# QA-Earth-Hint-Shot · 提示回放最后一步截图越界

工具待修复 · [#1435](https://github.com/oZlUche/packsoudc/pull/1435) `b6c26f88de467d874c2b79d7206bc9b193b423dd` · [脚本](https://github.com/oZlUche/packsoudc/blob/b6c26f88d/tools/p07/earth_demo.gd#L96-L110) · [命令与结果](../../../reports/testing/2026-12-15-parcels-and-shield-hints.md)

Godot 4.7.1 隔离用户目录，运行 earth_demo.gd 加 --hints --shot=输出目录 --lang=zh。中英三档六次均在 STEP 14 关闭时触发 tick 第 107 行 `Out of bounds get index '14' (on base: 'Array[String]')`。每组仅 13 图，仍报 REPLAY OK、0 mismatches、退出 0。影响截图证据，提示玩法可继续。

请修复线程处理末步推进和截图索引的顺序。排查线复核新提示与旧回放有无截图两种模式，核对末帧政策、文件与步骤对应、步数、日志和退出码。若关闭步骤无画面可截，应明确跳过原因。越界或截图失败不得静默报告全通过。
