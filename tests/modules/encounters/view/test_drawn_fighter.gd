extends GutTest
## Los que pelean dibujados: el pie que apoya no se mueve, sea quien sea.

const SCENES: Array[String] = ["res://modules/encounters/view/explorer_drawn.tscn", "res://modules/encounters/view/jaguar_drawn.tscn", "res://modules/encounters/view/puma_drawn.tscn", "res://modules/encounters/view/tender_drawn.tscn", "res://modules/encounters/view/ocelot_drawn.tscn", "res://modules/encounters/view/taken_drawn.tscn", "res://modules/encounters/view/guardian_drawn.tscn"]

# Los de la ruina pelean con personas: por encima de un gato agazapado les pasa el brazo
const DWELLERS: Array[String] = ["res://modules/encounters/view/taken_drawn.tscn", "res://modules/encounters/view/guardian_drawn.tscn"]
const BEASTS: Array[String] = ["res://modules/encounters/view/jaguar_drawn.tscn", "res://modules/encounters/view/puma_drawn.tscn", "res://modules/encounters/view/ocelot_drawn.tscn"]

const ROOM := Vector2(170, 50)   # del medio del círculo a donde todavía entra parado
const HALF_SECTOR := 37.0   # grados en pantalla: lo más que hay entre una dirección dibujada y la mitad hacia la que sigue


func test_it_only_moves_forward_in_the_air() -> void:
	var sheet := ActionSheet.new()
	sheet.phases = [ActionSheet.Phase.WINDUP, ActionSheet.Phase.PUSH, ActionSheet.Phase.AIR, ActionSheet.Phase.AIR, ActionSheet.Phase.IMPACT]
	assert_eq(range(5).map(sheet.way_done), [0.0, 0.0, 0.5, 1.0, 1.0])


func test_every_sheet_has_a_phase_for_each_picture() -> void:
	var folder := "res://modules/encounters/view/sheets/"
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".tres"):
			continue
		var sheet: ActionSheet = load(folder + file)
		assert_between(sheet.phases.size(), (sheet.rows - 1) * sheet.columns + 1, sheet.rows * sheet.columns, file)
		assert_lt(sheet.hit, sheet.phases.size(), file)
		assert_eq(sheet.texture.get_width() % sheet.columns, 0, file)


func test_an_attack_never_slides_and_reaches_the_other() -> void:
	for attacker in SCENES:
		for apart: float in [380.0, 540.0, 900.0]:
			var fighter := _add(attacker, Vector2.ZERO)
			var side := signf((fighter.get_node("Drawing") as Node2D).scale.x)
			fighter.rival = _add(SCENES[0], Vector2(apart * side, 80 * side))
			fighter.act(fighter.clips.keys().filter(func(id: StringName) -> bool: return fighter.clips[id].sheet.hit >= 0 and fighter.clips[id].end() > fighter.clips[id].sheet.hit)[0])
			var before := fighter._place
			var farthest := 0.0
			for i in 900:
				if not fighter._is_busy:
					break
				var frame := fighter._frame
				var clip := fighter._clip
				var ran := fighter._is_running or fighter._is_going_back
				await get_tree().process_frame
				var is_same_clip := not ran and not fighter._is_running and not fighter._is_going_back and fighter._clip == clip
				if is_same_clip and (fighter._frame == frame or ActionSheet.Phase.AIR not in clip.sheet.phases.slice(frame, fighter._frame + 1)):
					assert_almost_eq(fighter._place, before, Vector2.ONE * 0.01, "%s, cuadro %d" % [attacker, frame])
				before = fighter._place
				farthest = maxf(farthest, fighter._place.x * side)
			assert_false(fighter._is_busy, "termina")
			assert_eq(fighter._place, Vector2.ZERO, "vuelve a su lugar")
			assert_gt(farthest, apart - 330, "se le acercó")


