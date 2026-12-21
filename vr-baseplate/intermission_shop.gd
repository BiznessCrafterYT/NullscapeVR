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

const CELESTIAL_STYLE := preload("res://celestial/dialog_style.gd")

const BUTTON_SIZE:= Vector3(0.54, 0.045, 0.46)
const SLOT_SPACING:= 0.82
const BUTTON_Z:= -0.6
const PODIUM_Z:= -1.14

var stages: Array[Dictionary] = []
var stage_index:= 0
var selections: Dictionary = {}
var balance:= 0
var armed:= false
var complete:= false
var confirming:= false
var button_bounds: Array[AABB] = []
var pad_materials: Array[StandardMaterial3D] = []
var red_labels: Array[Label3D] = []
var desktop_details: Array[RichTextLabel] = []
var podium_labels: Array[Label3D] = []
var podium_icons: Array[Sprite3D] = []
var stage_label: Label3D
var desktop_stage: Label
var options: Array[Dictionary] = []
var upgrade_queue: Array[Dictionary] = []
var rerolls: Dictionary
var reroll_button: Button
var reroll_label: Label3D
var desktop_buttons: Array[Button] = []


func setup(shop_stages: Array[Dictionary], starting_balance: int, starting_rerolls: Dictionary, desktop_preview: bool, reduce_choices := false) -> void :
	one_less_choice = reduce_choices
	stages = shop_stages
	balance = starting_balance
	rerolls = starting_rerolls.duplicate()
	stage_label = make_label(Vector3(0, 1.13, PODIUM_Z), 48)
	for index in 3:
		var x:= (index - 1) * SLOT_SPACING
		var base := make_box(Vector3(0.66, 0.53, 0.48), Vector3(x, 0.265, PODIUM_Z), Color("#263847"))
		var top := make_box(Vector3(0.68, 0.05, 0.5), Vector3(x, 0.55, PODIUM_Z), Color("#577381"))
		var center:= Vector3(x, BUTTON_SIZE.y * 0.5, BUTTON_Z)
		var pad:= make_box(BUTTON_SIZE, center, Color("#36d8ad"))
		pedestal_nodes.append([base, top, pad])
		pad_materials.append(pad.material_override as StandardMaterial3D)
		button_bounds.append(AABB(center - BUTTON_SIZE * 0.5, BUTTON_SIZE))
		podium_labels.append(make_label(Vector3(x, 0.77, PODIUM_Z + 0.23), 44))
		var red := make_label(podium_labels[index].position, 44)
		red.modulate = Color("#FF0000")
		red.hide()
		red_labels.append(red)
		var icon:= Sprite3D.new()
		icon.position = Vector3(x, 0.97, PODIUM_Z + 0.23)
		podium_icons.append(icon)
		add_child(icon)
	var reroll_center:= Vector3(1.67, BUTTON_SIZE.y * 0.5, BUTTON_Z)
	var pad:= make_box(BUTTON_SIZE, reroll_center, Color("#36d8ad"))
	reroll_pad = pad
	pad_materials.append(pad.material_override as StandardMaterial3D)
	button_bounds.append(AABB(reroll_center - BUTTON_SIZE * 0.5, BUTTON_SIZE))
	reroll_label = make_label(Vector3(1.67, 0.42, BUTTON_Z), 38)
	if desktop_preview:
		setup_desktop()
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
		var button:= Button.new()
		button.pressed.connect(select.bind(index))
		button.add_theme_constant_override("icon_max_width", 40)
		row.add_child(button)
		desktop_buttons.append(button)
		var detail := RichTextLabel.new()
		detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		detail.scroll_active = false
		detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		button.add_child(detail)
		desktop_details.append(detail)
	reroll_button = Button.new()
	reroll_button.pressed.connect(reroll)
	row.add_child(reroll_button)


