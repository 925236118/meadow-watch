extends RefCounted
const Builder = preload("res://scripts/builder.gd")

static func show_page(game: Control, site: String) -> void:
	game.modal_title.text="建筑商人 · 工程簿"
	game.set_meta("builder_site",site)
	var sites: Array=Builder.SITES.keys()
	for i: int in range(sites.size()):
		var target: String=sites[i]
		var tab: Button=game._button(Builder.SITES[target],Rect2((i%5)*162,(i/5)*42,155,39),
			_select.bind(game,target),game.modal_body)
		if target==site: tab.theme_type_variation="PrimaryButton"
	game._label("%s   ·   持有 %d 金币"%[Builder.SITES[site],game.state.gold],
		Rect2(4,90,792,36),game.modal_body,20)
	var entries: Array=Builder.plans(site)
	for i: int in range(entries.size()):
		var plan: Array=entries[i]
		var y:=132+i*72
		var row: Panel=game._panel(Rect2(0,y,805,66),game.modal_body,"324e3b")
		game._label(plan[1],Rect2(14,2,430,30),row,19)
		game._label(Builder.description(game.state,plan),Rect2(14,32,510,27),row,16)
		var owned: bool=Builder.has_work(game.state,site,plan[0])
		var lock: String=Builder.locked_reason(game.state,site,plan[0])
		var caption: String="已竣工" if owned else ("签约 · %d 金"%plan[2] if lock.is_empty() else lock)
		var button: Button=game._button(caption,Rect2(529,9,263,48),
			_buy.bind(game,site,plan[0]),row)
		button.disabled=owned or not lock.is_empty() or game.state.gold<plan[2]
		if not owned: button.tooltip_text="%s · 工价 %d 金币"%[plan[1],plan[2]]

static func _select(game: Control, site: String) -> void:
	game.set_meta("builder_site",site)
	game._menu("builder")

static func _buy(game: Control, site: String, work: String) -> void:
	if not Builder.purchase(game.state,site,work): return
	game._sound()
	game._autosave()
	if game.current_menu=="builder": _select(game,site)