## Quien no trae su propia vuelta gira y vuelve caminando para donde mira: nunca de espaldas ni de costado
func test_without_a_way_back_it_walks_home_facing_where_it_goes() -> void:
	var fighter := _add("res://modules/encounters/view/taken_drawn.tscn", Vector2.ZERO)
	var side := signf((fighter.get_node("Drawing") as Node2D).scale.x)
	fighter.rival = _add(SCENES[0], Vector2(540 * side, 80 * side))
	fighter.act(&"claw")
	var walked := 0
	for i in 900:
		var before := fighter._place
		await get_tree().process_frame
		if fighter._is_going_back and fighter._place != before:
			walked += 1
			var way := IsoProjection.to_world((fighter._place - before) * Vector2(fighter._forward(), 1))
			assert_eq(fighter._row, fighter.runs.row_toward(way, fighter._row), "mira hacia donde camina")
		if not fighter._is_busy:
			break
	assert_gt(walked, 20)
	assert_eq(fighter._place, Vector2.ZERO)


## En el cuadro del golpe, lo que pega está encima del cuerpo del otro y a la misma altura del piso: para todos los pares, de los
## dos lados y como sea que esté esperando el otro. Se mide en los dibujos, no en las fichas.
func test_every_blow_lands_on_the_other() -> void:
	for attacker in SCENES:
		for target in SCENES:
			if attacker in DWELLERS and target in BEASTS:
				continue
			for side: float in [-1.0, 1.0]:
				var one := _add(attacker, Vector2.ZERO)
				var other := _add(target, Vector2(480 * side, 40))
				_look(one, side)
				_look(other, -side)
				one.rival = other
				for pose: StringName in [&"idle", &"leap_ready", &"claw_ready", &"hurt", &"scared", &"guarding_cover"]:
					if not other.clips.has(pose):
						continue
					other._begin(other.clips[pose])
					other._frame = other.clips[pose].end()
					var clip := one._clip_of(&"leap" if one.clips.has(&"leap") else &"strike")
					one._place = Vector2.ZERO
					one._is_busy = true
					one._begin(clip)
					one._frame = clip.sheet.hit
					one._frame_left = 1
					one._advance(0)
					assert_gt(_touches(one, other), 0, "%s a %s (%s)" % [attacker.get_file(), target.get_file(), pose])
					assert_almost_eq(one._place.y * one.scale.y, 40.0, 0.5, "a la misma profundidad")
				one.free()
				other.free()


func _look(fighter: DrawnFighter, side: float) -> void:
	if fighter._forward() * signf(fighter.scale.x) != side:
		fighter.scale.x = -fighter.scale.x


# Cuántos puntos de lo que pega caen encima del dibujo del otro
func _touches(one: DrawnFighter, other: DrawnFighter) -> int:
	var sheet := one._clip.sheet
	var body := _picture_of(other._clip.sheet)
	var cell := Vector2i(body.get_width() / other._clip.sheet.columns, body.get_height() / other._clip.sheet.rows)
	var corner := Vector2i(other._frame % other._clip.sheet.columns, other._frame / other._clip.sheet.columns) * cell
	var facing := one._forward() * signf(one.scale.x)
	var found := 0
	for x in range(int(sheet.reach) - 11, int(sheet.reach) + 1):
		for y in range(int(sheet.strikes_from), int(sheet.strikes_to), 3):
			var at := one.position + Vector2(one._place.x * one.scale.x + x * facing * absf(one.scale.x), 40 - y * one.scale.y)
			var there := (at - other.position) / Vector2(-facing * absf(other.scale.x), other.scale.y) + other._clip.sheet.foot
			if Rect2(Vector2.ZERO, cell).has_point(there) and body.get_pixelv(corner + Vector2i(there)).a > 0.3:
				found += 1
	return found


static var _pictures: Dictionary[ActionSheet, Image] = {}

func _picture_of(sheet: ActionSheet) -> Image:
	if not _pictures.has(sheet):
		_pictures[sheet] = Image.load_from_file(ProjectSettings.globalize_path(sheet.texture.resource_path))
	return _pictures[sheet]


# "thrust_spear" es "thrust" con la lanza en la mano
func _act(fighter: DrawnFighter, clip: StringName) -> void:
	var parts := clip.split("_")
	if not fighter._player.has_animation(clip) and parts.size() == 2:
		fighter.holding = parts[1]
	fighter.act(clip if fighter.holding == &"" else StringName(parts[0]))


