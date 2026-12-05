/obj/structure/modular_mech/proc/grant_pilot_actions()
	var/list/types = list(
		/datum/action/innate/modular_mech/controller,
		/datum/action/innate/modular_mech/controller/right,
		/datum/action/innate/modular_mech/neural,
		/datum/action/innate/modular_mech/console,
		/datum/action/innate/modular_mech/hatch,
		/datum/action/innate/modular_mech/leave,
		/datum/action/innate/modular_mech/stand,
		/datum/action/innate/modular_mech/cargo,
	)
	if(visor)
		types += /datum/action/innate/modular_mech/visor
	var/obj/item/modular_mech_part/leg = installed_part(BODY_ZONE_L_LEG)
	if(leg?.series == "loader")
		types += /datum/action/innate/modular_mech/magnets
	for(var/action_type in types)
		var/datum/action/innate/modular_mech/action = new action_type(src)
		pilot_actions += action
		action.Grant(pilot)
	for(var/i in 1 to rail_slots)
		var/datum/action/innate/modular_mech/rail/action = new(src)
		action.index = i
		action.name = "Инструментальный рельс [i]"
		pilot_actions += action
		action.Grant(pilot)

/datum/action/innate/modular_mech
	button_icon = 'icons/mob/actions/actions_mecha.dmi'
	button_icon_state = "mech_misc"
	check_flags = AB_CHECK_CONSCIOUS | AB_CHECK_INCAPACITATED

/datum/action/innate/modular_mech/Activate()
	var/obj/structure/modular_mech/body = target
	if(istype(body) && body.can_control(owner))
		perform(body, owner)

/datum/action/innate/modular_mech/proc/perform(obj/structure/modular_mech/body, mob/living/carbon/human/user)
	return

/datum/action/innate/modular_mech/console
	name = "Бортовой терминал"
	desc = "Открыть приборы питания и органы управления кабины."
	button_icon_state = "mech_view_stats"

/datum/action/innate/modular_mech/console/perform(obj/structure/modular_mech/body, mob/living/carbon/human/user)
	body.ui_interact(user)

/datum/action/innate/modular_mech/neural
	name = "Питание нейросвязи"
	desc = "Переключить питание центрального модуля нейросвязи."

/datum/action/innate/modular_mech/neural/New(Target)
	..()
	UpdateButtonIcon()

/datum/action/innate/modular_mech/neural/UpdateButtonIcon()
	var/obj/structure/modular_mech/body = target
	button_icon_state = body?.neural_powered ? "mech_internals_on" : "mech_internals_off"
	name = body?.neural_powered ? "Отключить нейросвязь" : "Включить нейросвязь"
	return ..()

/datum/action/innate/modular_mech/neural/perform(obj/structure/modular_mech/body, mob/living/carbon/human/user)
	if(!body.set_neural_power(!body.neural_powered))
		body.balloon_alert(user, "проверьте платы и питание")

/datum/action/innate/modular_mech/controller
	name = "Левый контроллер"
	desc = "Взять контроллер в левую руку или вернуть его в держатель. Q разжимает манипулятор."
	button_icon = 'icons/mob/screen_gen.dmi'
	button_icon_state = "l_hand0"
	var/arm_slot = BODY_ZONE_L_ARM

/datum/action/innate/modular_mech/controller/right
	name = "Правый контроллер"
	desc = "Взять контроллер в правую руку или вернуть его в держатель. Q разжимает манипулятор."
	button_icon_state = "r_hand0"
	arm_slot = BODY_ZONE_R_ARM

/datum/action/innate/modular_mech/controller/perform(obj/structure/modular_mech/body, mob/living/carbon/human/user)
	for(var/obj/item/mech_hand_controller/controller as anything in body.controllers)
		if(controller.arm_slot != arm_slot)
			continue
		if(controller.loc == user)
			user.transfer_item_to_loc(controller, body, force = TRUE)
		else if(controller.loc == body)
			var/taken = arm_slot == BODY_ZONE_L_ARM ? user.put_in_l_hand(controller) : user.put_in_r_hand(controller)
			if(!taken)
				body.balloon_alert(user, "освободите руку")
		return

/datum/action/innate/modular_mech/hatch
	name = "Открыть или закрыть люк"
	button_icon_state = "mech_internals_on"

/datum/action/innate/modular_mech/hatch/perform(obj/structure/modular_mech/body, mob/living/carbon/human/user)
	body.operate_hatch(user, !body.hatch_open)

