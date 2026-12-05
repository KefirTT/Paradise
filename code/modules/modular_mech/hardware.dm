/obj/item/mech_power_rod
	max_integrity = 130
	name = "mech battery cassette"
	desc = "Кассета питания на четыре стандартные батареи. Используйте в руке, чтобы вынуть батарею."
	icon = 'icons/obj/mecha/mech_power_rod.dmi'
	icon_state = "cassette_0"
	var/output_enabled = TRUE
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
	icon_state = "mcontroller"
	board_slot = /obj/item/modular_mech_board/drive
	name = "mech drive board"
	desc = "Управляет приводами ходовой части."
	function_name = "ходовая"

/obj/item/modular_mech_board/manipulation
	icon_state = "integrated_circuit"
	board_slot = /obj/item/modular_mech_board/manipulation
	name = "mech manipulator board"
	desc = "Передаёт действия контроллеров на руки меха."
	function_name = "манипуляторы"

/obj/item/modular_mech_board/neural
	icon_state = "cpuboard_adv"
	name = "central mech neural link"
	desc = "Передаёт команды пилота приводам меха. Питание включается переключателем в кабине."
	function_name = "нейросвязь"
	board_slot = /obj/item/modular_mech_board/neural

/obj/structure/modular_mech/proc/is_installed_board(obj/item/modular_mech_board/board)
	return istype(board) && boards[board.board_slot] == board

/// Disconnected boards and cassettes wait in the bay. Only wired ones reach the live bus.
/obj/structure/modular_mech/proc/install_hardware(obj/item/item, mob/living/user)
	if(frame_destroyed || !module_bay.accessible())
		return ITEM_INTERACT_BLOCKING
	var/atom/movable/mech_module_bay/torso/bay = module_bay
	if(istype(item, /obj/item/mech_large_module))
		if(count_by_type(bay.contents, /obj/item/mech_large_module) >= bay.large_slots)
			balloon_alert(user, "большие гнёзда заняты")
			return ITEM_INTERACT_BLOCKING
	else if(istype(item, /obj/item/modular_mech_board))
		var/obj/item/modular_mech_board/board = item
		if(boards[board.board_slot])
			return ITEM_INTERACT_BLOCKING
		for(var/obj/item/modular_mech_board/fitted in bay)
			if(fitted.board_slot == board.board_slot)
				return ITEM_INTERACT_BLOCKING
	else if(istype(item, /obj/item/mech_power_rod))
		if(length(rods) + count_by_type(bay.contents, /obj/item/mech_power_rod) >= rod_slots)
			return ITEM_INTERACT_BLOCKING
	else
		return NONE
	if(!user.transfer_item_to_loc(item, bay))
		return ITEM_INTERACT_BLOCKING
	bay.disconnected |= item
	balloon_alert(user, "установлено, подключите кабель")
	return ITEM_INTERACT_SUCCESS

/obj/structure/modular_mech/proc/hardware_summary()
	var/list/names = list()
	for(var/key in boards)
		var/obj/item/modular_mech_board/board = boards[key]
		names += "[board.function_name] ([round(board.get_integrity_percentage() * 100)]%)"
	return "Платы: [length(names) ? jointext(names, ", ") : "нет"]. Нейросвязь [neural_powered ? "включена" : "выключена"]. Кассеты: [length(rods)]/[rod_slots]. Заряд: [available_charge()]."

/obj/structure/modular_mech/proc/available_charge()
	if(frame_destroyed)
		return 0
	var/amount = 0
	for(var/obj/item/mech_large_module/reactor/reactor in module_bay)
		amount += reactor.buffer
	for(var/obj/item/mech_power_rod/rod as anything in rods)
		if(!rod.output_enabled)
			continue
		for(var/obj/item/stock_parts/cell/cell in rod)
			amount += cell.charge
	return amount

/obj/structure/modular_mech/proc/power_supply_changed()
	if(neural_powered && !available_charge())
		set_neural_power(FALSE)
	check_support()
	update_pilot_view()

/obj/structure/modular_mech/proc/actuator_enabled(consumer)
	switch(consumer)
		if(MECH_LOAD_DRIVE)
			return drive_enabled && boards[/obj/item/modular_mech_board/drive]
		if(MECH_LOAD_ARMS)
			return manipulators_enabled && boards[/obj/item/modular_mech_board/manipulation]
	return TRUE

/// Debit the complete command once. Attribute its transmission and actuator shares after board losses.
/obj/structure/modular_mech/proc/draw_power(amount, consumer = MECH_LOAD_OTHER, transmission = 0)
	var/obj/item/modular_mech_board/power = boards[/obj/item/modular_mech_board]
	if(!power || !actuator_enabled(consumer))
		return FALSE
	var/base_amount = amount
	amount = power.power_cost(amount)
	if(available_charge() < amount)
		return FALSE
	var/neural_remaining = transmission && base_amount ? round(amount * transmission / base_amount, 0.01) : 0
	for(var/obj/item/mech_large_module/reactor/reactor in module_bay)
		var/share = min(amount, reactor.buffer)
		var/neural_share = min(share, neural_remaining)
		reactor.buffer -= share
		record_power_usage(share, consumer = consumer, neural_share = neural_share)
		neural_remaining -= neural_share
		amount = round(amount - share, 0.01)
		if(!amount)
			if(!reactor.buffer)
				power_supply_changed()
			return TRUE
	for(var/obj/item/mech_power_rod/rod as anything in rods)
		if(!rod.output_enabled)
			continue
		for(var/obj/item/stock_parts/cell/cell in rod)
			var/share = min(amount, cell.charge)
			if(share && !cell.use(share))
				return FALSE
			if(share)
				var/neural_share = min(share, neural_remaining)
				record_power_usage(share, rod, consumer = consumer, neural_share = neural_share)
				neural_remaining -= neural_share
			amount = max(0, round(amount - share, 0.01))
			if(!amount)
				if(!cell.charge)
					power_supply_changed()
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
	if(neural_powered && !draw_power(MECH_NEURAL_IDLE_DRAIN * seconds_per_tick, MECH_LOAD_NEURAL))
		set_neural_power(FALSE)
		check_support()
		update_pilot_view()

/// Status checks do not consume charge or roll the chance of ignoring a command.
/obj/structure/modular_mech/proc/send_neural_command(actuator_cost, consumer = MECH_LOAD_OTHER)
	if(!neural_ready() || !actuator_enabled(consumer))
		return FALSE
	var/obj/item/modular_mech_board/link = boards[/obj/item/modular_mech_board/neural]
	if(prob(100 * (1 - link.efficiency())))
		draw_power(MECH_NEURAL_COMMAND_DRAIN, MECH_LOAD_NEURAL)
		if(pilot)
			balloon_alert(pilot, "нейросвязь потеряла команду")
		return FALSE
	if(!draw_power(actuator_cost + MECH_NEURAL_COMMAND_DRAIN, consumer, MECH_NEURAL_COMMAND_DRAIN))
		if(pilot)
			balloon_alert(pilot, "недостаточно заряда")
		return FALSE
	return TRUE
