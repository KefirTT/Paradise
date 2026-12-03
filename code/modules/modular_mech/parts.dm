/obj/item/modular_mech_part
	name = "industrial left manipulator"
	desc = "Сменный узел модульного меха. Для установки нужны леса, гаечный ключ, отвёртка и кабель."
	icon = 'icons/obj/mecha/modular_parts_items.dmi'
	icon_state = "loader_arm_left"
	w_class = WEIGHT_CLASS_BULKY
	max_integrity = 130
	var/mount_slot = BODY_ZONE_L_ARM
	var/series = "loader"
	var/series_label = "промышленная"
	var/mount_stage = MECH_PART_STAGED
	var/bay_type = /atom/movable/mech_module_bay/arm
	var/atom/movable/mech_module_bay/module_bay
	/// A tool built into a specialist arm stays with that arm.
	var/fixed_tool_type
	/// Deciseconds between steps or deliberate turns for a matched pair of legs.
	var/step_delay = 3
	var/turn_delay = 3

/obj/item/modular_mech_part/Initialize(mapload)
	. = ..()
	module_bay = new bay_type(src)
	if(fixed_tool_type)
		arm_profile = /datum/mech_arm_profile/pry
		new fixed_tool_type(src)
	else if(mount_slot == BODY_ZONE_L_ARM || mount_slot == BODY_ZONE_R_ARM)
		switch(series)
			if("light")
				arm_profile = /datum/mech_arm_profile/light
			if("combat")
				arm_profile = /datum/mech_arm_profile/combat
			if("heavy")
				arm_profile = /datum/mech_arm_profile/heavy
			else
				arm_profile = /datum/mech_arm_profile

/obj/item/modular_mech_part/pry_left
	bay_type = /atom/movable/mech_module_bay/arm/pry
	name = "left rescue pry arm"
	series_label = "аварийная, лом"
	fixed_tool_type = /obj/item/crowbar/large/modular

/obj/item/modular_mech_part/pry_right
	bay_type = /atom/movable/mech_module_bay/arm/pry
	name = "right rescue pry arm"
	icon_state = "loader_arm_right"
	mount_slot = BODY_ZONE_R_ARM
	series_label = "аварийная, лом"
	fixed_tool_type = /obj/item/crowbar/large/modular

/obj/item/modular_mech_part/proc/is_leg()
	return mount_slot == BODY_ZONE_L_LEG || mount_slot == BODY_ZONE_R_LEG

/obj/item/modular_mech_part/proc/is_connected()
	return mount_stage >= MECH_PART_WIRED

/obj/item/modular_mech_part/proc/is_operational()
	return is_connected() && (series == "spiderlegs" || get_integrity() > max_integrity * 0.25)

/obj/item/modular_mech_part/proc/mounted_image()
	var/file = mount_slot == BODY_ZONE_HEAD ? 'icons/obj/mecha/mech_parts.dmi' : 'icons/obj/mecha/modular_limbs.dmi'
	return mutable_appearance(file, icon_state)

/obj/item/modular_mech_part/get_ru_names()
	var/side
	switch(mount_slot)
		if(BODY_ZONE_L_ARM, BODY_ZONE_L_LEG)
			side = ", Л"
		if(BODY_ZONE_R_ARM, BODY_ZONE_R_LEG)
			side = ", П"
	var/spec = " ([series_label][side])"
	if(is_leg())
		return alist(NOMINATIVE = "опора меха[spec]", GENITIVE = "опоры меха[spec]", DATIVE = "опоре меха[spec]", ACCUSATIVE = "опору меха[spec]", INSTRUMENTAL = "опорой меха[spec]", PREPOSITIONAL = "опоре меха[spec]")
	if(mount_slot == BODY_ZONE_HEAD)
		return alist(NOMINATIVE = "голова меха[spec]", GENITIVE = "головы меха[spec]", DATIVE = "голове меха[spec]", ACCUSATIVE = "голову меха[spec]", INSTRUMENTAL = "головой меха[spec]", PREPOSITIONAL = "голове меха[spec]")
	return alist(NOMINATIVE = "рука меха[spec]", GENITIVE = "руки меха[spec]", DATIVE = "руке меха[spec]", ACCUSATIVE = "руку меха[spec]", INSTRUMENTAL = "рукой меха[spec]", PREPOSITIONAL = "руке меха[spec]")