/datum/action/innate/modular_mech/leave
	name = "Покинуть мех"
	button_icon_state = "mech_eject"

/datum/action/innate/modular_mech/leave/perform(obj/structure/modular_mech/body, mob/living/carbon/human/user)
	if(!body.hatch_open)
		body.balloon_alert(user, "сначала откройте люк")
		return
	user.forceMove(get_turf(body))

/datum/action/innate/modular_mech/visor
	name = "Надеть или снять шлем меха"
	desc = "Камеры исправной головы дают круговой обзор при наличии питания."
	button_icon_state = "mech_zoom_on"

/datum/action/innate/modular_mech/visor/perform(obj/structure/modular_mech/body, mob/living/carbon/human/user)
	if(!body.visor)
		return
	if(user.head == body.visor)
		user.transfer_item_to_loc(body.visor, body, force = TRUE)
	else if(body.visor.loc == body)
		if(user.head || !user.equip_to_slot_if_possible(body.visor, ITEM_SLOT_HEAD))
			body.balloon_alert(user, "освободите голову")
			return
	body.update_pilot_view()

/datum/action/innate/modular_mech/stand
	name = "Поднять мех"
	button_icon_state = "mech_overload_off"

/datum/action/innate/modular_mech/stand/perform(obj/structure/modular_mech/body, mob/living/carbon/human/user)
	if(body.fallen && body.can_rise() && body.send_neural_command(0, MECH_LOAD_DRIVE) && do_after(user, 2 SECONDS, body) && body.can_control(user) && body.fallen && body.can_rise() && body.draw_power(2, MECH_LOAD_DRIVE))
		body.describe_action("поднимается", "поднимаетесь", "на ноги")
		body.fallen = FALSE
		body.transform = matrix()
		body.check_support()

/datum/action/innate/modular_mech/magnets
	name = "Переключить магнитные подкладки"
	button_icon_state = "mech_internals_off"

/datum/action/innate/modular_mech/magnets/perform(obj/structure/modular_mech/body, mob/living/carbon/human/user)
	body.set_magnets(user, !body.magnets_enabled)

/obj/structure/modular_mech/proc/set_magnets(mob/user, enabled)
	var/obj/item/modular_mech_part/leg = installed_part(BODY_ZONE_L_LEG)
	if(!can_control(user) || leg?.series != "loader")
		return FALSE
	if(magnets_enabled == enabled)
		return TRUE
	if(!can_rise() || !send_neural_command(0, MECH_LOAD_DRIVE))
		return FALSE
	magnets_enabled = enabled
	balloon_alert(user, enabled ? "магниты включены" : "магниты выключены")
	return TRUE

/datum/action/innate/modular_mech/cargo
	name = "Подобрать предмет в кабине"

/datum/action/innate/modular_mech/cargo/perform(obj/structure/modular_mech/body, mob/living/carbon/human/user)
	if(user.get_active_hand())
		body.balloon_alert(user, "освободите активную руку")
		return
	for(var/obj/item/item in body)
		if(body.is_loose_cargo(item) && user.put_in_active_hand(item))
			return
	body.balloon_alert(user, "пол кабины пуст")

/datum/action/innate/modular_mech/rail
	name = "Инструментальный рельс"
	desc = "Переложить инструмент между рельсом и активным манипулятором."
	button_icon_state = "mech_cycle_equip_off"
	var/index

/datum/action/innate/modular_mech/rail/perform(obj/structure/modular_mech/body, mob/living/carbon/human/user)
	var/obj/item/mech_hand_controller/controller = user.get_active_hand()
	if(!istype(controller))
		body.balloon_alert(user, "возьмите контроллер")
		return
	var/obj/item/modular_mech_part/arm = controller.working_arm(user)
	if(!arm || arm.fixed_tool_type || body.grip_arm == arm)
		return
	var/obj/item/tool = locate() in arm
	var/obj/item/mounted = body.rails[index]
	if(!tool && mounted && arm.begin_hand_command(CLICK_CD_RAPID))
		arm.hold_item(mounted)
	else if(istype(tool, /obj/item/crowbar/large/modular) && !mounted && arm.begin_hand_command(CLICK_CD_RAPID))
		if(user.transfer_item_to_loc(tool, body))
			body.rails[index] = tool
			body.describe_action("закрепляет", "закрепляете", "[tool.declent_ru(ACCUSATIVE)] на инструментальном рельсе")
