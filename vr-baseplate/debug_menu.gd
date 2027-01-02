extends Node3D

# Catalog snapshots include locked and owned items; upgrades/delusions use their
# unfiltered game dictionaries. The debug menu never mutates shop pools.
const CATALOG := {
	"event": [
		["instrument", "Instrument", "res://cadence/harp.png"],
		["convergence", "The Convergence", "res://oblivion/icon.png"],
		["hunk", "The Hunk", "res://husk/Ouroboros.png"],
		["implosions", "Void Implosions", "res://icons/Void_Implosions.png"],
		["maw_attack", "Scrapmaw attack", "res://scrapmaw/600px-Scrapmaw.png"],
		["pylons", "Pylons", "res://pylons/icon.png"],
	],
	"enemy":[["bell", "Bell", "res://bell/Bell.png"],["flesh", "Flesh", "res://flesh/icon.png"],["telefragger", "Telefragger", "res://telefragger/icon.png"],["husk", "Husk", "res://husk/Husk_Icon.png"],["operator", "Operator", "res://operator/Operator.png"],["kolona", "Kolóna", "res://kolona/Kolona.png"],["cadence", "Cadence", "res://cadence/icon.png"],["guardian", "Guardian", "res://guardian/Guardian.png"],["scrapmaw", "Scrapmaw", "res://scrapmaw/600px-Scrapmaw.png"],["sigil", "Sigil", "res://sigil/icon.png"],["void_baby", "Voidbound Baby", "res://voidbound/baby/VoidboundBaby.webp"],["void_icbm", "Voidbound ICBM", "res://voidbound/icbm/VoidboundICBM.webp"],["void_guardian", "Voidbound Guardian", "res://voidbound/guardian/VoidboundGuardian.webp"],["baby", "Baby", "res://baby/icon.png"],["icbm", "ICBM", "res://icbm/icon.png"],["springer", "Springer", "res://springer/Springer.png"],["mart", "Mart", "res://mart/Mart.png"],["random", "???", ""]], "curse":[["cross_beams", "Blueprint: Cross Beams", "res://scrapmaw/CrossBeams.png"],["supersonic_lasers", "Blueprint: Supersonic Lasers", "res://scrapmaw/SupersonicLasers.png"],["efficient_coolant", "Blueprint: Efficient Coolant", "res://scrapmaw/EfficientCoolant.png"],["more_ringing", "More Ringing", "res://icons/MoreRinging.png"],["concussion", "Concussion", "res://icons/Concussion.png"],["mighty_gong", "Mighty Gong", "res://icons/MightyGong.png"],["lower_gravity", "Lower Gravity", "res://icons/LowerGravity.png"],["higher_gravity", "Higher Gravity", "res://icons/HigherGravity.png"],["tweaked_odds", "Tweaked Odds", "res://icons/TweakedOdds.png"],["high_roller", "High Roller", "res://icons/HighRoller.png"],["more_trihs", "More Trihs", "res://icons/MoreTrihs.png"],["bigger_trihs", "Bigger Trihs", "res://icons/BiggerTrihs.jpg"],["jackpot", "Jackpot", "res://icons/Jackpot.png"],["closer_husk", "Closer Husk", "res://husk/Closer_Husk.png"],["further_husk", "Further Husk", "res://husk/Farther_Husk.png"],["taller_husk", "Taller Husk", "res://husk/Taller_Husk.png"],["husk_express", "Husk Express", "res://husk/Husk_Express.png"],["weaker_jump_pads", "Weaker Jump Pads", "res://icons/WeakerJumpPads.png"],["bloodier_meat", "Bloodier Meat", "res://icons/BloodierMeat.png"],["airborne_flesh", "Airborne Flesh", "res://icons/AirborneFlesh.png"],["problem_child", "Problem Child", "res://baby/ProblemChildIcon.png"],["big_baby", "Big Baby", "res://baby/BigBaby.png"],["shotgun", "Shotgun", "res://guardian/ShotgunIcon.png"],["baby_steps", "Baby Steps", "res://baby/BabySteps.png"],["springloaded", "Springloaded", "res://springer/Springloaded.png"],["horse_skipping", "Horse Skipping", "res://springer/HorseSkipping.png"],["random_spawn", "Random Spawn", "res://icons/Random_Spawn.png"],["scattered_gihs", "Scattered Gihs", "res://icons/Scattered_Gihs.png"],["savory_ring", "Savory Ring", "res://icons/Savory_Ring.png"],["nothing", "Nothing?", "res://icons/Nothing.png"],["red_marts", "Red Marts", "res://mart/red/curse.png"],["bigger_marts", "Bigger Marts", "res://icons/Bigger_Marts.png"],["bigger_blast", "Bigger Blast", "res://icbm/bigger_blast.png"],["volatile_implosions", "Volatile Implosions", "res://icons/Volatile_Implosions.png"],["beacon_mart", "Beacon Mart", "res://icons/BeaconMart.png"],["beacon_mirage", "Beacon Mirage", "res://icons/Beacon_Mirage.png"],["fragile_gihs", "Fragile Gihs", "res://icons/Fragile_Gihs.png"],["lap_two", "Lap 2", "res://icons/Lap_2.png"],["run", "Run", "res://icons/Run.png"],["barotrauma", "Barotrauma", "res://icons/Barotrauma.png"],["minefield", "Minefield", "res://icons/Minefield.png"],["concussive_blast", "Concussive Blast", "res://icons/Concussive_Blast.png"],["seahorse", "Seahorse", "res://icons/Seahorse.png"],["jumping_instruments", "Jumping Instruments", "res://icons/Jumping_Instruments.png"],["resonating_shockwaves", "Resonating Shockwaves", "res://icons/Resonating_Shockwaves.png"],["alluring_arrangement", "Alluring Arrangement", "res://icons/Alluring_Arrangement.png"],["encore", "Encore", "res://cadence/icon.png"],["leo", "Leo", "res://icons/Leo.png"],["sagittarius", "Sagittarius", "res://icons/Sagittarius.png"],["lost_embers", "Lost Embers", "res://icons/LostEmbers.png"],["scorched_earth", "Scorched Earth", "res://icons/ScorchedEarth.png"],["incendiary_shrapnel", "Incendiary Shrapnel", "res://icons/IncendiaryShrapnel.png"],["magic_missile", "Magic Missile", "res://icons/MagicMissile.png"],["camouflage", "Camouflage", "res://icons/Camouflage.png"],["ambush", "Ambush", "res://icons/Ambush.png"],["accurate_telefragger", "Accurate Telefragger", "res://icons/AccurateTelefragger.png"]], "greater":[["hunger", "Hunger", "res://mart/voidbound/Hunger.png"],["dimensional_beams", "Blueprint: Dimensional Beams", "res://scrapmaw/DimensionalBeams.png"],["water_planet", "Water Planet", "res://mart/water/blue.png"],["ouroboros", "Ouroboros", "res://husk/Ouroboros.png"],["joined_symphony", "Joined Symphony", "res://cadence/JoinedSymphony.png"],["hollow_tiles", "Hollow Tiles", "res://icbm/HollowTiles.png"],["destroyer", "Destroyer", "res://icons/Destroyer.png"],["tantrum", "Tantrum", "res://icons/Tantrum.png"],["one_less_choice", "One Less Choice", "res://icons/One_Less_Choice.png"],["mass_infection", "Mass Infection", "res://icons/MassInfection.png"],["oblivion", "Oblivion", "res://oblivion/icon.png"],["malfunction", "Malfunction", "res://operator/voidbound/Malfunction_Icon.png"],["void_implosions", "Void Implosions", "res://icons/Void_Implosions.png"],["trap_card", "Trap Card", "res://icons/Trap_Card.png"],["mania", "Mania", "res://icons/Mania.png"]]}
