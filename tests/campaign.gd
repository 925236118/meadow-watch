extends SceneTree
const State = preload("res://scripts/farm_state.gd")
const Campaign = preload("res://scripts/campaign.gd")
var checks := 0
var failures := 0

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("[FAIL] "+label)

func _initialize() -> void:
	var s := State.new()
	s.act("chop",0)
	var before := s.to_data()
	check(Campaign.complete(s,0),"elder accepts wood from the grove")
	check(s.undo() and s.to_data()==before,"undo restores materials, clue, letter and friendship")
	Campaign.complete(s,0)
	check(not Campaign.complete(s,0),"errands are one-time")
	s.act("fish")
	Campaign.complete(s,2)
	s.act("mine")
	Campaign.complete(s,1)
	s.plot_action(3,"plant",5)
	s.plot_action(3,"water")
	s.next_day()
	s.plot_action(3,"water")
	s.next_day()
	s.plot_action(3,"harvest")
	check(Campaign.complete(s,3) and s.campaign.errands.size()==4,"all four keepsakes obtained from actual production")
	for i in range(3):
		if s.ap<4: s.next_day()
		check(s.act("investigate",i),"survey site "+str(i))
		check(s.Village.connect_chain(s,i),"compare witness and site records "+str(i))
	check(not s.expose(1),"assembly waits for rent even with a complete notebook")
	while s.day<=Campaign.DUE and s.outcome.is_empty():
		if s.inventory.fish == 0: s.act("fish")
		s.deliver(0)
		s.act("fish")
		s.next_day()
	check(s.outcome.is_empty() and s.campaign.rent_paid,"a fishing-order farm can pay the entire rent")
	check(s.expose(2) and s.campaign.expelled and not s.expose(0),"all routes lead to a lasting single expulsion")
	for i in range(20):
		s.next_day()
		check(s.event.is_empty() and s.outcome.is_empty(),"post-expulsion farming day "+str(s.day))
	var name := "user://campaign_test_"+str(OS.get_process_id())+".json"
	check(s.save_game(name),"save beyond original day limit")
	var loaded := State.new()
	check(loaded.load_game(name) and loaded.to_data()==s.to_data(),"post-rent notebook and projects survive reload")
	DirAccess.remove_absolute(name)
	var legacy := s.to_data()
	legacy.erase("campaign")
	legacy.outcome="good_media"
	loaded._restore(legacy)
	check(loaded.outcome.is_empty() and loaded.campaign.expelled and loaded.campaign.rent_paid,"legacy positive ending enters free play")
	var invalid := s.to_data()
	invalid.campaign.errands=[3.5]
	check(not s._valid_save(invalid),"invalid errand id rejected safely")
	print("[RESULT] %d campaign checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
