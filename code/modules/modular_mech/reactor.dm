// Temperatures are cockpit instrument readings in degrees Celsius.
#define MECH_REACTOR_AMBIENT 20
#define MECH_REACTOR_SERVICE 85
#define MECH_REACTOR_WARNING_FRACTION 0.9

/datum/looping_sound/modular_mech_reactor
	start_sound = 'sound/machines/fission/reactor_startup.ogg'
	start_length = 3.57 SECONDS
	mid_sounds = list('sound/machines/fission/reactor_loop.ogg' = 1)
	mid_length = 3.57 SECONDS
	volume = 30
	use_sound_tokens = TRUE

/obj/item/mech_large_module
	name = "large mech module"
	icon = 'icons/obj/mecha/mecha_equipment.dmi'
	icon_state = "tesla"
	max_integrity = 130
	w_class = WEIGHT_CLASS_BULKY

/obj/item/mech_large_module/reactor
	name = "plasma mech reactor"
	icon = 'icons/obj/stock_parts.dmi'
	icon_state = "plasma"
	desc = "Сменный генератор для большого гнезда торса. Заправляется листами твёрдой плазмы."
	var/fuel_type = /obj/item/stack/sheet/mineral/plasma
	var/fuel_label = "Плазма"
	var/model = "Плазменный"
	var/critical_temperature = 600
	var/peak_output = 120
	var/fuel_per_second = 60
	var/joules_per_sheet = 2400
	var/sheet_capacity = 5
	var/heat_rate = 35
	var/heavy_blast_radius = 3
	var/light_blast_radius = 5
	/// Remaining fuel is stored as nominal joules so partial sheets survive a stop or removal.
	var/fuel = 0
	var/running = FALSE
	var/datum/looping_sound/modular_mech_reactor/operating_sound
	var/cooling = TRUE
	var/coolant_setting = 100
	var/temperature = MECH_REACTOR_AMBIENT
	var/output = 0
	/// Local DC buffer feeds discrete commands between generator ticks.
	var/buffer = 0

/obj/item/mech_large_module/reactor/uranium
	name = "uranium mech reactor"
	icon_state = "nuclear"
	desc = "Сменный генератор для большого гнезда торса. Заправляется листами урана."
	fuel_type = /obj/item/stack/sheet/mineral/uranium
	fuel_label = "Уран"
	model = "Урановый"
	critical_temperature = 1000
	peak_output = 80
	fuel_per_second = 35
	joules_per_sheet = 5250
	heat_rate = 50
	heavy_blast_radius = 2
	light_blast_radius = 4

/obj/item/mech_large_module/reactor/get_ru_names()
	var/label = " ([lowertext(model)])"
	return alist(NOMINATIVE = "реактор меха[label]", GENITIVE = "реактора меха[label]", DATIVE = "реактору меха[label]", ACCUSATIVE = "реактор меха[label]", INSTRUMENTAL = "реактором меха[label]", PREPOSITIONAL = "реакторе меха[label]")

/obj/item/mech_large_module/reactor/examine(mob/user)
	. = ..()
	. += span_notice("Топливо: [fuel_label], [round(fuel / joules_per_sheet, 0.01)]/[sheet_capacity] листов. Температура: [round(temperature)] °C. Загружайте листы в остановленный реактор. Для снятия остановите и охладите реактор, затем отсоедините его на лесах.")

/obj/item/mech_large_module/reactor/proc/load_fuel(obj/item/stack/sheets, mob/living/user)
	if(!istype(sheets, fuel_type) || running)
		balloon_alert(user, running ? "сначала остановите реактор" : "нужно другое топливо")
		return ITEM_INTERACT_BLOCKING
	var/count = min(sheets.get_amount(), FLOOR((sheet_capacity * joules_per_sheet - fuel) / joules_per_sheet, 1))
	if(count < 1 || !sheets.use(count))
		balloon_alert(user, "бункер заполнен")
		return ITEM_INTERACT_BLOCKING
	fuel += count * joules_per_sheet
	balloon_alert(user, "загружено листов: [count]")
	return ITEM_INTERACT_SUCCESS

/obj/item/mech_large_module/reactor/item_interaction(mob/living/user, obj/item/used, list/modifiers)
	if(istype(used, /obj/item/stack/sheet/mineral/plasma) || istype(used, /obj/item/stack/sheet/mineral/uranium))
		return load_fuel(used, user)
	return ..()

/obj/structure/modular_mech/proc/fuel_reactor(obj/item/stack/sheets, mob/living/user)
	if(!hatch_open)
		balloon_alert(user, "откройте люк")
		return ITEM_INTERACT_BLOCKING
	for(var/obj/item/mech_large_module/reactor/reactor in module_bay)
		if(istype(sheets, reactor.fuel_type) && !reactor.running && reactor.fuel + reactor.joules_per_sheet <= reactor.sheet_capacity * reactor.joules_per_sheet)
			return reactor.load_fuel(sheets, user)
	balloon_alert(user, "нет свободного бункера для этого топлива")
	return ITEM_INTERACT_BLOCKING

/obj/item/mech_large_module/reactor/proc/can_unmount()
	return !running && temperature <= MECH_REACTOR_SERVICE

/obj/item/mech_large_module/reactor/proc/set_running(enabled, obj/structure/modular_mech/body)
	if(enabled)
		if(!body || loc != body.module_bay || (src in body.module_bay.disconnected) || !body.boards[/obj/item/modular_mech_board] || fuel <= 0)
			return FALSE
		if(running)
			return TRUE
		running = TRUE
		operating_sound = new(body, TRUE)
		START_PROCESSING(SSobj, src)
	else
		stop_generation()
		output = 0
		var/was_feeding = buffer > 0
		buffer = 0
		if(was_feeding && body)
			body.power_supply_changed()
	return TRUE

