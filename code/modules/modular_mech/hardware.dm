/obj/item/mech_power_rod
	name = "mech battery cassette"
	desc = "Кассета питания на три стандартные батареи. Используйте в руке, чтобы вынуть батарею."
	icon = 'icons/obj/engines_and_power/power.dmi'
	icon_state = "cell"
	w_class = WEIGHT_CLASS_BULKY

/obj/item/crowbar/large/modular
	name = "heavy mech pry bar"
	desc = "Полноразмерный рычаг для манипулятора. Помещается на инструментальный рельс меха."
	w_class = WEIGHT_CLASS_GIGANTIC
	item_flags = parent_type::item_flags | NOPICKUP

/obj/item/crowbar/large/modular/get_ru_names()
	return alist(NOMINATIVE = "тяжёлый лом меха", GENITIVE = "тяжёлого лома меха", DATIVE = "тяжёлому лому меха", ACCUSATIVE = "тяжёлый лом меха", INSTRUMENTAL = "тяжёлым ломом меха", PREPOSITIONAL = "тяжёлом ломе меха")

/obj/item/crowbar/large/modular/can_pickup(mob/user)
	return FALSE

/obj/item/crowbar/large/modular/can_enter_storage(obj/item/storage/storage, mob/user)
	return FALSE

/obj/item/mech_power_rod/get_ru_names()
	return alist(NOMINATIVE = "кассета питания меха", GENITIVE = "кассеты питания меха", DATIVE = "кассете питания меха", ACCUSATIVE = "кассету питания меха", INSTRUMENTAL = "кассетой питания меха", PREPOSITIONAL = "кассете питания меха")

/obj/item/mech_power_rod/item_interaction(mob/living/user, obj/item/used, list/modifiers)
	if(!istype(used, /obj/item/stock_parts/cell))
		return ..()
	if(length(contents) >= 3 || !user.transfer_item_to_loc(used, src))
		return ITEM_INTERACT_BLOCKING
	return ITEM_INTERACT_SUCCESS

/obj/item/mech_power_rod/attack_self(mob/user)
	for(var/obj/item/stock_parts/cell/cell in contents)
		cell.forceMove(user.drop_location())
		user.put_in_hands(cell)
		break

/obj/item/mech_power_rod/examine(mob/user)
	. = ..()
	. += span_notice("Батарей в кассете: [length(contents)]/3.")

/obj/item/modular_mech_board
	name = "mech power distribution board"
	desc = "Распределяет питание кассет между узлами меха."
	icon = 'icons/obj/module.dmi'
	icon_state = "mainboard"
	var/function_name = "питание"

/obj/item/modular_mech_board/get_ru_names()
	var/label = " ([function_name])"
	return alist(NOMINATIVE = "плата меха[label]", GENITIVE = "платы меха[label]", DATIVE = "плате меха[label]", ACCUSATIVE = "плату меха[label]", INSTRUMENTAL = "платой меха[label]", PREPOSITIONAL = "плате меха[label]")

/obj/item/modular_mech_board/drive
	name = "mech drive board"
	desc = "Управляет приводами ходовой части."
	function_name = "ходовая"

/obj/item/modular_mech_board/manipulation
	name = "mech manipulator board"
	desc = "Передаёт действия контроллеров на руки меха."
	function_name = "манипуляторы"

/obj/structure/modular_mech/proc/install_hardware(obj/item/item, mob/living/user)
	if(istype(item, /obj/item/modular_mech_board))
		if(boards[item.type])
			balloon_alert(user, "такая плата уже установлена")
			return ITEM_INTERACT_BLOCKING
		if(!user.transfer_item_to_loc(item, src))
			return ITEM_INTERACT_BLOCKING
		boards[item.type] = item
	else if(istype(item, /obj/item/mech_power_rod))
		if(length(rods) >= rod_slots)
			balloon_alert(user, "гнёзда кассет заняты")
			return ITEM_INTERACT_BLOCKING
		if(!user.transfer_item_to_loc(item, src))
			return ITEM_INTERACT_BLOCKING
		rods += item
	else
		return NONE
	return ITEM_INTERACT_SUCCESS

/obj/structure/modular_mech/proc/hardware_summary()
	var/list/names = list()
	for(var/key in boards)
		var/obj/item/modular_mech_board/board = boards[key]
		names += board.function_name
	return "Платы: [length(names) ? jointext(names, ", ") : "нет"]. Кассеты: [length(rods)]/[rod_slots]. Заряд: [available_charge()]."

/obj/structure/modular_mech/proc/available_charge()
	var/amount = 0
	for(var/obj/item/mech_power_rod/rod as anything in rods)
		for(var/obj/item/stock_parts/cell/cell in rod)
			amount += cell.charge
	return amount

/obj/structure/modular_mech/proc/draw_power(amount)
	if(!boards[/obj/item/modular_mech_board] || available_charge() < amount)
		return FALSE
	for(var/obj/item/mech_power_rod/rod as anything in rods)
		for(var/obj/item/stock_parts/cell/cell in rod)
			var/share = min(amount, cell.charge)
			if(share && !cell.use(share))
				return FALSE
			amount -= share
			if(!amount)
				if(!cell.charge)
					check_support()
				return TRUE
	return FALSE
