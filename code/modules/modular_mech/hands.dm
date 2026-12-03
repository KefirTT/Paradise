/obj/item/mech_hand_controller/attack_self(mob/user)
	return mech_act(user, MECH_HAND_ACTIVATE)

/obj/item/mech_hand_controller/attack_self_secondary(mob/user, list/modifiers)
	return mech_act(user, MECH_HAND_ACTIVATE, modifiers = modifiers)

/obj/item/mech_hand_controller/run_drop_held_item(mob/user)
	return mech_act(user, MECH_HAND_DROP)

/// Clicking the item icon in the opposite hand uses the tool on that manipulator's contents.
/obj/item/mech_hand_controller/melee_attack_chain(mob/user, atom/target, list/modifiers, list/attack_modifiers = list())
	var/obj/item/mech_hand_controller/other = target
	if(!istype(other) || other != user.get_inactive_hand())
		return ..()
	var/obj/item/modular_mech_part/other_arm = other.working_arm(user, active_only = FALSE)
	if(other_arm)
		var/obj/item/item = locate() in other_arm
		if(item)
			return mech_act(user, MECH_HAND_INTERACT, item, modifiers)

/// The controller stays in the pilot's inventory. The mounted arm owns the external item.
/obj/item/mech_hand_controller/proc/mech_act(mob/living/carbon/human/user, action, atom/target, list/modifiers)
	var/obj/item/modular_mech_part/arm = working_arm(user)
	if(!arm || (arm.busy_hand && action != MECH_HAND_DROP) || user.incapacitated || HAS_TRAIT(user, TRAIT_HANDS_BLOCKED))
		return FALSE
	if(action == MECH_HAND_INTERACT || action == MECH_HAND_THROW)
		if(!target || target == home || !home.in_front_arc(target))
			return FALSE
		if(!isturf(target) && !isturf(target.loc) && !is_exposed_mech_pilot(target, home))
			if(action != MECH_HAND_INTERACT || !arm.can_reach_contents(target, user))
				return FALSE
	var/obj/item/held = locate() in arm
	var/delay = CLICK_CD_RAPID
	if(action == MECH_HAND_INTERACT)
		if(held)
			delay = held.attack_speed
		else if(isliving(target) || istype(target, /obj/structure/modular_mech) || user.a_intent == INTENT_HARM)
			delay = CLICK_CD_MELEE * arm.arm_profile.strike_cooldown
	if(!arm.begin_hand_command(delay))
		return FALSE
	return arm.mech_act(user, action, target, modifiers)

/// Override on an arm subtype to change what its controller can do.
/obj/item/modular_mech_part/proc/mech_act(mob/living/carbon/human/user, action, atom/target, list/modifiers)
	var/obj/structure/modular_mech/body = loc
	var/obj/item/held = locate() in src
	switch(action)
		if(MECH_HAND_ACTIVATE)
			if(body.grip_arm == src && user.pulling)
				return tighten_grip(user, user.pulling)
			if(LAZYACCESS(modifiers, RIGHT_CLICK))
				return held?.attack_self_secondary(user, modifiers)
			return held?.attack_self(user)
		if(MECH_HAND_DROP)
			if(body.grip_arm == src)
				body.describe_action("отпускает", "отпускаете", user.pulling.declent_ru(ACCUSATIVE), user.pulling)
				user.stop_pulling()
				return TRUE
			if(held && !fixed_tool_type)
				var/item_name = held.declent_ru(ACCUSATIVE)
				if(held.run_drop_held_item(user))
					body.describe_action("выпускает", "выпускаете", "[item_name] из манипулятора")
					return TRUE
		if(MECH_HAND_THROW)
			if(!fixed_tool_type && (held || (body.grip_arm == src && isturf(user.pulling?.loc) && !istype(user.pulling, /obj/structure/modular_mech) && !ismecha(user.pulling))))
				return user.throw_from_hand(target, held, body, src)
		if(MECH_HAND_INTERACT)
			if(target.IsReachableBy(body, held?.reach, depth = 2) || can_reach_contents(target, user))
				var/obj/structure/modular_mech/enemy = astype(target)
				if(enemy && !enemy.hatch_open && arm_profile.can_pry && (!held || fixed_tool_type) && can_work_grip(user, enemy, GRAB_AGGRESSIVE, other_arm = TRUE))
					return enemy.pry_hatch(user, src)
				if(body.grip_arm == src && !(user.a_intent == INTENT_GRAB && user.pulling == target))
					return FALSE
				if(held)
					return held.melee_attack_chain(user, target, modifiers)
				if(!fixed_tool_type)
					if(enemy)
						return enemy.mech_attack_hand(user, src)
					var/obj/machinery/door/door = astype(target)
					if(door?.density && arm_profile.door_pry_time && user.a_intent == INTENT_GRAB)
						return force_door(user, door)
					if(user.a_intent == INTENT_HARM && (isstructure(target) || ismachinery(target) || iswallturf(target)))
						return strike_fixture(user, target)
					if(iscarbon(target))
						return carbon_action(user, target)
					if(user.a_intent == INTENT_GRAB && isturf(target.loc) && (isliving(target) || isstructure(target) || ismachinery(target) || ismecha(target)))
						var/atom/movable/movable = target
						if(!movable.anchored)
							return grip(user, movable)
					if(ismob(target))
						user.changeNext_move(CLICK_CD_MELEE)
					return user.UnarmedAttack(target, TRUE, modifiers)
			else if(held)
				return target.base_ranged_item_interaction(user, held, modifiers)
	return FALSE

