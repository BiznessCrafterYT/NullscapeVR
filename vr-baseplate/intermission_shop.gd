extends Node3D

var read_only := false

signal upgrade_requested(id: StringName)
signal option_picked(kind: StringName)
signal medal_curse_picked(id: StringName)
signal purification_picked(id: StringName)
signal rerolled(kind: StringName)
signal free_reroll_shop_completed
signal finished(selections: Dictionary)
signal modpack_toggled(id: String)
var modpack_ids: Array[String] = []
var modpack_bounds: Array[AABB] = []
var modpack_labels: Array[Label3D] = []
var modpack_materials: Array[StandardMaterial3D] = []
var modpack_buttons: Array[Button] = []
var modpack_names := {}
var modpack_armed := false
var pedestal_nodes: Array[Array] = []
var reroll_pad: MeshInstance3D

const INFO_PANEL := preload("res://selection_info_panel.gd")

const BUTTON_SIZE:= Vector3(0.54, 0.045, 0.46)
const SLOT_SPACING:= 0.82
const BUTTON_Z:= -0.6
const PODIUM_Z:= -1.14
const SELECTION_RANGE := 4.0
const HAND_PANEL_SCALE := 0.35

var stages: Array[Dictionary] = []
var stage_index:= 0
var selections: Dictionary = {}
var balance:= 0
var armed:= false
var complete:= false
var confirming:= false
var button_bounds: Array[AABB] = []
var pad_materials: Array[StandardMaterial3D] = []
var podium_labels: Array[Label3D] = []
var podium_icons: Array[Sprite3D] = []
var stage_label: Label3D
var desktop_stage: Label
var options: Array[Dictionary] = []
var upgrade_queue: Array[Dictionary] = []
var rerolls: Dictionary
var reroll_button: Button
var reroll_label: Label3D
var desktop_slots: Array[Control] = []
var desktop_icons: Array[TextureRect] = []
var desktop_names: Array[Label] = []
var desktop_info: TextureRect
var desktop_info_title: Label
var desktop_info_body: Label
var info_panel: Node3D
var focused_slot := -1
var showing_tips := false
var focused_offer_id: StringName = &""
var focused_stage := -1
var desktop_hover := -1


func setup(shop_stages: Array[Dictionary], starting_balance: int, starting_rerolls: Dictionary, desktop_preview: bool, reduce_choices := false, wrist_anchor: Node3D = null) -> void :
	one_less_choice = reduce_choices
	stages = shop_stages
	balance = starting_balance
	rerolls = starting_rerolls.duplicate()
	stage_label = make_label(Vector3(0, 1.13, PODIUM_Z), 48)
	for index in 3:
		var x:= (index - 1) * SLOT_SPACING
		var base := make_box(Vector3(0.66, 0.53, 0.48), Vector3(x, 0.265, PODIUM_Z), Color("#263847"))
		var top := make_box(Vector3(0.68, 0.05, 0.5), Vector3(x, 0.55, PODIUM_Z), Color("#577381"))
		pedestal_nodes.append([base, top])
		podium_labels.append(make_label(Vector3(x, 0.83, PODIUM_Z + 0.26), 44))
		var icon:= Sprite3D.new()
		icon.position = Vector3(x, 0.84, PODIUM_Z + 0.26)
		podium_icons.append(icon)
		add_child(icon)
	var reroll_center:= Vector3(1.67, BUTTON_SIZE.y * 0.5, BUTTON_Z)
	var pad:= make_box(BUTTON_SIZE, reroll_center, Color("#36d8ad"))
	reroll_pad = pad
	pad_materials.append(pad.material_override as StandardMaterial3D)
	button_bounds.append(AABB(reroll_center - BUTTON_SIZE * 0.5, BUTTON_SIZE))
	reroll_label = make_label(Vector3(1.67, 0.42, BUTTON_Z), 38)
	info_panel = INFO_PANEL.new()
	add_child(info_panel)
	info_panel.setup()
	if desktop_preview:
		setup_desktop()
	elif is_instance_valid(wrist_anchor):
		attach_info_panel(wrist_anchor)
	open_stage()


