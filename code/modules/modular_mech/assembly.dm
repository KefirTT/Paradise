/datum/crafting_recipe/modular_mech_scaffold
	name = "Обслуживающие леса для меха"
	result = /obj/structure/mech_scaffold
	reqs = list(/obj/item/stack/sheet/metal = 5, /obj/item/stack/rods = 4)
	time = 4 SECONDS
	category = CAT_ROBOT

/obj/structure/mech_scaffold
	name = "mech maintenance scaffold"
	desc = "На леса можно забраться. Перетащите корпус на леса, вставьте детали и откройте монтажный интерфейс пустой рукой."
	icon = 'icons/obj/structures/rack.dmi'
	icon_state = "rack"
	anchored = TRUE
	density = TRUE
	var/obj/structure/modular_mech/chassis
	var/static/list/slot_names = list(BODY_ZONE_HEAD = "Голова", BODY_ZONE_L_ARM = "Левая рука", BODY_ZONE_R_ARM = "Правая рука", BODY_ZONE_L_LEG = "Левая нога", BODY_ZONE_R_LEG = "Правая нога")

/obj/structure/mech_scaffold/get_ru_names()
	return alist(NOMINATIVE = "обслуживающие леса", GENITIVE = "обслуживающих лесов", DATIVE = "обслуживающим лесам", ACCUSATIVE = "обслуживающие леса", INSTRUMENTAL = "обслуживающими лесами", PREPOSITIONAL = "обслуживающих лесах")

/obj/structure/mech_scaffold/ComponentInitialize()
	. = ..()
	AddElement(/datum/element/climbable)
	AddElement(/datum/element/elevation, pixel_shift = 12)

/obj/structure/mech_scaffold/Destroy()
	var/turf/ground = get_turf(src)
	if(ground)
		for(var/atom/movable/part in contents)
			part.forceMove(ground)
	chassis = null
	return ..()

/obj/structure/mech_scaffold/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == chassis)
		chassis = null
		var/obj/structure/modular_mech/released = gone
		released.check_support()
	if(!QDELETED(src))
		update_icon(UPDATE_OVERLAYS)

/obj/structure/mech_scaffold/update_overlays()
	. = ..()
	if(chassis)
		var/mutable_appearance/body = new(chassis.appearance)
		body.layer = FLOAT_LAYER
		body.plane = FLOAT_PLANE
		body.pixel_x = 0
		body.pixel_y = 0
		body.transform = matrix().Translate(-8, 0)
		. += body
	for(var/obj/item/modular_mech_part/part in contents)
		var/mutable_appearance/staged = part.mounted_image()
		staged.transform = matrix().Translate(-8, 0)
		staged.alpha = 145
		. += staged

/obj/structure/mech_scaffold/proc/part_at(slot)
	RETURN_TYPE(/obj/item/modular_mech_part)
	for(var/obj/item/modular_mech_part/part in contents)
		if(part.mount_slot == slot)
			return part
	return chassis?.installed_part(slot)

/obj/structure/mech_scaffold/proc/fits(obj/item/modular_mech_part/part, obj/structure/modular_mech/body)
	if(!body || (part.mount_slot == BODY_ZONE_HEAD && !body.accepts_head))
		return FALSE
	if(part.is_leg())
		var/other_slot = part.mount_slot == BODY_ZONE_L_LEG ? BODY_ZONE_R_LEG : BODY_ZONE_L_LEG
		var/obj/item/modular_mech_part/other = part_at(other_slot) || body.installed_part(other_slot)
		if(other && other.series != part.series)
			return FALSE
	return TRUE

/obj/structure/mech_scaffold/proc/can_dock(obj/structure/modular_mech/body, mob/living/user)
	if(chassis || QDELETED(body) || body.pilot || !isturf(body.loc) || !user.Adjacent(src) || !user.Adjacent(body) || !Adjacent(body) || user.incapacitated)
		return FALSE
	for(var/obj/item/modular_mech_part/staged in contents)
		if(body.installed_part(staged.mount_slot) || !fits(staged, body))
			return FALSE
	return TRUE

/obj/structure/mech_scaffold/proc/dock(obj/structure/modular_mech/body, mob/living/user)
	if(!can_dock(body, user))
		return FALSE
	if(!do_after(user, 2 SECONDS, src) || !can_dock(body, user))
		return FALSE
	body.forceMove(src)
	chassis = body
	body.fallen = FALSE
	body.transform = matrix()
	body.setDir(SOUTH)
	update_icon(UPDATE_OVERLAYS)
	return TRUE

/obj/structure/mech_scaffold/mouse_drop_receive(atom/movable/dropped, mob/living/user, params)
	if(istype(dropped, /obj/structure/modular_mech) && ishuman(user))
		dock(dropped, user)
		return
	return ..()