/obj/item/modular_mech_part/proc/can_force_door(mob/living/carbon/human/user, obj/machinery/door/door)
	var/obj/structure/modular_mech/body = loc
	if(QDELETED(door) || !door.density || door.operating || (door.resistance_flags & INDESTRUCTIBLE) || (door.obj_flags & NO_EMAG))
		return FALSE
	if(QDELETED(user) || user.active_mech_arm() != src || HAS_TRAIT(user, TRAIT_HANDS_BLOCKED) || (locate(/obj/item) in src))
		return FALSE
	return body.grip_arm != src && body.boards[/obj/item/modular_mech_board] && body.available_charge() && body.in_front_arc(door) && door.IsReachableBy(body)

/obj/item/modular_mech_part/proc/force_door(mob/living/carbon/human/user, obj/machinery/door/door)
	if(!arm_profile.door_pry_time || busy_hand || !can_force_door(user, door))
		return FALSE
	var/obj/structure/modular_mech/body = loc
	var/door_name = door.declent_ru(ACCUSATIVE)
	busy_hand = TRUE
	body.describe_action("начинает", "начинаете", "разжимать [door_name] манипулятором", door)
	playsound(door, 'sound/machines/airlockforced.ogg', 70, TRUE)
	var/finished = do_after(user, work_delay(arm_profile.door_pry_time), list(body, door), DEFAULT_DOAFTER_IGNORE | DA_IGNORE_SLOWDOWNS, extra_checks = CALLBACK(src, PROC_REF(can_force_door), user, door))
	busy_hand = FALSE
	if(!finished || !can_force_door(user, door))
		if(!QDELETED(user))
			to_chat(user, span_notice("Вскрытие прервано."))
		return FALSE
	body.do_attack_animation(door, no_effect = TRUE)
	body.describe_action("вскрывает", "вскрываете", "[door_name] манипулятором. Электроника выгорает в снопе искр", door)
	add_attack_logs(user, door, "Forced open with [src], burning out its electronics")
	door.spark_system.start()
	door.welded = FALSE
	door.open_with_burnt_electronics()
	return TRUE

/// The opening animation owns density, opacity and atmos updates for each door subtype.
/obj/machinery/door/proc/open_with_burnt_electronics()
	obj_flags |= EMAGGED
	open()

/obj/machinery/door/window/open_with_burnt_electronics()
	obj_flags |= EMAGGED
	open(2) // Windoor's physical override also works without power.

/obj/machinery/door/airlock/open_with_burnt_electronics()
	unlock(TRUE)
	obj_flags &= ~EMAGGED // A previously fried, bolted airlock can still be forced apart.
	open(TRUE) // Airlocks start opening asynchronously and reject an already burnt controller.
	obj_flags |= EMAGGED

/// Called by the normal unarmed attack chain after secondary clicks and signals.
/atom/proc/mech_attack_hand(mob/living/carbon/human/user, obj/item/modular_mech_part/arm)
	return attack_hand(user)

/mob/proc/active_mech_arm()
	if(!istype(loc, /obj/structure/modular_mech))
		return null
	var/obj/item/mech_hand_controller/controller = get_active_hand()
	if(istype(controller))
		return controller.working_arm(src)

/// Equipment and machinery use the item in the manipulator. HUD and inventory use the physical hand.
/mob/proc/get_interaction_item()
	var/obj/item/mech_hand_controller/controller = get_active_hand()
	if(!istype(controller))
		return controller
	var/obj/item/modular_mech_part/arm = controller.working_arm(src)
	if(arm)
		return locate(/obj/item) in arm

/obj/item/mech_hand_controller/is_equivalent(obj/item/item)
	if(..())
		return TRUE
	var/obj/item/modular_mech_part/arm = working_arm(home?.pilot, active_only = FALSE)
	return arm && item?.loc == arm && home.boards[/obj/item/modular_mech_board] && home.available_charge()

/mob/living/carbon/human/is_in_hands(obj/item/item)
	if(istype(item?.loc, /obj/item/modular_mech_part) && (is_in_active_hand(item) || is_in_inactive_hand(item)))
		return item
	return ..()

/mob/living/carbon/human/put_in_hands(obj/item/item, force = FALSE, qdel_on_fail = FALSE, merge_stacks = TRUE, ignore_anim = TRUE, silent = FALSE)
	if(isturf(item?.loc))
		var/obj/item/modular_mech_part/arm = active_mech_arm()
		if(arm)
			if(arm.can_receive(item, src))
				return arm.hold_item(item, ignore_anim, silent)
			if(qdel_on_fail)
				qdel(item)
			return FALSE
	return ..()