func setup_desktop() -> void :
	var canvas:= CanvasLayer.new()
	add_child(canvas)
	var panel:= VBoxContainer.new()
	panel.position = Vector2(20, 52)
	canvas.add_child(panel)
	desktop_stage = Label.new()
	panel.add_child(desktop_stage)
	var row:= HBoxContainer.new()
	panel.add_child(row)
	for index in 3:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(120, 100)
		row.add_child(slot)
		desktop_slots.append(slot)
		slot.mouse_entered.connect(func(): desktop_hover = index; set_focus(index))
		slot.mouse_exited.connect(func():
			if desktop_hover == index:
				desktop_hover = -1
				set_focus(-1))
		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		slot.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		desktop_icons.append(icon)
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slot.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		desktop_names.append(label)
	reroll_button = Button.new()
	reroll_button.pressed.connect(reroll)
	row.add_child(reroll_button)
	desktop_info = TextureRect.new()
	desktop_info.texture = info_panel.background_texture()
	desktop_info.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	desktop_info.custom_minimum_size = Vector2(360, 180)
	panel.add_child(desktop_info)
	desktop_info_title = Label.new()
	desktop_info_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	desktop_info_title.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desktop_info_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desktop_info_title.position = Vector2(18, 12)
	desktop_info_title.size = Vector2(324, 58)
	desktop_info_title.add_theme_font_size_override("font_size", 22)
	desktop_info.add_child(desktop_info_title)
	desktop_info_body = Label.new()
	desktop_info_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	desktop_info_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desktop_info_body.position = Vector2(18, 76)
	desktop_info_body.size = Vector2(324, 86)
	desktop_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desktop_info.add_child(desktop_info_body)
	desktop_info.hide()


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_instance_valid(desktop_info) or desktop_hover < 0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_X, KEY_Y]:
			handle_selection_input(event.keycode == KEY_X, event.keycode == KEY_Y)
			get_viewport().set_input_as_handled()


# Use the same camera-facing, collision-resolved hand anchor as the other left-hand indicators.
func attach_info_panel(wrist_anchor: Node3D) -> void:
	info_panel.reparent(wrist_anchor, false)
	info_panel.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * HAND_PANEL_SCALE), Vector3.UP * 0.1)
	tree_exiting.connect(remove_wrist_info_panel, CONNECT_ONE_SHOT)


func remove_wrist_info_panel() -> void:
	if is_instance_valid(info_panel):
		info_panel.hide()
		info_panel.queue_free()


func closest_slot(feet: Vector3) -> int:
	var best := -1
	var distance_squared := SELECTION_RANGE * SELECTION_RANGE
	for index in mini(3, options.size()):
		if options[index].is_empty():
			continue
		var at := to_global(Vector3((index - 1) * SLOT_SPACING, 0.0, PODIUM_Z))
		var candidate := feet.distance_squared_to(at)
		if candidate < distance_squared or (candidate <= distance_squared and best == -1):
			distance_squared = candidate
			best = index
	return best


static func offer_title(offer: Dictionary) -> String:
	var title := String(offer.get("title", "")).strip_edges()
	if title.is_empty():
		title = String(offer.get("name", "")).strip_edges()
	if title.is_empty():
		title = String(offer.get("id", "")).replace("_", " ").capitalize().strip_edges()
	return title if not title.is_empty() else "Unknown Selection"


func set_focus(index: int) -> void:
	if complete or confirming or index < 0 or index >= options.size() or options[index].is_empty():
		index = -1
	var offer_id: StringName = options[index].get("id", &"") if index >= 0 else &""
	if focused_slot != index or focused_offer_id != offer_id or focused_stage != stage_index:
		focused_slot = index
		focused_offer_id = offer_id
		focused_stage = stage_index
		showing_tips = false
	refresh_info()


