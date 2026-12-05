/obj/structure/modular_mech/mouse_drop_receive(atom/movable/dropped, mob/living/user, params)
	if(dropped == user && ishuman(user))
		board_mech(user)
		return
	return ..()

/obj/structure/modular_mech/proc/can_board(mob/living/carbon/human/user)
	return ishuman(user) && !pilot && hatch_open && isturf(loc) && isturf(user.loc) && user.Adjacent(src) && !user.incapacitated && !user.buckled

/obj/structure/modular_mech/proc/board_mech(mob/living/carbon/human/user)
	if(!can_board(user) || !do_after(user, 1.5 SECONDS, src) || !can_board(user))
		return FALSE
	var/datum/component/field_of_view/previous = user.GetComponent(/datum/component/field_of_view)
	previous_blind_angle = previous?.blind_angle || 0
	previous_black_fov = previous?.black_fov_enabled
	user.forceMove(src)
	pilot = user
	playsound(src, 'sound/mecha/modular/powerloader_buckle.ogg', 45, FALSE)
	pilot.setDir(dir)
	RegisterSignal(pilot, COMSIG_ATOM_PRE_DIR_CHANGE, PROC_REF(keep_facing))
	RegisterSignal(pilot, COMSIG_MOB_STATCHANGE, PROC_REF(update_pilot_view))
	pilot_vis_flags = pilot.vis_flags
	update_seat_display()
	if(!visor && accepts_head)
		visor = new(src)
		visor.home = src
	if(!length(controllers))
		for(var/controller_type in list(/obj/item/mech_hand_controller, /obj/item/mech_hand_controller/right))
			var/obj/item/mech_hand_controller/controller = new controller_type(src)
			controller.home = src
			controllers += controller
	update_icon(UPDATE_OVERLAYS)
	grant_pilot_actions()
	update_pilot_view()
	var/datum/component/field_of_view/view = pilot.GetComponent(/datum/component/field_of_view)
	view?.refresh()
	return TRUE

/obj/structure/modular_mech/proc/keep_facing(datum/source, old_dir, new_dir)
	SIGNAL_HANDLER
	if(new_dir != dir)
		return COMPONENT_ATOM_BLOCK_DIR_CHANGE

/// Keep the real pilot's mouse identity and animations. Armor in front inherits the chassis identity.
/atom/movable/mech_seat_view
	appearance_flags = KEEP_TOGETHER
	vis_flags = VIS_INHERIT_PLANE
	layer = ABOVE_MOB_LAYER + 0.01

/atom/movable/mech_seat_view/Click(location, control, params)
	var/obj/structure/modular_mech/body = loc
	if(body?.hatch_open)
		body.pilot?.Click(location, control, params)

/atom/movable/mech_shell_view
	vis_flags = VIS_INHERIT_DIR | VIS_INHERIT_PLANE | VIS_INHERIT_ID
	layer = ABOVE_MOB_LAYER + 0.02

/obj/structure/modular_mech/proc/update_seat_mask()
	if(!seat_view)
		return
	var/seat_height = series == "pod" ? 3 : 1
	seat_view.pixel_x = 8
	seat_view.pixel_y = seat_height
	seat_view.filters = filter(type = "alpha", icon = icon(icon, "[series]_body_pilot_mask_open", dir), y = 8 - seat_height)

/obj/structure/modular_mech/proc/update_seat_display(leaving = FALSE)
	if(!pilot)
		return
	var/show_pilot = hatch_open && !leaving
	if(show_pilot && !seat_view)
		seat_view = new(src)
		shell_view = new(src)
		pilot.vis_flags |= VIS_INHERIT_LAYER | VIS_INHERIT_PLANE
		seat_view.vis_contents += pilot
		vis_contents += list(seat_view, shell_view)
		update_seat_mask()
	else if(!show_pilot && seat_view)
		pilot.vis_flags = pilot_vis_flags
		seat_view.vis_contents -= pilot
		vis_contents -= list(seat_view, shell_view)
		QDEL_NULL(seat_view)
		QDEL_NULL(shell_view)
	// HUD viewers keep their own subscribed images. Anchor them outside the clipped sprite.
	for(var/key in pilot.hud_list)
		var/image/indicator = pilot.hud_list[key]
		if(istype(indicator) && (indicator.loc == pilot || indicator.loc == src))
			indicator.loc = show_pilot ? src : pilot

