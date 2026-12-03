/obj/item/mech_power_rod
	max_integrity = 130
	name = "mech battery cassette"
	desc = "Кассета питания на четыре стандартные батареи. Используйте в руке, чтобы вынуть батарею."
	icon = 'icons/obj/mecha/mech_power_rod.dmi'
	icon_state = "cassette_0"
	item_state = "cell"
	w_class = WEIGHT_CLASS_BULKY

/obj/item/crowbar/large/modular
	name = "heavy mech pry bar"
	desc = "Полноразмерный рычаг для манипулятора. Помещается на инструментальный рельс меха."
	w_class = WEIGHT_CLASS_GIGANTIC
	item_flags = parent_type::item_flags | NOPICKUP

/obj/item/crowbar/large/modular/get_ru_names()
	return alist(NOMINATIVE = "тяжёлый лом меха", GENITIVE = "тяжёлого лома меха", DATIVE = "тяжёлому лому меха", ACCUSATIVE = "тяжёлый лом меха", INSTRUMENTAL = "тяжёлым ломом меха", PREPOSITIONAL = "тяжёлом ломе меха")

/obj/item/crowbar/large/modular/can_pickup(mob/user)
	return !!user.active_mech_arm()

/obj/item/crowbar/large/modular/can_enter_storage(obj/item/storage/storage, mob/user)
	return FALSE

/obj/item/mech_power_rod/get_ru_names()
	return alist(NOMINATIVE = "кассета питания меха", GENITIVE = "кассеты питания меха", DATIVE = "кассете питания меха", ACCUSATIVE = "кассету питания меха", INSTRUMENTAL = "кассетой питания меха", PREPOSITIONAL = "кассете питания меха")

/obj/item/mech_power_rod/Initialize(mapload)
	. = ..()
	RegisterSignals(src, list(COMSIG_ATOM_ENTERED, COMSIG_ATOM_EXITED, COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON), PROC_REF(on_cell_changed))
	update_icon(UPDATE_ICON_STATE)

/obj/item/mech_power_rod/proc/on_cell_changed(datum/source, atom/movable/changed)
	SIGNAL_HANDLER
	if(istype(changed, /obj/item/stock_parts/cell))
		update_icon(UPDATE_ICON_STATE)

/obj/item/mech_power_rod/proc/cell_count()
	return count_by_type(contents, /obj/item/stock_parts/cell)

/obj/item/mech_power_rod/update_icon_state()
	icon_state = "cassette_[min(cell_count(), MECH_CASSETTE_CAPACITY)]"

/obj/item/mech_power_rod/item_interaction(mob/living/user, obj/item/used, list/modifiers)
	if(!istype(used, /obj/item/stock_parts/cell))
		return ..()
	if(cell_count() >= MECH_CASSETTE_CAPACITY || !user.transfer_item_to_loc(used, src))
		return ITEM_INTERACT_BLOCKING
	return ITEM_INTERACT_SUCCESS

/obj/item/mech_power_rod/attack_self(mob/user)
	for(var/obj/item/stock_parts/cell/cell in contents)
		cell.forceMove(user.drop_location())
		user.put_in_hands(cell)
		break

/obj/item/mech_power_rod/examine(mob/user)
	. = ..()
	. += span_notice("Батарей в кассете: [cell_count()]/[MECH_CASSETTE_CAPACITY].")

/obj/item/modular_mech_board
	max_integrity = 130
	name = "mech power distribution board"
	desc = "Распределяет питание кассет между узлами меха."
	icon = 'icons/obj/module.dmi'
	icon_state = "mainboard"
	var/function_name = "питание"
	/// Variants inherit the socket of their base board.
	var/board_slot = /obj/item/modular_mech_board

/obj/item/modular_mech_board/proc/efficiency()
	var/health_percent = 100 * get_integrity() / max_integrity
	if(health_percent <= 0)
		return 0
	return 1 - 0.5 * clamp((70 - health_percent) / 60, 0, 1)

/// An upgraded power board can override this cost without changing its socket.
/obj/item/modular_mech_board/proc/power_cost(amount)
	return round(amount * (1 + 2 * (1 - efficiency())), 0.01)

/obj/item/modular_mech_board/examine(mob/user)
	. = ..()
	. += span_notice("Прочность платы [get_integrity()]/[max_integrity]. Эффективность [round(efficiency() * 100)]%.")

/obj/item/modular_mech_board/get_ru_names()
	var/label = " ([function_name])"
	return alist(NOMINATIVE = "плата меха[label]", GENITIVE = "платы меха[label]", DATIVE = "плате меха[label]", ACCUSATIVE = "плату меха[label]", INSTRUMENTAL = "платой меха[label]", PREPOSITIONAL = "плате меха[label]")

/obj/item/modular_mech_board/drive
	board_slot = /obj/item/modular_mech_board/drive
	name = "mech drive board"
	desc = "Управляет приводами ходовой части."
	function_name = "ходовая"