func refresh_info() -> void:
	var active := focused_slot >= 0 and focused_slot < options.size() and not options[focused_slot].is_empty() and not complete and not confirming
	info_panel.visible = active and not is_instance_valid(desktop_info)
	if is_instance_valid(desktop_info):
		desktop_info.visible = active
	if not active:
		return
	var offer := options[focused_slot]
	# New copy will be supplied later; do not reuse the old flavor descriptions.
	var heading: String = offer_title(offer)
	if offer.has("cost"):
		heading += " (%d Golden Gihs)" % int(offer.cost)
	var body: String = offer.get("panel_tips" if showing_tips else "panel_description", "")
	if info_panel.get_parent() == self:
		info_panel.position = Vector3((focused_slot - 1) * SLOT_SPACING, 1.48, PODIUM_Z + 0.27)
	info_panel.set_content(heading, body)
	if is_instance_valid(desktop_info):
		set_desktop_info_content(heading, body)


func desktop_text_height(label: Label) -> float:
	if label.text.is_empty():
		return 0.0
	var count := label.get_line_count()
	var height := float(maxi(0, count - 1) * label.get_theme_constant("line_spacing"))
	for line in count:
		height += label.get_line_height(line)
	return height


func set_desktop_info_content(title: String, message: String) -> void:
	if desktop_info_title.text == title and desktop_info_body.text == message:
		return
	desktop_info_title.text = title
	desktop_info_body.text = message
	var heading_height := desktop_text_height(desktop_info_title)
	desktop_info_title.size.y = maxf(58.0, heading_height)
	desktop_info_body.position.y = maxf(76.0, desktop_info_title.position.y + heading_height + 6.0)
	var body_height := desktop_text_height(desktop_info_body)
	desktop_info_body.size.y = maxf(86.0, body_height)
	var content_bottom := desktop_info_title.position.y + heading_height if message.is_empty() else desktop_info_body.position.y + body_height
	desktop_info.custom_minimum_size.y = maxf(180.0, content_bottom + 18.0)


func handle_selection_input(tips_pressed: bool, choose_pressed: bool) -> void:
	if focused_slot < 0 or complete or confirming:
		return
	if tips_pressed:
		showing_tips = not showing_tips
		refresh_info()
	if choose_pressed and not read_only:
		select(focused_slot)


func update_pads(hand_boxes: Array[AABB], feet: Vector3, tips_pressed := false, choose_pressed := false, allow_selection := true) -> void:
	set_focus(closest_slot(feet) if allow_selection else -1)
	if not allow_selection:
		return
	if read_only:
		handle_selection_input(tips_pressed, false)
		return
	if not complete and not confirming and not modpack_ids.is_empty():
		var touched := -1
		for i in modpack_bounds.size():
			var bounds := modpack_bounds[i].grow(0.018)
			if bounds.has_point(feet) or hand_boxes.any(bounds.intersects):
				touched = i
				break
		if touched < 0:
			modpack_armed = true
		elif modpack_armed:
			modpack_armed = false
			modpack_toggled.emit(modpack_ids[touched])
	# Reroll remains a separate utility; choosing a pedestal never uses a pad.
	var pad := button_bounds[0].grow(0.018)
	var pressed := reroll_pad.visible and (pad.has_point(feet) or hand_boxes.any(pad.intersects))
	if not pressed:
		armed = true
	elif armed:
		armed = false
		reroll()
	handle_selection_input(tips_pressed, choose_pressed)


var showed_stage := false
var one_less_choice := false


