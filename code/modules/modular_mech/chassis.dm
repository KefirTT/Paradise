/obj/structure/modular_mech
	name = "industrial modular mech chassis"
	desc = "Корпус модульного меха. Перетащите его на обслуживающие леса для сборки или перетащите себя на открытый люк для посадки."
	icon = 'icons/obj/mecha/mech_parts.dmi'
	icon_state = "loader_body_open"
	base_pixel_x = -8
	pixel_x = -8
	density = TRUE
	layer = ABOVE_MOB_LAYER
	var/series = "loader"
	var/series_label = "промышленный"
	var/accepts_head = TRUE
	var/rod_slots = 2
	var/rail_slots = 2
	var/list/rails = list()
	var/hatch_open = TRUE
	var/fallen = FALSE
	var/strafe = FALSE
	var/magnets_enabled = FALSE
	var/plate_integrity = 120
	var/list/boards = list()
	var/list/rods = list()
	var/mob/living/carbon/human/pilot
	var/datum/action/innate/modular_mech_console/console_action
	var/list/controllers = list()
	COOLDOWN_DECLARE(next_step)

/obj/structure/modular_mech/light
	name = "light modular mech chassis"
	series = "light"
	icon_state = "light_body_open"
	series_label = "лёгкий"
	rod_slots = 1
	rail_slots = 1
	plate_integrity = 85

/obj/structure/modular_mech/combat
	name = "combat modular mech chassis"
	series = "combat"
	icon_state = "combat_body_open"
	series_label = "боевой"
	plate_integrity = 170

/obj/structure/modular_mech/heavy
	name = "heavy modular mech chassis"
	series = "heavy"
	icon_state = "heavy_body_open"
	series_label = "тяжёлый"
	rod_slots = 3
	rail_slots = 3
	plate_integrity = 240

/obj/structure/modular_mech/pod
	name = "domed modular mech chassis"
	series = "pod"
	icon_state = "pod_body_open"
	series_label = "купольный"
	accepts_head = FALSE
	rail_slots = 1
	plate_integrity = 210

/obj/structure/modular_mech/get_ru_names()
	var/label = " ([series_label])"
	return alist(NOMINATIVE = "корпус меха[label]", GENITIVE = "корпуса меха[label]", DATIVE = "корпусу меха[label]", ACCUSATIVE = "корпус меха[label]", INSTRUMENTAL = "корпусом меха[label]", PREPOSITIONAL = "корпусе меха[label]")

/obj/structure/modular_mech/Initialize(mapload)
	. = ..()
	rails.len = rail_slots
	check_support()
	update_icon()

/obj/structure/modular_mech/Destroy()
	if(pilot && get_turf(src))
		pilot.forceMove(get_turf(src))
	QDEL_NULL(console_action)
	QDEL_LIST(controllers)
	boards.Cut()
	rods.Cut()
	rails.Cut()
	return ..()

/obj/structure/modular_mech/proc/installed_part(slot)
	RETURN_TYPE(/obj/item/modular_mech_part)
	for(var/obj/item/modular_mech_part/part in contents)
		if(part.mount_stage != MECH_PART_STAGED && part.mount_slot == slot)
			return part

/obj/structure/modular_mech/update_icon_state()
	icon_state = "[series]_body[hatch_open ? "_open" : ""]"

/obj/structure/modular_mech/update_overlays()
	. = ..()
	if(pilot && hatch_open)
		var/mutable_appearance/occupant = new(pilot.appearance)
		occupant.appearance_flags = KEEP_TOGETHER
		occupant.layer = FLOAT_LAYER
		occupant.plane = FLOAT_PLANE
		occupant.dir = dir
		var/seat_height = series == "pod" ? 3 : 1
		occupant.pixel_x = 0
		occupant.pixel_y = 0
		occupant.transform = matrix().Translate(8, seat_height)
		occupant.filters = filter(type = "alpha", icon = icon(icon, "[series]_body_pilot_mask_open", dir), y = 8 - seat_height)
		. += occupant
	if(hatch_open || (series in list("loader", "light", "pod")))
		. += mutable_appearance(icon, "[series]_body_overlay[hatch_open ? "_open" : ""]")
	var/obj/item/modular_mech_part/head = installed_part(BODY_ZONE_HEAD)
	if(head)
		. += mutable_appearance(icon, "[head.icon_state][hatch_open ? "_open" : ""]")
	for(var/slot in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM))
		var/obj/item/modular_mech_part/part = installed_part(slot)
		if(part)
			. += part.mounted_image()

/obj/structure/modular_mech/proc/has_support()
	var/obj/item/modular_mech_part/left = installed_part(BODY_ZONE_L_LEG)
	var/obj/item/modular_mech_part/right = installed_part(BODY_ZONE_R_LEG)
	if(!left || !right || left.series != right.series)
		return FALSE
	if(left.series in list("heavy", "tracks"))
		return TRUE
	if(left.series == "combat" && left.is_connected() && right.is_connected())
		return TRUE
	return left.is_operational() && right.is_operational() && boards[/obj/item/modular_mech_board] && available_charge()