/obj/structure/mech_scaffold/item_interaction(mob/living/user, obj/item/used, list/modifiers)
	if(istype(used, /obj/item/modular_mech_part))
		var/obj/item/modular_mech_part/part = used
		if(part_at(part.mount_slot) || !fits(part, chassis))
			balloon_alert(user, "нет подходящего свободного места")
			return ITEM_INTERACT_BLOCKING
		if(!user.transfer_item_to_loc(part, src))
			return ITEM_INTERACT_BLOCKING
		update_icon(UPDATE_OVERLAYS)
		return ITEM_INTERACT_SUCCESS
	if(chassis && (istype(used, /obj/item/modular_mech_board) || istype(used, /obj/item/mech_power_rod)))
		return chassis.install_hardware(used, user)
	return ..()

/obj/structure/mech_scaffold/proc/work_on(obj/item/modular_mech_part/part, mob/living/user)
	if(!chassis || !part || part != part_at(part.mount_slot))
		return FALSE
	var/obj/item/tool = user.get_active_hand()
	switch(part.mount_stage)
		if(MECH_PART_STAGED)
			if(tool?.tool_behaviour != TOOL_WRENCH || !fits(part, chassis) || chassis.installed_part(part.mount_slot))
				return FALSE
			part.forceMove(chassis)
			part.mount_stage = MECH_PART_BOLTED
		if(MECH_PART_BOLTED, MECH_PART_WIRED)
			if(tool?.tool_behaviour != TOOL_SCREWDRIVER)
				return FALSE
			part.mount_stage++
		if(MECH_PART_PANEL_OPEN)
			var/obj/item/stack/cable_coil/cable = tool
			if(!istype(cable) || !cable.use(1))
				return FALSE
			part.mount_stage = MECH_PART_WIRED
		else
			return FALSE
	if(!QDELETED(tool))
		tool.play_tool_sound(src)
	chassis.update_icon(UPDATE_OVERLAYS)
	update_icon(UPDATE_OVERLAYS)
	return TRUE

/obj/structure/mech_scaffold/ui_state(mob/user)
	return GLOB.physical_state

/obj/structure/mech_scaffold/attack_hand(mob/living/user, list/modifiers)
	if(..() || !ishuman(user) || !user.Adjacent(src))
		return
	ui_interact(user)

/obj/structure/mech_scaffold/ui_interact(mob/user, datum/tgui/ui = null)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "MechScaffold", "Обслуживающие леса")
		ui.open()

/obj/structure/mech_scaffold/ui_data(mob/user)
	var/list/rows = list()
	var/static/list/stages = list("На лесах", "Закреплено", "Панель открыта", "Подключено", "Готово")
	var/static/list/steps = list("Гаечный ключ", "Отвёртка", "Подключить кабель", "Закрыть отвёрткой")
	for(var/slot in slot_names)
		var/obj/item/modular_mech_part/part = part_at(slot)
		var/list/row = list("slot" = slot, "label" = slot_names[slot])
		if(part)
			row["part"] = part.declent_ru(NOMINATIVE)
			row["stage"] = stages[part.mount_stage + 1]
			row["uid"] = part.UID()
			row["loose"] = part.loc == src
			if(part.mount_stage < MECH_PART_READY && chassis)
				row["next"] = steps[part.mount_stage + 1]
		rows += list(row)
	var/list/hardware = list()
	if(chassis)
		for(var/obj/item/item in chassis)
			if(chassis.boards[item.type] == item || (item in chassis.rods))
				hardware += list(list("id" = item.UID(), "name" = item.declent_ru(NOMINATIVE)))
	return list("body" = chassis?.declent_ru(NOMINATIVE), "slots" = rows, "power" = chassis?.hardware_summary(), "hardware" = hardware)

/obj/structure/mech_scaffold/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE
	var/mob/living/user = ui.user
	if(!ishuman(user) || !user.Adjacent(src) || user.incapacitated || !isturf(user.loc))
		return FALSE
	switch(action)
		if("ejectHardware")
			var/obj/item/item = locateUID(params["id"])
			if(!chassis || !istype(item) || item.loc != chassis || !(chassis.boards[item.type] == item || (item in chassis.rods)))
				return FALSE
			item.forceMove(get_turf(user))
			user.put_in_hands(item)
			return TRUE
		if("load")
			for(var/obj/structure/modular_mech/body in range(1, src))
				if(can_dock(body, user))
					return dock(body, user)
			balloon_alert(user, "подведите свободный корпус")
		if("release")
			if(!chassis)
				return FALSE
			for(var/direction in GLOB.cardinal)
				var/turf/output = get_step(src, direction)
				if(output && !output.is_blocked_turf())
					chassis.forceMove(output)
					return TRUE
			balloon_alert(user, "освободите место рядом")
		if("work", "remove")
			var/obj/item/modular_mech_part/part = part_at(params["slot"])
			if(!part || part.UID() != params["uid"])
				return FALSE
			if(action == "remove" && part.loc == src)
				part.forceMove(get_turf(user))
				user.put_in_hands(part)
				return TRUE
			if(action == "work")
				if(work_on(part, user))
					return TRUE
				balloon_alert(user, "проверьте инструмент в активной руке")
	return FALSE