/obj/item/modular_mech_part/industrial_right_arm
	name = "industrial right arm"
	icon_state = "loader_arm_right"
	mount_slot = BODY_ZONE_R_ARM

/obj/item/modular_mech_part/industrial_left_leg
	bay_type = /atom/movable/mech_module_bay/leg
	name = "industrial left leg"
	icon_state = "loader_leg_left"
	mount_slot = BODY_ZONE_L_LEG

/obj/item/modular_mech_part/industrial_right_leg
	bay_type = /atom/movable/mech_module_bay/leg
	name = "industrial right leg"
	icon_state = "loader_leg_right"
	mount_slot = BODY_ZONE_R_LEG

/obj/item/modular_mech_part/industrial_head
	bay_type = /atom/movable/mech_module_bay/head
	name = "industrial head"
	icon_state = "loader_head"
	mount_slot = BODY_ZONE_HEAD
	max_integrity = 43

/obj/item/modular_mech_part/light_left_arm
	bay_type = /atom/movable/mech_module_bay/arm/light
	name = "light left arm"
	icon_state = "light_arm_left"
	series = "light"
	series_label = "лёгкая"
	max_integrity = 70

/obj/item/modular_mech_part/light_right_arm
	bay_type = /atom/movable/mech_module_bay/arm/light
	name = "light right arm"
	icon_state = "light_arm_right"
	mount_slot = BODY_ZONE_R_ARM
	series = "light"
	series_label = "лёгкая"
	max_integrity = 70

/obj/item/modular_mech_part/light_left_leg
	bay_type = /atom/movable/mech_module_bay/leg/light
	name = "light left leg"
	icon_state = "light_leg_left"
	mount_slot = BODY_ZONE_L_LEG
	series = "light"
	series_label = "лёгкая"
	max_integrity = 70
	step_delay = 2
	turn_delay = 0

/obj/item/modular_mech_part/light_right_leg
	bay_type = /atom/movable/mech_module_bay/leg/light
	name = "light right leg"
	icon_state = "light_leg_right"
	mount_slot = BODY_ZONE_R_LEG
	series = "light"
	series_label = "лёгкая"
	max_integrity = 70
	step_delay = 2
	turn_delay = 0

/obj/item/modular_mech_part/light_head
	bay_type = /atom/movable/mech_module_bay/head/light
	name = "light head"
	icon_state = "light_head"
	mount_slot = BODY_ZONE_HEAD
	series = "light"
	series_label = "лёгкая"
	max_integrity = 23

/obj/item/modular_mech_part/combat_left_arm
	bay_type = /atom/movable/mech_module_bay/arm/combat
	name = "combat left arm"
	icon_state = "combat_arm_left"
	series = "combat"
	series_label = "боевая"
	max_integrity = 190

/obj/item/modular_mech_part/combat_right_arm
	bay_type = /atom/movable/mech_module_bay/arm/combat
	name = "combat right arm"
	icon_state = "combat_arm_right"
	mount_slot = BODY_ZONE_R_ARM
	series = "combat"
	series_label = "боевая"
	max_integrity = 190

/obj/item/modular_mech_part/combat_left_leg
	bay_type = /atom/movable/mech_module_bay/leg/combat
	name = "combat left leg"
	icon_state = "combat_leg_left"
	mount_slot = BODY_ZONE_L_LEG
	series = "combat"
	series_label = "боевая"
	max_integrity = 190
	step_delay = 4
	turn_delay = 2

