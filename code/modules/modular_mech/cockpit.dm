/datum/action/innate/modular_mech_console
	name = "Пульт меха"
	button_icon = 'icons/mob/actions/actions_mecha.dmi'
	button_icon_state = "mech_eject"
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_INCAPACITATED

/datum/action/innate/modular_mech_console/Activate()
	var/obj/structure/modular_mech/body = owner?.loc
	if(istype(body) && body.pilot == owner)
		body.ui_interact(owner)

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
	user.forceMove(src)
	pilot = user
	pilot.setDir(dir)
	RegisterSignal(pilot, COMSIG_ATOM_PRE_DIR_CHANGE, PROC_REF(keep_facing))
	RegisterSignal(pilot, COMSIG_ATOM_UPDATED_ICON, PROC_REF(update_pilot_image))
	if(!console_action)
		console_action = new
	console_action.Grant(pilot)
	if(!length(controllers))
		for(var/controller_type in list(/obj/item/mech_hand_controller, /obj/item/mech_hand_controller/right))
			var/obj/item/mech_hand_controller/controller = new controller_type(src)
			controller.home = src
			controllers += controller
	update_icon(UPDATE_OVERLAYS)
	ui_interact(pilot)
	return TRUE

/obj/structure/modular_mech/proc/keep_facing(datum/source, old_dir, new_dir)
	SIGNAL_HANDLER
	if(new_dir != dir)
		return COMPONENT_ATOM_BLOCK_DIR_CHANGE

/obj/structure/modular_mech/proc/update_pilot_image()
	SIGNAL_HANDLER
	if(hatch_open)
		update_icon(UPDATE_OVERLAYS)

/obj/structure/modular_mech/proc/release_pilot()
	var/mob/living/carbon/human/leaving = pilot
	pilot = null
	UnregisterSignal(leaving, list(COMSIG_ATOM_PRE_DIR_CHANGE, COMSIG_ATOM_UPDATED_ICON))
	console_action?.Remove(leaving)
	for(var/obj/item/mech_hand_controller/controller as anything in controllers)
		if(controller.loc == leaving)
			leaving.transfer_item_to_loc(controller, src, force = TRUE)
	SStgui.close_user_uis(leaving, src)

/obj/structure/modular_mech/force_eject_occupant(mob/target)
	if(target == pilot)
		target.forceMove(get_turf(src))

/obj/structure/modular_mech/container_resist_act(mob/living/user)
	if(user == pilot && !user.incapacitated)
		hatch_open = TRUE
		user.forceMove(get_turf(src))
		update_icon()

/obj/structure/modular_mech/attack_hand(mob/living/user, list/modifiers)
	if(user == pilot)
		ui_interact(user)
		return
	if(!ishuman(user) || user.incapacitated || !user.Adjacent(src))
		return
	if(user.a_intent == INTENT_GRAB && !user.get_active_hand() && hatch_open && pilot)
		var/mob/living/carbon/human/occupant = pilot
		if(do_after(user, 2 SECONDS, src) && hatch_open && pilot == occupant && user.Adjacent(src) && !user.get_active_hand())
			occupant.forceMove(get_turf(src))
			if(occupant.grabbedby(user, supress_message = TRUE) && user.grab_state == GRAB_PASSIVE)
				occupant.grabbedby(user)
		return
	if(!pilot && hatch_open)
		board_mech(user)

/obj/structure/modular_mech/crowbar_act(mob/living/user, obj/item/tool)
	if(hatch_open || user == pilot)
		return FALSE
	var/heavy_tool = istype(tool, /obj/item/crowbar/large/modular)
	if(!heavy_tool && boards[/obj/item/modular_mech_board] && available_charge())
		balloon_alert(user, "привод люка под напряжением")
		return TRUE
	if(tool.use_tool(src, user, 2 SECONDS, volume = tool.tool_volume) && (heavy_tool || !(boards[/obj/item/modular_mech_board] && available_charge())))
		hatch_open = TRUE
		update_icon()
	return TRUE

/obj/structure/modular_mech/ui_state(mob/user)
	return GLOB.contained_state

/obj/structure/modular_mech/ui_interact(mob/user, datum/tgui/ui = null)
	if(user != pilot || !user.client)
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ModularMechCockpit", "Кабина меха")
		ui.open()

/obj/structure/modular_mech/ui_data(mob/user)
	var/list/cargo = list()
	for(var/obj/item/item in contents)
		if(is_loose_cargo(item))
			cargo += list(list("id" = item.UID(), "name" = item.declent_ru(NOMINATIVE)))
	var/obj/item/modular_mech_part/leg = installed_part(BODY_ZONE_L_LEG)
	var/list/rail_names = list()
	for(var/i in 1 to rail_slots)
		var/obj/item/mounted = rails[i]
		rail_names += mounted ? mounted.declent_ru(NOMINATIVE) : "свободен"
	return list(
		"open" = hatch_open, "fallen" = fallen, "hardware" = hardware_summary(),
		"cargo" = cargo, "rails" = rail_names, "strafe" = strafe,
		"canStrafe" = (leg?.series in list("light", "spiderlegs")),
		"canKick" = (leg?.series in list("loader", "combat")),
		"hasMagnets" = (leg?.series == "loader"), "magnets" = magnets_enabled,
	)

