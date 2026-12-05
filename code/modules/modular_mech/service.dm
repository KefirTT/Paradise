/// Use the active hand on the same physical part that is displayed in the scaffold.
/obj/structure/mech_scaffold/proc/can_service(mob/living/user)
	return ishuman(user) && !user.incapacitated && isturf(user.loc) && user.Adjacent(src)

/obj/structure/mech_scaffold/proc/service_target_valid(obj/structure/modular_mech/body, obj/frame, mob/living/user, obj/item/tool)
	if(!can_service(user) || QDELETED(body) || chassis != body || body.frame_destroyed || QDELETED(frame) || user.get_active_hand() != tool)
		return FALSE
	if(frame == body)
		return TRUE
	var/obj/item/modular_mech_part/part = frame
	return istype(part) && part_at(part.mount_slot) == part

/obj/structure/mech_scaffold/proc/work_on(obj/frame, mob/living/user, obj/item/module)
	var/obj/item/tool = user.get_active_hand()
	var/obj/item/modular_mech_part/part = astype(frame)
	if(!tool && !module && part?.loc == src && !part.module_bay.servicing && can_service(user))
		part.forceMove(user.drop_location())
		user.put_in_hands(part)
		return TRUE
	if(!service_target_valid(chassis, frame, user, tool))
		return FALSE
	var/atom/movable/mech_module_bay/bay = part ? part.module_bay : chassis.module_bay
	if(bay.servicing)
		return FALSE
	if(module)
		if(!bay.accessible() || !bay.contains_module(module))
			return FALSE
		return service_module(bay, module, tool, user)
	if(!tool)
		return FALSE
	if(istype(tool, /obj/item/mech_small_module))
		return bay.install(tool, user) == ITEM_INTERACT_SUCCESS
	if(!part && (istype(tool, /obj/item/modular_mech_board) || istype(tool, /obj/item/mech_large_module) || istype(tool, /obj/item/mech_power_rod)))
		return chassis.install_hardware(tool, user) == ITEM_INTERACT_SUCCESS
	if(istype(tool, /obj/item/stack/sheet/plasteel))
		var/obj/item/stack/sheets = tool
		if(bay.plate_integrity > 0 || !sheets.use(4))
			return FALSE
		bay.plate_integrity = bay.max_plate_integrity
		bay.panel_open = TRUE
		return TRUE
	if(istype(tool, /obj/item/stack/cable_coil))
		if(part?.mounted && !part.wired && bay.accessible())
			if(!tool.use(1))
				return FALSE
			part.wired = TRUE
			return TRUE
		return repair(bay, frame, tool, user)
	switch(tool.tool_behaviour)
		if(TOOL_WRENCH)
			if(!part || part.wired || !fits(part, chassis))
				return FALSE
			if(part.mounted)
				part.forceMove(src)
			else
				part.forceMove(chassis)
				part.mounted = TRUE
		if(TOOL_SCREWDRIVER)
			if(bay.plate_integrity <= 0)
				return FALSE
			bay.panel_open = !bay.panel_open
		if(TOOL_WIRECUTTER)
			if(!part?.wired || !bay.accessible())
				return FALSE
			part.wired = FALSE
		if(TOOL_WELDER)
			return repair(bay, frame, tool, user, TRUE)
		else
			return FALSE
	tool.play_tool_sound(src)
	return TRUE

/obj/structure/mech_scaffold/proc/service_module(atom/movable/mech_module_bay/bay, obj/item/module, obj/item/tool, mob/living/user)
	var/obj/item/modular_mech_board/board = astype(module)
	var/obj/item/mech_power_rod/rod = astype(module)
	var/unwired = (module in bay.disconnected)
	if(istype(tool, /obj/item/stack/cable_coil))
		if(!unwired)
			return repair(bay, module, tool, user)
		if(!tool.use(1))
			return FALSE
		bay.disconnected -= module
		if(board || rod)
			module.forceMove(chassis)
			if(board)
				chassis.boards[board.board_slot] = board
			else
				chassis.rods += rod
		bay.refresh_armor()
		chassis.power_supply_changed()
		return TRUE
	var/obj/item/mech_small_module/small = astype(module)
	if(small?.integral || istype(module, /obj/item/mech_factory_module))
		return FALSE
	var/obj/item/mech_large_module/reactor/reactor = astype(module)
	if(reactor && !reactor.can_unmount())
		return FALSE
	switch(tool?.tool_behaviour)
		if(TOOL_WIRECUTTER)
			if(unwired)
				return FALSE
			if(reactor)
				reactor.set_running(FALSE, chassis)
			if(board || rod)
				module.forceMove(bay)
			bay.disconnected |= module
			bay.refresh_armor()
		if(TOOL_CROWBAR)
			if(!unwired)
				return FALSE
			module.forceMove(user.drop_location())
			user.put_in_hands(module)
		else
			return FALSE
	tool.play_tool_sound(src)
	return TRUE

/obj/structure/mech_scaffold/proc/can_repair(obj/structure/modular_mech/body, atom/movable/mech_module_bay/bay, obj/target, mob/living/user, obj/item/tool, plate)
	if(QDELETED(bay) || QDELETED(target) || !service_target_valid(body, bay.loc, user, tool))
		return FALSE
	if(plate)
		return bay.plate_integrity > 0 && bay.plate_integrity < bay.max_plate_integrity
	if(target != bay.loc && (!bay.accessible() || !bay.contains_module(target)))
		return FALSE
	return !istype(target, /obj/item/mech_small_module/armor) && target.get_integrity() > 0 && target.get_integrity() < target.max_integrity

/obj/structure/mech_scaffold/proc/repair(atom/movable/mech_module_bay/bay, obj/target, obj/item/tool, mob/living/user, plate = FALSE)
	if(!can_repair(chassis, bay, target, user, tool, plate))
		return FALSE
	bay.servicing = TRUE
	var/datum/callback/check = CALLBACK(src, PROC_REF(can_repair), chassis, bay, target, user, tool, plate)
	var/done
	if(plate)
		done = tool.use_tool(src, user, 2 SECONDS, amount = 1, volume = tool.tool_volume, extra_checks = check)
	else
		done = do_after(user, 1 SECONDS, src, DEFAULT_DOAFTER_IGNORE | DA_IGNORE_SLOWDOWNS, extra_checks = check) && check.Invoke() && tool.use(1)
	if(QDELETED(bay))
		return FALSE
	bay.servicing = FALSE
	if(!done)
		return FALSE
	if(plate)
		bay.plate_integrity = min(bay.max_plate_integrity, bay.plate_integrity + 20)
	else
		target.repair_damage(10)
	return TRUE
