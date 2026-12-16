# QA-Character-Glyphs · 园丁与布鲁图斯正式名称

2026-12-16 · 主线一次交接，排查线分派和复测。影响正式文案与字体，不挡隔离候选。

- [P07-L2-11 #1626](https://github.com/oZlUche/packsoudc/pull/1626) `acac51446`、`f9e094472` 与 [L2-10 #1617](https://github.com/oZlUche/packsoudc/pull/1617) `4b2708491` 的工作记录反馈缺字。主线逐字核对 [main 字集](https://github.com/oZlUche/packsoudc/blob/d892d1795987db1fb4418816bdf84bab9683d578/assets/fonts/charset.txt) 与 `f9e094472`，均不含「园、土、栽、嫁、舱」。已确认字集缺口，未认定当前演练有方框。
- 按[园丁八问](../../推进/acceptance.md#garden-rules)及[布鲁图斯第 5 问](../../推进/acceptance.md#brutus-a2)，正式显示「园丁、移栽、借土、嫁接、压舱」。当前过渡用字「花匠、移苗、借地、接枝、压仓」。按角色和牌号定位，不全局替换自然神的「接枝」。
- 在对应整合基线核其他字集在途改动，同一人统一处理必要的字集、字体子集与名称引用，不夹带进 P05 候选。检验线核实际加载字形、字号三档的名称和选项可读，保留英文、旧角色、自然神对照。记录可测 SHA、命令、退出码和未接入口。
