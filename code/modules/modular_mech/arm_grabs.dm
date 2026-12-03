/obj/structure/modular_mech
	/// The pilot owns the normal pull and its HUD. This records which physical arm supplies it.
	var/obj/item/modular_mech_part/grip_arm
	var/atom/movable/held_target
	var/grip_offset_x = 0
	var/grip_offset_y = 0

/// Announce the action from the visible chassis, including both occupants of closed cockpits.
/obj/structure/modular_mech/proc/describe_action(verb_public, verb_pilot, detail, atom/target, target_message)
	var/mob/recipient = astype(target)
	var/obj/structure/modular_mech/other = astype(target)
	if(other)
		recipient = other.pilot
	var/public_message = span_notice("[capitalize(series_label)] мех [verb_public] [detail].")
	visible_message(public_message, ignored_mobs = list(pilot, recipient))
	if(pilot)
		to_chat(pilot, span_notice("Вы [verb_pilot] [detail]."))
	if(recipient && recipient != pilot)
		to_chat(recipient, target_message ? span_warning(target_message) : public_message)

/obj/item/modular_mech_part/proc/grip(mob/living/carbon/human/user, atom/movable/target)
	var/obj/structure/modular_mech/body = loc
	var/obj/structure/modular_mech/enemy = astype(target)
	if(user.pulling == target && body.grip_arm == src)
		return tighten_grip(user, target)
	if((!isturf(target.loc) && !can_grab_seated_pilot(target, user)) || target.anchored)
		return FALSE
	// A chain of chassis can carry other chassis, but cannot close into a loop.
	var/obj/structure/modular_mech/link = enemy
	while(link)
		if(link == body)
			return FALSE
		link = astype(link.held_target)
	var/state = iscarbon(target) ? arm_profile.carbon_grab : GRAB_AGGRESSIVE
	if(!user.start_pulling(target, state, MOVE_FORCE_EXTREMELY_STRONG, supress_message = TRUE))
		return FALSE
	body.watch_grip(user, src)
	user.setGrabState(state)
	if(!body.position_grab(target))
		user.stop_pulling()
		return FALSE
	playsound(body, 'sound/mecha/hydraulic.ogg', 50, TRUE)
	body.do_attack_animation(target, no_effect = TRUE)
	user.changeNext_move(CLICK_CD_MELEE * arm_profile.strike_cooldown)
	if(enemy?.fallen)
		body.describe_action("подхватывает", "подхватываете", "[enemy.declent_ru(ACCUSATIVE)] манипулятором, удерживая корпус вертикально", enemy, "Чужой манипулятор поднимает ваш мех.")
	else
		body.describe_action("захватывает", "захватываете", "[target.declent_ru(ACCUSATIVE)] манипулятором", target, enemy ? "Чужой манипулятор зажимает корпус вашего меха." : "Манипулятор меха хватает вас.")
	if(enemy)
		enemy.set_fallen(FALSE)
	return TRUE

/obj/structure/modular_mech/proc/watch_grip(mob/living/user, obj/item/modular_mech_part/arm)
	grip_arm = arm
	RegisterSignal(user, COMSIG_ATOM_NO_LONGER_PULLING, PROC_REF(released_grip))

/obj/structure/modular_mech/proc/released_grip(mob/living/user, atom/movable/old_target)
	SIGNAL_HANDLER
	UnregisterSignal(user, COMSIG_ATOM_NO_LONGER_PULLING)
	grip_arm = null
	if(held_target)
		UnregisterSignal(held_target, COMSIG_MOVABLE_MOVED)
		if(!isliving(held_target))
			set_grip_offset(0, 0)
		held_target = null
	var/obj/structure/modular_mech/enemy = astype(old_target)
	if(!QDELETED(enemy))
		enemy.check_support()

/// Blue holds an exposed pilot in the seat. Red extracts them onto the hatch tile first.
/obj/structure/modular_mech/proc/position_grab(atom/movable/target)
	if(!isturf(target.loc))
		if(!can_grab_seated_pilot(target, pilot))
			return FALSE
		if(pilot.grab_state < GRAB_NECK)
			return TRUE
		var/turf/hatch = get_turf(target)
		target.forceMove(hatch)
		if(pilot?.pulling != target || target.loc != hatch)
			return FALSE
		describe_action("вытаскивает", "вытаскиваете", "[target.declent_ru(ACCUSATIVE)] из кабины", target, "Манипулятор вытаскивает вас из кабины!")
	held_target = target
	RegisterSignal(target, COMSIG_MOVABLE_MOVED, PROC_REF(gripped_target_moved))
	return align_grip()