func open_stage() -> void :
	var stage: Dictionary = stages[stage_index]
	options.clear()
	match stage.kind:
		&"blossom":
			if stage.has("can_offer") and not stage.can_offer.call(selections):
				advance_stage()
				return
			var chaos_pick: Dictionary = selections.get(&"chaos", {})
			if chaos_pick.get("category") == &"upgrade" and chaos_pick.get("id") in [&"quixotic_wing", &"transient_pennon"]:
				advance_stage()
				return
			options.assign([{}, stage.pool[0], {}])
		&"begin_game":
			options.assign([{}, stage.pool[0], {}])
		&"hope":
			options.assign([stage.pool[0], {}, stage.pool[1]])
		&"empty_intermission":
			if showed_stage:
				advance_stage()
				return
			options.assign([{}, stage.pool[0], {}])
		&"medal_choice":
			if eligible_choices(stages[stage_index + 1]).is_empty():
				advance_stage()
				return
			options.assign([stage.pool[0], {}, stage.pool[1]])
		&"medal_curse":
			var pool := eligible_choices(stage)
			if selections.get(&"medal_choice") != &"medal_curses" or pool.is_empty():
				advance_stage()
				return
			pool.shuffle()
			options.assign(pool.slice(0, 3))
		&"purification":
			draw_purification_options()
		&"delusion":
			if stage.has("pool_provider"):
				stage.pool = stage.pool_provider.call()
			if stage.pool.is_empty():
				advance_stage()
				return
			rerolls[&"delusion"] = stage.rerolls
			draw_delusion_options()
		&"chaos", &"clarity":
			var pool := eligible_choices(stage)
			if pool.is_empty():
				advance_stage()
				return
			pool.shuffle()
			for option in pool.slice(0, 3):
				options.append(option)
		&"shop":
			upgrade_queue.assign(eligible_choices(stage))
			if selections.get(&"curse") == &"nothing":
				for offer in upgrade_queue: offer.cost = roundi(offer.cost * 0.85)
			if upgrade_queue.is_empty():
				advance_stage()
				return
			selections[&"upgrade_shop_opened"] = true
			upgrade_queue.shuffle()
			var pinned := {}
			var pinned_index := upgrade_queue.find_custom(func(offer): return offer.id == stage.get("pinned_upgrade"))
			if pinned_index >= 0:
				pinned = upgrade_queue.pop_at(pinned_index)
			options.assign([draw_upgrade() if pinned.is_empty() else pinned, {"id": &"continue", "title": "Continue"}, draw_upgrade()])
		_:
			var pool:= eligible_choices(stage)
			if pool.is_empty():
				advance_stage()
				return
			roll_choices(pool)
	apply_one_less_choice(stage.kind)
	showed_stage = true
	refresh()


func apply_one_less_choice(kind: StringName) -> void:
	var chaos_pick: Dictionary = selections.get(&"chaos", {})
	if not one_less_choice and chaos_pick.get("id") != &"one_less_choice":
		return
	if options.size() < 2:
		return
	var category: StringName = options[1].get("category", &"") if kind == &"chaos" else kind
	if category in [&"enemy", &"curse", &"greater", &"medal_curse"]:
		options[1] = {}


func draw_purification_options(avoid: Array = []) -> void:
	var stage: Dictionary = stages[stage_index]
	var pool: Array = stage.pool.duplicate()
	pool.shuffle()
	if not avoid.is_empty():
		pool = pool.filter(func(offer): return offer.id not in avoid) + pool.filter(func(offer): return offer.id in avoid)
	options.assign([pool[0], {}, pool[1] if pool.size() > 1 else {}])


func draw_delusion_options(avoid: Array = []) -> void:
	var stage: Dictionary = stages[stage_index]
	var pool: Array = stage.pool.duplicate()
	pool.shuffle()
	if not avoid.is_empty():
		pool = pool.filter(func(offer): return offer.id not in avoid) + pool.filter(func(offer): return offer.id in avoid)
	options.assign([
		pool[0] if pool.size() > 0 else {},
		{"id": &"skip_delusion", "title": "Skip"},
		pool[1] if pool.size() > 1 else {},
	])


