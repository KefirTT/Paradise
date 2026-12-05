/obj/structure/modular_mech
	name = "industrial modular mech chassis"
	desc = "Корпус модульного меха. Перетащите его на обслуживающие леса для сборки или перетащите себя на открытый люк для посадки."
	icon = 'icons/obj/mecha/mech_parts.dmi'
	icon_state = "loader_body_open"
	base_pixel_x = -8
	pixel_x = -8
	density = TRUE
	anchored = FALSE
	move_resist = MOVE_FORCE_EXTREMELY_STRONG
	move_force = MOVE_FORCE_VERY_STRONG
	set_dir_on_move = FALSE
	layer = ABOVE_MOB_LAYER
	var/series = "loader"
	var/series_label = "промышленный"
	/// A failed frame permanently disconnects the electrical bus. The cabin remains accessible.
	var/frame_destroyed = FALSE
	var/accepts_head = TRUE
	var/rod_slots = 2
	var/rail_slots = 2
	var/list/rails = list()
	var/hatch_open = TRUE
	var/fallen = FALSE
	var/hatch_moving = FALSE
	var/driving = FALSE
	var/alternate_footstep = FALSE
	var/turf/cursor_target
	var/open_blind_angle = 90
	var/closed_blind_angle = 240
	var/previous_blind_angle
	var/previous_black_fov
	var/obj/item/clothing/head/mech_visor/visor
	var/magnets_enabled = FALSE
	var/bay_type = /atom/movable/mech_module_bay/torso
	var/atom/movable/mech_module_bay/module_bay
	var/list/boards = list()
	var/neural_powered = FALSE
	var/drive_enabled = TRUE
	var/manipulators_enabled = TRUE
	var/list/rods = list()
	var/mob/living/carbon/human/pilot
	/// The live mob sits between the chassis sprite and the outer armor.
	var/atom/movable/mech_seat_view/seat_view
	var/atom/movable/mech_shell_view/shell_view
	var/pilot_vis_flags
	var/list/pilot_actions = list()
	var/list/controllers = list()
	COOLDOWN_DECLARE(next_step)

/obj/structure/modular_mech/light
	name = "light modular mech chassis"
	closed_blind_angle = 200
	series = "light"
	icon_state = "light_body_open"
	series_label = "лёгкий"
	rod_slots = 1
	rail_slots = 1
	bay_type = /atom/movable/mech_module_bay/torso/light

/obj/structure/modular_mech/combat
	name = "combat modular mech chassis"
	closed_blind_angle = 270
	series = "combat"
	icon_state = "combat_body_open"
	series_label = "боевой"
	bay_type = /atom/movable/mech_module_bay/torso/combat

/obj/structure/modular_mech/heavy
	name = "heavy modular mech chassis"
	closed_blind_angle = 270
	series = "heavy"
	icon_state = "heavy_body_open"
	series_label = "тяжёлый"
	rod_slots = 3
	rail_slots = 3
	bay_type = /atom/movable/mech_module_bay/torso/heavy

/obj/structure/modular_mech/pod
	name = "domed modular mech chassis"
	closed_blind_angle = 210
	series = "pod"
	icon_state = "pod_body_open"
	series_label = "купольный"
	accepts_head = FALSE
	open_blind_angle = 120
	rail_slots = 1
	bay_type = /atom/movable/mech_module_bay/torso/pod

/obj/structure/modular_mech/get_ru_names()
	var/label = " ([series_label])"
	return alist(NOMINATIVE = "корпус меха[label]", GENITIVE = "корпуса меха[label]", DATIVE = "корпусу меха[label]", ACCUSATIVE = "корпус меха[label]", INSTRUMENTAL = "корпусом меха[label]", PREPOSITIONAL = "корпусе меха[label]")

/obj/structure/modular_mech/Initialize(mapload)
	. = ..()
	module_bay = new bay_type(src)
	ADD_TRAIT(src, TRAIT_CHUNKYFINGERS, INNATE_TRAIT)
	rails.len = rail_slots
	if(preset_parts)
		fit_preset()
	check_support()
	update_icon()