func test_nobody_moves_where_the_picture_does_not_walk() -> void:
	for scene in SCENES:
		var fighter := _add(scene, Vector2.ZERO)
		var side := signf((fighter.get_node("Drawing") as Node2D).scale.x)
		fighter.rival = _add(SCENES[0], Vector2(700 * side, 80 * side))
		for animation: StringName in fighter.clips:
			if not fighter.clips[animation].moves():
				continue
			_act(fighter, animation)
			await _watch(fighter, func() -> bool: return not fighter._is_busy, "%s: %s" % [scene, animation])
			await fighter.settle()
			fighter.holding = &""
		if fighter.clips.values().any(func(clip: FighterClip) -> bool: return clip.circles):
			await fighter.take_pose(&"circle_ready")
			fighter._lurks_for = 0
			await get_tree().process_frame
			await _watch(fighter, func() -> bool:
				assert_lt((fighter._place / ROOM).length(), 1.0, "no sale de su círculo")
				return fighter._walked == 0 and fighter._row == DrawnFighter.FORWARD, "%s rodea" % scene)
			await wait_seconds(3)
			assert_false(fighter._is_circling, "una sola vuelta, y espera")
			assert_almost_eq(fighter._place, Vector2.ZERO, Vector2.ONE * 0.5, "vuelve a su lugar")


func test_who_circles_is_hit_where_it_stands() -> void:
	for scene: String in ["res://modules/encounters/view/jaguar_drawn.tscn", "res://modules/encounters/view/puma_drawn.tscn"]:
		var fighter := _add(scene, Vector2.ZERO)
		var side := signf((fighter.get_node("Drawing") as Node2D).scale.x)
		await fighter.take_pose(&"circle_ready")
		fighter._lurks_for = 0
		await wait_until(func() -> bool: return fighter._walked > 0.6, 6)
		assert_gt(absf(fighter._place.x), 15.0, "se corrió")

		var stands := fighter.hold_still()
		await fighter.act(&"hurt")
		await fighter.settle()
		assert_almost_eq(fighter.position + fighter._place * fighter.scale, stands, Vector2.ONE * 0.01, "el golpe no lo cambia de lugar")

		fighter.rival = _add(SCENES[0], Vector2(500 * side, 0))
		await fighter.act(&"circle")
		assert_almost_eq(fighter._place.y, 0.0, 0.5, "le llega desde ahí")
		await fighter.settle()
		assert_eq(fighter._place, Vector2.ZERO, "vuelve a su lugar")


## Mira cada cuadro hasta que termina: para dónde se movió y para dónde camina lo que se ve.
func _watch(fighter: DrawnFighter, is_over: Callable, what: String) -> void:
	var side := signf((fighter.get_node("Drawing") as Node2D).scale.x)
	var before := fighter._place
	var worst := 0.0
	for i in 900:
		if is_over.call():
			break
		await get_tree().process_frame
		var moved := (fighter._place - before) * Vector2(side, 1)
		before = fighter._place
		if moved.length() < 0.01:
			continue
		var drawn := Vector2(signf(fighter._clip.sheet.distance), 0)
		for sheet: WalkSheet in [fighter.runs, fighter.walks]:
			if sheet != null and fighter._picture.texture == sheet.texture:
				drawn = IsoProjection.to_screen(Vector2.from_angle(PI / 4 - fighter._picture.frame / (WalkSheet.STEPS + 1) * PI / 4))
		worst = maxf(worst, absf(rad_to_deg(drawn.angle_to(moved))))
	assert_lt(worst, HALF_SECTOR, what)


func test_an_action_without_a_picture_still_ends() -> void:
	for scene in SCENES:
		var fighter := _add(scene, Vector2.ZERO)
		var player: AnimationPlayer = fighter.get_node("Animations")
		for animation in player.get_animation_list():
			if animation != "RESET" and animation not in ["fall", "run_away"]:
				fighter.act(StringName(animation))
				await wait_until(func() -> bool: return not fighter._is_busy and player.current_animation != animation, 6)
				assert_false(fighter._is_busy, "%s: %s" % [scene, animation])