static func enemy_requirements_met(option: Dictionary, counts: Dictionary) -> bool:
	var required: StringName = option.get("requires_enemy", &"")
	var additional: StringName = option.get("requires_additional_enemy", &"")
	return (required == &"" or counts.get(required, 0) > 0) \
		and (additional == &"" or counts.get(additional, 0) > 0) \
		and (not option.get("requires_bell", false) or counts.get(&"bell", 0) > 0) \
		and (not option.get("requires_mart", false) or counts.get(&"mart", 0) > 0) \
		and counts.get(&"husk", 0) >= option.get("min_husks", 0)


func eligible_choices(stage: Dictionary) -> Array:
	var chaos_pick: Dictionary = selections.get(&"chaos", {})
	var counts: Dictionary = stage.get("enemy_counts", {}).duplicate()
	var normal_enemy: StringName = selections.get(&"enemy", &"")
	if normal_enemy != &"":
		counts[normal_enemy] = counts.get(normal_enemy, 0) + 1
	if chaos_pick.get("category") == &"enemy":
		var chaos_enemy: StringName = chaos_pick.id
		counts[chaos_enemy] = counts.get(chaos_enemy, 0) + 1
	return stage.pool.filter(func(option):
		return option.id != chaos_pick.get("id") \
			and (not option.has("excludes_curse") or option.excludes_curse != chaos_pick.get("id")) \
			and (stage.kind != &"curse" or option.id != selections.get(&"medal_curse")) \
			and ((stage.get("skip_enemy_requirements", false) and not option.get("requires_permanent", false) and stage.kind in [&"curse", &"greater", &"medal_curse", &"chaos"] and option.get("category", &"") != &"upgrade") or enemy_requirements_met(option, counts)))

func roll_choices(pool: Array, previous_ids: Array = []) -> void :
	var shuffled:= pool.duplicate()
	shuffled.shuffle()
	if not previous_ids.is_empty():
		shuffled = shuffled.filter( func(option): return option.id not in previous_ids)\
		+ shuffled.filter( func(option): return option.id in previous_ids)
	var gravity_seen:= false
	var odds_seen:= false
	var choices: Array = []
	for option in shuffled:
		if option.id in [&"lower_gravity", &"higher_gravity"]:
			if gravity_seen:
				continue
			gravity_seen = true
		if option.id in [&"tweaked_odds", &"high_roller"]:
			if odds_seen:
				continue
			odds_seen = true
		choices.append(option)
	options.clear()
	for i in 3:
		options.append(choices[i % choices.size()])


func draw_upgrade() -> Dictionary:
	return {} if upgrade_queue.is_empty() else upgrade_queue.pop_front()


func can_reroll(kind: StringName) -> bool:
	if kind == &"blossom":
		return false
	if stages[stage_index].get("free_rerolls", false) or kind == &"purification":
		return true
	return not upgrade_queue.is_empty() if kind == &"shop" else rerolls.get(kind, 0) > 0


func reroll() -> void :
	if read_only:
		return
	if confirming:
		return
	if complete:
		return
	var stage: Dictionary = stages[stage_index]
	if not can_reroll(stage.kind):
		return
	if stage.get("free_rerolls", false):
		var pool := eligible_choices(stage)
		var previous := options.map(func(option): return option.get("id"))
		if stage.kind in [&"chaos", &"medal_curse"]:
			pool.shuffle()
			var fresh := pool.filter(func(option): return option.id not in previous)
			var repeats := pool.filter(func(option): return option.id in previous)
			options.assign((fresh + repeats).slice(0, 3))
		else:
			roll_choices(pool, previous)
	elif stage.kind == &"shop":
		for index in [0, 2]:
			if options[index].is_empty() or options[index].id != stage.get("pinned_upgrade"):
				options[index] = draw_upgrade()
	elif stage.kind == &"purification":
		draw_purification_options(options.map(func(option): return option.get("id")))
	elif stage.kind == &"delusion":
		rerolls[stage.kind] -= 1
		draw_delusion_options(options.map(func(option): return option.get("id")))
	else:
		rerolls[stage.kind] -= 1
		rerolled.emit(stage.kind)
		roll_choices(eligible_choices(stage), options.map(func(option): return option.get("id")))
	apply_one_less_choice(stage.kind)
	refresh()


