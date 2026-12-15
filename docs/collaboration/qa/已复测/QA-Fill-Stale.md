# QA-Fill-Stale · 未成交的旧报价被提示为已补槽

2026-12-15 · 7e9b87f5f [复测通过](../../../reports/testing/evidence/2026-12-15-qa-joined/fixstale.txt)。正反顺序均提示情况变化，资金和件数未变。新报价只扣一次，原刷新失效和真实重放由补槽定向组核对。

## 原记录

[#1384](https://github.com/oZlUche/packsoudc/pull/1384) 5e41a53d3 新增服务层反馈错误，普通并行。未出现额外扣款，未证实正常界面会保留旧请求。[实录 both 两组](../../../reports/testing/evidence/2026-12-15-qa-refresh-identity/cash.txt)。

1. 用 test_p05_fill._blue_locked 建蓝装，初始各 1000 金尘，先取补槽报价不成交。刷新首位，读档，待选时交补槽报价被拒，选择留旧。此时 process_ops=1，fill_ops=0。
2. 重交第一步补槽报价，应提示报价失效，实际提示「这次补槽已经做过了」。新报价仍能补槽，只有此时才扣 40 金、20 尘并写入第二条。加上刷新共扣 60 金、30 尘。
3. [submit](https://github.com/oZlUche/packsoudc/blob/5e41a53d3/core/meta/affix_fill.gd#L202-L209)只按共享操作号判断已完成，[文案](https://github.com/oZlUche/packsoudc/blob/5e41a53d3/core/text/ui_text.gd#L2321)未区分其他操作。请在无法证明同笔成交时提示报价失效。覆盖刷新占号、另一件补槽占号与原交易重放，全部不得重复扣费或改件。

## 2026-12-15 · 复测退回

[候选 #1384](https://github.com/oZlUche/packsoudc/pull/1384#issuecomment-7730675444) ac8f3075a 修复后在 760378e8d 复测。仅刷新推进的反例已拦住。两件同定义蓝色 bloodletter 均锁 0、仅 flat 1，各自取不同报价。只补 B，存读后提交 A 旧报价，仍提示「这次补槽已经做过了」。[双顺序记录](../../../reports/testing/evidence/2026-12-15-qa-joined/stale.txt)显示 A 仍一条、B 两条、960/980，两计数各 1，未重扣。新报 A 可正常成交至 920/960。请勿仅以全局两计数推断 A 已成交。无法确认时提示报价失效，保留真实重放保护。