/obj/structure/modular_mech/proc/check_support()
	if(isturf(loc) && !fallen && !has_support())
		fallen = TRUE
		transform = matrix().Turn(90)

/obj/structure/modular_mech/relaymove(mob/user, direction)
	if(user != pilot || pilot.incapacitated || fallen || !isturf(loc) || !COOLDOWN_FINISHED(src, next_step) || !boards[/obj/item/modular_mech_board/drive])
		return FALSE
	var/obj/item/modular_mech_part/left = installed_part(BODY_ZONE_L_LEG)
	var/obj/item/modular_mech_part/right = installed_part(BODY_ZONE_R_LEG)
	if(!left || !right || !has_support())
		check_support()
		return FALSE
	var/disabled = (!left.is_operational()) + (!right.is_operational())
	if(disabled >= 2 || (disabled && left.series == "tracks") || !(direction in GLOB.cardinal))
		return FALSE
	if(!draw_power(1))
		check_support()
		return FALSE
	if(!strafe && dir != direction)
		setDir(direction)
		if(left.turn_delay)
			COOLDOWN_START(src, next_step, left.turn_delay)
			return TRUE
	var/delay = left.step_delay
	if(left.series == "spiderlegs")
		delay += round(8 * (1 - min(left.get_integrity() / left.max_integrity, right.get_integrity() / right.max_integrity)))
	else if(disabled)
		delay *= 4
	else if(min(left.get_integrity_percentage(), right.get_integrity_percentage()) <= 0.5)
		delay *= 2
	COOLDOWN_START(src, next_step, delay)
	var/turf/destination = get_step(src, direction)
	if(destination && Process_Spacemove(direction))
		. = Move(destination, direction, DELAY_TO_GLIDE_SIZE(delay), !strafe)
		if(. && (left.series in list("combat", "tracks")) && !GLOB.pacifism_after_gt && !HAS_TRAIT(user, TRAIT_PACIFISM))
			for(var/mob/living/victim in destination)
				if(victim.body_position == LYING_DOWN)
					victim.apply_damage(left.series == "tracks" ? 60 : 20, BRUTE, BODY_ZONE_CHEST)
					add_attack_logs(user, victim, "Ran over with [left.series] mech legs")
	check_support()

/obj/structure/modular_mech/proc/magnets_engaged()
	if(!magnets_enabled || fallen || !istype(loc, /turf/simulated/floor) || !has_support())
		return FALSE
	var/obj/item/modular_mech_part/leg = installed_part(BODY_ZONE_L_LEG)
	return leg?.series == "loader"

/obj/structure/modular_mech/Process_Spacemove(movement_dir = NONE, continuous_move = FALSE)
	return ..() || magnets_engaged() || (!continuous_move && movement_dir && get_spacemove_backup(movement_dir, continuous_move))

/obj/structure/modular_mech/air_push(direction, strength)
	if(!magnets_engaged())
		return ..()

/obj/structure/modular_mech/proc/kick_obstacle(mob/living/user)
	var/obj/item/modular_mech_part/leg = installed_part(BODY_ZONE_L_LEG)
	if(user != pilot || fallen || !(leg?.series in list("loader", "combat")) || !can_rise() || !COOLDOWN_FINISHED(src, next_step))
		return FALSE
	var/turf/front = get_step(src, dir)
	var/turf/simulated/wall/wall = front
	var/obj/machinery/door/door = locate() in front
	if(!(istype(wall) || door?.density) || !draw_power(2))
		return FALSE
	COOLDOWN_START(src, next_step, 2 SECONDS)
	if(istype(wall))
		wall.take_damage(35)
	else
		door.take_damage(80, BRUTE, MELEE)
	playsound(src, 'sound/weapons/smash.ogg', 65, TRUE)
	return TRUE

/obj/structure/modular_mech/setDir(newdir)
	. = ..()
	if(pilot)
		pilot.setDir(dir)
		update_icon(UPDATE_OVERLAYS)

/obj/structure/modular_mech/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == pilot)
		release_pilot()
	else if(istype(gone, /obj/item/modular_mech_part))
		var/obj/item/modular_mech_part/part = gone
		part.mount_stage = MECH_PART_STAGED
	else if(boards[gone.type] == gone)
		boards -= gone.type
	else if(gone in rods)
		rods -= gone
	else if(gone in rails)
		rails[rails.Find(gone)] = null
	if(!QDELETED(src))
		check_support()
		update_icon(UPDATE_OVERLAYS)

/obj/structure/modular_mech/AllowDrop()
	return TRUE

/obj/structure/modular_mech/allow_click()
	return hatch_open

/obj/structure/modular_mech/IsContainedAtomAccessible(atom/contained, atom/movable/user)
	return user == pilot && contained.loc == src && is_loose_cargo(contained)

/obj/structure/modular_mech/proc/is_loose_cargo(atom/item)
	if(!isitem(item) || (item in controllers) || (item in rods) || (item in rails) || boards[item.type] == item)
		return FALSE
	if(istype(item, /obj/item/modular_mech_part))
		var/obj/item/modular_mech_part/part = item
		return part.mount_stage == MECH_PART_STAGED
	return TRUE