const CATEGORIES := ["Enemies", "Curses", "Greater Curses", "Delusions", "Upgrades", "Events"]
const KEYS := ["enemy", "curse", "greater", "delusion", "upgrade", "event"]
const COLS := 6
const ROWS := 4
const PAGE := COLS * ROWS
var circle_mask := ShaderMaterial.new()
var game: Node
var category := -1
var cursor := 0
var stick_latch := 0
var pending_y := 0
var rows: Array[Dictionary] = []
var cells: Array[Panel] = []
var images: Array[TextureRect] = []
var fallbacks: Array[Label] = []
var counts: Array[Label] = []
var title_label: Label
var detail_label: Label
var help_label: Label
var backdrop_text: Label
var backdrop: MeshInstance3D
var overlay: MeshInstance3D
var surface: SubViewport
var primary_surface: SubViewport
var saved_modulate := Color.WHITE
var saved_outline := Color.BLACK
var a_latch := false
var a_hold_started := -1
var a_hold_cursor := -1
var a_hold_fired := false
var b_latch := false
var x_latch := false
var y_latch := false

func setup(owner: Node) -> void:
	game = owner
	circle_mask.shader = preload("res://pylons/circle.gdshader")
	primary_surface = make_viewport(Vector2i(1024, 896))
	var primary_root := Control.new()
	primary_surface.add_child(primary_root)
	primary_root.size = Vector2(1024, 896)
	backdrop_text = make_label(primary_root, Vector2(24, 20), Vector2(976, 856), 42)
	backdrop_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	backdrop_text.add_theme_constant_override("outline_size", 5)
	backdrop_text.add_theme_color_override("font_outline_color", Color.BLACK)
	backdrop = make_quad(primary_surface, Vector2(1.04, 0.91), Vector3(0, 0.03, -1.0))
	var blur := ShaderMaterial.new()
	blur.shader = preload("res://debug_menu_blur.gdshader")
	blur.set_shader_parameter("source_texture", primary_surface.get_texture())
	backdrop.material_override = blur
	surface = make_viewport(Vector2i(1024, 896))
	var root := Control.new()
	surface.add_child(root)
	root.size = Vector2(1024, 896)
	var panel := ColorRect.new()
	panel.color = Color(0.025, 0.018, 0.05, 0.90)
	panel.position = Vector2(12, 12)
	panel.size = Vector2(1000, 872)
	root.add_child(panel)
	title_label = make_label(root, Vector2(30, 20), Vector2(964, 62), 40)
	for i in PAGE:
		var cell := Panel.new()
		cell.position = Vector2(31 + (i % COLS) * 161, 95 + floori(float(i) / COLS) * 155)
		cell.size = Vector2(151, 145)
		root.add_child(cell)
		cells.append(cell)
		var image := TextureRect.new()
		image.position = Vector2(7, 6)
		image.size = Vector2(137, 106)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cell.add_child(image)
		images.append(image)
		var fallback := make_label(cell, Vector2(8, 7), Vector2(135, 100), 20)
		fallback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fallbacks.append(fallback)
		counts.append(make_label(cell, Vector2(4, 111), Vector2(143, 30), 20))
	detail_label = make_label(root, Vector2(30, 720), Vector2(964, 67), 29)
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_label = make_label(root, Vector2(20, 791), Vector2(984, 80), 23)
	help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay = make_quad(surface, Vector2(1.0, 0.875), Vector3(0, 0.03, -0.90))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.albedo_texture = surface.get_texture()
	mat.render_priority = 126
	overlay.material_override = mat
	hide()