/obj/structure/modular_mech/proc/gripped_target_moved(atom/movable/target)
	SIGNAL_HANDLER
	if(target.moving_from_pull != src)
		pilot?.stop_pulling()

/obj/structure/modular_mech/proc/set_grip_offset(new_x, new_y)
	if(!QDELETED(held_target) && (new_x != grip_offset_x || new_y != grip_offset_y))
		animate(held_target, pixel_x = held_target.pixel_x + new_x - grip_offset_x, pixel_y = held_target.pixel_y + new_y - grip_offset_y, time = 2, flags = ANIMATION_PARALLEL)
	grip_offset_x = new_x
	grip_offset_y = new_y

/obj/structure/modular_mech/proc/align_grip(facing = dir)
	var/turf/previous = held_target.loc
	var/turf/front = get_step(src, facing)
	if(!place_gripped_target(front))
		if(held_target && held_target.loc != previous && !place_gripped_target(previous))
			pilot.stop_pulling()
		return FALSE
	if(isliving(held_target))
		pilot.set_pull_offsets(held_target, pilot.grab_state)
	else
		set_grip_offset((x - front.x) * GRAB_PIXEL_SHIFT_AGGRESSIVE, (y - front.y) * GRAB_PIXEL_SHIFT_AGGRESSIVE)
	return TRUE

/obj/structure/modular_mech/proc/place_gripped_target(turf/destination)
	var/atom/movable/target = held_target
	if(QDELETED(target) || target.anchored || target.moving_from_pull || !destination || !isturf(target.loc) || destination.z != target.z)
		return FALSE
	if(target.loc == destination)
		return TRUE
	if(destination != loc && !destination.can_enter(target))
		return FALSE
	// Swing a load across the chassis on a half-turn without jumping over a blocked edge.
	if(get_dist(target, destination) > 1 || ISDIAGONALDIR(get_dir(target, destination)))
		if(get_dist(target, src) != 1 || get_dist(src, destination) != 1)
			return FALSE
		target.move_from_pull(src, loc, glide_size)
		if(held_target != target || target.loc != loc)
			return FALSE
	target.move_from_pull(src, destination, glide_size)
	return held_target == target && target.loc == destination

/obj/structure/modular_mech/CanAllowThrough(atom/movable/mover, border_dir)
	return ..() || (mover == held_target && mover.moving_from_pull == src)

/obj/structure/modular_mech/Move(atom/newloc, direct, glide_size_override = 0, update_dir = TRUE)
	// Native diagonal moves call Move again for each cardinal step.
	var/move_direction = direct || get_dir(src, newloc)
	if(!held_target || !isturf(newloc) || ISDIAGONALDIR(move_direction) || get_dist(src, newloc) != 1 || newloc.z != z)
		return ..()
	var/turf/old_front = held_target.loc
	var/turf/old_position = loc
	// An extracted pilot can share the front tile with their old chassis. Keep the grip if it blocks us.
	if(newloc == old_front && !old_front.can_enter(src, held_target))
		return FALSE
	if(!place_gripped_target(get_step(newloc, dir)))
		return FALSE
	. = ..()
	if(held_target && loc == old_position && !place_gripped_target(old_front))
		pilot.stop_pulling()

/obj/structure/modular_mech/proc/has_gripping_controller()
	if(!grip_arm || !pilot?.pulling || !grip_arm.is_operational() || grip_arm.loc != src || !boards[/obj/item/modular_mech_board] || !available_charge())
		return FALSE
	for(var/obj/item/mech_hand_controller/controller as anything in controllers)
		if(controller.arm_slot == grip_arm.mount_slot && controller.working_arm(pilot, active_only = FALSE) == grip_arm)
			return TRUE
	return FALSE

