/// A separate container keeps installed equipment out of the manipulator's hand and the cockpit floor.
/atom/movable/mech_module_bay
	name = "mech component bay"
	invisibility = INVISIBILITY_ABSTRACT
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/base_bullet
	var/base_melee
	var/max_plate_integrity
	var/plate_integrity
	var/small_slots
	var/factory_plates = 0
	var/factory_board
	/// Factory equipment in vision, movement and large slots can intercept a hit as well.
	var/list/factory_equipment

/atom/movable/mech_module_bay/Initialize(mapload)
	. = ..()
	plate_integrity = max_plate_integrity
	for(var/i in 1 to factory_plates)
		var/obj/item/mech_small_module/armor/plate = new(src)
		plate.integral = TRUE
	if(factory_board)
		new factory_board(src)
	for(var/module_type in factory_equipment)
		new module_type(src)
	refresh_armor()

/atom/movable/mech_module_bay/proc/refresh_armor()
	var/obj/owner = loc
	if(!istype(owner) || QDELETED(owner))
		return
	var/bonus = 10 * count_by_type(contents, /obj/item/mech_small_module/armor)
	owner.set_armor(owner.armor.setRating(melee_value = base_melee + bonus, bullet_value = base_bullet + bonus, absorption_value = 75 + bonus))

/atom/movable/mech_module_bay/Exited(atom/movable/gone, direction)
	. = ..()
	if(istype(gone, /obj/item/mech_small_module/armor) && !QDELETED(src))
		refresh_armor()

/atom/movable/mech_module_bay/proc/install(obj/item/mech_small_module/module, mob/living/user)
	if(module.integral || (istype(module, /obj/item/mech_small_module/board) && !istype(loc, /obj/item/modular_mech_part)))
		loc.balloon_alert(user, "несовместимый модуль")
		return ITEM_INTERACT_BLOCKING
	if(count_by_type(contents, /obj/item/mech_small_module) >= small_slots)
		loc.balloon_alert(user, "малые гнёзда заняты")
		return ITEM_INTERACT_BLOCKING
	if(istype(module, /obj/item/mech_small_module/armor) && count_by_type(contents, /obj/item/mech_small_module/armor) >= 2)
		loc.balloon_alert(user, "уже установлены две бронеплиты")
		return ITEM_INTERACT_BLOCKING
	if(!user.transfer_item_to_loc(module, src))
		return ITEM_INTERACT_BLOCKING
	refresh_armor()
	loc.balloon_alert(user, "модуль установлен")
	return ITEM_INTERACT_SUCCESS

/atom/movable/mech_module_bay/proc/remove_module(mob/living/user, obj/item/tool)
	for(var/obj/item/mech_small_module/module in contents)
		if(module.integral)
			continue
		tool.play_tool_sound(loc)
		module.forceMove(user.drop_location())
		user.put_in_hands(module)
		return TRUE
	loc.balloon_alert(user, "нет съёмных модулей")
	return TRUE

/atom/movable/mech_module_bay/proc/condition_text()
	var/obj/owner = loc
	return "Прочность бронепластины [plate_integrity]/[max_plate_integrity]. Защита от пуль [owner.armor.getRating(BULLET)], от ударов [owner.armor.getRating(MELEE)], поглощение [min(100, owner.armor.getRating(ABSORPTION))]%. Занято малых гнёзд [count_by_type(contents, /obj/item/mech_small_module)]/[small_slots]."

/// Returns damage reaching the interior. An intact plate rolls penetration once for both layers.
/atom/movable/mech_module_bay/proc/strike(damage, damage_type, damage_flag, attack_dir, armour_penetration)
	if(damage <= 0 || (damage_type != BRUTE && damage_type != BURN))
		return 0
	if(plate_integrity <= 0)
		return damage
	var/obj/owner = loc
	var/datum/armor_hit/hit = new
	var/plate_damage = owner.run_obj_armor(damage, damage_type, damage_flag, attack_dir, armour_penetration, hit)
	plate_integrity = max(0, plate_integrity - plate_damage)
	return hit.penetrated ? plate_damage : 0

