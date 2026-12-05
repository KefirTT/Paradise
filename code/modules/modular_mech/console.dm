// Thirty completed two-second samples plus the bucket currently being measured.
#define MECH_POWER_INTERVAL (2 SECONDS)
#define MECH_POWER_SAMPLES 30

/obj/structure/modular_mech
	/// Each interval contains joules drawn by circuit and joules generated.
	var/list/power_history
	/// Per-cassette discharge for the current and last completed interval, keyed by UID.
	var/list/cassette_draw
	var/list/last_cassette_draw
	var/last_power_interval

/obj/structure/modular_mech/proc/record_power_usage(amount = 0, obj/item/mech_power_rod/source, generated = 0, consumer = MECH_LOAD_OTHER, neural_share = 0)
	var/interval = FLOOR(world.time, MECH_POWER_INTERVAL) / MECH_POWER_INTERVAL
	if(!power_history)
		power_history = new /list(MECH_POWER_SAMPLES + 1)
		cassette_draw = list()
	else if(interval > last_power_interval)
		var/elapsed = min(interval - last_power_interval, length(power_history))
		power_history.Cut(1, elapsed + 1)
		power_history.len = MECH_POWER_SAMPLES + 1
		last_cassette_draw = elapsed == 1 ? cassette_draw : null
		cassette_draw = list()
	last_power_interval = interval
	if(!amount && !generated)
		return
	var/list/bucket = power_history[MECH_POWER_SAMPLES + 1]
	if(!bucket)
		bucket = list()
		power_history[MECH_POWER_SAMPLES + 1] = bucket
	bucket[consumer] += amount - neural_share
	bucket[MECH_LOAD_NEURAL] += neural_share
	bucket["generated"] += generated
	if(source)
		cassette_draw[source.UID()] += amount

/obj/structure/modular_mech/ui_status(mob/user, datum/ui_state/state)
	if(frame_destroyed || !user || user != pilot || user.loc != src)
		return UI_CLOSE
	return can_control(user) ? UI_INTERACTIVE : UI_DISABLED

