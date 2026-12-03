/// Physical opening in the front of the chassis, independent of cameras and the pilot's visual FoV.
#define HATCH_HALF_ANGLE 80

/obj/structure/modular_mech/proc/angle_in_hatch(angle)
	return abs(closer_angle_difference(dir2angle(dir), angle)) <= HATCH_HALF_ANGLE

/obj/structure/modular_mech/proc/in_front_arc(atom/target)
	var/turf/position = get_turf(target)
	if(!position || position.z != z)
		return FALSE
	if(position == loc)
		return TRUE
	return angle_in_hatch(delta_to_angle(position.x - x, position.y - y))

/obj/structure/modular_mech/proc/through_open_hatch(atom/target)
	return hatch_open && in_front_arc(target)

/obj/structure/modular_mech/proc/exposed_pilot(atom/source)
	if(pilot && !contains(source) && through_open_hatch(source))
		return pilot

/proc/is_exposed_mech_pilot(atom/target, atom/source)
	var/obj/structure/modular_mech/body = target?.loc
	return istype(body) && target == body.pilot && body.exposed_pilot(source) == target

/// A grab through the opening lasts only while the hand can still reach the seat.
/proc/can_grab_seated_pilot(atom/target, atom/movable/grabber)
	if(!is_exposed_mech_pilot(target, grabber))
		return FALSE
	var/mob/operator = grabber
	var/obj/structure/modular_mech/holder = operator.loc
	if(ismob(operator) && istype(holder) && holder.grip_arm && operator.pulling == target)
		return holder.has_gripping_controller() && holder.in_front_arc(target) && holder.Adjacent(target.loc)
	return (isturf(grabber.loc) || (ismob(operator) && operator.active_mech_arm())) && grabber.Adjacent(target.loc)

/proc/is_cockpit_pull(atom/movable/grabber, atom/movable/target)
	if(!isturf(target.loc))
		return can_grab_seated_pilot(target, grabber)
	var/mob/operator = grabber
	var/obj/structure/modular_mech/body = operator?.loc
	if(!ismob(operator) || !istype(body))
		return FALSE
	if(body.grip_arm && operator.pulling == target)
		return body.has_gripping_controller() && (target.moving_from_pull == body || body.Adjacent(target))
	return operator.active_mech_arm() && operator.Adjacent(target)

/obj/structure/modular_mech/proc/check_cockpit_grabs()
	if(pilot?.pulledby && !can_grab_seated_pilot(pilot, pilot.pulledby))
		pilot.pulledby.stop_pulling()
	if(pilot?.pulling && !is_cockpit_pull(pilot, pilot.pulling))
		pilot.stop_pulling()

/mob/living/carbon/human/can_grab_attack(atom/target, proximity_flag)
	if(a_intent == INTENT_GRAB && pulling == target && can_grab_seated_pilot(target, src))
		return FALSE
	return ..()

/mob/living/carbon/human/get_grab_upgrade_time(mob/living/grabber)
	if(can_grab_seated_pilot(src, grabber) && grabber.active_mech_arm())
		return 0.5 SECONDS
	return ..()

/// HUD buttons, personal inventory and cockpit contents are all on the pilot's side of the hatch.
/obj/structure/modular_mech/proc/permits_pilot_action(atom/target)
	return is_screen_atom(target) || target == src || contains(target) || ((hatch_open || istype(pilot?.get_active_hand(), /obj/item/mech_hand_controller)) && in_front_arc(target))

/// Resolve cockpit input before throw mode, item use and unarmed attacks.
/obj/structure/modular_mech/proc/handles_pilot_click(mob/living/carbon/human/user, atom/target, list/modifiers)
	if(user != pilot || is_screen_atom(target) || target == src || contains(target))
		return FALSE
	if(user.a_intent == INTENT_HARM && (LAZYACCESS(modifiers, RIGHT_CLICK) || LAZYACCESS(modifiers, BUTTON) == RIGHT_CLICK))
		if(user.next_move > world.time || stomping || target.IsObscured())
			return TRUE
		if(COOLDOWN_FINISHED(src, next_kick) && can_strike_with_legs(user, target))
			kick(user, target)
			return TRUE
		// Use the normal primary attack of the active hand, including its reach, arc and cooldown.
		modifiers -= RIGHT_CLICK
		modifiers[BUTTON] = LEFT_CLICK
		modifiers[LEFT_CLICK] = TRUE
	if(permits_pilot_action(target))
		return FALSE
	// A camera helmet can show targets beyond the physical reach of the hatch and arms.
	if(user.client && get_turf(user.client.eye) == get_turf(user) && LAZYACCESS(modifiers, SHIFT_CLICK) && !LAZYACCESS(modifiers, CTRL_CLICK) && !LAZYACCESS(modifiers, ALT_CLICK))
		user.examinate(target)
	return TRUE

/// Gun MouseDown, held fire, and fast_fire all dispatch through this check before a shot is spent.
/obj/item/gun/proc/can_fire_from_cockpit(atom/aim, mob/user, list/aim_modifiers)
	var/obj/structure/modular_mech/body = user?.loc
	if(!istype(body) || user != body.pilot)
		return TRUE
	var/in_manipulator = istype(loc, /obj/item/modular_mech_part)
	if(in_manipulator && user.active_mech_arm() != loc)
		return FALSE
	if(aim == user || user.contains(aim))
		return TRUE
	if((!in_manipulator && !body.hatch_open) || !body.in_front_arc(aim))
		return FALSE
	if(length(aim_modifiers))
		var/list/trajectory = calculate_projectile_angle_and_pixel_offsets(user, aim, aim_modifiers)
		return body.angle_in_hatch(trajectory[1])
	return TRUE

#undef HATCH_HALF_ANGLE
