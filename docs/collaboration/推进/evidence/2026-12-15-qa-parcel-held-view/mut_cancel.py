import sys
p='ui/game/map_screen.gd'
kind=sys.argv[1]
s=open(p,encoding='utf-8').read()
old='\tvar no := _button(UiText.t("parcel.no"), cancel_extract, 14, UiPalette.Tier.MINOR)\n'
body={
 'charge':'\t\tflow.meta.funds -= 10\n',
 'run_disk':'\t\tvar bad := RunState.from_dict(flow.run.to_dict(), flow.run.chapter, flow.items, flow.enemies, flow.sets)\n\t\tbad.parcel_trip["qa_bad"] = 1\n\t\tRunSave.write(bad, flow.save_path)\n',
 'meta_disk':'\t\tvar m := MetaState.from_dict(flow.meta.to_dict(), flow.items, flow.meta_rules)\n\t\tm.map_parcels.clear()\n\t\tMetaSave.write(m, flow.meta_path)\n',
}[kind]
new='\tvar no := _button(UiText.t("parcel.no"), func() -> void:\n'+body+'\t\tcancel_extract(), 14, UiPalette.Tier.MINOR)\n'
assert old in s
open(p,'w',encoding='utf-8').write(s.replace(old,new,1))