/obj/structure/modular_mech/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE
	var/mob/living/carbon/human/user = ui.user
	if(user != pilot || user.loc != src || user.incapacitated)
		return FALSE
	switch(action)
		if("kick")
			return kick_obstacle(user)
		if("magnets")
			var/obj/item/modular_mech_part/leg = installed_part(BODY_ZONE_L_LEG)
			if(leg?.series != "loader" || !can_rise())
				return FALSE
			magnets_enabled = !magnets_enabled
		if("hatch")
			hatch_open = !hatch_open
			update_icon()
		if("leave")
			if(!hatch_open)
				return FALSE
			user.forceMove(get_turf(src))
		if("stand")
			if(!fallen || !can_rise() || !do_after(user, 2 SECONDS, src) || user != pilot || !fallen || !can_rise() || !draw_power(2))
				return FALSE
			fallen = FALSE
			transform = matrix()
			check_support()
		if("strafe")
			var/obj/item/modular_mech_part/leg = installed_part(BODY_ZONE_L_LEG)
			if(!(leg?.series in list("light", "spiderlegs")))
				return FALSE
			strafe = !strafe
		if("controller")
			for(var/obj/item/mech_hand_controller/controller as anything in controllers)
				if(controller.arm_slot == params["slot"])
					if(controller.loc == src)
						user.put_in_active_hand(controller)
					else if(controller.loc == user)
						user.drop_item_ground(controller)
					break
		if("cargo")
			var/obj/item/item = locateUID(params["id"])
			if(!istype(item) || item.loc != src || !is_loose_cargo(item))
				return FALSE
			user.put_in_active_hand(item)
		if("rail")
			var/index = params["index"]
			var/obj/item/mech_hand_controller/controller = user.get_active_hand()
			if(!istype(controller) || !isnum(index) || index != round(index) || index < 1 || index > rail_slots)
				return FALSE
			var/obj/item/modular_mech_part/arm = controller.working_arm(user)
			if(!arm || arm.fixed_tool_type)
				return FALSE
			var/obj/item/tool = locate() in arm
			var/obj/item/mounted = rails[index]
			if(!tool && mounted && draw_power(1))
				mounted.forceMove(arm)
			else if(istype(tool, /obj/item/crowbar/large/modular) && !mounted && draw_power(1))
				tool.forceMove(src)
				rails[index] = tool
			else
				return FALSE
		else
			return FALSE
	return TRUE

/obj/structure/modular_mech/proc/can_rise()
	var/obj/item/modular_mech_part/left = installed_part(BODY_ZONE_L_LEG)
	var/obj/item/modular_mech_part/right = installed_part(BODY_ZONE_R_LEG)
	return left?.is_operational() && right?.is_operational() && boards[/obj/item/modular_mech_board/drive] && boards[/obj/item/modular_mech_board] && available_charge() >= 2

/obj/item/mech_hand_controller
	name = "tethered mech controller"
	desc = "Проводной контроллер руки меха. Отпустите его, чтобы вернуть в держатель."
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

/obj/item/mech_hand_controller/on_thrown(mob/living/carbon/user, atom/target)
	user.drop_item_ground(src)
	return null

/obj/item/mech_hand_controller/mob_can_equip(mob/user, slot, disable_warning, bypass_equip_delay_self, bypass_obscured, bypass_incapacitated)
	return user == home?.pilot && (slot & ITEM_SLOT_HANDS) && ..()

/obj/item/mech_hand_controller/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change)
	. = ..()
	if(!QDELETED(home) && loc && loc != home && loc != home.pilot)
		forceMove(home)

/obj/item/mech_hand_controller/attack_self(mob/user)
	if(user == home?.pilot)
		home.ui_interact(user)

/obj/item/mech_hand_controller/proc/working_arm(mob/living/carbon/human/user)
	if(!home || user != home.pilot || loc != user || user.get_active_hand() != src || !home.boards[/obj/item/modular_mech_board/manipulation])
		return
	var/obj/item/modular_mech_part/arm = home.installed_part(arm_slot)
	if(arm?.is_operational())
		return arm

/obj/item/mech_hand_controller/proc/operate(mob/living/carbon/human/user, atom/target, list/modifiers)
	if(!home || target == home || !(isturf(target) || isturf(target.loc)) || !home.Adjacent(target))
		return
	var/obj/item/modular_mech_part/arm = working_arm(user)
	if(!arm || !home.draw_power(1))
		home.balloon_alert(user, "манипулятор недоступен")
		return
	user.changeNext_move(CLICK_CD_MELEE)
	var/obj/item/held = locate() in arm
	if(held)
		if(isturf(target) && LAZYACCESS(modifiers, RIGHT_CLICK) && !arm.fixed_tool_type)
			held.forceMove(target)
		else
			held.melee_attack_chain(user, target, modifiers)
		return
	if(isitem(target))
		var/obj/item/item = target
		if(!item.anchored && !(item.item_flags & ABSTRACT))
			item.forceMove(arm)
		return
	if(istype(target, /obj/structure/modular_mech))
		var/obj/structure/modular_mech/other = target
		if(!other.hatch_open && arm.series == "heavy")
			other.hatch_open = TRUE
			other.update_icon()
			return
		if(other.hatch_open && other.pilot && user.a_intent == INTENT_GRAB)
			var/mob/living/carbon/human/occupant = other.pilot
			if(do_after(user, 0.5 SECONDS, other) && home?.pilot == user && user.get_active_hand() == src && arm == home.installed_part(arm_slot) && arm.is_operational() && home.Adjacent(other) && other.hatch_open && other.pilot == occupant)
				occupant.forceMove(get_turf(other))
			return
	if(isobj(target))
		var/obj/object = target
		object.attack_hand(user, modifiers)
	else if(isliving(target) && user.a_intent == INTENT_HARM && !GLOB.pacifism_after_gt && !HAS_TRAIT(user, TRAIT_PACIFISM))
		var/mob/living/victim = target
		victim.apply_damage(15, BRUTE, user.zone_selected)
		add_attack_logs(user, victim, "Hit with a modular mech manipulator")