/obj/structure/modular_mech/proc/release_pilot()
	var/mob/living/carbon/human/leaving = pilot
	if(isturf(loc) && !QDELETED(leaving))
		playsound(src, 'sound/mecha/modular/powerloader_unbuckle.ogg', 45, FALSE)
	if(grip_arm)
		leaving.stop_pulling()
	update_seat_display(leaving = TRUE)
	pilot = null
	SStgui.close_uis(src)
	cursor_target = null
	UnregisterSignal(leaving, list(COMSIG_ATOM_PRE_DIR_CHANGE, COMSIG_MOB_STATCHANGE))
	QDEL_LIST(pilot_actions)
	if(visor && visor.loc == leaving)
		leaving.transfer_item_to_loc(visor, src, force = TRUE)
	for(var/obj/item/mech_hand_controller/controller as anything in controllers)
		if(controller.loc == leaving)
			leaving.transfer_item_to_loc(controller, src, force = TRUE)
	if(!QDELETED(leaving))
		leaving.fov_set(previous_blind_angle, previous_black_fov)

/obj/structure/modular_mech/force_eject_occupant(mob/target)
	if(target == pilot)
		target.forceMove(get_turf(src))

/obj/structure/modular_mech/container_resist_act(mob/living/user)
	if(user == pilot && !user.incapacitated)
		if(hatch_open || operate_hatch(user, TRUE))
			user.forceMove(get_turf(src))

/obj/structure/modular_mech/attack_hand(mob/living/user, list/modifiers)
	var/obj/structure/mech_scaffold/rack = loc
	if(istype(rack) && rack.chassis == src)
		return rack.attack_hand(user, modifiers)
	if(user == pilot)
		return
	if(!ishuman(user) || user.incapacitated || !user.Adjacent(src))
		return
	if(!pilot && hatch_open)
		board_mech(user)

/obj/structure/modular_mech/crowbar_act(mob/living/user, obj/item/tool)
	if(hatch_open || user == pilot)
		return FALSE
	var/obj/item/modular_mech_part/arm = user.active_mech_arm()
	if(arm)
		pry_hatch(user, arm)
		return TRUE
	var/heavy_tool = istype(tool, /obj/item/crowbar/large/modular)
	if(!heavy_tool && boards[/obj/item/modular_mech_board] && available_charge())
		balloon_alert(user, "привод люка под напряжением")
		return TRUE
	operate_hatch(user, TRUE, tool)
	return TRUE

/// Driving moves the chassis, while leaving the seat moves the user and interrupts the action.
/obj/structure/modular_mech/proc/operate_hatch(mob/living/user, open, obj/item/pry_tool)
	if(!user || user.incapacitated || hatch_moving || hatch_open == open)
		return FALSE
	var/from_seat = user == pilot
	var/obj/item/modular_mech_part/pry_arm = user.active_mech_arm()
	if(!from_seat && (!open || !user.Adjacent(src) || !pry_tool))
		return FALSE
	hatch_moving = TRUE
	playsound(src, open ? 'sound/mecha/hydraulic.ogg' : 'sound/mecha/modular/hatch-door-close.ogg', 45, FALSE)
	var/done
	if(pry_tool)
		done = pry_tool.use_tool(src, user, 1 SECONDS, volume = pry_tool.tool_volume)
	else
		var/action_flags = DEFAULT_DOAFTER_IGNORE | DA_IGNORE_SLOWDOWNS
		if(from_seat)
			action_flags |= DA_IGNORE_TARGET_LOC_CHANGE | DA_IGNORE_HELD_ITEM
		done = do_after(user, 1 SECONDS, src, action_flags)
	hatch_moving = FALSE
	if(!done || QDELETED(src) || hatch_open == open)
		return FALSE
	if(from_seat)
		if(!can_control(user))
			return FALSE
	else
		if(!user.Adjacent(src) || (pry_arm && pry_arm != user.active_mech_arm()))
			return FALSE
		if(pry_tool && (!user.is_in_active_hand(pry_tool) || (!istype(pry_tool, /obj/item/crowbar/large/modular) && boards[/obj/item/modular_mech_board] && available_charge())))
			return FALSE
	set_hatch_open(open)
	if(from_seat)
		describe_action(open ? "открывает" : "закрывает", open ? "открываете" : "закрываете", "люк")
	else
		user.visible_message(span_notice("[DECLENT_RU_CAP(user, NOMINATIVE)] открывает люк [declent_ru(GENITIVE)] ломом."), span_notice("Вы открываете люк [declent_ru(GENITIVE)] ломом."))
	return TRUE

/obj/structure/modular_mech/proc/set_hatch_open(open)
	if(hatch_open == open)
		return
	hatch_open = open
	update_seat_display()
	check_cockpit_grabs()
	update_pilot_view()
	update_icon()

/obj/structure/modular_mech/proc/update_pilot_view()
	SIGNAL_HANDLER
	if(QDELETED(pilot))
		return
	if(pilot.stat == DEAD)
		pilot.fov_set(previous_blind_angle, previous_black_fov)
		return
	var/angle = hatch_open ? open_blind_angle : closed_blind_angle
	if(visor && visor.loc == pilot && pilot.head == visor)
		var/obj/item/modular_mech_part/head = installed_part(BODY_ZONE_HEAD)
		if(head?.is_operational() && boards[/obj/item/modular_mech_board] && available_charge())
			angle = 0
	pilot.fov_set(angle, previous_black_fov)