/obj/structure/modular_mech/Destroy()
	if(pilot)
		if(get_turf(src))
			pilot.forceMove(get_turf(src))
		else
			release_pilot()
	QDEL_NULL(visor)
	QDEL_NULL(module_bay)
	QDEL_LIST(controllers)
	boards.Cut()
	rods.Cut()
	rails.Cut()
	return ..()

/obj/structure/modular_mech/obj_destruction(damage_flag)
	if(frame_destroyed)
		return
	frame_destroyed = TRUE
	visible_message(span_danger("Каркас [declent_ru(GENITIVE)] разрушается. Мех обесточен!"))
	set_neural_power(FALSE)
	drive_enabled = FALSE
	manipulators_enabled = FALSE
	magnets_enabled = FALSE
	SStgui.close_uis(src)
	for(var/obj/item/module as anything in torso_components())
		qdel(module)
	for(var/obj/item/modular_mech_part/part in contents)
		if(!part.mounted)
			continue
		for(var/obj/item/module in part.module_bay)
			qdel(module)
	check_support()
	update_pilot_view()

/obj/structure/modular_mech/repair_damage(amount)
	if(frame_destroyed)
		return 0
	return ..()

/obj/structure/modular_mech/examine_status(mob/user)
	if(frame_destroyed)
		return span_warning("Несущий каркас разрушен. Мех обесточен и ремонту не подлежит.")
	return ..()

/obj/structure/modular_mech/proc/installed_part(slot)
	RETURN_TYPE(/obj/item/modular_mech_part)
	for(var/obj/item/modular_mech_part/part in contents)
		if(part.mounted && part.mount_slot == slot)
			return part

/obj/structure/modular_mech/update_icon_state()
	icon_state = "[series]_body[hatch_open ? "_open" : ""]"

/obj/structure/modular_mech/update_overlays()
	. = ..()
	var/list/outer_parts = list()
	if(hatch_open || (series in list("loader", "light", "pod")))
		outer_parts += mutable_appearance(icon, "[series]_body_overlay[hatch_open ? "_open" : ""]")
	var/obj/item/modular_mech_part/head = installed_part(BODY_ZONE_HEAD)
	if(head)
		outer_parts += mutable_appearance(icon, "[head.icon_state][hatch_open ? "_open" : ""]")
	for(var/slot in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM))
		var/obj/item/modular_mech_part/part = installed_part(slot)
		if(part)
			outer_parts += part.mounted_image()
	if(seat_view && hatch_open && pilot)
		shell_view.overlays = outer_parts
	else
		. += outer_parts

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
	if(grip_arm && !has_gripping_controller())
		pilot?.stop_pulling()
	if(isturf(loc) && !fallen && !has_support() && !held_upright())
		set_fallen(TRUE)

/obj/structure/modular_mech/proc/can_control(mob/user)
	return user && pilot == user && user.loc == src && !user.incapacitated && !(user.pulledby && user.pulledby.grab_state >= GRAB_AGGRESSIVE)

/obj/structure/modular_mech/proc/can_drive(mob/user)
	if(!can_control(user) || fallen || !isturf(loc) || !actuator_enabled(MECH_LOAD_DRIVE) || !neural_ready())
		return FALSE
	if(!has_support())
		check_support()
		return FALSE
	var/obj/item/modular_mech_part/left = installed_part(BODY_ZONE_L_LEG)
	var/obj/item/modular_mech_part/right = installed_part(BODY_ZONE_R_LEG)
	if(left.series == "tracks")
		return left.is_operational() && right.is_operational()
	return left.is_operational() || right.is_operational()