/mob/living/carbon/human/do_attack_animation(atom/target, visual_effect_icon, obj/item/used_item, no_effect)
	if(isturf(target) || isturf(target?.loc) || is_exposed_mech_pilot(target, src))
		var/obj/item/modular_mech_part/arm = active_mech_arm()
		if(arm)
			var/obj/structure/modular_mech/body = arm.loc
			if(!used_item)
				used_item = locate() in arm
			return body.do_attack_animation(target, visual_effect_icon || used_item?.attack_effect_override, used_item, no_effect)
	return ..()

/// Physical origin for item actions. The pilot still provides intent, access and the client.
/obj/item/proc/hand_interaction_origin(mob/user)
	if(istype(loc, /obj/item/modular_mech_part) && user.active_mech_arm() == loc)
		var/obj/item/modular_mech_part/arm = loc
		return arm.loc
	return user

/obj/item/proc/used_with_chunky_fingers(mob/user)
	var/atom/movable/origin = hand_interaction_origin(user)
	return HAS_TRAIT(origin, TRAIT_CHUNKYFINGERS)

/obj/item/proc/mech_can_lift()
	return !(item_flags & (ABSTRACT|NOPICKUP)) && !anchored

/obj/item/crowbar/large/modular/mech_can_lift()
	return !anchored

/// Validate the original manipulator and target again after a tool's progress bar.
/obj/item/modular_mech_part/proc/can_continue_tool_use(obj/item/tool, mob/user, atom/target, datum/callback/extra_checks)
	var/obj/structure/modular_mech/body = loc
	if(QDELETED(tool) || QDELETED(target) || tool.loc != src || user.active_mech_arm() != src)
		return FALSE
	if(!body.in_front_arc(target) || !body.boards[/obj/item/modular_mech_board] || !body.available_charge() || !(target.IsReachableBy(body, tool.reach, depth = 2) || can_reach_contents(target, user)))
		return FALSE
	return !extra_checks || extra_checks.Invoke()

/obj/item/modular_mech_part/proc/can_reach_contents(atom/item, mob/user)
	if(istype(item.loc, /obj/item/modular_mech_part))
		return user.is_in_inactive_hand(item)
	var/obj/item/storage/storage = user.s_active
	if(!storage || item.loc != storage || !isturf(storage.loc))
		return FALSE
	var/obj/structure/modular_mech/body = loc
	return body.in_front_arc(storage) && body.Adjacent(storage)

/obj/item/modular_mech_part/proc/can_receive(obj/item/item, mob/user)
	var/obj/structure/modular_mech/body = loc
	if(body.grip_arm == src || fixed_tool_type || (locate(/obj/item) in src) || !item.mech_can_lift() || user.active_mech_arm() != src)
		return FALSE
	if(istype(item.loc, /obj/item/modular_mech_part) && !user.can_unEquip(item))
		return FALSE
	return (isturf(item.loc) && body.in_front_arc(item) && body.Adjacent(item)) || can_reach_contents(item, user)

/obj/item/modular_mech_part/proc/hold_item(obj/item/item, ignore_anim = FALSE, silent = FALSE)
	if(!ignore_anim)
		item.do_pickup_animation(loc)
	item.forceMove(src)
	if(QDELETED(item) || item.loc != src)
		return FALSE
	item.item_flags |= IN_INVENTORY
	if(!silent)
		item.play_pickup_sound()
		var/obj/structure/modular_mech/body = loc
		if(istype(body))
			body.describe_action("берёт", "берёте", "[item.declent_ru(ACCUSATIVE)] манипулятором")
	return TRUE

/obj/item/modular_mech_part
	/// A hand-held lamp uses the chassis as its visible light holder.
	var/atom/movable/held_light

/obj/item/modular_mech_part/Entered(atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	. = ..()
	if(IS_OVERLAY_LIGHT_SYSTEM(arrived.light_system) && !(arrived.light_flags & LIGHT_ATTACHED))
		held_light = arrived
		arrived.set_light_flags(arrived.light_flags | LIGHT_ATTACHED)

/obj/item/modular_mech_part/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == held_light)
		held_light = null
		gone.set_light_flags(gone.light_flags & ~LIGHT_ATTACHED)
	if(isitem(gone))
		var/obj/item/item = gone
		item.item_flags &= ~IN_INVENTORY

/mob/living/carbon/human/can_pull(hand_to_check, supress_message = FALSE)
	if(istype(loc, /obj/structure/modular_mech) && hand == hand_to_check && (isnull(pull_hand) || pull_hand != hand))
		var/obj/item/modular_mech_part/arm = active_mech_arm()
		if(arm && !arm.fixed_tool_type && !(locate(/obj/item) in arm))
			return TRUE
	return ..()
