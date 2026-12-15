# QA-Fill-Stale · 未成交的旧报价被提示为已补槽

[#1384](https://github.com/oZlUche/packsoudc/pull/1384) 5e41a53d3 新增服务层反馈错误，普通并行。未出现额外扣款，未证实正常界面会保留旧请求。[实录 both 两组](../../../reports/testing/evidence/2026-12-15-qa-refresh-identity/cash.txt)。

1. 用 test_p05_fill._blue_locked 建蓝装，初始各 1000 金尘，先取补槽报价不成交。刷新首位，读档，待选时交补槽报价被拒，选择留旧。此时 process_ops=1，fill_ops=0。
2. 重交第一步补槽报价，应提示报价失效，实际提示「这次补槽已经做过了」。新报价仍能补槽，只有此时才扣 40 金、20 尘并写入第二条。加上刷新共扣 60 金、30 尘。
3. [submit](https://github.com/oZlUche/packsoudc/blob/5e41a53d3/core/meta/affix_fill.gd#L202-L209)只按共享操作号判断已完成，[文案](https://github.com/oZlUche/packsoudc/blob/5e41a53d3/core/text/ui_text.gd#L2321)未区分其他操作。请在无法证明同笔成交时提示报价失效。覆盖刷新占号、另一件补槽占号与原交易重放，全部不得重复扣费或改件。
