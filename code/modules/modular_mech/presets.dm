/// Admin-spawnable loadouts share the same mount stages, hardware and power draw as scaffold-built mechs.
/obj/structure/modular_mech
	var/list/preset_parts

/obj/structure/modular_mech/proc/fit_preset()
	for(var/part_type in preset_parts)
		var/obj/item/modular_mech_part/part = new part_type(src)
		part.mounted = TRUE
		part.wired = TRUE
	for(var/board_type in list(/obj/item/modular_mech_board, /obj/item/modular_mech_board/drive, /obj/item/modular_mech_board/manipulation, /obj/item/modular_mech_board/neural))
		var/obj/item/modular_mech_board/board = new board_type(src)
		boards[board.board_slot] = board
	var/obj/item/mech_power_rod/rod = new(src)
	rods += rod
	for(var/i in 1 to MECH_CASSETTE_CAPACITY)
		new /obj/item/stock_parts/cell/high(rod)
	rails[1] = new /obj/item/crowbar/large/modular(src)
	set_neural_power(TRUE)

/obj/structure/modular_mech/ready
	name = "assembled industrial modular mech"
	preset_parts = list(
		/obj/item/modular_mech_part,
		/obj/item/modular_mech_part/industrial_right_arm,
		/obj/item/modular_mech_part/industrial_left_leg,
		/obj/item/modular_mech_part/industrial_right_leg,
		/obj/item/modular_mech_part/industrial_head,
	)

/obj/structure/modular_mech/light/ready
	name = "assembled light modular mech"
	preset_parts = list(
		/obj/item/modular_mech_part/light_left_arm,
		/obj/item/modular_mech_part/light_right_arm,
		/obj/item/modular_mech_part/light_left_leg,
		/obj/item/modular_mech_part/light_right_leg,
		/obj/item/modular_mech_part/light_head,
	)

/obj/structure/modular_mech/combat/ready
	name = "assembled combat modular mech"
	preset_parts = list(
		/obj/item/modular_mech_part/combat_left_arm,
		/obj/item/modular_mech_part/combat_right_arm,
		/obj/item/modular_mech_part/combat_left_leg,
		/obj/item/modular_mech_part/combat_right_leg,
		/obj/item/modular_mech_part/combat_head,
	)

/obj/structure/modular_mech/heavy/ready
	name = "assembled heavy modular mech"
	preset_parts = list(
		/obj/item/modular_mech_part/heavy_left_arm,
		/obj/item/modular_mech_part/heavy_right_arm,
		/obj/item/modular_mech_part/heavy_left_leg,
		/obj/item/modular_mech_part/heavy_right_leg,
		/obj/item/modular_mech_part/heavy_head,
	)

/obj/structure/modular_mech/pod/ready
	name = "assembled domed modular mech"
	preset_parts = list(
		/obj/item/modular_mech_part,
		/obj/item/modular_mech_part/industrial_right_arm,
		/obj/item/modular_mech_part/industrial_left_leg,
		/obj/item/modular_mech_part/industrial_right_leg,
	)

/obj/structure/modular_mech/light/ready/spider
	name = "assembled spider modular mech"
	preset_parts = list(
		/obj/item/modular_mech_part/light_left_arm,
		/obj/item/modular_mech_part/light_right_arm,
		/obj/item/modular_mech_part/spider_left_leg,
		/obj/item/modular_mech_part/spider_right_leg,
		/obj/item/modular_mech_part/light_head,
	)

/obj/structure/modular_mech/heavy/ready/tracks
	name = "assembled tracked modular mech"
	preset_parts = list(
		/obj/item/modular_mech_part/heavy_left_arm,
		/obj/item/modular_mech_part/heavy_right_arm,
		/obj/item/modular_mech_part/tracks_left_leg,
		/obj/item/modular_mech_part/tracks_right_leg,
		/obj/item/modular_mech_part/heavy_head,
	)
