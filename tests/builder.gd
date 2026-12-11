extends SceneTree
const State=preload("res://scripts/farm_state.gd")
const Builder=preload("res://scripts/builder.gd")
var failures:=0
var checks:=0

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("[FAIL] "+label)

func _initialize() -> void:
	var state:=State.new()
	var initial: Dictionary=state.to_data()
	check(not Builder.purchase(state,"home","oven"),"insufficient gold rejected")
	check(state.to_data()==initial and not state.can_undo(),"failed purchase has no effects")
	state.gold=50000
	var before: Dictionary=state.to_data()
	check(not Builder.purchase(state,"village","mill"),"reconstruction locked before expulsion")
	check(Builder.purchase(state,"home","oven") and state.gold==49640,"quoted fixed price charged")
	check(not Builder.purchase(state,"home","oven") and state.undo_history.size()==1,"duplicate rejected without checkpoint")
	check(state.undo() and state.to_data()==before,"undo fully restores construction and money")
	for site: String in Builder.SITES:
		if site=="village": continue
		var plans:=Builder.plans(site)
		check(plans.size()==5,site+" has three upgrades and two decorations")
		for plan: Array in plans:
			check(Builder.purchase(state,site,plan[0]),site+"/"+str(plan[0]))
	var saved: Dictionary=state.to_data()
	check(state._valid_save(saved),"full ledger validates")
	var restored:=State.new()
	restored._restore(JSON.parse_string(JSON.stringify(saved)))
	check(restored.to_data()==saved,"construction survives JSON round trip")
	check(not Builder.valid(["home/oven","home/oven"]) and not Builder.valid(["wrong/project"]),"invalid work ledger rejected")
	var meals_before: int=state.inventory.meal
	check(state.next_day() and state.inventory.meal==meals_before+2,"farmhouse and tavern both produce at dawn")
	check(not state.can_undo(),"new day closes construction history")
	state.campaign.expelled=true
	check(not Builder.purchase(state,"village","monument"),"graduation requires the four other village works")
	for work: String in ["garden","lanterns","glasshouse","mill","monument"]:
		check(Builder.purchase(state,"village",work),"build village/"+work)
	check(state.village.construction.size()==50 and Builder.valid(state.village.construction),"entire catalogue can coexist")
	check(state.outcome=="" and state.next_day(),"graduation permits more play")
	print("[RESULT] %d construction checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