/atom/movable/mech_module_bay/torso
	base_bullet = 20
	base_melee = 40
	max_plate_integrity = 200
	small_slots = 5

/atom/movable/mech_module_bay/torso/light
	base_bullet = 30
	base_melee = 30
	max_plate_integrity = 250
	small_slots = 2

/atom/movable/mech_module_bay/torso/combat
	base_bullet = 55
	base_melee = 30
	max_plate_integrity = 380
	small_slots = 3
	factory_plates = 1

/atom/movable/mech_module_bay/torso/heavy
	factory_equipment = list(/obj/item/mech_factory_module/reactor)
	base_bullet = 55
	base_melee = 50
	max_plate_integrity = 480
	small_slots = 4

/atom/movable/mech_module_bay/torso/pod
	base_bullet = 60
	base_melee = 60
	max_plate_integrity = 600
	small_slots = 4

/atom/movable/mech_module_bay/arm
	base_bullet = 20
	base_melee = 20
	max_plate_integrity = 160
	small_slots = 3
	factory_board = /obj/item/mech_small_module/board/repair_chip

/atom/movable/mech_module_bay/arm/pry
	factory_board = null

/atom/movable/mech_module_bay/arm/light
	base_melee = 30
	factory_board = /obj/item/mech_small_module/board/servos

/atom/movable/mech_module_bay/arm/combat
	base_bullet = 40
	base_melee = 30
	max_plate_integrity = 250
	factory_plates = 1
	factory_board = /obj/item/mech_small_module/board/grip

/atom/movable/mech_module_bay/arm/heavy
	base_bullet = 40
	base_melee = 50
	max_plate_integrity = 300
	small_slots = 4
	factory_plates = 2
	factory_board = /obj/item/mech_small_module/board/grip

/atom/movable/mech_module_bay/leg
	factory_equipment = list(/obj/item/mech_factory_module/magnets, /obj/item/mech_factory_module/thrusters)
	base_bullet = 20
	base_melee = 25
	max_plate_integrity = 200
	small_slots = 3

/atom/movable/mech_module_bay/leg/light
	factory_equipment = null
	base_bullet = 30
	base_melee = 35

/atom/movable/mech_module_bay/leg/combat
	factory_equipment = list(/obj/item/mech_factory_module/mass)
	base_bullet = 45
	base_melee = 50
	max_plate_integrity = 250
	factory_plates = 1

/atom/movable/mech_module_bay/leg/heavy
	factory_equipment = list(/obj/item/mech_factory_module/mass)
	base_bullet = 45
	base_melee = 50
	max_plate_integrity = 300
	factory_plates = 2

/atom/movable/mech_module_bay/leg/tracks
	factory_equipment = null
	base_bullet = 50
	base_melee = 50
	max_plate_integrity = 400
	factory_plates = 2

/atom/movable/mech_module_bay/leg/spider
	factory_equipment = list(/obj/item/mech_factory_module/control)
	base_bullet = 35
	base_melee = 30
	max_plate_integrity = 140
	small_slots = 2

/atom/movable/mech_module_bay/head
	factory_equipment = list(/obj/item/mech_factory_module/mesons)
	base_bullet = 10
	base_melee = 20
	max_plate_integrity = 100
	small_slots = 1

/atom/movable/mech_module_bay/head/light
	factory_equipment = null
	base_bullet = 20
	base_melee = 30

/atom/movable/mech_module_bay/head/combat
	factory_equipment = list(/obj/item/mech_factory_module/flash, /obj/item/mech_factory_module/night_vision)
	base_bullet = 35
	base_melee = 40
	max_plate_integrity = 170
	small_slots = 3
	factory_plates = 2