/obj/item/modular_mech_part/proc/can_work_grip(mob/living/carbon/human/user, atom/movable/target, state, other_arm = FALSE)
	var/obj/structure/modular_mech/body = loc
	if(!istype(body) || !user || QDELETED(target) || user.active_mech_arm() != src || user.pulling != target)
		return FALSE
	// The bracing hand may hold a stronger grip while the other hand pries the hatch.
	if(other_arm ? user.grab_state < state : user.grab_state != state)
		return FALSE
	return body.has_gripping_controller() && (other_arm ? body.grip_arm != src : body.grip_arm == src) && body.in_front_arc(target) && target.IsReachableBy(body)

/obj/item/modular_mech_part/proc/grip_action(mob/living/carbon/human/user, atom/movable/target, delay, state, windup, other_arm = FALSE, sound = 'sound/mecha/hydraulic.ogg', strain = FALSE)
	if(busy_hand || !can_work_grip(user, target, state, other_arm))
		return FALSE
	busy_hand = TRUE
	var/obj/structure/modular_mech/body = loc
	delay = work_delay(delay)
	body.describe_action("начинает", "начинаете", windup, target)
	var/datum/sound_token/strain_sound
	if(strain)
		var/clip = 'sound/mecha/modular/mech_punch_slow.ogg'
		// The edited sample lasts 0.68 seconds at its native playback rate.
		var/playback_rate = (0.68 SECONDS) / delay
		strain_sound = playsoundtoken(body, clip, 65, SOUND_RANGE, sound_length = delay, frequency = playback_rate)
	else
		playsound(body, sound, 65, TRUE)
	var/list/stationary_targets = list(body, target)
	if(!isturf(target.loc))
		stationary_targets += target.loc
	var/done = do_after(user, delay, stationary_targets, DEFAULT_DOAFTER_IGNORE | DA_IGNORE_SLOWDOWNS, extra_checks = CALLBACK(src, PROC_REF(can_work_grip), user, target, state, other_arm))
	QDEL_NULL(strain_sound)
	busy_hand = FALSE
	if(!done || !can_work_grip(user, target, state, other_arm))
		if(!QDELETED(user))
			to_chat(user, span_notice("Действие манипулятора прервано."))
		return FALSE
	return TRUE

/obj/item/modular_mech_part/proc/tighten_grip(mob/living/carbon/human/user, atom/movable/target)
	var/obj/structure/modular_mech/body = loc
	var/target_name = target.declent_ru(ACCUSATIVE)
	var/obj/structure/modular_mech/enemy = astype(target)
	var/mob/living/victim = astype(target)
	var/cargo_grip = isobj(target) && !enemy
	if(ismecha(target) || (!arm_profile.squeeze_time && !cargo_grip) || (enemy && !arm_profile.tear_time))
		return FALSE
	user.changeNext_move(CLICK_CD_MELEE * arm_profile.strike_cooldown)
	if(user.grab_state == GRAB_AGGRESSIVE && (victim || enemy))
		var/seated = can_grab_seated_pilot(target, user)
		var/upgrade_time = seated ? 0.5 SECONDS : GRAB_UPGRADE_TIME * arm_profile.strength.grab_speed_modifier
		if(!grip_action(user, target, upgrade_time, GRAB_AGGRESSIVE, "усиливать захват"))
			return FALSE
		user.setGrabState(GRAB_NECK)
		if(seated && !body.position_grab(target))
			user.stop_pulling()
			return FALSE
		body.describe_action("стискивает", "стискиваете", "[target_name] в красном захвате", target)
		if(victim)
			user.set_pull_offsets(victim, GRAB_NECK)
		return TRUE
	if(HAS_TRAIT(user, TRAIT_PACIFISM) || GLOB.pacifism_after_gt)
		return FALSE
	var/obj/item/modular_mech_part/part
	if(enemy)
		part = enemy.part_for_tear(user.zone_selected)
		if(!part)
			return FALSE
	var/delay = enemy ? arm_profile.tear_time : (arm_profile.squeeze_time || (1 SECONDS * arm_profile.work_time))
	var/windup = part ? "выкручивать [part.declent_ru(ACCUSATIVE)]" : "сжимать [target_name] в манипуляторе"
	if(!grip_action(user, target, delay, user.grab_state, windup, strain = victim || part))
		return FALSE
	if(enemy && (QDELETED(part) || part.loc != enemy || part.mount_stage == MECH_PART_STAGED))
		return FALSE
	user.do_attack_animation(target, no_effect = TRUE)
	if(enemy)
		var/limit = part.max_integrity * arm_profile.tear_threshold
		if(part.get_integrity() < limit || (series == "heavy" && part.get_integrity() == limit))
			body.describe_action("отрывает", "отрываете", "[part.declent_ru(ACCUSATIVE)] от [enemy.declent_ru(GENITIVE)]", enemy)
			part.forceMove(get_turf(enemy))
			playsound(enemy, 'sound/mecha/weapdestr.ogg', 70, TRUE)
		else
			body.describe_action("повреждает", "повреждаете", "[part.declent_ru(ACCUSATIVE)], но крепление выдерживает", enemy)
			part.take_damage(arm_profile.tear_damage, BRUTE, MELEE)
	else if(victim)
		playsound(victim, 'sound/effects/squelch1.ogg', 60, TRUE)
		victim.apply_damage(arm_profile.squeeze_damage, BRUTE, BODY_ZONE_CHEST)
		add_attack_logs(user, victim, "Crushed with [src] ([arm_profile.squeeze_damage] brute)")
		if(series == "heavy" && victim.getBruteLoss() + victim.getFireLoss() > 160 && !HAS_TRAIT(victim, TRAIT_GODMODE) && victim.gib())
			var/stain = ""
			var/list/blood = victim.get_blood_dna_list()
			var/blood_color = victim.get_blood_color()
			if(blood_color && length(blood))
				add_blood(blood, blood_color)
				stain = ". На манипуляторе остаётся кровавый след"
			body.describe_action("сжимает", "сжимаете", "манипулятор так сильно, что [target_name] разрывает на части[stain]", victim, "Манипулятор сжимается и разрывает вас на части!")
		else
			body.describe_action("сдавливает", "сдавливаете", "тело [victim.declent_ru(GENITIVE)] манипулятором", victim, "Манипулятор сдавливает ваше тело!")
	else if(isobj(target))
		var/obj/cargo = target
		body.describe_action("сдавливает", "сдавливаете", "[target_name] манипулятором")
		cargo.take_damage(cargo.mech_object_damage(arm_profile.squeeze_damage || arm_profile.punch), BRUTE, MELEE)
	return TRUE