/obj/structure/modular_mech/relaymove(mob/user, direction)
	if(!(direction in GLOB.alldirs) || !COOLDOWN_FINISHED(src, next_step) || !can_drive(user))
		return FALSE
	var/obj/item/modular_mech_part/left = installed_part(BODY_ZONE_L_LEG)
	if(left.series == "tracks" && ISDIAGONALDIR(direction))
		return FALSE
	if(!send_neural_command(1, MECH_LOAD_DRIVE))
		check_support()
		return FALSE
	var/obj/item/modular_mech_part/right = installed_part(BODY_ZONE_R_LEG)
	var/disabled = !left.is_operational() || !right.is_operational()
	var/tracked = left.series == "tracks"
	var/facing = ISDIAGONALDIR(direction) ? EWCOMPONENT(direction) : direction
	var/reversing = tracked && direction == turn(dir, 180)
	var/turned = FALSE
	if(!reversing && (tracked || !HAS_TRAIT(user, TRAIT_FACING_TO_MOUSE)))
		turned = turn_chassis(facing)
		if(facing != dir)
			return FALSE
		if(turned && left.turn_delay)
			play_drive_sound(left)
			COOLDOWN_START(src, next_step, drive_delay_with_load(left.turn_delay))
			return TRUE
	var/delay = left.step_delay
	if(left.series == "spiderlegs")
		delay += round(8 * (1 - min(left.get_integrity() / left.max_integrity, right.get_integrity() / right.max_integrity)))
	else if(disabled)
		delay *= 4
	else if(min(left.get_integrity_percentage(), right.get_integrity_percentage()) <= 0.5)
		delay *= 2
	if(left.series != "spiderlegs" && direction != dir)
		delay *= 3
	delay = drive_delay_with_load(delay)
	COOLDOWN_START(src, next_step, delay)
	var/turf/destination = get_step(src, direction)
	if(destination && Process_Spacemove(direction))
		var/turf/origin = loc
		driving = TRUE
		Move(destination, direction, DELAY_TO_GLIDE_SIZE(delay), FALSE)
		driving = FALSE
		. = loc != origin
		if(. && (left.series in list("combat", "tracks")))
			run_over_prone(user, tracked)
	if(. || turned)
		play_drive_sound(left)
	check_support()

/obj/structure/modular_mech/proc/drive_delay_with_load(delay)
	var/obj/item/modular_mech_board/drive = boards[/obj/item/modular_mech_board/drive]
	delay /= drive.efficiency()
	if(istype(held_target, /obj/structure/modular_mech) || ismecha(held_target))
		return delay * 2
	return delay

/obj/structure/modular_mech/proc/play_drive_sound(obj/item/modular_mech_part/leg)
	var/step_sound
	switch(leg.series)
		if("tracks")
			step_sound = 'sound/mecha/modular/tanktread.ogg'
		if("light", "spiderlegs")
			step_sound = 'sound/mecha/modular/powerloader_step_ss14.ogg'
		else
			step_sound = alternate_footstep ? 'sound/mecha/modular/powerloader_step2.ogg' : 'sound/mecha/modular/powerloader_step.ogg'
			alternate_footstep = !alternate_footstep
	playsound(src, step_sound, 55, FALSE)

/obj/structure/modular_mech/proc/turn_chassis(facing)
	if(!facing || facing == dir)
		return FALSE
	setDir(facing)
	return dir == facing

/mob/living/carbon/human/keybind_face_direction(direction)
	var/obj/structure/modular_mech/body = loc
	if(istype(body) && body.pilot == src)
		body.cursor_target = null
		return body.turn_in_place(src, direction)
	return ..()

/obj/structure/modular_mech/proc/turn_in_place(mob/user, direction)
	if(!(direction in GLOB.alldirs) || !can_drive(user))
		return FALSE
	var/obj/item/modular_mech_part/leg = installed_part(BODY_ZONE_L_LEG)
	if(leg.series == "tracks" && ISDIAGONALDIR(direction))
		return FALSE
	var/facing = ISDIAGONALDIR(direction) ? EWCOMPONENT(direction) : direction
	if(facing == dir || (leg.turn_delay && !COOLDOWN_FINISHED(src, next_step)) || !send_neural_command(1, MECH_LOAD_DRIVE))
		return FALSE
	if(!turn_chassis(facing))
		return FALSE
	play_drive_sound(leg)
	if(leg.turn_delay)
		COOLDOWN_START(src, next_step, drive_delay_with_load(leg.turn_delay))
	return TRUE

