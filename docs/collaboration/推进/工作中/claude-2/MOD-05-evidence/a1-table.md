## keys

| key | default | deps | facility | owner |
|---|---|---|---|---|
| camp.market | true |  | market | meta.market_stock; meta.market_refreshes; meta.funds(spend/earn) |
| camp.barter | true | camp.market | market | meta.market_stock; meta.market_refreshes |
| camp.alchemy | true |  | alchemy | meta.dust; meta.warehouse(remove) |
| camp.smithy | true |  | smithy | meta.warehouse; meta.dust; meta.funds |
| camp.fletching | true |  | smithy | meta.funds; item.charges |
| camp.tech_research | true |  | tech | meta.tech_levels; meta.tech_deposits |
| camp.tech_effects | true |  |  | (derived, not saved) tech_buffs/board_bonus/... |
| camp.nursery | true |  | nursery | meta.nursery |
| camp.canteen_cook | true |  | canteen | meta.canteen.pot; meta.canteen.menus; meta.canteen.active |
| camp.canteen_eat | true |  | canteen | meta.canteen.pot; meta.canteen.last; meta.canteen.eaten |
| camp.commissions | true |  |  | meta.commissions(taken/board/progress); NOT grants |

legacy: { "meal": "camp.canteen_eat", "commission": "camp.commissions" }

## actions (for MOD-07)

| action | key | phase | when off | check | submit | side writes |
|---|---|---|---|---|---|---|
| alchemy.dissolve | camp.alchemy | consume | refuse | GameFlow.dissolve_items | Alchemy.dissolve + save_meta |  |
| alchemy.preview | camp.alchemy | preview | refuse | GameFlow.alchemy_preview |  |  |
| barter.after_run | camp.barter | settle | skip | GameFlow.after_run_market | Market.restock | Market.restock draws market_seed |
| barter.paid | camp.barter | consume | refuse | GameFlow.refresh_market | Market.refresh + save_meta |  |
| canteen.eat | camp.canteen_eat | consume | skip | GameFlow.begin (meal block) | depart_meal ops | MealModule into run (MOD-07 in-run meal) |
| canteen.edit | camp.canteen_cook | consume | refuse | GameFlow.canteen_* (pot / menus) | Canteen.* + save_meta |  |
| commission.abandon | camp.commissions | consume | keep | GameFlow.abandon_commission | Commissions.abandon + save_meta |  |
| commission.arrive | camp.commissions | settle | skip | GameFlow._settle_run | Commissions.arrive |  |
| commission.board | camp.commissions | settle | skip | GameFlow._settle_run | NoticeBoard.refresh |  |
| commission.claim | camp.commissions | consume | keep | GameFlow.claim_commission | Commissions.claim + save_meta | sync_commissions -> auto_take + NoticeBoard.first_fill (skip when camp.commissions off) |
| commission.merge | camp.commissions | settle | skip | GameFlow._settle_run | _merge_commissions |  |
| commission.pause | camp.commissions | consume | keep | GameFlow.pause_commission | Commissions.pause + save_meta |  |
| commission.report | camp.commissions | consume | keep | GameFlow.report_commission | Commissions.report + save_meta | sync_commissions -> auto_take + NoticeBoard.first_fill (skip when camp.commissions off) |
| commission.sync | camp.commissions | settle | skip | GameFlow.sync_commissions | auto_take + NoticeBoard.first_fill | sync_canteen + sync_nursery (facility fit, not letters) |
| commission.take | camp.commissions | consume | refuse | GameFlow.take_commission | Commissions.take + save_meta |  |
| estimate.price |  | preview | keep | Market.price_of (read-only) |  |  |
| fletch.quote | camp.fletching | preview | refuse | Fletching.cost_of / total_cost |  |  |
| fletch.refill | camp.fletching | consume | refuse | GameFlow.refill_arrows / refill_all_arrows | Fletching.refill + save_meta |  |
| market.buy | camp.market | consume | refuse | GameFlow.buy_listed / buy_listed_n / buy_market | Market.buy + save_meta |  |
| market.sell | camp.market | consume | refuse | GameFlow.sell_item / sell_bag / sell_selected | warehouse.remove + earn_funds + save_meta |  |
| market.view | camp.market | eligible | refuse | GameFlow.facility_open(market) |  |  |
| nursery.advance | camp.nursery | settle | skip | GameFlow._settle_run (facility_open nursery) | Nursery.advance(meta, run_id) |  |
| nursery.harvest | camp.nursery | consume | refuse | GameFlow.harvest_crop | Nursery.harvest + save_meta | _credit_nursery -> Commissions.credit + sync_commissions (camp.commissions) |
| nursery.sow | camp.nursery | consume | refuse | GameFlow.sow_crop / plant_dropped | Nursery.sow + save_meta | _credit_nursery -> Commissions.credit + sync_commissions (camp.commissions) |
| preset.price |  | preview | keep | GameFlow.preset_price |  |  |
| smithy.forge | camp.smithy | consume | refuse | GameFlow.forge | Smithy.forge + save_meta | _credit_forge -> Commissions.credit (camp.commissions) |
| tech.derive | camp.tech_effects | settle | skip | TechService.derive caller | TechDef.effect.derive(levels_for_effects) |  |
| tech.submit | camp.tech_research | consume | refuse | GameFlow.submit_tech | TechService.submit + save_meta |  |
| tech.upgrade | camp.tech_research | consume | refuse | GameFlow.upgrade_tech | TechService.upgrade + derive + save_meta | _facility_changed (facility levels) |
| tech.view |  | eligible | keep | TechService.level (read-only) |  |  |