/obj/item/clothing/head/mech_visor
	name = "mech pilot helmet"
	desc = "Подключает пилота к камерам головы меха."
	icon_state = "helmet_sec"
	var/obj/structure/modular_mech/home

/obj/item/clothing/head/mech_visor/mob_can_equip(mob/user, slot, disable_warning, bypass_equip_delay_self, bypass_obscured, bypass_incapacitated)
	return user == home?.pilot && slot == ITEM_SLOT_HEAD && ..()

/obj/item/clothing/head/mech_visor/dropped(mob/user, slot, silent = FALSE)
	. = ..()
	if(!QDELETED(home))
		forceMove(home)
		home.update_pilot_view()

/obj/item/clothing/head/mech_visor/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change)
	. = ..()
	if(!QDELETED(home) && loc && loc != home && loc != home.pilot)
		forceMove(home)

/obj/item/clothing/head/mech_visor/Destroy()
	if(home?.visor == src)
		home.visor = null
		home.update_pilot_view()
	home = null
	return ..()

/obj/structure/modular_mech/proc/can_rise()
	var/obj/item/modular_mech_part/left = installed_part(BODY_ZONE_L_LEG)
	var/obj/item/modular_mech_part/right = installed_part(BODY_ZONE_R_LEG)
	return left?.is_operational() && right?.is_operational() && actuator_enabled(MECH_LOAD_DRIVE) && neural_ready()

/obj/item/mech_hand_controller
	name = "tethered mech controller"
	desc = "Проводной контроллер руки меха. Кнопка сброса разжимает манипулятор. Повторное нажатие кнопки контроллера возвращает его в держатель."
	icon = 'icons/obj/defib.dmi'
	icon_state = "defibpaddles0"
	item_state = "defibpaddles0"
	item_flags = ABSTRACT
	var/arm_slot = BODY_ZONE_L_ARM
	var/obj/structure/modular_mech/home

/obj/item/mech_hand_controller/right
	arm_slot = BODY_ZONE_R_ARM

/obj/item/mech_hand_controller/get_ru_names()
	var/side = arm_slot == BODY_ZONE_L_ARM ? "левой руки" : "правой руки"
	return alist(NOMINATIVE = "контроллер [side]", GENITIVE = "контроллера [side]", DATIVE = "контроллеру [side]", ACCUSATIVE = "контроллер [side]", INSTRUMENTAL = "контроллером [side]", PREPOSITIONAL = "контроллере [side]")

/obj/item/mech_hand_controller/Destroy()
	if(home)
		home.controllers -= src
	home = null
	return ..()

/obj/item/mech_hand_controller/dropped(mob/user, slot, silent = FALSE)
	. = ..()
	if(!QDELETED(home) && loc != home)
		forceMove(home)

/obj/item/mech_hand_controller/mob_can_equip(mob/user, slot, disable_warning, bypass_equip_delay_self, bypass_obscured, bypass_incapacitated)
	return user == home?.pilot && (slot & ITEM_SLOT_HANDS) && ..()

/obj/item/mech_hand_controller/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change)
	. = ..()
	if(home?.grip_arm && arm_slot == home.grip_arm.mount_slot && old_loc == home.pilot && loc != old_loc)
		home.pilot?.stop_pulling()
	if(!QDELETED(home) && loc && loc != home && loc != home.pilot)
		forceMove(home)

/obj/item/mech_hand_controller/proc/working_arm(mob/living/carbon/human/user, active_only = TRUE)
	if(!home || !user || user.loc != home || !home.can_control(user) || loc != user || !home.actuator_enabled(MECH_LOAD_ARMS) || !home.neural_ready())
		return
	if(user.get_active_hand() != src && (active_only || user.get_inactive_hand() != src))
		return
	var/obj/item/modular_mech_part/arm = home.installed_part(arm_slot)
	if(arm?.is_operational())
		return arm

/// Use the physical reach of the chassis while keeping the two sides of the hatch distinct.
/mob/living/carbon/human/Adjacent(atom/neighbor, atom/target, atom/movable/mover)
	var/obj/structure/modular_mech/body = loc
	if(!istype(body) || body.pilot != src || !(isturf(neighbor) || isturf(neighbor?.loc)) || neighbor == body)
		return ..()
	var/obj/item/mech_hand_controller/controller = get_active_hand()
	if(istype(controller))
		return controller.working_arm(src) && body.boards[/obj/item/modular_mech_board] && body.available_charge() && body.in_front_arc(neighbor) && body.Adjacent(neighbor, target, mover)
	return body.through_open_hatch(neighbor) && body.Adjacent(neighbor, target, mover)