func update_pads(hand_boxes: Array[AABB], feet: Vector3) -> void :
	if read_only:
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
	var pressed:= -1
	for index in button_bounds.size():
		var pad:= button_bounds[index].grow(0.018)
		if pad.has_point(feet) or hand_boxes.any(pad.intersects):
			pressed = index
			break
	if pressed < 0:
		armed = true
	elif armed:
		armed = false
		if pressed == 3:
			reroll()
		else:
			select(pressed)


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
	pad_materials[3].albedo_color = Color("#36d8ad") if enabled_reroll else Color("#41515e")
	if reroll_button:
		reroll_button.visible = show_reroll
		reroll_button.disabled = not enabled_reroll
		reroll_button.text = reroll_text
	stage_label.text = stage.title if stage.kind == &"begin_game" else "%s  •  %s Golden Gihs" % [stage.title, "∞" if balance < 0 else str(balance)]
	var center_only: bool = stage.kind in [&"begin_game", &"blossom"]
	for index in [0, 2]:
		for node in pedestal_nodes[index]:
			node.visible = not center_only
	reroll_pad.visible = not center_only
	if desktop_stage:
		desktop_stage.text = stage_label.text
	for index in 3:
		var option: Dictionary = options[index] if index < options.size() else {}
		var cost: int = option.get("cost", 0)
		var enabled:= not confirming and not option.is_empty() and (balance < 0 or cost <= balance)
		var text: String = option.get("title", "")
		if not option.is_empty():
			text += "\n" + option.get("detail", "")
			if cost > 0:
				text += "\n%d Golden Gihs" % cost
		var label := podium_labels[index]
		label.text = text
		label.font_size = 44
		label.position.y = 0.77
		red_labels[index].position = label.position
		red_labels[index].modulate = Color.RED
		red_labels[index].font = label.font
		red_labels[index].outline_size = label.outline_size
		red_labels[index].hide()
		var icon: Texture2D = option.get("icon")
		if stage.kind == &"blossom" and not option.is_empty():
			icon = preload("res://icons/Blossom.png")
		podium_icons[index].texture = icon
		if icon:
			podium_icons[index].pixel_size = 0.18 / maxf(icon.get_width(), icon.get_height())
		pad_materials[index].albedo_color = Color("#36d8ad") if enabled else Color("#41515e")
		if desktop_stage:
			desktop_buttons[index].text = text
			desktop_buttons[index].icon = icon
			desktop_buttons[index].visible = not option.is_empty()
			desktop_buttons[index].disabled = not enabled
			desktop_details[index].hide()
			desktop_buttons[index].custom_minimum_size = Vector2.ZERO
		if stage.kind == &"blossom" and not option.is_empty():
			label.text = option.title
			label.position.y = 0.83
			var accent := red_labels[index]
			accent.position.y = 0.66
			accent.text = option.detail
			CELESTIAL_STYLE.apply_3d_text(accent, label.font_size, false)
			accent.show()
			if desktop_stage:
				var detail := desktop_details[index]
				desktop_buttons[index].text = ""
				desktop_buttons[index].custom_minimum_size = Vector2(420, 100)
				detail.clear()
				detail.push_paragraph(HORIZONTAL_ALIGNMENT_CENTER)
				detail.add_text(option.title)
				detail.newline()
				CELESTIAL_STYLE.add_rich_text(detail, option.detail, detail.get_theme_font_size("normal_font_size"), false)
				detail.pop()
				detail.show()
		elif option.has("red_detail"):
			show_class_description(index, option)


# Both Label3Ds have the same line count so their baselines stay aligned.
# This avoids rendering a separate viewport for every shop slot on Quest.
func show_class_description(index: int, option: Dictionary) -> void:
	var red: String = option.red_detail
	var white := String(option.detail).trim_prefix(red).strip_edges()
	var lines := PackedStringArray([option.title])
	var accents := PackedStringArray([""])
	for part in [red, white]:
		if part.is_empty():
			continue
		var line := ""
		for word in part.split(" "):
			if line.length() + word.length() > 28:
				lines.append(line if part == white else "")
				accents.append(line if part == red else "")
				line = ""
			line += (" " if not line.is_empty() else "") + word
		lines.append(line if part == white else "")
		accents.append(line if part == red else "")
	if option.get("cost", 0) > 0:
		lines.append("%d Golden Gihs" % option.cost)
		accents.append("")
	var label := podium_labels[index]
	var accent := red_labels[index]
	label.font_size = mini(30, 140 / lines.size())
	accent.font_size = label.font_size
	label.text = "\n".join(lines)
	accent.text = "\n".join(accents)
	accent.visible = not red.is_empty()
	if desktop_stage:
		var button := desktop_buttons[index]
		button.custom_minimum_size = Vector2(325, 26 * lines.size())
		button.text = ""
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var detail := desktop_details[index]
		detail.offset_left = 48 if button.icon else 4
		detail.clear()
		detail.push_paragraph(HORIZONTAL_ALIGNMENT_CENTER)
		for i in lines.size():
			if i > 0:
				detail.newline()
			if accents[i].is_empty():
				detail.add_text(lines[i])
			else:
				detail.push_color(Color("#FF0000"))
				detail.add_text(accents[i])
				detail.pop()
		detail.pop()
		detail.show()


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