## cases (facts: facility open, taken)

| action | default | market off | eat off | nursery off | commissions off | research off | legacy meal+commission off | all off |
|---|---|---|---|---|---|---|---|---|
| alchemy.dissolve | ok | ok | ok | ok | ok | ok | ok | refuse:off |
| alchemy.preview | ok | ok | ok | ok | ok | ok | ok | refuse:off |
| barter.after_run | ok | skip:needs:camp.market | ok | ok | ok | ok | ok | skip:off |
| barter.paid | ok | refuse:needs:camp.market | ok | ok | ok | ok | ok | refuse:off |
| canteen.eat | ok | ok | skip:off | ok | ok | ok | skip:legacy_off | skip:off |
| canteen.edit | ok | ok | ok | ok | ok | ok | ok | refuse:off |
| commission.abandon | ok | ok | ok | ok | ok | ok | ok | ok |
| commission.arrive | ok | ok | ok | ok | skip:off | ok | skip:legacy_off | skip:off |
| commission.board | ok | ok | ok | ok | skip:off | ok | skip:legacy_off | skip:off |
| commission.claim | ok | ok | ok | ok | ok | ok | ok | ok |
| commission.merge | ok | ok | ok | ok | skip:off | ok | skip:legacy_off | skip:off |
| commission.pause | ok | ok | ok | ok | ok | ok | ok | ok |
| commission.report | ok | ok | ok | ok | ok | ok | ok | ok |
| commission.sync | ok | ok | ok | ok | skip:off | ok | skip:legacy_off | skip:off |
| commission.take | ok | ok | ok | ok | refuse:off | ok | refuse:legacy_off | refuse:off |
| estimate.price | ok | ok | ok | ok | ok | ok | ok | ok |
| fletch.quote | ok | ok | ok | ok | ok | ok | ok | refuse:off |
| fletch.refill | ok | ok | ok | ok | ok | ok | ok | refuse:off |
| market.buy | ok | refuse:off | ok | ok | ok | ok | ok | refuse:off |
| market.sell | ok | refuse:off | ok | ok | ok | ok | ok | refuse:off |
| market.view | ok | refuse:off | ok | ok | ok | ok | ok | refuse:off |
| nursery.advance | ok | ok | ok | skip:off | ok | ok | ok | skip:off |
| nursery.harvest | ok | ok | ok | refuse:off | ok | ok | ok | refuse:off |
| nursery.sow | ok | ok | ok | refuse:off | ok | ok | ok | refuse:off |
| preset.price | ok | ok | ok | ok | ok | ok | ok | ok |
| smithy.forge | ok | ok | ok | ok | ok | ok | ok | refuse:off |
| tech.derive | ok | ok | ok | ok | ok | ok | ok | skip:off |
| tech.submit | ok | ok | ok | ok | ok | refuse:off | ok | refuse:off |
| tech.upgrade | ok | ok | ok | ok | ok | refuse:off | ok | refuse:off |
| tech.view | ok | ok | ok | ok | ok | ok | ok | ok |

## depart meal / after run

- default: meal ["load_cells", "record_eaten", "clear_pot"]; after run ["commission.merge", "commission.arrive", "nursery.advance", "commission.board", "barter.after_run"]
- market off: meal ["load_cells", "record_eaten", "clear_pot"]; after run ["commission.merge", "commission.arrive", "nursery.advance", "commission.board"]
- eat off: meal []; after run ["commission.merge", "commission.arrive", "nursery.advance", "commission.board", "barter.after_run"]
- nursery off: meal ["load_cells", "record_eaten", "clear_pot"]; after run ["commission.merge", "commission.arrive", "commission.board", "barter.after_run"]
- commissions off: meal ["load_cells", "record_eaten", "clear_pot"]; after run ["nursery.advance", "barter.after_run"]
- research off: meal ["load_cells", "record_eaten", "clear_pot"]; after run ["commission.merge", "commission.arrive", "nursery.advance", "commission.board", "barter.after_run"]
- legacy meal+commission off: meal []; after run ["nursery.advance", "barter.after_run"]
- all off: meal []; after run []