func set_balance(amount: int) -> void :
	balance = amount
	refresh()


func replace_upgrade(id: StringName, new_balance: int, revealed: Array[Dictionary] = [], excluded: StringName = &"") -> void:
	var index := 0 if options[0].get("id") == id else 2
	var other_index := 2 - index
	balance = new_balance
	if excluded != &"":
		upgrade_queue = upgrade_queue.filter(func(offer): return offer.id != excluded)
	if revealed.size() == 2:
		if not options[other_index].is_empty():
			upgrade_queue.push_front(options[other_index])
		options[0] = revealed[0]
		options[2] = revealed[1]
	else:
		options[index] = draw_upgrade()
		if options[other_index].get("id", &"") == excluded and excluded != &"":
			options[other_index] = draw_upgrade()
	if options[0].is_empty() and options[2].is_empty():
		advance_stage()
	else:
		refresh()


func select(index: int) -> void :
	if read_only:
		return
	if complete or confirming or index < 0 or index >= options.size():
		return
	var option:= options[index]
	if option.is_empty() or (balance >= 0 and option.get("cost", 0) > balance):
		return
	var kind: StringName = stages[stage_index].kind
	if kind == &"shop" and option.id != &"continue":
		upgrade_requested.emit(option.id)
		return
	if kind == &"purification":
		purification_picked.emit(option.id)
	elif kind == &"delusion":
		if option.id != &"skip_delusion":
			selections[&"delusion"] = option.id
			option_picked.emit(kind)
	elif kind not in [&"shop", &"empty_intermission", &"begin_game"]:
		selections[kind] = option if kind == &"chaos" else option.id
		if kind == &"medal_curse":
			medal_curse_picked.emit(option.id)
		else:
			option_picked.emit(option.get("category", kind))
	if stages[stage_index].get("free_rerolls", false):
		for stage in stages:
			stage.free_rerolls = false
		free_reroll_shop_completed.emit()
	confirming = true
	for slot in options.size():
		if slot != index:
			options[slot] = {}
	refresh()
	await get_tree().create_timer(2.0, false).timeout
	confirming = false
	advance_stage()


func advance_stage() -> void :
	stage_index += 1
	armed = false
	if stage_index == stages.size():
		complete = true
		set_focus(-1)
		finished.emit(selections)
	else:
		open_stage()


func refresh() -> void :
	var stage: Dictionary = stages[stage_index]
	var unlimited: bool = stage.get("free_rerolls", false) or stage.kind == &"purification"
	var show_reroll: bool = stage.kind != &"blossom" and not confirming and (unlimited or stage.kind in [&"shop", &"enemy", &"curse", &"greater", &"delusion"])
	var enabled_reroll:= show_reroll and can_reroll(stage.kind)
	var reroll_text:= "Reroll"
	if unlimited:
		reroll_text += " · ∞"
	elif stage.kind != &"shop":
		reroll_text += " · %d" % rerolls.get(stage.kind, 0)
	reroll_label.text = reroll_text if show_reroll else ""
	pad_materials[0].albedo_color = Color("#36d8ad") if enabled_reroll else Color("#41515e")
	if reroll_button:
		reroll_button.visible = show_reroll
		reroll_button.disabled = not enabled_reroll
		reroll_button.text = reroll_text
	var stage_title: String = "Choose Upgrade" if stage.kind == &"blossom" else stage.title
	stage_label.text = stage_title if stage.kind == &"begin_game" else "%s  •  %s Golden Gihs" % [stage_title, "∞" if balance < 0 else str(balance)]
	var center_only: bool = stage.kind in [&"begin_game", &"blossom"]
	for index in [0, 2]:
		for node in pedestal_nodes[index]:
			node.visible = not center_only
	reroll_pad.visible = show_reroll
	if desktop_stage:
		desktop_stage.text = stage_label.text
	for index in 3:
		var option: Dictionary = options[index] if index < options.size() else {}
		var icon: Texture2D = option.get("icon")
		if stage.kind == &"blossom" and not option.is_empty() and not icon:
			icon = preload("res://icons/Blossom.png")
		var label := podium_labels[index]
		label.text = "" if icon or option.is_empty() else offer_title(option)
		label.visible = not option.is_empty() and not icon
		podium_icons[index].texture = icon
		podium_icons[index].visible = icon != null
		if icon:
			podium_icons[index].pixel_size = 0.30 / maxf(icon.get_width(), icon.get_height())
		if desktop_stage:
			desktop_slots[index].visible = not option.is_empty()
			desktop_icons[index].texture = icon
			desktop_names[index].text = label.text
	set_focus(-1 if confirming else (desktop_hover if is_instance_valid(desktop_info) else focused_slot))