/obj/structure/modular_mech/ui_interact(mob/user, datum/tgui/ui)
	if(frame_destroyed || !can_control(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ModularMechTerminal", "Бортовой терминал")
		ui.open()

/// Cache one inventory frame per DMI state, shared by construction and pilot telemetry.
/proc/mech_sprite(file, state)
	var/static/list/cache = list()
	var/key = "[file]:[state]"
	if(!cache[key])
		cache[key] = "data:image/png;base64,[icon2base64(icon(file, state, SOUTH, 1))]"
	return cache[key]

/atom/movable/mech_module_bay/proc/scan_components(list/modules)
	var/obj/frame = loc
	var/static/list/component_names = list(
		/obj/item/mech_small_module/board/servos = "Точные сервоприводы",
		/obj/item/mech_small_module/board/repair_chip = "Ремонтный чип",
		/obj/item/mech_small_module/board/grip = "Усилитель захвата",
		/obj/item/mech_factory_module/magnets = "Магнитные подкладки",
		/obj/item/mech_factory_module/thrusters = "Маневровые двигатели",
		/obj/item/mech_factory_module/mass = "Модуль увеличенной массы",
		/obj/item/mech_factory_module/control = "Контроллер передвижения",
		/obj/item/mech_factory_module/mesons = "Мезонный сканер",
		/obj/item/mech_factory_module/flash = "Защита от вспышек",
		/obj/item/mech_factory_module/night_vision = "Ночное зрение",
	)
	var/list/readings = list()
	var/list/faults = list()
	if(plate_integrity <= 0)
		faults += "armor_breach"
	for(var/obj/item/component in modules)
		var/hp = component.get_integrity()
		var/is_board = istype(component, /obj/item/modular_mech_board) || istype(component, /obj/item/mech_small_module/board)
		if(is_board && hp < component.max_integrity)
			faults |= "electronics"
		readings += list(list("id" = component.UID(), "sprite" = mech_sprite(component.icon, component.icon_state), "wired" = !(component in disconnected), "name" = component_names[component.type] || component.declent_ru(NOMINATIVE), "hp" = hp, "max" = component.max_integrity))
	return list("open" = accessible(), "hp" = frame.get_integrity(), "max" = frame.max_integrity, "armor" = plate_integrity, "maxArmor" = max_plate_integrity, "modules" = readings, "faults" = faults)

/obj/structure/modular_mech/proc/scan_chassis()
	var/list/torso = module_bay.scan_components(torso_components())
	torso["series"] = series
	torso["name"] = declent_ru(NOMINATIVE)
	torso["incomplete"] = length(boards) < 4
	var/list/parts = list(BODY_ZONE_CHEST = torso)
	for(var/slot in list(BODY_ZONE_HEAD, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
		if(slot == BODY_ZONE_HEAD && !accepts_head)
			continue
		var/obj/item/modular_mech_part/part = installed_part(slot)
		if(!part)
			parts[slot] = null
			continue
		var/list/reading = part.module_bay.scan_components(part.module_bay.contents)
		reading["series"] = part.series
		reading["name"] = part.declent_ru(NOMINATIVE)
		reading["connected"] = part.is_connected()
		reading["operational"] = part.is_operational()
		if(reading["connected"] && !reading["operational"])
			var/list/faults = reading["faults"]
			faults += "node_failure"
		reading["specialized"] = !!part.fixed_tool_type
		parts[slot] = reading
	return parts

/obj/structure/modular_mech/proc/scan_batteries()
	var/charge = 0
	var/capacity = 0
	var/list/cassettes = list()
	for(var/obj/item/mech_power_rod/rod as anything in rods)
		var/rod_charge = 0
		var/rod_capacity = 0
		for(var/obj/item/stock_parts/cell/cell in rod)
			rod_charge += cell.charge
			rod_capacity += cell.maxcharge
		charge += rod_charge
		capacity += rod_capacity
		var/discharge = LAZYACCESS(last_cassette_draw, rod.UID()) || 0
		cassettes += list(list(
			"id" = rod.UID(), "charge" = rod_charge, "capacity" = rod_capacity,
			"hp" = rod.get_integrity(), "max" = rod.max_integrity, "enabled" = rod.output_enabled,
			"output" = rod.output_enabled ? discharge * (1 SECONDS / MECH_POWER_INTERVAL) : 0,
		))
	return list(
		"charge" = charge, "capacity" = capacity, "cassettes" = cassettes,
		"rods" = length(rods), "rodSlots" = rod_slots,
	)

/obj/structure/modular_mech/proc/scan_reactors()
	var/list/readings = list()
	for(var/obj/item/mech_large_module/reactor/reactor in module_bay)
		readings += list(reactor.telemetry(src))
	return readings

/obj/structure/modular_mech/proc/scan_power_history()
	record_power_usage()
	var/list/samples = list()
	var/list/generation_samples = list()
	var/list/loads = list()
	for(var/circuit in list(MECH_LOAD_NEURAL, MECH_LOAD_DRIVE, MECH_LOAD_ARMS, MECH_LOAD_OTHER))
		loads[circuit] = list("watts" = 0, "joules" = 0, "samples" = new /list(MECH_POWER_SAMPLES))
	for(var/i in 1 to MECH_POWER_SAMPLES)
		var/list/bucket = power_history[i]
		var/energy = 0
		for(var/circuit in loads)
			var/joules = LAZYACCESS(bucket, circuit) || 0
			var/list/load = loads[circuit]
			var/watts = joules * (1 SECONDS / MECH_POWER_INTERVAL)
			var/list/circuit_samples = load["samples"]
			circuit_samples[i] = watts
			load["joules"] += joules
			if(i == MECH_POWER_SAMPLES)
				load["watts"] = watts
			energy += joules
		samples += energy * (1 SECONDS / MECH_POWER_INTERVAL)
		generation_samples += (LAZYACCESS(bucket, "generated") || 0) * (1 SECONDS / MECH_POWER_INTERVAL)
	return list("samples" = samples, "generationSamples" = generation_samples, "loads" = loads)

/obj/structure/modular_mech/ui_data(mob/user)
	var/list/history = scan_power_history()
	var/list/health = list()
	for(var/socket in list(/obj/item/modular_mech_board, /obj/item/modular_mech_board/drive, /obj/item/modular_mech_board/manipulation, /obj/item/modular_mech_board/neural))
		var/obj/item/modular_mech_board/board = boards[socket]
		health += list(board ? round(100 * board.get_integrity() / board.max_integrity) : null)
	return scan_batteries() + history + list(
		"model" = series_label,
		"parts" = scan_chassis(),
		"fallen" = fallen,
		"reactors" = scan_reactors(),
		"health" = health,
		"neural" = neural_powered,
		"hatchOpen" = hatch_open,
		"hatchMoving" = hatch_moving,
		"loudspeaker" = loudspeaker_enabled,
		"cabinSpeaker" = cabin_speaker_enabled,
		"commsPowered" = !!comms_powered(),
		"switches" = scan_switches(),
	)

/obj/structure/modular_mech/proc/scan_switches()
	var/list/switches = list(
		list("id" = "neural", "on" = neural_powered, "available" = !!(neural_powered || (boards[/obj/item/modular_mech_board/neural] && boards[/obj/item/modular_mech_board] && available_charge()))),
		list("id" = "hatch", "on" = hatch_open, "available" = !hatch_moving),
	)
	var/obj/item/modular_mech_part/leg = installed_part(BODY_ZONE_L_LEG)
	if(leg?.series == "loader")
		switches += list(list("id" = "magnets", "on" = magnets_enabled, "available" = can_rise()))
	switches += list(
		list("id" = MECH_LOAD_DRIVE, "on" = drive_enabled, "available" = !!boards[/obj/item/modular_mech_board/drive]),
		list("id" = MECH_LOAD_ARMS, "on" = manipulators_enabled, "available" = !!boards[/obj/item/modular_mech_board/manipulation]),
	)
	return switches

/obj/structure/modular_mech/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE
	if(frame_destroyed || !can_control(ui.user))
		return FALSE
	if(action in list("reactorRun", "reactorCooling", "reactorCoolantFlow"))
		var/obj/item/mech_large_module/reactor/reactor = locateUID(params["id"])
		if(!istype(reactor) || reactor.loc != module_bay || (reactor in module_bay.disconnected))
			return FALSE
		if(action == "reactorCoolantFlow")
			var/flow = params["level"]
			if(!isnum(flow) || !ISINRANGE(flow, 0, 100))
				return FALSE
			reactor.coolant_setting = round(flow)
			return TRUE
		var/setting = params["enabled"]
		if(!(setting in list(TRUE, FALSE)))
			return FALSE
		if(action == "reactorCooling")
			reactor.cooling = setting
			return TRUE
		return reactor.set_running(setting, src)
	if(action == "eject")
		if(hatch_moving)
			return FALSE
		INVOKE_ASYNC(src, TYPE_PROC_REF(/atom, container_resist_act), ui.user)
		return TRUE
	var/enabled = params["enabled"]
	if(!(enabled in list(TRUE, FALSE)))
		return FALSE
	switch(action)
		if("loudspeaker")
			loudspeaker_enabled = enabled
			return TRUE
		if("cabinSpeaker")
			cabin_speaker_enabled = enabled
			return TRUE
		if(MECH_LOAD_DRIVE)
			if(!boards[/obj/item/modular_mech_board/drive])
				return FALSE
			drive_enabled = enabled
			if(!enabled)
				magnets_enabled = FALSE
			return TRUE
		if(MECH_LOAD_ARMS)
			if(!boards[/obj/item/modular_mech_board/manipulation])
				return FALSE
			manipulators_enabled = enabled
			if(!enabled && grip_arm)
				pilot?.stop_pulling()
			return TRUE
		if("cassette")
			for(var/obj/item/mech_power_rod/rod as anything in rods)
				if(rod.UID() != params["id"])
					continue
				if(rod.output_enabled != enabled)
					rod.output_enabled = enabled
					if(neural_powered && !available_charge())
						set_neural_power(FALSE)
					check_support()
					update_pilot_view()
				return TRUE
			return FALSE
		if("neural")
			if(!set_neural_power(enabled))
				balloon_alert(ui.user, "проверьте платы и питание")
			return TRUE
		if("hatch")
			if(!hatch_moving && hatch_open != enabled)
				INVOKE_ASYNC(src, PROC_REF(operate_hatch), ui.user, enabled)
			return TRUE
		if("magnets")
			return set_magnets(ui.user, enabled)
	return FALSE

#undef MECH_POWER_INTERVAL
#undef MECH_POWER_SAMPLES