/atom/movable/mech_module_bay/head/heavy
	factory_equipment = null
	base_bullet = 50
	base_melee = 50
	max_plate_integrity = 200
	small_slots = 3
	factory_plates = 3

/obj/item/mech_small_module
	max_integrity = 130
	name = "small mech module"
	icon = 'icons/obj/module.dmi'
	icon_state = "mainboard"
	var/integral = FALSE

/obj/item/mech_small_module/armor
	name = "mech armor plate"
	desc = "Плита для малого гнезда. Усиливает защиту от пуль и ударов, а также поглощение на 10 пунктов."
	icon = 'icons/obj/mecha/mech_construct.dmi'
	icon_state = "durand_armor"

/obj/item/mech_small_module/armor/get_ru_names()
	return alist(NOMINATIVE = "бронеплита меха", GENITIVE = "бронеплиты меха", DATIVE = "бронеплите меха", ACCUSATIVE = "бронеплиту меха", INSTRUMENTAL = "бронеплитой меха", PREPOSITIONAL = "бронеплите меха")

/obj/item/mech_small_module/board
	name = "mech limb board"

/obj/item/mech_small_module/board/servos
	integral = TRUE
	name = "precise servo controller"

/obj/item/mech_small_module/board/repair_chip
	integral = TRUE
	name = "industrial repair chip"

/obj/item/mech_small_module/board/grip
	integral = TRUE
	name = "grip amplifier"

/obj/item/mech_small_module/board/get_ru_names()
	return alist(NOMINATIVE = "плата конечности меха", GENITIVE = "платы конечности меха", DATIVE = "плате конечности меха", ACCUSATIVE = "плату конечности меха", INSTRUMENTAL = "платой конечности меха", PREPOSITIONAL = "плате конечности меха")

/obj/item/mech_factory_module
	name = "factory mech component"
	icon = 'icons/obj/module.dmi'
	icon_state = "mainboard"
	max_integrity = 130

/obj/item/mech_factory_module/reactor
	name = "integrated mech reactor"

/obj/item/mech_factory_module/magnets
	name = "integrated magnetic soles"

/obj/item/mech_factory_module/thrusters
	name = "integrated mech thrusters"

/obj/item/mech_factory_module/mass
	name = "increased mass module"

/obj/item/mech_factory_module/control
	name = "advanced movement controller"

/obj/item/mech_factory_module/mesons
	name = "integrated meson scanner"

/obj/item/mech_factory_module/flash
	name = "integrated flash protection"

/obj/item/mech_factory_module/night_vision
	name = "integrated night vision"

/obj/item/modular_mech_part/item_interaction(mob/living/user, obj/item/used, list/modifiers)
	if(istype(used, /obj/item/mech_small_module))
		return module_bay.install(used, user)
	return ..()

/obj/item/modular_mech_part/screwdriver_act(mob/living/user, obj/item/tool)
	return module_bay.remove_module(user, tool)

/obj/structure/modular_mech/proc/service_bay(mob/living/user)
	var/obj/item/modular_mech_part/part = part_at_zone(user.zone_selected)
	if(part)
		return part.module_bay
	if(user.zone_selected == BODY_ZONE_CHEST || user.zone_selected == BODY_ZONE_PRECISE_GROIN)
		return module_bay
	balloon_alert(user, "деталь отсутствует")
	return null

/obj/structure/modular_mech/item_interaction(mob/living/user, obj/item/used, list/modifiers)
	if(istype(used, /obj/item/modular_mech_board))
		return install_hardware(used, user)
	if(istype(used, /obj/item/mech_small_module))
		var/atom/movable/mech_module_bay/bay = service_bay(user)
		return bay ? bay.install(used, user) : ITEM_INTERACT_BLOCKING
	return ..()

/obj/structure/modular_mech/screwdriver_act(mob/living/user, obj/item/tool)
	var/atom/movable/mech_module_bay/bay = service_bay(user)
	return bay ? bay.remove_module(user, tool) : TRUE