/obj/structure/modular_mech/proc/part_for_tear(zone)
	if(!(zone in list(BODY_ZONE_CHEST, BODY_ZONE_PRECISE_GROIN)))
		return part_at_zone(zone)
	var/list/candidates = list()
	for(var/obj/item/modular_mech_part/part in contents)
		if(part.mount_stage != MECH_PART_STAGED)
			candidates += part
	return length(candidates) ? pick(candidates) : null

/obj/structure/modular_mech/proc/held_upright()
	var/mob/living/operator = astype(pulledby)
	var/obj/structure/modular_mech/holder = operator?.loc
	return istype(holder) && holder.grip_arm && operator.pulling == src && operator.grab_state >= GRAB_AGGRESSIVE

/obj/structure/modular_mech/proc/set_fallen(value)
	var/was_fallen = fallen
	fallen = value && !held_upright()
	if(fallen && !was_fallen && (flags & INITIALIZED) && isturf(loc))
		describe_action("падает", "падаете", "на бок")
	transform = fallen ? matrix().Turn(90) : matrix()

/obj/structure/modular_mech/proc/pry_hatch(mob/living/carbon/human/user, obj/item/modular_mech_part/arm)
	if(hatch_open || hatch_moving || !arm.arm_profile.can_pry || !arm.can_work_grip(user, src, GRAB_AGGRESSIVE, other_arm = TRUE))
		return FALSE
	hatch_moving = TRUE
	var/done = arm.grip_action(user, src, 4 SECONDS, GRAB_AGGRESSIVE, "отжимать люк [declent_ru(GENITIVE)]", other_arm = TRUE, sound = 'sound/effects/explosioncreak1.ogg')
	hatch_moving = FALSE
	if(!done || hatch_open)
		return FALSE
	set_hatch_open(TRUE)
	var/obj/structure/modular_mech/attacker = arm.loc
	attacker.describe_action("рывком открывает", "рывком открываете", "люк [declent_ru(GENITIVE)]", src, "Чужой манипулятор рывком открывает ваш люк!")
	playsound(src, 'sound/mecha/weapdestr.ogg', 70, TRUE)
	return TRUE
