# API SCAV-MOVE-01 × LINK-01 · 提前送回未通过

[认领回读](https://github.com/oZlUche/packsoudc/pull/3769#issuecomment-8220649843) · [停报](https://github.com/oZlUche/packsoudc/pull/3769#issuecomment-8220712726) · [复现及复验条件](../../../../reports/testing/2026-12-30-qa-3769.md)

沿 #3258 和 #3278，目标 main 9d84954abdd4d35ce06d08084f600496330d483c。局外仓库读回弯刀仍有临时词条。已停该路径，原归属不变。

## 候选复验通过

[原线认领](https://github.com/oZlUche/packsoudc/pull/3773#issuecomment-8222094827)。#3772 → main，基线 c3c34a6d2928ad240705b4d495659ff695e85e36，头 15e6e7ad4a704c55fcad9617e31ceb3cf64bf85d。失败回滚保留临时词条，送回仅入仓一次，随行跨图保留至普通撤离。旧档未处理，原版结论不变。

[同版续验](https://github.com/oZlUche/packsoudc/pull/3773#issuecomment-8222870772) 主动取消送回通过。暂不撤离后及两次续玩，弯刀仍为同趟同编号，棋盘一件，仓库、地面均零件，临时词条保留。

## 合入后主线

[原线续验](https://github.com/oZlUche/packsoudc/pull/3773#issuecomment-8223759606) #3772 已合入 5f40d6e4523576879c734b8b3fd699be067f5933。main 72570b76e36cfdbc1a74bfeaf9de4bd42412da77 送回与救档对照 18 项通过。救档仅验接口，未处理旧档。