/obj/item/mech_large_module/reactor/proc/stop_generation()
	if(!running)
		return
	running = FALSE
	var/atom/emitter = operating_sound?.parent
	QDEL_NULL(operating_sound)
	if(emitter && !QDELETED(emitter))
		playsound(emitter, 'sound/machines/fission/reactor_shutoff.ogg', 35, FALSE)

/atom/movable/mech_module_bay/torso/Exited(atom/movable/gone, direction)
	. = ..()
	var/obj/item/mech_large_module/reactor/reactor = gone
	if(!istype(reactor))
		return
	reactor.set_running(FALSE)
	var/obj/structure/modular_mech/body = loc
	if(istype(body) && !QDELETED(body) && !QDELETED(src))
		body.power_supply_changed()

/// Percentage of full flow delivered by the installed pump at its present integrity.
/obj/item/mech_large_module/reactor/proc/coolant_flow(connected)
	if(!connected || !cooling)
		return 0
	return coolant_setting * clamp(get_integrity() / max_integrity, 0, 1)

/// Delivered watts while burning fuel. Cooling determines where the reactor operates on this curve.
/obj/item/mech_large_module/reactor/proc/thermal_output()
	return peak_output * clamp(temperature / critical_temperature, 0, 1)

/obj/item/mech_large_module/reactor/process(seconds_per_tick)
	var/atom/movable/mech_module_bay/torso/bay = loc
	var/obj/structure/modular_mech/body = istype(bay) ? bay.loc : null
	var/connected = istype(body) && !QDELETED(body) && body.boards[/obj/item/modular_mech_board] && !(src in bay.disconnected)
	if(!connected)
		set_running(FALSE)
	var/burn = running ? min(fuel, fuel_per_second * seconds_per_tick) : 0
	var/burn_seconds = burn / fuel_per_second
	var/efficiency = 0.5 + 0.5 * get_integrity_percentage()
	// The casing loses heat passively even when the pump delivers no coolant.
	var/cooling_rate = 0.02 + 0.08 * coolant_flow(connected) / 100
	var/previous_temperature = temperature
	temperature = max(MECH_REACTOR_AMBIENT, temperature - (temperature - MECH_REACTOR_AMBIENT) * min(1, cooling_rate * seconds_per_tick) + heat_rate * burn_seconds / efficiency)
	fuel -= burn
	output = 0
	if(temperature > critical_temperature)
		var/turf/epicenter = get_turf(src)
		if(epicenter)
			// SSexplosions uses strict distance bounds. Include tiles exactly on each radius.
			explosion(epicenter, devastation_range = 0, heavy_impact_range = heavy_blast_radius + 0.01, light_impact_range = light_blast_radius + 0.01, adminlog = TRUE, breach = TRUE, cause = name)
		qdel(src)
		return PROCESS_KILL
	var/warning_temperature = critical_temperature * MECH_REACTOR_WARNING_FRACTION
	if(previous_temperature < warning_temperature && temperature >= warning_temperature && body)
		playsound(body, 'sound/mecha/internaldmgalarm.ogg', 60, FALSE, pressure_affected = FALSE)
		if(body.pilot)
			body.balloon_alert(body.pilot, "реактор перегревается!")
	if(burn)
		var/generated = round(thermal_output() * burn_seconds, 0.01)
		output = generated / seconds_per_tick
		body.record_power_usage(generated = generated)
		var/stored = min(generated, peak_output * 2 - buffer)
		var/restoring_power = !buffer && !body.available_charge()
		buffer += stored
		body.charge_cassettes(generated - stored)
		if(restoring_power)
			body.power_supply_changed()
		if(!fuel)
			stop_generation()
	if(!running && temperature <= MECH_REACTOR_AMBIENT + 0.5 && !output)
		temperature = MECH_REACTOR_AMBIENT
		return PROCESS_KILL

/obj/structure/modular_mech/proc/charge_cassettes(joules)
	for(var/obj/item/mech_power_rod/rod as anything in rods)
		if(!rod.output_enabled)
			continue
		for(var/obj/item/stock_parts/cell/cell in rod)
			if(joules <= 0)
				return
			if(cell.charge < cell.maxcharge)
				joules -= cell.give(joules)

/obj/item/mech_large_module/reactor/proc/telemetry(obj/structure/modular_mech/body)
	var/wired = !(src in body.module_bay.disconnected)
	return list("wired" = wired,
		"id" = UID(), "model" = model, "hp" = get_integrity(), "max" = max_integrity,
		"fuel" = fuel_label, "fuelAmount" = round(fuel / joules_per_sheet, 0.01), "capacity" = sheet_capacity,
		"fuelTime" = round(fuel / fuel_per_second),
		"temperature" = round(temperature), "output" = round(output, 0.01), "peakOutput" = peak_output,
		"running" = running, "cooling" = cooling, "coolantSetting" = coolant_setting,
		"coolantFlow" = round(coolant_flow(wired && body.boards[/obj/item/modular_mech_board]), 0.1),
		"canStart" = wired && !!body.boards[/obj/item/modular_mech_board] && fuel > 0,
		"warningTemp" = critical_temperature * MECH_REACTOR_WARNING_FRACTION, "criticalTemp" = critical_temperature,
	)

/obj/item/mech_large_module/reactor/Destroy()
	STOP_PROCESSING(SSobj, src)
	QDEL_NULL(operating_sound)
	return ..()

#undef MECH_REACTOR_AMBIENT
#undef MECH_REACTOR_SERVICE
#undef MECH_REACTOR_WARNING_FRACTION
