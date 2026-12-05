/// Shared, immutable profiles. Each installed arm selects its own profile, including in mixed builds.
/datum/mech_arm_profile
	var/datum/strength_level/strength = STRENGTH_LEVEL_IDEAL
	var/work_time = 1.5
	var/strike_cooldown = 1.5
	var/punch = 15
	var/help_power = 0
	var/shove_distance = 0
	var/shove_brute = 0
	var/shove_stamina = 0
	var/carbon_grab = GRAB_AGGRESSIVE
	var/squeeze_time = 0
	var/squeeze_damage = 0
	var/tear_time = 0
	var/tear_threshold = 0
	var/tear_damage = 0
	var/can_pry = FALSE
	var/door_pry_time = 0

/datum/mech_arm_profile/light
	strength = STRENGTH_LEVEL_STRONG
	work_time = 1
	strike_cooldown = 1.1
	punch = 25
	help_power = 1
	shove_distance = 1
	shove_brute = 5
	shove_stamina = 20
	squeeze_time = 0.7 SECONDS
	squeeze_damage = 20

/datum/mech_arm_profile/combat
	strength = STRENGTH_LEVEL_SUPERHUMAN
	work_time = 0.7
	strike_cooldown = 1
	punch = 35
	help_power = 2
	shove_distance = 1
	shove_brute = 20
	shove_stamina = 40
	carbon_grab = GRAB_NECK
	squeeze_time = 1.5 SECONDS
	squeeze_damage = 50
	tear_time = 1.5 SECONDS
	tear_threshold = 0.4
	door_pry_time = 6 SECONDS
	tear_damage = 10
	can_pry = TRUE

/datum/mech_arm_profile/heavy
	strength = STRENGTH_LEVEL_SUPERHUMAN
	work_time = 3
	strike_cooldown = 3
	punch = 55
	shove_distance = 2
	shove_brute = 30
	shove_stamina = 65
	carbon_grab = GRAB_NECK
	squeeze_time = 4 SECONDS
	squeeze_damage = 70
	tear_time = 3 SECONDS
	tear_threshold = 0.7
	door_pry_time = 4 SECONDS
	tear_damage = 50
	can_pry = TRUE

/datum/mech_arm_profile/pry
	strength = STRENGTH_LEVEL_STRONG
	work_time = 1
	can_pry = TRUE

/obj/item/modular_mech_part
	var/datum/mech_arm_profile/arm_profile
	var/busy_hand = FALSE
	COOLDOWN_DECLARE(next_arm_command)

/obj/item/modular_mech_part/proc/work_delay(base_delay)
	var/obj/structure/modular_mech/body = loc
	var/obj/item/modular_mech_board/board = body.boards[/obj/item/modular_mech_board/manipulation]
	return base_delay / board.efficiency()

/obj/item/modular_mech_part/proc/begin_hand_command(base_delay)
	var/obj/structure/modular_mech/body = loc
	if(!COOLDOWN_FINISHED(src, next_arm_command) || !body.send_neural_command(1, MECH_LOAD_ARMS))
		return FALSE
	var/delay = work_delay(base_delay)
	// Healthy arms inherit the underlying item's normal click and hotkey behavior.
	if(delay > base_delay)
		COOLDOWN_START(src, next_arm_command, delay)
	return TRUE

/mob/living/carbon/human/get_actionspeed_by_category(category)
	. = ..()
	if(category & DA_CAT_TOOL)
		var/obj/item/modular_mech_part/arm = active_mech_arm()
		if(arm && (locate(/obj/item) in arm))
			return arm.work_delay(. * arm.arm_profile.work_time)