func make_label(at: Vector3, font_size: int) -> Label3D:
	var label:= Label3D.new()
	label.position = at
	label.font_size = font_size
	label.pixel_size = 0.0014
	label.outline_size = 8
	add_child(label)
	return label


func make_box(size: Vector3, center: Vector3, color: Color) -> MeshInstance3D:
	var mesh:= BoxMesh.new()
	mesh.size = size
	var instance:= MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = center
	var surface:= StandardMaterial3D.new()
	surface.albedo_color = color
	instance.material_override = surface
	add_child(instance)
	return instance


func setup_modpacks(packs: Dictionary, enabled: Dictionary) -> void:
	make_label(Vector3(0, 1.48, -2.8), 48).text = "Modpacks"
	make_label(Vector3(0, 1.19, -2.8), 27).text = "Optional content · locked after Begin Game"
	var desktop_row: HBoxContainer
	if is_instance_valid(desktop_stage):
		desktop_row = HBoxContainer.new()
		desktop_stage.get_parent().add_child(desktop_row)
	for key in packs:
		var index := modpack_ids.size()
		modpack_ids.append(String(key))
		modpack_names[key] = packs[key]
		var x := (float(index) - float(packs.size() - 1) * 0.5) * 1.35
		if key in ["extreme difficulty", "casual mode"]:
			var badge := Sprite3D.new()
			badge.texture = preload("res://modpacks/casual.png") if key == "casual mode" else preload("res://modpacks/extreme.png")
			badge.pixel_size = 0.30 / badge.texture.get_width()
			badge.position = Vector3(x, 0.95, -2.8)
			add_child(badge)
		var center := Vector3(x, 0.025, -2.25)
		var pad_size := Vector3(1.15, 0.05, 0.55)
		var pad := make_box(pad_size, center, Color("#41515e"))
		modpack_materials.append(pad.material_override as StandardMaterial3D)
		modpack_bounds.append(AABB(center - pad_size * 0.5, pad_size))
		modpack_labels.append(make_label(Vector3(x, 0.65, -2.8), 36))
		if is_instance_valid(desktop_row):
			var button := Button.new()
			button.pressed.connect(request_modpack_toggle.bind(String(key)))
			desktop_row.add_child(button)
			modpack_buttons.append(button)
	refresh_modpacks(enabled)


func request_modpack_toggle(id: String) -> void:
	if read_only:
		return
	if not confirming and not complete:
		modpack_toggled.emit(id)


func refresh_modpacks(enabled: Dictionary) -> void:
	for i in modpack_ids.size():
		var key := modpack_ids[i]
		var active := bool(enabled.get(key, false))
		var label := "%s\n%s" % [modpack_names[key], "Enabled" if active else "Disabled"]
		modpack_labels[i].text = label
		modpack_materials[i].albedo_color = Color("#36d8ad") if active else Color("#41515e")
		if i < modpack_buttons.size():
			modpack_buttons[i].text = label

