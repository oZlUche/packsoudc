# QA-Brutus-Replay · 英文大号重放看不到预约前后差别

2026-12-16 · [#1617](https://github.com/oZlUche/packsoudc/pull/1617) [`4b2708491`](https://github.com/oZlUche/packsoudc/commit/4b270849172f2dcc925b5dd5e7bf62250a7ae3a8) · [主线重放](../../../reports/testing/2026-12-16-yield-plan-brutus-window.md)

**类别为自动图形取证缺口。** [工具第 27 至 29 步](https://github.com/oZlUche/packsoudc/blob/4b270849172f2dcc925b5dd5e7bf62250a7ae3a8/tools/p07/p07_brutus_load.gd#L258-L276) 分别核预约喘息、不预约和实局代价。主线中英三档重放均为 31 步零差异，但英文大号的 `27_trip` 和 `28_no_book` 两个 PNG 完全相同（SHA-256 前 10 位均为 `8ad95ed658`），两帧仍显示低于四成的单战记录。第 29 帧亦未在当前可见区看到本次核对的旅程账。数据断言能区分实扣 2 与 3，尚不能据此判断玩家滚动后看不到差异。

请检验线先核后续交件是否已有能看清的补帧。如仍缺，安排修复线在取帧时让选项与结果可见，必要时单独补滚动后的帧。保留原步骤与断言，核相同路线下预约与未预约的实际损失、层数及实局代价表，中英三档分列。若正常滚动可读，不改游戏布局和数值。只影响这段取证，不阻塞园丁。