/obj/structure/modular_mech/proc/face_cursor(mob/user, atom/target)
	if(user != pilot || !target || is_screen_atom(target))
		return
	cursor_target = get_turf(target)
	turn_to_cursor(user)

/obj/structure/modular_mech/proc/turn_to_cursor(mob/user)
	if(!cursor_target || cursor_target.z != z || !HAS_TRAIT(user, TRAIT_FACING_TO_MOUSE) || !can_drive(user))
		return
	var/obj/item/modular_mech_part/leg = installed_part(BODY_ZONE_L_LEG)
	if(leg.series == "tracks")
		return
	var/facing = facing_direction_to(cursor_target)
	if(!facing || facing == dir)
		return
	if(leg.turn_delay && !COOLDOWN_FINISHED(src, next_step))
		addtimer(CALLBACK(src, PROC_REF(turn_to_cursor), user), COOLDOWN_TIMELEFT(src, next_step), TIMER_UNIQUE)
		return
	turn_in_place(user, facing)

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

/obj/structure/modular_mech/setDir(newdir)
	if(held_target && newdir != dir && !align_grip(newdir))
		return
	. = ..()
	if(pilot)
		pilot.setDir(dir)
		if(held_target && newdir != dir && !align_grip())
			pilot.stop_pulling()
		update_seat_mask()
		check_cockpit_grabs()

/obj/structure/modular_mech/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change)
	. = ..()
	var/datum/component/field_of_view/view = pilot?.GetComponent(/datum/component/field_of_view)
	view?.update_meson_tiles()
	if(held_target && (!has_gripping_controller() || held_target.anchored || held_target.loc != get_step(src, dir)))
		pilot?.stop_pulling()
	else if(isliving(held_target))
		pilot.set_pull_offsets(held_target, pilot.grab_state)
	check_cockpit_grabs()

/obj/structure/modular_mech/Exited(atom/movable/gone, direction)
	. = ..()
	if(istype(gone, /atom/movable/mech_seat_view) || istype(gone, /atom/movable/mech_shell_view))
		return
	if(gone == pilot)
		release_pilot()
	else if(istype(gone, /obj/item/modular_mech_part))
		var/obj/item/modular_mech_part/part = gone
		if(grip_arm == part)
			pilot?.stop_pulling()
		part.mounted = FALSE
		part.wired = FALSE
	else if(is_installed_board(gone))
		var/obj/item/modular_mech_board/board = gone
		boards -= board.board_slot
		if(board.board_slot == /obj/item/modular_mech_board)
			for(var/obj/item/mech_large_module/reactor/reactor in module_bay)
				reactor.set_running(FALSE)
		if(board.board_slot == /obj/item/modular_mech_board || board.board_slot == /obj/item/modular_mech_board/neural)
			set_neural_power(FALSE)
		else if(board.board_slot == /obj/item/modular_mech_board/manipulation && grip_arm)
			pilot?.stop_pulling()
	else if(gone in rods)
		rods -= gone
		if(neural_powered && !available_charge())
			set_neural_power(FALSE)
	else if(gone in rails)
		rails[rails.Find(gone)] = null
	if(!QDELETED(src))
		update_pilot_view()
		check_support()
		update_icon(UPDATE_OVERLAYS)

/obj/structure/modular_mech/AllowDrop()
	return TRUE

/obj/structure/modular_mech/allow_click()
	return hatch_open

/obj/structure/modular_mech/IsContainedAtomAccessible(atom/contained, atom/movable/user)
	if(contained == pilot && pilot)
		return !!exposed_pilot(user)
	return user == pilot && contained.loc == src && is_loose_cargo(contained)

/obj/structure/modular_mech/proc/is_loose_cargo(atom/item)
	if(!isitem(item) || item == visor || (item in controllers) || (item in rods) || (item in rails) || is_installed_board(item))
		return FALSE
	if(istype(item, /obj/item/modular_mech_part))
		var/obj/item/modular_mech_part/part = item
		return !part.mounted
	return TRUE