func make_viewport(size_px: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size_px
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	return vp

func make_quad(vp: SubViewport, dimensions: Vector2, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = dimensions
	node.mesh = quad
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	add_child(node)
	return node

func make_label(parent: Node, at: Vector2, dimensions: Vector2, font: int) -> Label:
	var label := Label.new()
	label.position = at
	label.size = dimensions
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font)
	parent.add_child(label)
	return label

func active() -> bool:
	return category >= 0

func open_group(index: int) -> void:
	a_hold_started = -1
	a_hold_cursor = -1
	a_hold_fired = false
	category = index
	cursor = 0
	pending_y = 0
	stick_latch = 0
	a_latch = game.hands[1].is_button_pressed(&"ax_button")
	b_latch = game.hands[1].is_button_pressed(&"by_button")
	x_latch = game.hands[0].is_button_pressed(&"ax_button")
	y_latch = game.hands[0].is_button_pressed(&"by_button")
	rows = get_catalog(KEYS[index])
	saved_modulate = game.menu_panel.modulate
	saved_outline = game.menu_panel.outline_modulate
	backdrop_text.text = game.menu_panel.text
	game.menu_panel.modulate.a = 0.0
	game.menu_panel.outline_modulate.a = 0.0
	primary_surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	show()
	refresh()

func close_group(commit := true) -> void:
	if not active():
		return
	if commit:
		commit_batch()
	else:
		pending_y = 0
	category = -1
	game.menu_panel.modulate = saved_modulate
	game.menu_panel.outline_modulate = saved_outline
	hide()
	surface.render_target_update_mode = SubViewport.UPDATE_DISABLED
	primary_surface.render_target_update_mode = SubViewport.UPDATE_DISABLED

func get_catalog(key: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if CATALOG.has(key):
		for row in CATALOG[key]:
			result.append({"id": StringName(row[0]), "title": row[1], "icon": load(row[2]) if not row[2].is_empty() and ResourceLoader.exists(row[2]) else null})
	elif key == "delusion":
		for id in game.DELUSIONS:
			var info: Array = game.DELUSIONS[id]
			result.append({"id": id, "title": info[0], "icon": info[2]})
	elif key == "upgrade":
		for table in [game.TRAVERSAL_UPGRADES, game.STACKED_UPGRADES, game.BOOSTER_UPGRADES, game.MOVEMENT_UPGRADES]:
			for id in table:
				var info: Dictionary = table[id]
				result.append({"id": id, "title": info.title, "icon": info.get("icon")})
		for info in [[&"paycheck", "Paycheck", null], [&"business", "Business License", null], [&"gift_magnet", "Gih Magnet", null], [&"shield", "Shield", null], [&"barrier", "Subspacial Barrier", preload("res://icons/Subspacial_Barrier.png")], [&"medal", "Medal", game.MEDAL_ICON], [&"fanny_pack", "Fanny Pack", preload("res://icons/Fanny_Pack.png")]]:
			result.append({"id": info[0], "title": info[1], "icon": info[2]})
	return result.filter(func(row): return game.MODPACKS.allows(row.id, game.selected_modpacks if game.run_start_pending else game.active_modpacks))

func step(stick: Vector2, a: bool, b: bool, x: bool, y: bool) -> void:
	if not active():
		return
	var ae := a and not a_latch
	var ar := not a and a_latch
	var be := b and not b_latch
	var xe := x and not x_latch
	var ye := y and not y_latch
	a_latch = a
	b_latch = b
	x_latch = x
	y_latch = y
	if be:
		close_group()
		return
	var axis := 0
	if absf(stick.x) > absf(stick.y) and absf(stick.x) >= 0.55:
		axis = 1 if stick.x > 0.0 else -1
	elif absf(stick.y) >= 0.55:
		axis = -COLS if stick.y > 0.0 else COLS
	if axis != stick_latch and axis != 0 and not rows.is_empty():
		var next := clampi(cursor + axis, 0, rows.size() - 1)
		if next != cursor:
			commit_batch()
			cursor = next
	stick_latch = axis
	if rows.is_empty():
		return
	var id: StringName = rows[cursor].id
	if ae:
		commit_batch()
		a_hold_started = Time.get_ticks_msec()
		a_hold_cursor = cursor
		a_hold_fired = false
	if a_hold_cursor != cursor:
		a_hold_started = -1
	if a and a_hold_started >= 0 and not a_hold_fired and Time.get_ticks_msec() - a_hold_started >= 1000:
		game.debug_queue_edit(StringName(KEYS[category]), id, 1, true)
		a_hold_fired = true
	if ar:
		if a_hold_started >= 0 and not a_hold_fired:
			game.debug_queue_edit(StringName(KEYS[category]), id, 1)
		a_hold_started = -1
	if xe:
		commit_batch()
		game.debug_queue_edit(StringName(KEYS[category]), id, -1)
	if ye and category in [0, 1]:
		pending_y += 1
	refresh()

func commit_batch() -> void:
	if pending_y > 0 and not rows.is_empty():
		if category == 0:
			game.debug_add_temporary_enemy(rows[cursor].id, pending_y)
		elif category == 1:
			game.debug_add_temporary_curse(rows[cursor].id, pending_y)
	pending_y = 0

func refresh() -> void:
	if not active():
		return
	var page := floori(float(cursor) / PAGE)
	var pages := maxi(1, ceili(float(rows.size()) / PAGE))
	title_label.text = "%s  ·  %d/%d" % [CATEGORIES[category], page + 1, pages]
	for i in PAGE:
		var index := page * PAGE + i
		var cell := cells[i]
		cell.visible = index < rows.size()
		if not cell.visible:
			continue
		var row := rows[index]
		var selected := index == cursor
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#47335c") if selected else Color("#171222")
		style.border_color = Color("#f5ccff") if selected else Color("#5f506f")
		style.set_border_width_all(4 if selected else 1)
		style.set_corner_radius_all(8)
		cell.add_theme_stylebox_override("panel", style)
		images[i].material = circle_mask if row.id == &"pylons" else null
		images[i].texture = row.icon
		images[i].visible = row.icon != null
		fallbacks[i].visible = row.icon == null
		fallbacks[i].text = row.title
		var owned: int = game.debug_display_count(StringName(KEYS[category]), row.id)
		var temp: int = game.debug_temporary_count(row.id) if category == 0 else (game.debug_temporary_curse_count(row.id) if category == 1 else 0)
		counts[i].text = "×%d%s" % [owned, "  T×%d" % temp if temp > 0 else ""]
		if KEYS[category] == "event":
			counts[i].text = "Queued" if owned else "Off"
	if not rows.is_empty():
		detail_label.text = rows[cursor].title
		if pending_y > 0:
			detail_label.text += "  ·  1 temporary %s for %d level(s)" % ["enemy" if category == 0 else "curse", pending_y]
	help_label.text = "A +1 / hold 1s force   X −1   B Back\n" + ("Y +1 level to current temporary batch · Move to commit" if category in [0, 1] else "Permanent edits apply when the next level generates")
	surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	if KEYS[category] == "event":
		help_label.text = "A Queue   X Cancel   B Back\nTriggers once, 5 seconds into the next level."
		if rows[cursor].id == &"pylons":
			var skip: bool = game.level_number + int(game.in_level) < game.PYLON_MIN_LEVEL
			help_label.text = "A Queue   X Cancel   B Back\n" + ("Skips to level 8. " if skip else "") + "Pylons spawn at collapse."