func test_the_last_blow_puts_it_down_and_it_stays_there() -> void:
	for scene in SCENES:
		var fighter := _add(scene, Vector2.ZERO)
		await fighter.act_last()
		var lying := fighter._frame
		await fighter.leave(&"fall")
		await fighter.take_pose(&"idle")
		fighter.act(&"hurt")
		await wait_process_frames(30)
		assert_eq(fighter._clip, fighter.clips[&"fall"], scene)
		assert_eq(fighter._frame, lying, scene)


func test_who_covers_stays_covered() -> void:
	var fighter := _add(SCENES[0], Vector2.ZERO)
	fighter.act(&"guard")
	await wait_until(func() -> bool: return not fighter._is_busy, 5)
	await wait_process_frames(20)
	assert_eq(fighter._clip, fighter.clips[&"guard"])
	fighter.take_pose(&"idle")
	await wait_process_frames(3)
	assert_eq(fighter._clip, fighter.clips[&"idle"])


func test_each_card_is_seen_with_its_own_object() -> void:
	var fighter := _add("res://modules/encounters/view/explorer_drawn.tscn", Vector2.ZERO)
	fighter.holding = &"shield"
	fighter.act(&"guard")
	assert_eq(fighter._clip, fighter.clips[&"guard_shield"])
	assert_eq(fighter._clip_of(&"guarding"), fighter.clips[&"guarding_shield"])
	fighter.holding = &"mud"
	assert_eq(fighter._clip_of(&"shoot"), fighter.clips[&"shoot_mud"])
	assert_eq(fighter._clip_of(&"guarding"), fighter.clips[&"guarding_shield"], "sigue cubierto después de jugar otra")


func test_the_rival_shies_away_from_each_feint() -> void:
	var one := _add("res://modules/encounters/view/explorer_drawn.tscn", Vector2.ZERO)
	var other := _add(SCENES[1], Vector2(500, 0))
	one.rival = other
	one.clips[&"scare"] = one.clips[&"scare"].duplicate()
	one.clips[&"scare"].sheet = one.clips[&"scare"].sheet.duplicate()
	one.clips[&"scare"].sheet.feints = [3]
	one.act(&"scare")
	assert_true(other.is_still())
	await wait_until(func() -> bool: return not other.is_still(), 1)
	assert_eq(other._clip, other.clips[&"hurt"])


func test_whoever_is_awaited_still_arrives() -> void:
	var fighter := _add(SCENES[1], Vector2.ZERO)
	assert_eq(fighter._clip_of(&"leap_countered"), fighter.clips[&"hurt"], "le ganaron de mano")
	fighter.is_awaited = true
	assert_eq(fighter._clip_of(&"leap_countered"), fighter.clips[&"leap"], "llega hasta el que lo espera")


func test_it_measures_the_same_in_every_sheet() -> void:
	for scene in SCENES:
		var fighter := _add(scene, Vector2.ZERO)
		var still := _height_of(fighter.clips[&"idle"].sheet)
		for clip: FighterClip in fighter.clips.values():
			assert_almost_eq(_height_of(clip.sheet) / still, 1.0, 0.05, "%s: %s" % [scene, clip.sheet.resource_path])


# De pie: todas empiezan o terminan así
func _height_of(sheet: ActionSheet) -> float:
	var picture := sheet.texture.get_image()
	if picture.is_compressed():
		picture.decompress()
	var size := Vector2i(picture.get_width() / sheet.columns, picture.get_height() / sheet.rows)
	var tallest := 0
	for frame: int in [0, sheet.phases.size() - 1]:
		var corner := Vector2i(frame % sheet.columns, frame / sheet.columns) * size
		tallest = maxi(tallest, picture.get_region(Rect2i(corner, size)).get_used_rect().size.y)
	return tallest


func _add(scene: String, place: Vector2) -> DrawnFighter:
	var fighter: DrawnFighter = (load(scene) as PackedScene).instantiate()
	fighter.position = place
	add_child_autofree(fighter)
	return fighter
