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
	var/static/list/slot_names = list(BODY_ZONE_CHEST = "Корпус", BODY_ZONE_HEAD = "Голова", BODY_ZONE_L_ARM = "Левая рука", BODY_ZONE_R_ARM = "Правая рука", BODY_ZONE_L_LEG = "Левая нога", BODY_ZONE_R_LEG = "Правая нога")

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
	if(!body || body.frame_destroyed || (part.mount_slot == BODY_ZONE_HEAD && !body.accepts_head))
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
	if(chassis && (istype(used, /obj/item/stack/sheet/mineral/plasma) || istype(used, /obj/item/stack/sheet/mineral/uranium)))
		return chassis.fuel_reactor(used, user)
	return ..()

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
	for(var/slot in slot_names)
		if(slot == BODY_ZONE_HEAD && chassis && !chassis.accepts_head)
			continue
		var/list/row = list("slot" = slot, "label" = slot_names[slot])
		var/obj/item/modular_mech_part/part
		var/obj/frame
		if(slot == BODY_ZONE_CHEST)
			frame = chassis
		else
			part = part_at(slot)
			frame = part
		if(frame)
			var/atom/movable/mech_module_bay/bay = part ? part.module_bay : chassis.module_bay
			var/list/modules = part ? bay.contents : chassis.torso_components()
			row += bay.scan_components(modules)
			row["uid"] = frame.UID()
			row["sprite"] = part ? mech_sprite(part.icon, part.icon_state) : mech_sprite('icons/obj/mecha/modular_parts_items.dmi', "[chassis.series]_body")
			row["name"] = frame.declent_ru(NOMINATIVE)
			row["staged"] = part?.loc == src
			row["mount"] = part ? (part.mounted ? (part.wired ? "Подключена" : "Закреплена") : "На лесах") : "На опорах"
		rows += list(row)
	var/obj/item/tool = user.get_active_hand()
	return list("body" = chassis?.UID(), "failed" = chassis?.frame_destroyed, "slots" = rows, "tool" = tool?.declent_ru(NOMINATIVE), "canService" = can_service(user))

/obj/structure/mech_scaffold/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE
	var/mob/living/user = ui.user
	if(!can_service(user))
		return FALSE
	if(params["body"] != chassis?.UID())
		return FALSE
	switch(action)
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
		if("work")
			var/slot = params["slot"]
			if(!(slot in slot_names) || (slot == BODY_ZONE_HEAD && chassis && !chassis.accepts_head))
				return FALSE
			var/obj/frame = slot == BODY_ZONE_CHEST ? chassis : part_at(slot)
			if(params["uid"] != frame?.UID())
				return FALSE
			if(!frame)
				var/obj/item/modular_mech_part/part = user.get_active_hand()
				return istype(part) && part.mount_slot == slot && item_interaction(user, part) == ITEM_INTERACT_SUCCESS
			var/obj/item/module
			if(params["module"])
				module = locateUID(params["module"])
				if(!istype(module) || QDELETED(module))
					return FALSE
			if(!work_on(frame, user, module))
				balloon_alert(user, "проверьте инструмент и состояние узла")
				return FALSE
			chassis?.update_icon(UPDATE_OVERLAYS)
			update_icon(UPDATE_OVERLAYS)
			return TRUE
	return FALSE