/obj/item/modular_mech_board/manipulation
	board_slot = /obj/item/modular_mech_board/manipulation
	name = "mech manipulator board"
	desc = "Передаёт действия контроллеров на руки меха."
	function_name = "манипуляторы"

/obj/item/modular_mech_board/neural
	name = "central mech neural link"
	desc = "Передаёт команды пилота приводам меха. Питание включается переключателем в кабине."
	function_name = "нейросвязь"
	board_slot = /obj/item/modular_mech_board/neural

/obj/structure/modular_mech/proc/is_installed_board(obj/item/modular_mech_board/board)
	return istype(board) && boards[board.board_slot] == board

/obj/structure/modular_mech/proc/install_hardware(obj/item/item, mob/living/user)
	if(istype(item, /obj/item/modular_mech_board))
		var/obj/item/modular_mech_board/board = item
		if(boards[board.board_slot])
			balloon_alert(user, "такая плата уже установлена")
			return ITEM_INTERACT_BLOCKING
		if(!user.transfer_item_to_loc(item, src))
			return ITEM_INTERACT_BLOCKING
		boards[board.board_slot] = board
	else if(istype(item, /obj/item/mech_power_rod))
		if(length(rods) >= rod_slots)
			balloon_alert(user, "гнёзда кассет заняты")
			return ITEM_INTERACT_BLOCKING
		if(!user.transfer_item_to_loc(item, src))
			return ITEM_INTERACT_BLOCKING
		rods += item
	else
		return NONE
	update_pilot_view()
	check_support()
	return ITEM_INTERACT_SUCCESS

/obj/structure/modular_mech/proc/hardware_summary()
	var/list/names = list()
	for(var/key in boards)
		var/obj/item/modular_mech_board/board = boards[key]
		names += "[board.function_name] ([round(board.get_integrity_percentage() * 100)]%)"
	return "Платы: [length(names) ? jointext(names, ", ") : "нет"]. Нейросвязь [neural_powered ? "включена" : "выключена"]. Кассеты: [length(rods)]/[rod_slots]. Заряд: [available_charge()]."

/obj/structure/modular_mech/proc/available_charge()
	var/amount = 0
	for(var/obj/item/mech_power_rod/rod as anything in rods)
		for(var/obj/item/stock_parts/cell/cell in rod)
			amount += cell.charge
	return amount

/obj/structure/modular_mech/proc/draw_power(amount)
	var/obj/item/modular_mech_board/power = boards[/obj/item/modular_mech_board]
	if(!power)
		return FALSE
	amount = power.power_cost(amount)
	if(available_charge() < amount)
		return FALSE
	for(var/obj/item/mech_power_rod/rod as anything in rods)
		for(var/obj/item/stock_parts/cell/cell in rod)
			var/share = min(amount, cell.charge)
			if(share && !cell.use(share))
				return FALSE
			amount = max(0, round(amount - share, 0.01))
			if(!amount)
				if(!cell.charge)
					if(neural_powered && !available_charge())
						set_neural_power(FALSE)
					check_support()
					update_pilot_view()
				return TRUE
	return FALSE

/obj/structure/modular_mech/proc/neural_ready()
	return neural_powered && boards[/obj/item/modular_mech_board/neural] && boards[/obj/item/modular_mech_board] && available_charge() > 0

/obj/structure/modular_mech/proc/set_neural_power(enabled)
	if(enabled && (!boards[/obj/item/modular_mech_board/neural] || !boards[/obj/item/modular_mech_board] || !available_charge()))
		return FALSE
	if(neural_powered == enabled)
		return TRUE
	neural_powered = enabled
	if(enabled)
		START_PROCESSING(SSobj, src)
	else
		STOP_PROCESSING(SSobj, src)
		if(grip_arm)
			pilot?.stop_pulling()
	if(pilot)
		balloon_alert(pilot, enabled ? "нейросвязь включена" : "нейросвязь отключена")
	for(var/datum/action/innate/modular_mech/neural/button in pilot_actions)
		button.UpdateButtonIcon()
	return TRUE

/obj/structure/modular_mech/process(seconds_per_tick)
	if(neural_powered && !draw_power(MECH_NEURAL_IDLE_DRAIN * seconds_per_tick))
		set_neural_power(FALSE)
		check_support()
		update_pilot_view()

/// Status checks do not consume charge or roll the chance of ignoring a command.
/obj/structure/modular_mech/proc/send_neural_command(actuator_cost)
	if(!neural_ready())
		return FALSE
	var/obj/item/modular_mech_board/link = boards[/obj/item/modular_mech_board/neural]
	if(prob(100 * (1 - link.efficiency())))
		draw_power(MECH_NEURAL_COMMAND_DRAIN)
		if(pilot)
			balloon_alert(pilot, "нейросвязь потеряла команду")
		return FALSE
	if(!draw_power(actuator_cost + MECH_NEURAL_COMMAND_DRAIN))
		if(pilot)
			balloon_alert(pilot, "недостаточно заряда")
		return FALSE
	return TRUE