/obj/item/modular_mech_part/combat_right_leg
	bay_type = /atom/movable/mech_module_bay/leg/combat
	name = "combat right leg"
	icon_state = "combat_leg_right"
	mount_slot = BODY_ZONE_R_LEG
	series = "combat"
	series_label = "боевая"
	max_integrity = 190
	step_delay = 4
	turn_delay = 2

/obj/item/modular_mech_part/combat_head
	bay_type = /atom/movable/mech_module_bay/head/combat
	name = "combat head"
	icon_state = "combat_head"
	mount_slot = BODY_ZONE_HEAD
	series = "combat"
	series_label = "боевая"
	max_integrity = 63

/obj/item/modular_mech_part/heavy_left_arm
	bay_type = /atom/movable/mech_module_bay/arm/heavy
	name = "heavy left arm"
	icon_state = "heavy_arm_left"
	series = "heavy"
	series_label = "тяжёлая"
	max_integrity = 290

/obj/item/modular_mech_part/heavy_right_arm
	bay_type = /atom/movable/mech_module_bay/arm/heavy
	name = "heavy right arm"
	icon_state = "heavy_arm_right"
	mount_slot = BODY_ZONE_R_ARM
	series = "heavy"
	series_label = "тяжёлая"
	max_integrity = 290

/obj/item/modular_mech_part/heavy_left_leg
	bay_type = /atom/movable/mech_module_bay/leg/heavy
	name = "heavy left leg"
	icon_state = "heavy_leg_left"
	mount_slot = BODY_ZONE_L_LEG
	series = "heavy"
	series_label = "тяжёлая"
	max_integrity = 290
	step_delay = 6
	turn_delay = 5

/obj/item/modular_mech_part/heavy_right_leg
	bay_type = /atom/movable/mech_module_bay/leg/heavy
	name = "heavy right leg"
	icon_state = "heavy_leg_right"
	mount_slot = BODY_ZONE_R_LEG
	series = "heavy"
	series_label = "тяжёлая"
	max_integrity = 290
	step_delay = 6
	turn_delay = 5

/obj/item/modular_mech_part/heavy_head
	bay_type = /atom/movable/mech_module_bay/head/heavy
	name = "heavy head"
	icon_state = "heavy_head"
	mount_slot = BODY_ZONE_HEAD
	series = "heavy"
	series_label = "тяжёлая"
	max_integrity = 97

/obj/item/modular_mech_part/tracks_left_leg
	bay_type = /atom/movable/mech_module_bay/leg/tracks
	name = "tracks left leg"
	icon_state = "tracks_left"
	mount_slot = BODY_ZONE_L_LEG
	series = "tracks"
	series_label = "гусеничная"
	max_integrity = 310
	turn_delay = 8

/obj/item/modular_mech_part/tracks_right_leg
	bay_type = /atom/movable/mech_module_bay/leg/tracks
	name = "tracks right leg"
	icon_state = "tracks_right"
	mount_slot = BODY_ZONE_R_LEG
	series = "tracks"
	series_label = "гусеничная"
	max_integrity = 310
	turn_delay = 8

/obj/item/modular_mech_part/spider_left_leg
	bay_type = /atom/movable/mech_module_bay/leg/spider
	name = "spider left leg"
	icon_state = "spiderlegs_left"
	mount_slot = BODY_ZONE_L_LEG
	series = "spiderlegs"
	series_label = "паучья"
	max_integrity = 105
	step_delay = 2
	turn_delay = 0

/obj/item/modular_mech_part/spider_right_leg
	bay_type = /atom/movable/mech_module_bay/leg/spider
	name = "spider right leg"
	icon_state = "spiderlegs_right"
	mount_slot = BODY_ZONE_R_LEG
	series = "spiderlegs"
	series_label = "паучья"
	max_integrity = 105
	step_delay = 2
	turn_delay = 0
