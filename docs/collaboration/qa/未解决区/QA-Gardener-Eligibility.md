# QA-Gardener-Eligibility · 园丁实物资格

2026-12-16 · [未解决队列](README.md) · [P07-L2-11 A2 六问](../../推进/acceptance.md#garden-a2) · [#1626](https://github.com/oZlUche/packsoudc/pull/1626) · 代码 `e00fab63ebc3d6996a8fdc016871807473bd775c`，交件记录 `81592b7c5`。

**待检验线核对，非已复现实局故障。** 影响隔离演练的尝鲜经验、熬汤可选材料和后续接入，不挡新角色、P05 和无关路线。先核已有负例和实测差集，再决定是否需修复。

- **06P4**。[进食](https://github.com/oZlUche/packsoudc/blob/e00fab63ebc3d6996a8fdc016871807473bd775c/core/run/faith/p07_gardener_seed_practice.gd#L247-L260)在离手前取入囊状态，[尝鲜](https://github.com/oZlUche/packsoudc/blob/e00fab63ebc3d6996a8fdc016871807473bd775c/core/run/faith/p07_gardener_seed.gd#L300-L315)检查亲采来源和计入结果。[移栽与嫁接](https://github.com/oZlUche/packsoudc/blob/e00fab63ebc3d6996a8fdc016871807473bd775c/core/run/faith/p07_gardener_seed.gd#L186-L209)可分别让普通点实物计入。请对照普通点亲搜可生吃的第三种或无移栽的实物，单靠嫁接入囊时应得 0，持移栽且符合前两种才按首次实吃得 3。普通池没有可食样本时标明构造。自然点亲采经收种到下一章仍入囊可得 3，换成借土购买件、嫁接赠品或同名替身不得。限当章持牌、首次、四种内。
- **06S1**。交件称不限，[入囊](https://github.com/oZlUche/packsoudc/blob/e00fab63ebc3d6996a8fdc016871807473bd775c/core/run/faith/p07_gardener_seed.gd#L146-L171)、[实例判断](https://github.com/oZlUche/packsoudc/blob/e00fab63ebc3d6996a8fdc016871807473bd775c/core/run/faith/p07_gardener_seed.gd#L223-L227)和[熬汤](https://github.com/oZlUche/packsoudc/blob/e00fab63ebc3d6996a8fdc016871807473bd775c/core/run/faith/p07_gardener_seed.gd#L318-L333)静态看已限前四种。对照第五种配第一种不可提交且无扣料、前四种中两件异种可用，前项确实离囊后递补者才可用。单有留籽记录不作实物。核窗口和实际扣料一致，已有证据可直接引用，不放宽规则。

由检验线记录可达条件、同版用例与结论。若确认偏差，只交对应修复线程。若已覆盖，附实测证据关闭相应项。

### T36 交件补充 · 06P2 历史与生效

[#1809](https://github.com/oZlUche/packsoudc/pull/1809) 代码 8e812ae49 的[主线对照](../../../reports/testing/2026-12-17-soup-soil-workshop.md)中，未持牌熬汤只剩 3 盾，持牌留两种得 9 盾。[note_kept](https://github.com/oZlUche/packsoudc/blob/81592b7c5f312d270cc5343ca666d39bada8afbe/core/run/faith/p07_gardener_seed.gd#L273-L283) 记录历史时未读持牌，计入另判。沿本单核读回、重开及换章时不会把未持牌的历史当成可用名额或实物。无收益偏差则仅记历史字段语义。T38 亲采同种优先时不重复计，购买目标仍有效。以上不替代原四种上限验证。
