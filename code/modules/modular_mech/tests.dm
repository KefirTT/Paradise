/datum/unit_test/room_test/modular_mech_assembly/Run()
	var/obj/structure/mech_scaffold/rack = allocate(/obj/structure/mech_scaffold)
	var/obj/structure/modular_mech/body = allocate(/obj/structure/modular_mech)
	var/mob/living/carbon/human/tech = allocate(/mob/living/carbon/human)
	TEST_ASSERT(rack.dock(body, tech), "The scaffold should load an adjacent chassis after the installation delay.")
	var/obj/item/modular_mech_part/left = allocate(/obj/item/modular_mech_part/heavy_left_leg)
	var/obj/item/modular_mech_part/right = allocate(/obj/item/modular_mech_part/heavy_right_leg)
	tech.put_in_active_hand(left)
	rack.item_interaction(tech, left)
	TEST_ASSERT_EQUAL(left.loc, rack, "Inserting a leg should only stage it.")
	tech.put_in_active_hand(right)
	rack.item_interaction(tech, right)
	var/obj/item/modular_mech_part/wrong_leg = allocate(/obj/item/modular_mech_part/light_right_leg)
	TEST_ASSERT_NOT(rack.fits(wrong_leg, body), "Mismatched legs must be rejected even when staged.")
	var/obj/item/modular_mech_part/head = allocate(/obj/item/modular_mech_part/light_head)
	var/obj/structure/modular_mech/pod/pod = allocate(/obj/structure/modular_mech/pod)
	TEST_ASSERT_NOT(rack.fits(head, pod), "A domed chassis cannot take a head.")
	var/obj/item/screwdriver/driver = allocate(/obj/item/screwdriver)
	tech.put_in_active_hand(driver)
	TEST_ASSERT_NOT(rack.work_on(left, tech), "A screwdriver cannot bolt a leg.")
	tech.drop_item_ground(driver)
	var/obj/item/wrench/wrench = allocate(/obj/item/wrench)
	tech.put_in_active_hand(wrench)
	TEST_ASSERT(rack.work_on(left, tech), "The wrench should fasten a staged leg.")
	TEST_ASSERT_EQUAL(left.loc, body, "Bolting must transfer ownership to the chassis.")
	TEST_ASSERT_NOT(left.is_connected(), "Bolting alone must not connect the drive.")
	body.forceMove(run_loc_floor_bottom_left)
	TEST_ASSERT_EQUAL(right.loc, rack, "Unbolted parts must stay behind when releasing the chassis.")
	TEST_ASSERT(body.fallen, "A single leg cannot support this prototype chassis.")
	TEST_ASSERT(rack.dock(body, tech), "Docking again should keep the staged matching leg.")
	TEST_ASSERT(rack.work_on(right, tech), "Second heavy leg should bolt.")
	TEST_ASSERT(body.has_support(), "A bolted heavy pair should stand without electricity.")
	tech.drop_item_ground(wrench)
	tech.put_in_active_hand(driver)
	TEST_ASSERT(rack.work_on(left, tech), "The screwdriver should open the panel.")
	tech.drop_item_ground(driver)
	var/obj/item/stack/cable_coil/cable = allocate(/obj/item/stack/cable_coil, run_loc_floor_bottom_left, 2)
	tech.put_in_active_hand(cable)
	TEST_ASSERT(rack.work_on(left, tech), "One length of cable should connect the leg.")
	TEST_ASSERT_EQUAL(cable.get_amount(), 1, "Connecting should consume one cable.")
	TEST_ASSERT(left.is_connected(), "A wired drive should be connected before the panel is closed.")
	tech.drop_item_ground(cable)
	tech.put_in_active_hand(driver)
	TEST_ASSERT(rack.work_on(left, tech), "The second screwdriver operation should close the panel.")
	TEST_ASSERT_EQUAL(left.mount_stage, MECH_PART_READY, "Final assembly state must be sealed.")

/datum/unit_test/room_test/modular_mech_pilot/Run()
	var/obj/structure/modular_mech/body = allocate(/obj/structure/modular_mech)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	var/obj/item/modular_mech_part/left = allocate(/obj/item/modular_mech_part/light_left_leg, body)
	var/obj/item/modular_mech_part/right = allocate(/obj/item/modular_mech_part/light_right_leg, body)
	left.mount_stage = MECH_PART_READY
	right.mount_stage = MECH_PART_READY
	var/obj/item/modular_mech_board/power = allocate(/obj/item/modular_mech_board, body)
	var/obj/item/modular_mech_board/drive/drive = allocate(/obj/item/modular_mech_board/drive, body)
	body.boards[power.type] = power
	body.boards[drive.type] = drive
	var/obj/item/modular_mech_board/neural/link = allocate(/obj/item/modular_mech_board/neural, body)
	body.boards[link.board_slot] = link
	var/obj/item/mech_power_rod/rod = allocate(/obj/item/mech_power_rod, body)
	body.rods += rod
	var/obj/item/stock_parts/cell/cell = allocate(/obj/item/stock_parts/cell, rod)
	TEST_ASSERT(body.set_neural_power(TRUE), "Manually energize the installed neural link.")
	TEST_ASSERT(body.can_rise(), "Two connected legs, required boards and energy should allow standing up.")
	body.fallen = FALSE
	TEST_ASSERT(body.board_mech(pilot), "A human should be able to enter an open chassis.")
	var/turf/start = get_turf(body)
	var/charge_before = cell.charge
	TEST_ASSERT(body.relaymove(pilot, NORTH), "Walking should work with empty hands.")
	TEST_ASSERT_EQUAL(get_turf(body), get_step(start, NORTH), "Light legs can turn and step immediately.")
	TEST_ASSERT_EQUAL(cell.charge, charge_before - 2, "A step powers the drive and transmits one command.")
	var/obj/item/wrench/item = allocate(/obj/item/wrench)
	pilot.put_in_active_hand(item)
	pilot.drop_item_ground(item)
	TEST_ASSERT_EQUAL(item.loc, body, "Q should drop the item inside the cockpit.")
	pilot.put_in_active_hand(item)
	body.set_hatch_open(FALSE)
	pilot.throw_item(start)
	TEST_ASSERT_EQUAL(pilot.get_active_hand(), item, "A closed hatch should stop a thrown personal item.")
	body.set_hatch_open(TRUE)
	TEST_ASSERT_NOT(pilot.throw_item(start), "The pilot cannot throw through the rear armor.")
	pilot.throw_item(get_step(body, NORTH))
	TEST_ASSERT(isturf(item.loc), "An open hatch should let the pilot throw outside.")
	var/obj/item/mech_hand_controller/controller = body.controllers[1]
	pilot.put_in_active_hand(controller)
	pilot.drop_item_ground(controller)
	TEST_ASSERT_EQUAL(controller.loc, body, "A dropped controller should return to its holder.")
	var/obj/item/crowbar/large/modular/pry_bar = allocate(/obj/item/crowbar/large/modular, get_turf(body))
	TEST_ASSERT_NOT(pilot.put_in_active_hand(pry_bar), "A carbon cannot pick up a mech tool.")
	var/obj/item/modular_mech_part/arm = allocate(/obj/item/modular_mech_part, body)
	arm.mount_stage = MECH_PART_READY
	var/obj/item/modular_mech_board/manipulation/control = allocate(/obj/item/modular_mech_board/manipulation, body)
	body.boards[control.type] = control
	pilot.put_in_active_hand(controller)
	controller.mech_act(pilot, MECH_HAND_INTERACT, pry_bar)
	TEST_ASSERT_EQUAL(pry_bar.loc, arm, "A connected universal arm can lift a heavy tool.")
	body.setDir(NORTH)
	TEST_ASSERT_EQUAL(body.projectile_target(BODY_ZONE_L_LEG, NORTH), pilot, "An open front exposes the pilot.")
	TEST_ASSERT_EQUAL(body.projectile_target(BODY_ZONE_PRECISE_L_FOOT, SOUTH), left, "A rear shot at the foot targets its leg.")
	body.set_hatch_open(FALSE)
	controller.run_drop_held_item(pilot)
	TEST_ASSERT_EQUAL(pry_bar.loc, get_turf(body), "Q drops the tool outside the cabin.")
	TEST_ASSERT_EQUAL(pilot.get_active_hand(), controller, "Q must leave the controller in the pilot's hand.")
	controller.mech_act(pilot, MECH_HAND_INTERACT, pry_bar)
	TEST_ASSERT(pilot.throw_item(get_step(body, NORTH)), "The external hand should throw through its normal item hook with a closed hatch.")
	TEST_ASSERT(isturf(pry_bar.loc), "The thrown tool must leave the arm.")
	TEST_ASSERT_EQUAL(pilot.get_active_hand(), controller, "Throw mode must leave the tethered controller in hand.")
	TEST_ASSERT_EQUAL(body.projectile_target(BODY_ZONE_CHEST, NORTH), body, "An intact closed chest protects the pilot.")
	var/mob/living/carbon/human/rescuer = allocate(/mob/living/carbon/human, get_step(body, EAST))
	rescuer.a_intent = INTENT_GRAB
	body.set_hatch_open(TRUE)
	rescuer.ClickOn(pilot, "button=left;left=1")
	TEST_ASSERT_EQUAL(body.pilot, pilot, "The extraction must start at the front hatch.")
	rescuer.forceMove(get_step(body, NORTHEAST))
	rescuer.next_click = 0
	rescuer.next_move = 0
	rescuer.ClickOn(pilot, "button=left;left=1")
	TEST_ASSERT_EQUAL(rescuer.pulling, pilot, "The first grab must take hold of the seated pilot.")
	TEST_ASSERT_EQUAL(rescuer.grab_state, GRAB_PASSIVE, "A cockpit grab starts passive.")
	TEST_ASSERT(body.can_control(pilot), "The pilot can drive in a passive grab.")
	rescuer.next_click = 0
	rescuer.next_move = 0
	addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(_step), rescuer, WEST), 0.2 SECONDS)
	rescuer.ClickOn(pilot, "button=left;left=1")
	TEST_ASSERT_EQUAL(rescuer.loc, get_step(body, NORTH), "The grabber took a step while upgrading.")
	TEST_ASSERT_EQUAL(rescuer.pulling, pilot, "A step within reach retains the existing grab.")
	TEST_ASSERT_EQUAL(rescuer.grab_state, GRAB_PASSIVE, "Movement cancels the upgrade to blue.")
	rescuer.next_click = 0
	rescuer.next_move = 0
	rescuer.ClickOn(pilot, "button=left;left=1")
	TEST_ASSERT_EQUAL(rescuer.grab_state, GRAB_AGGRESSIVE, "A stationary second click upgrades to blue.")
	TEST_ASSERT_EQUAL(body.pilot, pilot, "A blue grab must leave the pilot seated.")
	TEST_ASSERT_NOT(body.can_control(pilot), "A blue grab disables cockpit controls.")
	TEST_ASSERT_NOT(pilot.Move(get_turf(rescuer)), "Pulling or shoving cannot dislodge the seated pilot.")
	rescuer.next_click = 0
	rescuer.next_move = 0
	rescuer.ClickOn(pilot, "button=left;left=1")
	TEST_ASSERT_NULL(body.pilot, "Leaving the chassis releases the pilot.")
	TEST_ASSERT_EQUAL(controller.loc, body, "An ejected pilot cannot carry the controller away.")
	TEST_ASSERT_EQUAL(rescuer.pulling, pilot, "An open hatch allows a rescuer to grab the pilot.")
	TEST_ASSERT_EQUAL(rescuer.grab_state, GRAB_NECK, "Extraction should end in a red grab.")
	// A second chassis can also select the real human and upgrade the grab with its empty manipulator.
	rescuer.stop_pulling()
	rescuer.forceMove(get_step(body, NORTH))
	pilot.forceMove(get_turf(body))
	TEST_ASSERT(body.board_mech(pilot), "Reseat the released pilot.")
	var/obj/structure/modular_mech/light/ready/rescue_mech = allocate(/obj/structure/modular_mech/light/ready, get_turf(rescuer))
	TEST_ASSERT(rescue_mech.board_mech(rescuer), "The rescuer can operate the second mech.")
	rescue_mech.setDir(SOUTH)
	var/obj/item/mech_hand_controller/rescue_controller = rescue_mech.controllers[1]
	TEST_ASSERT(rescuer.put_in_active_hand(rescue_controller), "Grab with the active manipulator.")
	rescuer.next_click = 0
	rescuer.next_move = 0
	rescuer.ClickOn(body, "button=right;right=1")
	TEST_ASSERT_EQUAL(rescuer.pulling, pilot, "Right-clicking the open chassis grabs its pilot.")
	TEST_ASSERT_EQUAL(rescuer.grab_state, GRAB_AGGRESSIVE, "The light arm immediately holds the seated pilot in blue.")
	TEST_ASSERT(!body.can_control(pilot) && body.pilot == pilot, "Blue disables the controls while the pilot is seated.")
	rescuer.next_click = 0
	rescuer.next_move = 0
	var/turf/next_tile = get_step(body, NORTHEAST)
	addtimer(CALLBACK(rescue_mech, TYPE_PROC_REF(/atom/movable, forceMove), next_tile), 0.2 SECONDS)
	rescuer.ClickOn(pilot, "button=left;left=1")
	TEST_ASSERT_EQUAL(rescue_mech.loc, next_tile, "The rescuer's chassis moved during the red grab.")
	TEST_ASSERT_EQUAL(rescuer.grab_state, GRAB_AGGRESSIVE, "Movement of the grabber's chassis interrupts red.")
	TEST_ASSERT_EQUAL(body.pilot, pilot, "The manipulator must also upgrade to extract.")
	rescuer.next_click = 0
	rescuer.next_move = 0
	rescuer.ClickOn(pilot, "button=left;left=1")
	TEST_ASSERT(pilot.loc == get_step(rescue_mech, SOUTH) && rescuer.pulling == pilot && rescuer.grab_state == GRAB_NECK, "Red extracts directly into the front-facing grip.")
	rescuer.stop_pulling()
	var/plate_before = body.module_bay.plate_integrity
	var/obj/projectile/bullet/shot = allocate(/obj/projectile/bullet/weakbullet2, get_turf(body))
	shot.damage = 10
	shot.dir = NORTH
	shot.set_angle(180)
	body.bullet_act(shot, BODY_ZONE_CHEST)
	TEST_ASSERT_EQUAL(body.module_bay.plate_integrity, plate_before - 20, "An empty open cockpit takes double frontal damage.")
	body.take_damage(10000, BRUTE, BULLET, FALSE, SOUTH)
	TEST_ASSERT_EQUAL(body.module_bay.plate_integrity, 0, "The chest plate can be breached.")
	TEST_ASSERT_NOT(QDELETED(body), "Breaching the plate must not delete the chassis.")

/datum/unit_test/room_test/modular_mech_power_cassette/Run()
	var/obj/item/mech_power_rod/rod = allocate(/obj/item/mech_power_rod)
	var/mob/living/carbon/human/tech = allocate(/mob/living/carbon/human)
	TEST_ASSERT_EQUAL(rod.icon_state, "cassette_0", "An empty cassette should show the hollow casing.")
	for(var/i in 1 to 4)
		var/obj/item/stock_parts/cell/cell = allocate(/obj/item/stock_parts/cell)
		tech.put_in_active_hand(cell)
		TEST_ASSERT_EQUAL(rod.item_interaction(tech, cell), ITEM_INTERACT_SUCCESS, "Slot [i] should accept a battery.")
		TEST_ASSERT_EQUAL(rod.icon_state, "cassette_[i]", "Each inserted battery should be visible.")
	var/obj/item/stock_parts/cell/spare = allocate(/obj/item/stock_parts/cell)
	tech.put_in_active_hand(spare)
	TEST_ASSERT_EQUAL(rod.item_interaction(tech, spare), ITEM_INTERACT_BLOCKING, "A fifth battery must stay out.")
	TEST_ASSERT_EQUAL(spare.loc, tech, "The rejected battery must stay with the user.")
	rod.attack_self(tech)
	TEST_ASSERT_EQUAL(length(rod.contents), 3, "Unloading should free one slot.")
	TEST_ASSERT_EQUAL(rod.icon_state, "cassette_3", "Ejecting a battery should reveal its empty slot.")
	TEST_ASSERT_EQUAL(rod.item_interaction(tech, spare), ITEM_INTERACT_SUCCESS, "The free slot should accept a replacement.")
	for(var/i in 1 to 4)
		rod.attack_self(tech)
		TEST_ASSERT_EQUAL(rod.icon_state, "cassette_[4 - i]", "The casing should track unloading down to zero.")

/datum/unit_test/room_test/modular_mech_armor_slots/Run()
	var/obj/structure/modular_mech/heavy/ready/body = allocate(/obj/structure/modular_mech/heavy/ready)
	var/mob/living/carbon/human/tech = allocate(/mob/living/carbon/human)
	var/obj/item/mech_small_module/armor/plate = allocate(/obj/item/mech_small_module/armor)
	var/obj/item/screwdriver/tool = allocate(/obj/item/screwdriver)
	tech.put_in_active_hand(plate)
	tech.zone_selected = BODY_ZONE_HEAD
	var/obj/item/modular_mech_part/head = body.part_at_zone(tech.zone_selected)
	TEST_ASSERT_EQUAL(length(head.module_bay.contents), 3, "All three heavy head slots are occupied at manufacture.")
	TEST_ASSERT_EQUAL(head.armor.getRating(BULLET), 80, "All three integral plates count.")
	TEST_ASSERT_EQUAL(head.armor.getRating(ABSORPTION), 105, "Absorption includes each factory plate before the PR's damage clamp.")
	TEST_ASSERT_EQUAL(body.item_interaction(tech, plate), ITEM_INTERACT_BLOCKING, "Cannot add a fourth plate.")
	body.screwdriver_act(tech, tool)
	TEST_ASSERT_EQUAL(length(head.module_bay.contents), 3, "A screwdriver cannot extract factory equipment.")
	var/obj/item/mech_small_module/armor/integral = locate() in head.module_bay
	qdel(integral)
	TEST_ASSERT_EQUAL(head.armor.getRating(BULLET), 70, "Losing a plate immediately removes exactly one bonus.")
	TEST_ASSERT_EQUAL(body.item_interaction(tech, plate), ITEM_INTERACT_BLOCKING, "Even a free slot cannot bypass the two-plate limit.")
	tech.zone_selected = BODY_ZONE_CHEST
	TEST_ASSERT_EQUAL(body.item_interaction(tech, plate), ITEM_INTERACT_SUCCESS, "A chest-targeted plate enters the torso's small slot.")
	TEST_ASSERT_EQUAL(body.armor.getRating(MELEE), 60, "A removable plate adds ten to melee.")
	body.screwdriver_act(tech, tool)
	TEST_ASSERT_EQUAL(body.armor.getRating(MELEE), 50, "Removing the plate restores the base rating.")
	TEST_ASSERT(tech.is_in_hands(plate), "Only the removable plate should come out.")
	var/obj/item/modular_mech_part/spare = allocate(/obj/item/modular_mech_part/light_left_leg)
	TEST_ASSERT_EQUAL(spare.item_interaction(tech, plate), ITEM_INTERACT_SUCCESS, "A loose limb can be fitted before assembly.")
	TEST_ASSERT_EQUAL(spare.armor.getRating(BULLET), 40, "A light leg has 30 base ballistic armor plus ten.")
	var/obj/item/modular_mech_part/other = allocate(/obj/item/modular_mech_part/light_right_leg)
	TEST_ASSERT_EQUAL(other.armor.getRating(BULLET), 30, "The paired limb retains its own armor.")

/datum/unit_test/room_test/modular_mech_armor_impacts
	var/projectile_hits = 0

/datum/unit_test/room_test/modular_mech_armor_impacts/proc/count_impact()
	SIGNAL_HANDLER
	projectile_hits++

/datum/unit_test/room_test/modular_mech_armor_impacts/Run()
	var/obj/structure/modular_mech/light/ready/body = allocate(/obj/structure/modular_mech/light/ready)
	body.set_hatch_open(FALSE)
	body.setDir(NORTH)
	var/obj/item/modular_mech_part/arm = body.part_at_zone(BODY_ZONE_PRECISE_L_HAND)
	var/obj/item/module = locate(/obj/item) in arm.module_bay
	var/obj/item/wrench/held = allocate(/obj/item/wrench, arm)
	var/obj/projectile/bullet/shot = allocate(/obj/projectile/bullet/weakbullet2, get_step(body, SOUTH))
	RegisterSignal(shot, COMSIG_PROJECTILE_SELF_ON_HIT, PROC_REF(count_impact))
	shot.damage = 20
	shot.armour_penetration = -1000
	body.bullet_act(shot, BODY_ZONE_PRECISE_L_HAND)
	TEST_ASSERT_EQUAL(arm.module_bay.plate_integrity, 155, "75% absorption leaves five plate damage.")
	TEST_ASSERT_EQUAL(module.get_integrity(), 130, "Stopped shots spare the module.")
	shot.armour_penetration = 1000
	body.bullet_act(shot, BODY_ZONE_PRECISE_L_HAND)
	TEST_ASSERT_EQUAL(arm.module_bay.plate_integrity, 135, "Penetration damages intact armor as well.")
	TEST_ASSERT_EQUAL(module.get_integrity(), 110, "One installed module takes the full penetrating hit.")
	TEST_ASSERT_EQUAL(arm.get_integrity(), arm.max_integrity, "The module protects the frame.")
	module.update_integrity(1)
	body.bullet_act(shot, BODY_ZONE_PRECISE_L_HAND)
	TEST_ASSERT(QDELETED(module), "A fatal hit destroys the module.")
	TEST_ASSERT_EQUAL(arm.get_integrity(), arm.max_integrity, "Excess damage from a destroyed module does not spill.")
	body.bullet_act(shot, BODY_ZONE_PRECISE_L_HAND)
	TEST_ASSERT_EQUAL(arm.get_integrity(), arm.max_integrity - 20, "The next penetration reaches the bare frame.")
	TEST_ASSERT_EQUAL(held.get_integrity(), held.max_integrity, "An item in the hand is never an internal component.")
	arm.module_bay.plate_integrity = 0
	shot.armour_penetration = -1000
	body.bullet_act(shot, BODY_ZONE_PRECISE_L_HAND)
	TEST_ASSERT_EQUAL(arm.get_integrity(), arm.max_integrity - 40, "A destroyed plate cannot stop a weak round.")
	var/obj/structure/modular_mech/light/empty = allocate(/obj/structure/modular_mech/light)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	TEST_ASSERT(empty.board_mech(pilot), "Board a hull without installed hardware.")
	empty.setDir(NORTH)
	empty.set_hatch_open(FALSE)
	shot.armour_penetration = 1000
	for(var/angle in list(0, 90, 180))
		shot.set_angle(angle)
		var/before = pilot.getBruteLoss()
		empty.bullet_act(shot, BODY_ZONE_CHEST)
		TEST_ASSERT(pilot.getBruteLoss() > before, "Without modules, a penetration reaches the pilot from every direction.")
	TEST_ASSERT_EQUAL(empty.module_bay.plate_integrity, 190, "The chest plate also took all three hits.")
	TEST_ASSERT_EQUAL(projectile_hits, 8, "Each bullet produces exactly one projectile impact.")
	var/obj/item/modular_mech_board/board = allocate(/obj/item/modular_mech_board, empty)
	empty.boards[board.type] = board
	var/front_pilot_hits = 0
	var/rear_module_hits = 0
	for(var/i in 1 to 1000)
		if(empty.torso_internal_target(TRUE) == pilot)
			front_pilot_hits++
		if(empty.torso_internal_target(FALSE) == board)
			rear_module_hits++
	TEST_ASSERT(front_pilot_hits > 700 && front_pilot_hits < 900, "Occupied frontal hits favor the pilot at 80%.")
	TEST_ASSERT(rear_module_hits > 700 && rear_module_hits < 900, "Occupied rear hits favor the module at 80%.")
	pilot.forceMove(get_turf(empty))
	empty.bullet_act(shot, BODY_ZONE_CHEST)
	TEST_ASSERT_EQUAL(board.get_integrity(), 110, "An unoccupied closed hull redirects the hit to its fitted board.")
	var/mob/living/carbon/human/attacker = allocate(/mob/living/carbon/human, get_step(body, SOUTH))
	var/obj/item/wrench/tool = allocate(/obj/item/wrench, attacker)
	tool.force = 10
	tool.armour_penetration = 1000
	attacker.zone_selected = BODY_ZONE_PRECISE_R_FOOT
	var/obj/item/modular_mech_part/leg = body.part_at_zone(attacker.zone_selected)
	var/old_hp = leg.get_integrity()
	body.proceed_attack_results(tool, attacker, list())
	TEST_ASSERT_EQUAL(leg.get_integrity(), old_hp - tool.get_final_force(attacker, leg), "Melee targeting a foot reaches that leg through the normal object attack.")

/datum/unit_test/room_test/modular_mech_critical_boards/Run()
	var/obj/structure/modular_mech/light/ready/body = allocate(/obj/structure/modular_mech/light/ready)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	TEST_ASSERT(body.board_mech(pilot), "Board a fully equipped chassis.")
	var/obj/item/modular_mech_board/power = body.boards[/obj/item/modular_mech_board]
	var/obj/item/modular_mech_board/drive = body.boards[/obj/item/modular_mech_board/drive]
	var/obj/item/modular_mech_board/hands = body.boards[/obj/item/modular_mech_board/manipulation]
	var/obj/item/modular_mech_board/link = body.boards[/obj/item/modular_mech_board/neural]
	var/obj/item/modular_mech_part/leg = body.installed_part(BODY_ZONE_L_LEG)
	var/obj/item/mech_hand_controller/controller = body.controllers[1]
	TEST_ASSERT(pilot.put_in_active_hand(controller), "Take a controller.")
	var/obj/item/modular_mech_part/arm = controller.working_arm(pilot)
	TEST_ASSERT(arm, "A ready chassis starts with a working neural link.")
	drive.update_integrity(91)
	TEST_ASSERT_EQUAL(drive.efficiency(), 1, "70% integrity is the start of the degradation range.")
	drive.update_integrity(52)
	TEST_ASSERT_EQUAL(drive.efficiency(), 0.75, "40% integrity provides three quarters of nominal speed.")
	drive.update_integrity(1)
	body.setDir(NORTH)
	TEST_ASSERT(body.relaymove(pilot, NORTH), "A severely damaged drive still moves.")
	TEST_ASSERT_EQUAL(COOLDOWN_TIMELEFT(body, next_step), leg.step_delay * 2, "10% and below halves movement speed.")
	qdel(drive)
	TEST_ASSERT_NOT(body.can_drive(pilot), "A destroyed drive stops movement.")
	TEST_ASSERT_EQUAL(controller.working_arm(pilot), arm, "Drive failure leaves independent arms available.")
	hands.update_integrity(13)
	TEST_ASSERT_EQUAL(arm.work_delay(10), 20, "Timed actions of the damaged arm take twice as long.")
	TEST_ASSERT(arm.begin_hand_command(CLICK_CD_MELEE), "Transmit an arm command.")
	TEST_ASSERT_EQUAL(COOLDOWN_TIMELEFT(arm, next_arm_command), 2 * CLICK_CD_MELEE, "Instant hand actions also respect damaged throughput.")
	TEST_ASSERT_NOT(arm.begin_hand_command(CLICK_CD_MELEE), "A repeated command cannot bypass a recovering arm.")
	power.update_integrity(13)
	var/charge = body.available_charge()
	body.process(2)
	TEST_ASSERT_EQUAL(charge - body.available_charge(), 4, "The power board doubles passive draw at peak damage.")
	charge = body.available_charge()
	TEST_ASSERT(body.send_neural_command(1), "An intact link always obeys.")
	TEST_ASSERT_EQUAL(charge - body.available_charge(), 4, "The same multiplier applies to active and actuator draw.")
	var/datum/action/innate/modular_mech/neural/switch_action = locate() in body.pilot_actions
	TEST_ASSERT_EQUAL(switch_action.button_icon_state, "mech_internals_on", "The switch shows the initial link state on boarding.")
	switch_action.Trigger(pilot)
	TEST_ASSERT_NOT(body.neural_powered, "The cockpit switch disconnects the link.")
	TEST_ASSERT_EQUAL(switch_action.button_icon_state, "mech_internals_off", "The cockpit switch reflects the new state.")
	charge = body.available_charge()
	body.process(2)
	TEST_ASSERT_NULL(controller.working_arm(pilot), "An offline link isolates both controllers.")
	TEST_ASSERT_NOT(body.send_neural_command(1), "Offline inputs cannot reach the actuators.")
	TEST_ASSERT_EQUAL(body.available_charge(), charge, "The switched-off link draws neither idle nor active power.")
	TEST_ASSERT(body.can_control(pilot), "The pilot retains physical cockpit actions.")
	switch_action.Trigger(pilot)
	TEST_ASSERT(body.neural_ready(), "The same physical switch restarts the link.")
	link.update_integrity(13)
	charge = body.available_charge()
	var/accepted = 0
	for(var/i in 1 to 300)
		if(body.send_neural_command(1))
			accepted++
	TEST_ASSERT(accepted > 90 && accepted < 210, "A severely damaged link drops about half the commands.")
	TEST_ASSERT_EQUAL(charge - body.available_charge(), (300 + accepted) * 2, "Each transmission is billed once and only accepted commands power an actuator.")
	qdel(link)
	TEST_ASSERT_NOT(body.neural_powered || body.set_neural_power(TRUE), "Losing the neural board cuts its switch until replacement.")
	var/obj/item/modular_mech_board/neural/replacement = allocate(/obj/item/modular_mech_board/neural)
	pilot.transfer_item_to_loc(controller, body, force = TRUE)
	pilot.put_in_active_hand(replacement)
	TEST_ASSERT_EQUAL(body.item_interaction(pilot, replacement), ITEM_INTERACT_SUCCESS, "Install a replacement directly into the torso.")
	TEST_ASSERT_NOT(body.neural_powered, "A replacement is switched on manually.")
	TEST_ASSERT(body.set_neural_power(TRUE), "The replacement link restores command transmission.")
	var/obj/item/modular_mech_board/variant = allocate(/obj/item/modular_mech_board)
	variant.board_slot = replacement.board_slot
	pilot.put_in_active_hand(variant)
	TEST_ASSERT_EQUAL(body.install_hardware(variant, pilot), ITEM_INTERACT_BLOCKING, "A different type with the same function cannot occupy a second socket.")
	TEST_ASSERT_EQUAL(variant.loc, pilot, "A rejected board stays in the hand.")
	qdel(hands)
	TEST_ASSERT_NULL(body.boards[/obj/item/modular_mech_board/manipulation], "Destroyed manipulator electronics vacate the socket.")
	qdel(power)
	charge = body.available_charge()
	body.process(2)
	TEST_ASSERT_NOT(body.draw_power(10) || body.neural_powered, "A missing power board cuts the bus and the neural link.")
	TEST_ASSERT_EQUAL(body.available_charge(), charge, "Unpowered systems leave the batteries untouched.")

/datum/unit_test/room_test/modular_mech_presets/Run()
	var/list/presets = list(
		/obj/structure/modular_mech/ready = 240,
		/obj/structure/modular_mech/light/ready = 200,
		/obj/structure/modular_mech/combat/ready = 270,
		/obj/structure/modular_mech/heavy/ready = 270,
		/obj/structure/modular_mech/pod/ready = 210,
		/obj/structure/modular_mech/light/ready/spider = 200,
		/obj/structure/modular_mech/heavy/ready/tracks = 270,
	)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	pilot.fov_set(180, TRUE)
	for(var/path in presets)
		var/obj/structure/modular_mech/body = allocate(path)
		TEST_ASSERT(body.can_rise(), "[path] should have powered working drives.")
		TEST_ASSERT(!body.fallen && body.hatch_open, "[path] should spawn upright with its hatch open.")
		TEST_ASSERT_EQUAL(length(body.boards), 4, "[path] must have every control board.")
		var/obj/item/mech_power_rod/rod = body.rods[1]
		TEST_ASSERT_EQUAL(length(rod.contents), 4, "[path] needs a full cassette.")
		TEST_ASSERT_EQUAL(rod.icon_state, "cassette_4", "[path] should show every preinstalled battery.")
		TEST_ASSERT(body.rails[1], "[path] should carry a heavy tool.")
		for(var/zone in list(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
			var/obj/item/modular_mech_part/part = body.installed_part(zone)
			TEST_ASSERT(part?.is_operational(), "[path] lacks a working [zone].")
		TEST_ASSERT(body.board_mech(pilot), "The preset should be boardable.")
		var/datum/component/field_of_view/view = pilot.GetComponent(/datum/component/field_of_view)
		TEST_ASSERT_EQUAL(view?.blind_angle, body.accepts_head ? 90 : 120, "Open hatch blind angle.")
		var/datum/action/innate/modular_mech/hatch/hatch = locate() in body.pilot_actions
		hatch.Trigger(pilot)
		TEST_ASSERT_EQUAL(view.blind_angle, presets[path], "Closed hatch blind angle.")
		var/datum/action/innate/modular_mech/visor/visor = locate() in body.pilot_actions
		if(body.accepts_head)
			TEST_ASSERT(visor, "The pilot needs a helmet button.")
			visor.Trigger(pilot)
			TEST_ASSERT_EQUAL(pilot.head, body.visor, "The helmet must occupy the head slot.")
			TEST_ASSERT_NULL(pilot.GetComponent(/datum/component/field_of_view), "An operational head and worn helmet give full vision.")
			var/obj/item/modular_mech_part/head = body.installed_part(BODY_ZONE_HEAD)
			head.update_integrity(1)
			view = pilot.GetComponent(/datum/component/field_of_view)
			TEST_ASSERT_EQUAL(view?.blind_angle, presets[path], "A disabled head loses its camera feed.")
		else
			TEST_ASSERT_NULL(visor, "A dome has no camera helmet.")
		var/datum/action/innate/modular_mech/controller/right/controller = locate() in body.pilot_actions
		controller.Trigger(pilot)
		TEST_ASSERT(istype(pilot.r_hand, /obj/item/mech_hand_controller/right), "The right controller belongs in the right hand.")
		controller.Trigger(pilot)
		TEST_ASSERT_NULL(pilot.r_hand, "The same button stows the controller.")
		body.setDir(WEST)
		var/turf/start = get_turf(body)
		var/obj/item/modular_mech_part/leg = body.installed_part(BODY_ZONE_L_LEG)
		COOLDOWN_RESET(body, next_step)
		pilot.keybind_face_direction(NORTH)
		TEST_ASSERT_EQUAL(body.dir, NORTH, "Ctrl plus a direction turns every drive in place.")
		TEST_ASSERT_EQUAL(get_turf(body), start, "Ctrl turning must not translate the chassis.")
		COOLDOWN_RESET(body, next_step)
		if(leg.series == "tracks")
			TEST_ASSERT_NOT(body.relaymove(pilot, NORTHEAST), "Tracks reject diagonal input.")
			TEST_ASSERT(body.relaymove(pilot, EAST), "A perpendicular input turns tracks.")
			TEST_ASSERT_EQUAL(get_turf(body), start, "A tracked turn consumes the first movement input.")
		else
			TEST_ASSERT(body.relaymove(pilot, NORTHEAST), "All legs accept diagonal movement.")
			if(leg.turn_delay)
				TEST_ASSERT_EQUAL(get_turf(body), start, "Heavy drives spend one input on a turn.")
				TEST_ASSERT_NOT(body.relaymove(pilot, NORTHEAST), "The pivot consumes drive time.")
				COOLDOWN_RESET(body, next_step)
				TEST_ASSERT(body.relaymove(pilot, NORTHEAST), "The next eligible input steps diagonally.")
			TEST_ASSERT_EQUAL(get_turf(body), get_step(start, NORTHEAST), "Walkers reach the diagonal tile.")
		TEST_ASSERT_EQUAL(body.dir, EAST, "The chassis faces the selected heading.")
		pilot.AddElement(/datum/element/facing_to_mouse)
		COOLDOWN_RESET(body, next_step)
		SEND_SIGNAL(pilot, COMSIG_ATOM_MOUSE_ENTERED, get_step(body, SOUTH))
		var/expected_facing = leg.series == "tracks" ? EAST : SOUTH
		TEST_ASSERT_EQUAL(body.dir, expected_facing, "Tracks ignore cursor rotation, other drives follow it.")
		COOLDOWN_RESET(body, next_step)
		start = get_turf(body)
		TEST_ASSERT(body.relaymove(pilot, WEST), "Cursor strafing or tracked reverse translates the chassis.")
		TEST_ASSERT_EQUAL(get_turf(body), get_step(start, WEST), "Reverse and strafe move one tile.")
		TEST_ASSERT_EQUAL(COOLDOWN_TIMELEFT(body, next_step), leg.step_delay * (leg.series == "spiderlegs" ? 1 : 3), "Nonforward speed depends on the drive.")
		TEST_ASSERT_EQUAL(body.dir, expected_facing, "Reverse and strafe preserve facing.")
		TEST_ASSERT_EQUAL(pilot.dir, expected_facing, "The seated pilot faces with the chassis.")
		pilot.RemoveElement(/datum/element/facing_to_mouse)
		hatch.Trigger(pilot)
		var/datum/action/innate/modular_mech/leave/leave = locate() in body.pilot_actions
		leave.Trigger(pilot)
		TEST_ASSERT_NULL(body.pilot, "Exit should release the pilot.")
		TEST_ASSERT_NULL(pilot.head, "Exit should stow the helmet.")
		view = pilot.GetComponent(/datum/component/field_of_view)
		TEST_ASSERT(view?.blind_angle == 180 && view.black_fov_enabled, "Leaving restores the pilot's own vision.")
		TEST_ASSERT_EQUAL(length(body.pilot_actions), 0, "Actions should be removed on exit.")
		pilot.forceMove(run_loc_floor_bottom_left)
		qdel(body)

/datum/unit_test/room_test/modular_mech_doors/Run()
	var/obj/structure/modular_mech/light/ready/body = allocate(/obj/structure/modular_mech/light/ready)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	TEST_ASSERT(body.board_mech(pilot), "The pilot should board.")
	body.set_hatch_open(FALSE)
	var/datum/action/innate/modular_mech/controller/right/controller = locate() in body.pilot_actions
	controller.Trigger(pilot)
	pilot.hand = FALSE
	body.setDir(NORTH)
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, get_step(body, NORTH))
	door.req_access = list(ACCESS_CAPTAIN)
	pilot.ClickOn(door, "button=left;left=1")
	TEST_ASSERT(door.density && !door.operating, "A manipulator cannot open a restricted airlock without ID.")
	var/obj/item/card/id/id = allocate(/obj/item/card/id)
	id.access = list(ACCESS_CAPTAIN)
	var/obj/item/clothing/under/uniform = allocate(/obj/item/clothing/under/color/grey)
	TEST_ASSERT(pilot.equip_to_slot_if_possible(uniform, ITEM_SLOT_CLOTH_INNER), "The test pilot should wear a uniform.")
	TEST_ASSERT(pilot.equip_to_slot_if_possible(id, ITEM_SLOT_ID), "The test pilot should wear the authorized ID.")
	pilot.next_click = 0
	pilot.next_move = 0
	pilot.ClickOn(door, "button=left;left=1")
	sleep(2 SECONDS)
	TEST_ASSERT_NOT(door.density, "Clicking a door with a controller must use the pilot's ID.")
	door.close()
	sleep(1 SECONDS)
	TEST_ASSERT(door.density && !door.operating, "The airlock should finish closing before the collision.")
	var/turf/before_bump = get_turf(body)
	door.locked = TRUE
	body.relaymove(pilot, NORTH)
	sleep(2 SECONDS)
	TEST_ASSERT(door.density, "Bumping a bolted door must leave it closed.")
	TEST_ASSERT_EQUAL(get_turf(body), before_bump, "A closed door should stop the chassis.")
	door.locked = FALSE
	body.relaymove(pilot, NORTH)
	sleep(2 SECONDS)
	TEST_ASSERT_NOT(door.density, "Driving into an airlock must use the pilot's ID.")

/datum/unit_test/room_test/modular_mech_force_doors/Run()
	var/obj/structure/modular_mech/combat/ready/body = allocate(/obj/structure/modular_mech/combat/ready)
	qdel(body.installed_part(BODY_ZONE_R_ARM))
	var/obj/item/modular_mech_part/heavy_right_arm/heavy = allocate(/obj/item/modular_mech_part/heavy_right_arm, body)
	heavy.mount_stage = MECH_PART_READY
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	TEST_ASSERT(body.board_mech(pilot), "Board with one combat and one heavy arm.")
	body.setDir(NORTH)
	var/turf/front = get_step(body, NORTH)
	var/obj/item/mech_hand_controller/left = body.controllers[1]
	var/obj/item/mech_hand_controller/right = body.controllers[2]
	TEST_ASSERT(pilot.put_in_active_hand(left) && pilot.put_in_inactive_hand(right), "Equip both controllers.")
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, front)
	door.req_access = list(ACCESS_CAPTAIN)
	door.welded = TRUE
	door.locked = TRUE
	door.main_power_lost_until = -1
	door.backup_power_lost_until = -1
	pilot.a_intent = INTENT_GRAB
	INVOKE_ASYNC(pilot, TYPE_PROC_REF(/mob, ClickOn), door, "button=left;left=1")
	sleep(1 SECONDS)
	TEST_ASSERT(left.working_arm(pilot).busy_hand, "A grab click through the controller starts prying.")
	pilot.hand = !pilot.hand
	sleep(1 SECONDS)
	TEST_ASSERT(door.density && !(door.obj_flags & EMAGGED) && door.welded && door.locked, "Switching hands cancels without damaging the door.")
	pilot.hand = !pilot.hand
	var/start = world.time
	TEST_ASSERT(left.mech_act(pilot, MECH_HAND_INTERACT, door), "Combat arm opens the welded and bolted airlock without power or ID.")
	TEST_ASSERT(world.time >= start + 6 SECONDS, "A combat arm takes six seconds.")
	sleep(1 SECONDS)
	TEST_ASSERT(!door.density && !door.opacity && (door.obj_flags & EMAGGED), "The airlock is open and its electronics are burnt.")
	door.close(TRUE)
	sleep(1 SECONDS)
	TEST_ASSERT_NOT(door.density, "Normal airlock controls cannot close the burnt door.")
	qdel(door)
	pilot.hand = !pilot.hand
	var/obj/machinery/door/poddoor/shutters/radiation/shutters = allocate(/obj/machinery/door/poddoor/shutters/radiation, front)
	start = world.time
	TEST_ASSERT(right.mech_act(pilot, MECH_HAND_INTERACT, shutters), "The heavy arm forces powered shutters.")
	TEST_ASSERT(world.time >= start + 4 SECONDS && world.time < start + 6 SECONDS, "Four-second heavy pry plus the shutter animation.")
	shutters.close()
	TEST_ASSERT(!shutters.density && !shutters.opacity && (shutters.obj_flags & EMAGGED), "The shutter stays open despite a close command.")
	TEST_ASSERT_EQUAL(shutters.rad_insulation, RAD_NO_INSULATION, "Open radiation shutters cannot shield radiation.")
	qdel(shutters)
	var/obj/structure/ore_box/crate = allocate(/obj/structure/ore_box, front)
	crate.max_integrity = 1000
	crate.update_integrity(1000)
	pilot.a_intent = INTENT_HARM
	right.mech_act(pilot, MECH_HAND_INTERACT, crate)
	TEST_ASSERT_EQUAL(crate.get_integrity(), 835, "A heavy fist deals 165 to unarmored equipment.")
	var/obj/item/cane/tool = allocate(/obj/item/cane, front)
	heavy.hold_item(tool, TRUE, TRUE)
	var/before = crate.get_integrity()
	right.mech_act(pilot, MECH_HAND_INTERACT, crate)
	TEST_ASSERT_EQUAL(before - crate.get_integrity(), (tool.force + 6) * 3, "A held weapon triples force after the arm strength bonus.")
	before = crate.get_integrity()
	right.mech_act(pilot, MECH_HAND_THROW, crate)
	sleep(1 SECONDS)
	TEST_ASSERT_EQUAL(before - crate.get_integrity(), tool.throwforce * 3, "An item thrown by the arm triples impact damage to equipment.")
	var/obj/item/gun/projectile/revolver/gun = allocate(/obj/item/gun/projectile/revolver)
	var/obj/item/ammo_casing/a357/round = allocate(/obj/item/ammo_casing/a357)
	heavy.hold_item(gun, TRUE, TRUE)
	round.ready_proj(crate, pilot, FALSE, firer_source_atom = gun)
	right.run_drop_held_item(pilot)
	before = crate.get_integrity()
	var/bullet_damage = round.BB.damage
	crate.bullet_act(round.BB)
	TEST_ASSERT_EQUAL(before - crate.get_integrity(), bullet_damage * 3, "A round fired by the mech retains its object damage after the gun leaves the arm.")
	pilot.transfer_item_to_loc(left, body, force = TRUE)
	TEST_ASSERT(pilot.put_in_inactive_hand(gun), "The personal firearm is now in the pilot's own hand.")
	var/obj/item/ammo_casing/a357/personal_round = allocate(/obj/item/ammo_casing/a357)
	personal_round.ready_proj(crate, pilot, FALSE, firer_source_atom = gun)
	TEST_ASSERT_EQUAL(personal_round.BB.damage_to_object(crate), personal_round.BB.damage, "A pilot's personal gun does ordinary damage from the same cockpit.")
	var/obj/structure/holosign/barrier/cyborg/barrier = allocate(/obj/structure/holosign/barrier/cyborg, front)
	var/obj/projectile/beam/disabler/beam = allocate(/obj/projectile/beam/disabler)
	beam.fired_from_mech_arm = TRUE
	beam.damage = 0
	barrier.bullet_act(beam)
	TEST_ASSERT(QDELETED(barrier), "The mech disabler's special 15 damage shatters a 10-integrity energy barrier.")

/datum/unit_test/room_test/modular_mech_hands
	var/secondary_clicks = 0
	var/atom/throw_target

/datum/unit_test/room_test/modular_mech_hands/proc/on_item_thrown(datum/source, datum/thrownthing/flight)
	SIGNAL_HANDLER
	throw_target = flight.target_turf

/datum/unit_test/room_test/modular_mech_hands/proc/on_secondary_click()
	SIGNAL_HANDLER
	secondary_clicks++
	return COMPONENT_CANCEL_ATTACK_CHAIN

/datum/unit_test/room_test/modular_mech_hands/Run()
	var/obj/structure/modular_mech/light/ready/body = allocate(/obj/structure/modular_mech/light/ready)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	TEST_ASSERT(body.board_mech(pilot), "The test pilot should board.")
	body.set_hatch_open(FALSE)
	var/obj/item/mech_hand_controller/controller = body.controllers[1]
	TEST_ASSERT(pilot.put_in_active_hand(controller), "The active hand must hold the controller.")
	var/obj/item/modular_mech_part/arm = body.installed_part(controller.arm_slot)
	var/turf/near = get_step(body, NORTH)
	var/turf/far = get_step(near, NORTH)
	body.setDir(SOUTH)
	var/obj/item/wrench/rear_tool = allocate(/obj/item/wrench, near)
	pilot.ClickOn(rear_tool, "button=left;left=1")
	TEST_ASSERT_EQUAL(rear_tool.loc, near, "The manipulator cannot pick up behind the hull.")
	pilot.next_click = 0
	body.setDir(NORTH)
	var/obj/item/flashlight/lamp = allocate(/obj/item/flashlight, far)
	pilot.ClickOn(lamp, "button=left;left=1")
	TEST_ASSERT_EQUAL(lamp.loc, far, "An empty manipulator cannot pick up a distant item.")
	lamp.forceMove(near)
	pilot.next_click = 0
	pilot.ClickOn(lamp, "button=left;left=1")
	TEST_ASSERT_EQUAL(lamp.loc, arm, "A world click picks up into the active manipulator.")
	TEST_ASSERT(lamp.item_flags & IN_INVENTORY, "Picking up should run the item's pickup hook.")
	TEST_ASSERT(pilot.is_in_active_hand(lamp), "The tool must recognize the current operator.")
	TEST_ASSERT_EQUAL(pilot.hands_can_use_topic(lamp), UI_INTERACTIVE, "Held-item UIs must recognize the manipulator.")
	var/was_on = lamp.on
	pilot.execute_mode()
	TEST_ASSERT(lamp.on != was_on, "Z activates the physical item outside the closed cabin.")
	var/datum/component/overlay_lighting/light = lamp.GetComponent(/datum/component/overlay_lighting)
	TEST_ASSERT_EQUAL(light.current_holder, body, "The flashlight beam must originate at the chassis.")
	RegisterSignal(lamp, COMSIG_ITEM_ATTACK_SELF_SECONDARY, PROC_REF(on_secondary_click))
	pilot.next_click = 0
	pilot.ClickOn(controller, "button=right;right=1")
	TEST_ASSERT_EQUAL(secondary_clicks, 1, "A secondary self click reaches the item in the external hand.")
	RegisterSignal(far, COMSIG_ATOM_RANGED_ITEM_INTERACTION_SECONDARY, PROC_REF(on_secondary_click))
	pilot.next_click = 0
	pilot.ClickOn(far, "button=right;right=1")
	TEST_ASSERT_EQUAL(secondary_clicks, 2, "A ranged secondary click uses the item's ranged interaction chain.")
	TEST_ASSERT_EQUAL(lamp.loc, arm, "A secondary click on the ground keeps the tool in the arm.")
	controller.run_drop_held_item(pilot)
	TEST_ASSERT_EQUAL(lamp.loc, get_turf(body), "Q drops to the ground under the chassis.")
	TEST_ASSERT_NOT(lamp.item_flags & IN_INVENTORY, "A released item must leave inventory.")
	TEST_ASSERT_EQUAL(light.current_holder, lamp, "Dropping the flashlight returns its beam to the item.")
	TEST_ASSERT_EQUAL(pilot.get_active_hand(), controller, "Q keeps the physical controller.")
	var/obj/machinery/driver_button/button = allocate(/obj/machinery/driver_button, near)
	button.id_tag = null
	button.stat &= ~NOPOWER
	controller.mech_act(pilot, MECH_HAND_INTERACT, button)
	TEST_ASSERT(button.active, "An empty manipulator should press a real machine button.")
	TEST_ASSERT_EQUAL(pilot.shared_living_ui_distance(button), UI_INTERACTIVE, "A reachable machine should accept physical UI interaction.")
	var/obj/machinery/floodlight/floodlight = allocate(/obj/machinery/floodlight, near)
	var/obj/item/stock_parts/cell/battery = floodlight.cell
	floodlight.open = TRUE
	controller.mech_act(pilot, MECH_HAND_INTERACT, floodlight)
	TEST_ASSERT_EQUAL(battery.loc, arm, "Taking a machine's battery must place it in the external hand.")
	controller.mech_act(pilot, MECH_HAND_INTERACT, floodlight)
	TEST_ASSERT_EQUAL(floodlight.cell, battery, "Using the held battery on a machine reinstalls it.")
	TEST_ASSERT_EQUAL(battery.loc, floodlight, "The battery leaves the external hand.")
	var/obj/item/gun/projectile/automatic/pistol/gun = allocate(/obj/item/gun/projectile/automatic/pistol, near)
	gun.trigger_guard = TRIGGER_GUARD_NORMAL
	TEST_ASSERT_NOT(gun.used_with_chunky_fingers(pilot), "The pilot's own hands retain their traits.")
	controller.mech_act(pilot, MECH_HAND_INTERACT, gun)
	TEST_ASSERT_EQUAL(gun.loc, arm, "The arm can lift a gun.")
	body.setDir(SOUTH)
	TEST_ASSERT_NOT(controller.mech_act(pilot, MECH_HAND_THROW, far), "A controller cannot throw outside the facing arc.")
	TEST_ASSERT_EQUAL(gun.loc, arm, "A blocked throw must leave the item held.")
	TEST_ASSERT_EQUAL(pilot.shared_living_ui_distance(button, FALSE), UI_CLOSE, "Turning away closes the arm's machinery interaction.")
	body.setDir(NORTH)
	TEST_ASSERT_NOT(pilot.can_use_guns(gun), "Chunky manipulator fingers cannot fit a normal trigger guard.")
	RegisterSignal(gun, COMSIG_MOVABLE_POST_THROW, PROC_REF(on_item_thrown))
	pilot.in_throw_mode = TRUE
	pilot.next_click = 0
	pilot.next_move = 0
	pilot.ClickOn(far, "button=left;left=1")
	TEST_ASSERT_NOT(pilot.in_throw_mode, "Throw click clears throw mode.")
	TEST_ASSERT_EQUAL(throw_target, far, "The throw subsystem must launch the held item toward the clicked tile.")
	TEST_ASSERT(isturf(gun.loc), "The thrown item must be in the world, including when it hits the floodlight.")
	TEST_ASSERT_EQUAL(pilot.get_active_hand(), controller, "R keeps the physical controller.")
	var/obj/item/storage/box/box = allocate(/obj/item/storage/box, near)
	var/obj/item/screwdriver/driver = allocate(/obj/item/screwdriver, box)
	pilot.s_active = box
	controller.mech_act(pilot, MECH_HAND_INTERACT, driver)
	TEST_ASSERT_EQUAL(driver.loc, arm, "Items in an open storage box can be taken with the manipulator.")
	var/obj/item/mech_hand_controller/other = body.controllers[2]
	TEST_ASSERT(pilot.put_in_inactive_hand(other), "Both controllers must fit independently.")
	pilot.hand = !pilot.hand
	var/obj/item/radio/radio = allocate(/obj/item/radio, near)
	other.mech_act(pilot, MECH_HAND_INTERACT, radio)
	pilot.hand = !pilot.hand
	var/was_open = radio.b_stat
	pilot.next_click = 0
	pilot.next_move = 0
	pilot.ClickOn(other, "button=left;left=1")
	TEST_ASSERT(radio.b_stat != was_open, "The screwdriver should open the radio held by the opposite manipulator.")
	controller.run_drop_held_item(pilot)
	TEST_ASSERT(pilot.is_in_inactive_hand(radio), "Dropping a tool must leave the other manipulator alone.")
	arm.mount_stage = MECH_PART_BOLTED
	controller.mech_act(pilot, MECH_HAND_INTERACT, lamp)
	TEST_ASSERT_EQUAL(lamp.loc, get_turf(body), "An unconnected arm cannot pick up an item.")

/datum/unit_test/room_test/modular_mech_arm_grips/Run()
	var/turf/start = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/obj/structure/modular_mech/light/ready/body = allocate(/obj/structure/modular_mech/light/ready, start)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human, start)
	TEST_ASSERT(body.board_mech(pilot), "Board the attacker.")
	body.setDir(NORTH)
	var/obj/item/mech_hand_controller/controller = body.controllers[1]
	TEST_ASSERT(pilot.put_in_active_hand(controller), "Take the light arm controller.")
	var/obj/item/modular_mech_part/arm = controller.working_arm(pilot)
	var/turf/front = get_step(body, NORTH)
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human, front)
	pilot.zone_selected = BODY_ZONE_L_ARM
	pilot.a_intent = INTENT_HARM
	pilot.ClickOn(person, "button=left;left=1")
	TEST_ASSERT_EQUAL(person.get_organ(BODY_ZONE_L_ARM).brute_dam, 25, "A normal click punches the targeted arm for 25.")
	pilot.a_intent = INTENT_GRAB
	controller.mech_act(pilot, MECH_HAND_INTERACT, person)
	TEST_ASSERT_EQUAL(body.grip_arm, arm, "The installed manipulator owns the native pull.")
	TEST_ASSERT_EQUAL(pilot.grab_state, GRAB_AGGRESSIVE, "Light grabs a carbon in blue.")
	var/turf/origin = body.loc
	TEST_ASSERT(body.relaymove(pilot, SOUTH), "Drive away from a grabbed target.")
	TEST_ASSERT_EQUAL(person.loc, get_step(body, SOUTH), "A grabbed person turns with the chassis and moves ahead of its step.")
	var/obj/item/modular_mech_part/leg = body.installed_part(BODY_ZONE_L_LEG)
	TEST_ASSERT_EQUAL(COOLDOWN_TIMELEFT(body, next_step), leg.step_delay, "Carrying a person uses the normal step delay.")
	TEST_ASSERT_EQUAL(pilot.pulling, person, "Turning away from a grabbed person retains the grip.")
	body.setDir(NORTH)
	TEST_ASSERT_EQUAL(person.loc, get_step(body, NORTH), "A half-turn carries the person around to the new facing.")
	TEST_ASSERT_EQUAL(person.pixel_y, person.base_pixel_y - GRAB_PIXEL_SHIFT_AGGRESSIVE, "The normal mob grab offset points toward the holding hand.")
	controller.mech_act(pilot, MECH_HAND_INTERACT, person)
	TEST_ASSERT_EQUAL(pilot.grab_state, GRAB_NECK, "A second grab upgrades light to red.")
	var/before = person.getBruteLoss()
	controller.mech_act(pilot, MECH_HAND_INTERACT, person)
	TEST_ASSERT(person.getBruteLoss() > before, "Repeated red grab squeezes the torso.")
	controller.run_drop_held_item(pilot)
	TEST_ASSERT_NULL(pilot.pulling, "Q releases the actual pull.")
	TEST_ASSERT_NULL(body.grip_arm, "Releasing the target frees the manipulator.")
	person.forceMove(get_step(body, EAST))
	var/obj/structure/ore_box/ore = allocate(/obj/structure/ore_box, origin)
	controller.mech_act(pilot, MECH_HAND_INTERACT, ore)
	TEST_ASSERT_EQUAL(pilot.pulling, ore, "Grab the ore box as a world object.")
	TEST_ASSERT_EQUAL(pilot.grab_state, GRAB_AGGRESSIVE, "Cargo stays in blue.")
	before = ore.get_integrity()
	controller.mech_act(pilot, MECH_HAND_INTERACT, ore)
	TEST_ASSERT_EQUAL(before - ore.get_integrity(), 60, "Squeezing cargo damages the object.")
	TEST_ASSERT(pilot.throw_item(get_step(origin, NORTH)), "R throws grabbed cargo.")
	TEST_ASSERT_NULL(body.grip_arm, "A thrown box frees the hand.")
	var/obj/structure/modular_mech/enemy = allocate(/obj/structure/modular_mech/heavy/ready, get_step(body, NORTHWEST))
	controller.mech_act(pilot, MECH_HAND_INTERACT, enemy)
	TEST_ASSERT_EQUAL(enemy.loc, get_step(body, NORTH), "A grabbed chassis moves from the side into the facing tile.")
	COOLDOWN_RESET(body, next_step)
	TEST_ASSERT(body.relaymove(pilot, SOUTH), "The grabbing chassis can turn and walk with another mech.")
	TEST_ASSERT_EQUAL(enemy.loc, get_step(body, SOUTH), "The grabbed mech stays in front through a half-turn and a step.")
	TEST_ASSERT_EQUAL(COOLDOWN_TIMELEFT(body, next_step), leg.step_delay * 2, "Carrying another chassis halves walking speed.")
	controller.run_drop_held_item(pilot)
	COOLDOWN_RESET(body, next_step)
	TEST_ASSERT(body.relaymove(pilot, NORTH), "Walk away after releasing the other chassis.")
	TEST_ASSERT_EQUAL(COOLDOWN_TIMELEFT(body, next_step), leg.step_delay, "Releasing the chassis restores normal speed.")

/datum/unit_test/room_test/modular_mech_cargo
	var/throw_pixel_x
	var/throw_pixel_y

/datum/unit_test/room_test/modular_mech_cargo/proc/on_pre_throw(obj/cargo)
	SIGNAL_HANDLER
	throw_pixel_x = cargo.pixel_x
	throw_pixel_y = cargo.pixel_y

/datum/unit_test/room_test/modular_mech_cargo/Run()
	var/turf/start = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/obj/structure/modular_mech/light/ready/body = allocate(/obj/structure/modular_mech/light/ready, start)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human, start)
	TEST_ASSERT(body.board_mech(pilot), "Board the cargo handler.")
	var/obj/item/mech_hand_controller/controller = body.controllers[1]
	TEST_ASSERT(pilot.put_in_active_hand(controller), "Take the controller.")
	body.setDir(NORTH)
	var/obj/structure/ore_box/cargo = allocate(/obj/structure/ore_box, get_step(start, NORTHEAST))
	cargo.pixel_x = 3
	cargo.pixel_y = -1
	pilot.a_intent = INTENT_GRAB
	pilot.ClickOn(cargo, "button=left;left=1")
	TEST_ASSERT_EQUAL(cargo.loc, get_step(body, NORTH), "Grabbing from an angle brings the box in front immediately.")
	TEST_ASSERT_EQUAL(cargo.pixel_y, -1 - GRAB_PIXEL_SHIFT_AGGRESSIVE, "Pull the front-facing sprite toward the hand.")
	TEST_ASSERT(body.relaymove(pilot, NORTH), "Advance with a dense box in front.")
	TEST_ASSERT_EQUAL(cargo.loc, get_step(body, NORTH), "The box advances with the chassis.")
	var/obj/structure/closet/obstacle = allocate(/obj/structure/closet, get_step(cargo, NORTH))
	obstacle.anchored = TRUE
	COOLDOWN_RESET(body, next_step)
	var/turf/before = body.loc
	TEST_ASSERT_NOT(body.relaymove(pilot, NORTH), "Blocked cargo prevents advancing through an obstacle.")
	TEST_ASSERT_EQUAL(body.loc, before, "A failed push keeps the chassis in place.")
	TEST_ASSERT_EQUAL(cargo.loc, get_step(body, NORTH), "A failed push keeps the cargo in place.")
	TEST_ASSERT(body.turn_in_place(pilot, SOUTH), "Turn the other way in place.")
	TEST_ASSERT_EQUAL(cargo.loc, get_step(body, SOUTH), "A half turn brings the cargo around the chassis.")
	TEST_ASSERT_EQUAL(cargo.pixel_y, -1 + GRAB_PIXEL_SHIFT_AGGRESSIVE, "The pull offset reverses on turning.")
	obstacle.forceMove(get_step(body, WEST))
	TEST_ASSERT_NOT(body.turn_in_place(pilot, WEST), "An obstructed turn stops before swinging the box into the obstacle.")
	TEST_ASSERT_EQUAL(body.dir, SOUTH, "A blocked turn keeps the current heading.")
	TEST_ASSERT_EQUAL(pilot.pulling, cargo, "A blocked turn retains the load.")
	obstacle.forceMove(get_step(get_step(body, NORTH), NORTH))
	pilot.AddElement(/datum/element/facing_to_mouse)
	body.face_cursor(pilot, get_step(body, EAST))
	TEST_ASSERT_EQUAL(cargo.loc, get_step(body, EAST), "Turning to the cursor also swings the cargo.")
	COOLDOWN_RESET(body, next_step)
	TEST_ASSERT(body.relaymove(pilot, SOUTHWEST), "Strafe diagonally while holding the box.")
	TEST_ASSERT_EQUAL(cargo.loc, get_step(body, EAST), "A diagonal strafe retains the facing-relative position.")
	COOLDOWN_RESET(body, next_step)
	TEST_ASSERT(body.relaymove(pilot, WEST), "Reverse with the box held out in front.")
	TEST_ASSERT_EQUAL(cargo.loc, get_step(body, EAST), "Reversing takes the box along.")
	controller.run_drop_held_item(pilot)
	TEST_ASSERT_NULL(pilot.pulling, "Q releases the box.")
	TEST_ASSERT_EQUAL(cargo.pixel_x, 3, "Restore the original horizontal offset on release.")
	TEST_ASSERT_EQUAL(cargo.pixel_y, -1, "Restore the original vertical offset on release.")
	controller.mech_act(pilot, MECH_HAND_INTERACT, cargo)
	RegisterSignal(cargo, COMSIG_MOVABLE_PRE_THROW, PROC_REF(on_pre_throw))
	TEST_ASSERT(pilot.throw_item(get_step(cargo, EAST)), "Throw the box from the front tile.")
	TEST_ASSERT_NULL(body.held_target, "Throwing clears the carry state.")
	TEST_ASSERT_EQUAL(throw_pixel_x, 3, "Release the horizontal grip offset before the normal throw scatters the box.")
	TEST_ASSERT_EQUAL(throw_pixel_y, -1, "Release the vertical grip offset before the box starts its flight.")

/datum/unit_test/room_test/modular_mech_mixed_arms/Run()
	var/obj/structure/modular_mech/ready/body = allocate(/obj/structure/modular_mech/ready)
	qdel(body.installed_part(BODY_ZONE_R_ARM))
	var/obj/item/modular_mech_part/heavy_right_arm/heavy = allocate(/obj/item/modular_mech_part/heavy_right_arm, body)
	heavy.mount_stage = MECH_PART_READY
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	TEST_ASSERT(body.board_mech(pilot), "Board a chassis with industrial and heavy arms.")
	body.setDir(NORTH)
	var/turf/front = get_step(body, NORTH)
	var/obj/item/mech_hand_controller/left = body.controllers[1]
	var/obj/item/mech_hand_controller/right = body.controllers[2]
	TEST_ASSERT(pilot.put_in_active_hand(left) && pilot.put_in_inactive_hand(right), "Equip both controllers.")
	var/base_time = pilot.get_actionspeed_by_category(DA_CAT_TOOL)
	var/obj/item/wrench/tool = allocate(/obj/item/wrench, front)
	left.mech_act(pilot, MECH_HAND_INTERACT, tool)
	TEST_ASSERT_EQUAL(pilot.get_actionspeed_by_category(DA_CAT_TOOL), base_time * 1.5, "The active industrial tool has its own work rate.")
	TEST_ASSERT_EQUAL(tool.get_final_force(pilot), tool.force + 4, "Industrial adds level-four strength to a held weapon.")
	left.run_drop_held_item(pilot)
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human, front)
	pilot.a_intent = INTENT_GRAB
	left.mech_act(pilot, MECH_HAND_INTERACT, person)
	left.mech_act(pilot, MECH_HAND_INTERACT, person)
	TEST_ASSERT_EQUAL(pilot.grab_state, GRAB_AGGRESSIVE, "Industrial cannot tighten past blue.")
	left.run_drop_held_item(pilot)
	pilot.hand = !pilot.hand
	right.mech_act(pilot, MECH_HAND_INTERACT, tool)
	TEST_ASSERT_EQUAL(pilot.get_actionspeed_by_category(DA_CAT_TOOL), base_time * 3, "Switching arms switches the tool speed.")
	TEST_ASSERT_EQUAL(tool.get_final_force(pilot), tool.force + 6, "The other arm applies level-five strength.")
	right.run_drop_held_item(pilot)
	right.mech_act(pilot, MECH_HAND_INTERACT, person)
	TEST_ASSERT_EQUAL(pilot.grab_state, GRAB_NECK, "Heavy starts in red against a free carbon.")
	person.adjustFireLoss(150)
	right.mech_act(pilot, MECH_HAND_INTERACT, person)
	TEST_ASSERT(QDELETED(person) || HAS_TRAIT(person, TRAIT_NO_TRANSFORM), "A heavy squeeze gibs a target above the combined damage threshold.")
	TEST_ASSERT(length(heavy.blood_DNA), "The crushing hand actually carries the victim\'s blood.")

/datum/unit_test/room_test/modular_mech_arm_duel/Run()
	var/obj/structure/modular_mech/combat/ready/body = allocate(/obj/structure/modular_mech/combat/ready)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	TEST_ASSERT(body.board_mech(pilot), "Board the attacker.")
	body.setDir(NORTH)
	var/obj/item/mech_hand_controller/left = body.controllers[1]
	var/obj/item/mech_hand_controller/right = body.controllers[2]
	TEST_ASSERT(pilot.put_in_active_hand(left) && pilot.put_in_inactive_hand(right), "Take both controllers.")
	var/obj/structure/modular_mech/heavy/ready/enemy = allocate(/obj/structure/modular_mech/heavy/ready, get_step(body, NORTH))
	var/mob/living/carbon/human/defender = allocate(/mob/living/carbon/human, enemy.loc)
	TEST_ASSERT(enemy.board_mech(defender), "Seat a defender who can operate the hatch.")
	enemy.set_hatch_open(FALSE)
	pilot.a_intent = INTENT_GRAB
	left.mech_act(pilot, MECH_HAND_INTERACT, enemy)
	TEST_ASSERT_EQUAL(pilot.pulling, enemy, "A mech can grab a free-standing chassis.")
	TEST_ASSERT_EQUAL(pilot.grab_state, GRAB_AGGRESSIVE, "Combat starts in blue against a mech.")
	pilot.swap_hand()
	INVOKE_ASYNC(right, TYPE_PROC_REF(/obj/item/mech_hand_controller, mech_act), pilot, MECH_HAND_INTERACT, enemy)
	sleep(0.3 SECONDS)
	TEST_ASSERT(enemy.hatch_moving && !enemy.hatch_open, "Prying must wind up with the other arm.")
	pilot.stop_pulling()
	sleep(0.3 SECONDS)
	TEST_ASSERT(!enemy.hatch_moving && !enemy.hatch_open, "Releasing the stabilizing arm cancels the operation.")
	pilot.swap_hand()
	left.mech_act(pilot, MECH_HAND_INTERACT, enemy)
	pilot.swap_hand()
	right.mech_act(pilot, MECH_HAND_INTERACT, enemy)
	TEST_ASSERT(enemy.hatch_open, "The other combat arm opens a powered hatch.")
	TEST_ASSERT(enemy.operate_hatch(defender, FALSE), "The defender can close the forced hatch normally.")
	var/obj/item/modular_mech_board/power_board = enemy.boards[/obj/item/modular_mech_board]
	power_board.forceMove(get_turf(enemy))
	right.mech_act(pilot, MECH_HAND_INTERACT, enemy)
	TEST_ASSERT(enemy.hatch_open, "The two-arm operation also opens an unpowered target.")
	pilot.swap_hand()
	left.mech_act(pilot, MECH_HAND_INTERACT, enemy)
	TEST_ASSERT_EQUAL(pilot.grab_state, GRAB_NECK, "Combat upgrades its grip on the hull to red.")
	var/obj/item/modular_mech_part/heavy_right_arm/heavy = allocate(/obj/item/modular_mech_part/heavy_right_arm, body)
	qdel(body.installed_part(BODY_ZONE_R_ARM))
	heavy.mount_stage = MECH_PART_READY
	power_board.forceMove(enemy)
	enemy.boards[power_board.type] = power_board
	enemy.set_hatch_open(FALSE)
	pilot.swap_hand()
	pilot.next_click = 0
	pilot.next_move = 0
	pilot.ClickOn(enemy, "button=left;left=1")
	TEST_ASSERT(enemy.hatch_open, "A world click with the opposite heavy arm opens a powered hatch in red.")
	TEST_ASSERT_EQUAL(pilot.grab_state, GRAB_NECK, "Prying keeps the original red grab.")
	TEST_ASSERT_EQUAL(body.grip_arm, body.installed_part(BODY_ZONE_L_ARM), "Prying does not transfer the grip to the second arm.")
	pilot.swap_hand()
	pilot.zone_selected = BODY_ZONE_PRECISE_R_HAND
	var/obj/item/modular_mech_part/part = enemy.installed_part(BODY_ZONE_R_ARM)
	var/before = part.module_bay.plate_integrity
	left.mech_act(pilot, MECH_HAND_INTERACT, enemy)
	TEST_ASSERT(part.module_bay.plate_integrity < before, "A healthy targeted arm takes plate damage.")
	part.update_integrity(part.max_integrity * 0.39)
	left.mech_act(pilot, MECH_HAND_INTERACT, enemy)
	TEST_ASSERT_EQUAL(part.loc, enemy.loc, "The targeted damaged arm comes off onto the floor.")
	TEST_ASSERT_EQUAL(part.mount_stage, MECH_PART_STAGED, "The torn part can be installed again.")
	qdel(enemy.installed_part(BODY_ZONE_L_LEG))
	TEST_ASSERT_NOT(enemy.fallen, "A grip supports even a chassis missing a leg.")
	left.run_drop_held_item(pilot)
	TEST_ASSERT(enemy.fallen, "Releasing the grip reevaluates unsupported legs.")

/datum/unit_test/room_test/modular_mech_arm_shove/Run()
	var/obj/structure/modular_mech/heavy/ready/body = allocate(/obj/structure/modular_mech/heavy/ready)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	TEST_ASSERT(body.board_mech(pilot), "Board the heavy chassis.")
	body.setDir(NORTH)
	var/obj/item/mech_hand_controller/controller = body.controllers[1]
	TEST_ASSERT(pilot.put_in_active_hand(controller), "Take a heavy controller.")
	var/turf/front = get_step(body, NORTH)
	var/turf/destination = get_step(front, NORTH)
	var/turf/beyond = get_step(destination, NORTH)
	var/obj/structure/modular_mech/ready/enemy = allocate(/obj/structure/modular_mech/ready, front)
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human, destination)
	pilot.a_intent = INTENT_DISARM
	var/before = enemy.module_bay.plate_integrity
	controller.mech_act(pilot, MECH_HAND_INTERACT, enemy)
	TEST_ASSERT(enemy.module_bay.plate_integrity < before, "Armor resolves the heavy disarm against the hull.")
	TEST_ASSERT_EQUAL(person.loc, beyond, "An unblocked bystander moves one tile.")
	TEST_ASSERT_EQUAL(enemy.loc, destination, "The shoved mech takes the vacated tile.")
	enemy.forceMove(front)
	person.forceMove(destination)
	var/obj/structure/closet/locker = allocate(/obj/structure/closet, beyond)
	locker.anchored = TRUE
	controller.mech_act(pilot, MECH_HAND_INTERACT, enemy)
	TEST_ASSERT(enemy.fallen && enemy.loc == destination, "The mech falls on a trapped bystander.")
	TEST_ASSERT(person.getBruteLoss() > 0, "The pinned person takes the impact.")
	person.forceMove(get_step(body, EAST))
	enemy.forceMove(front)
	locker.forceMove(destination)
	locker.max_integrity = 500
	locker.update_integrity(500)
	before = locker.get_integrity()
	controller.mech_act(pilot, MECH_HAND_INTERACT, enemy)
	TEST_ASSERT_EQUAL(before - locker.get_integrity(), 270, "The immovable obstacle takes three times the collision damage.")
	TEST_ASSERT(enemy.fallen && enemy.loc == front, "A collision with an immovable obstacle stops the mech.")

/datum/unit_test/room_test/modular_mech_hatch/Run()
	var/obj/structure/modular_mech/light/ready/body = allocate(/obj/structure/modular_mech/light/ready)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	TEST_ASSERT(body.board_mech(pilot), "The pilot should board.")
	INVOKE_ASYNC(body, TYPE_PROC_REF(/obj/structure/modular_mech, operate_hatch), pilot, FALSE)
	sleep(world.tick_lag)
	TEST_ASSERT(body.hatch_open && body.hatch_moving, "Closing should take time.")
	TEST_ASSERT_NOT(body.operate_hatch(pilot, FALSE), "Repeated input must not operate an already moving hatch.")
	body.setDir(NORTH)
	TEST_ASSERT(body.relaymove(pilot, NORTH), "The pilot can drive while the hatch closes.")
	sleep(1.2 SECONDS)
	TEST_ASSERT(!body.hatch_open && !body.hatch_moving, "Driving must not cancel the closure.")
	TEST_ASSERT(body.operate_hatch(pilot, TRUE), "The pilot should be able to reopen the hatch.")
	INVOKE_ASYNC(body, TYPE_PROC_REF(/obj/structure/modular_mech, operate_hatch), pilot, FALSE)
	sleep(world.tick_lag)
	body.container_resist_act(pilot)
	sleep(1.2 SECONDS)
	TEST_ASSERT(!body.pilot && body.hatch_open && !body.hatch_moving, "Exiting must cancel closing and leave the hatch open.")
	for(var/prone in list(FALSE, TRUE))
		body.fallen = prone
		pilot.start_pulling(body, supress_message = TRUE)
		TEST_ASSERT_NULL(pilot.pulling, "A bystander may not pull the chassis in either stance.")
		TEST_ASSERT_NOT(body.anchored, "The chassis is heavy but free-standing.")
		var/turf/position = get_turf(body)
		pilot.PushAM(body)
		TEST_ASSERT_EQUAL(get_turf(body), position, "An ordinary push cannot displace the chassis.")

/datum/unit_test/room_test/modular_mech_kicks/Run()
	var/obj/structure/modular_mech/heavy/ready/body = allocate(/obj/structure/modular_mech/heavy/ready)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	TEST_ASSERT(body.board_mech(pilot), "The pilot should board.")
	body.set_hatch_open(FALSE)
	body.setDir(SOUTH)
	qdel(body.installed_part(BODY_ZONE_L_ARM))
	qdel(body.installed_part(BODY_ZONE_R_ARM))
	var/obj/item/wrench/tool = allocate(/obj/item/wrench)
	TEST_ASSERT(pilot.put_in_active_hand(tool), "Hold a personal tool in an armless chassis.")
	pilot.a_intent = INTENT_HARM
	pilot.zone_selected = BODY_ZONE_L_LEG
	var/turf/near = get_step(body, NORTH)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, near)
	var/obj/item/organ/external/leg = victim.get_organ(BODY_ZONE_L_LEG)
	pilot.ClickOn(victim, "button=right")
	TEST_ASSERT_EQUAL(leg.brute_dam, 30, "A standing target takes 30 brute on the selected leg.")
	TEST_ASSERT_EQUAL(victim.body_position, LYING_DOWN, "A kick must knock the target down.")
	TEST_ASSERT_NOT(body.relaymove(pilot, EAST), "A kick locks the drive for its first second.")
	TEST_ASSERT_EQUAL(COOLDOWN_TIMELEFT(body, next_kick), 4 SECONDS, "Kicking recovers one second after impact plus three more.")
	sleep(1 SECONDS)
	TEST_ASSERT_EQUAL(get_turf(victim), get_step(near, NORTH), "The kick pushes a standing target exactly one tile.")
	victim.forceMove(get_step(body, WEST))
	TEST_ASSERT(body.relaymove(pilot, EAST), "The drive recovers while the kick is still cooling down.")
	var/mob/living/carbon/human/armored = allocate(/mob/living/carbon/human, near)
	var/obj/item/clothing/suit/armor/riot/suit = allocate(/obj/item/clothing/suit/armor/riot)
	TEST_ASSERT(armored.equip_to_slot_if_possible(suit, ITEM_SLOT_CLOTH_OUTER), "The target wears melee armor.")
	TEST_ASSERT_NOT(body.kick(pilot, armored), "The mech cannot kick again during the remaining three seconds.")
	sleep(COOLDOWN_TIMELEFT(body, next_kick))
	TEST_ASSERT(body.kick(pilot, armored), "The kick recovers after four seconds.")
	leg = armored.get_organ(BODY_ZONE_L_LEG)
	TEST_ASSERT_EQUAL(leg.brute_dam, 15, "50 percent melee armor halves the standing kick.")
	sleep(1 SECONDS)
	COOLDOWN_RESET(body, next_kick)
	armored.forceMove(near)
	armored.Knockdown(10 SECONDS)
	pilot.zone_selected = BODY_ZONE_CHEST
	var/obj/item/organ/external/chest = armored.get_organ(BODY_ZONE_CHEST)
	var/chest_before = chest.brute_dam
	INVOKE_ASYNC(body, TYPE_PROC_REF(/obj/structure/modular_mech, kick), pilot, armored)
	sleep(0.3 SECONDS)
	TEST_ASSERT(body.stomping && chest.brute_dam == chest_before, "A stomp must wind up before dealing damage.")
	TEST_ASSERT_NOT(body.kick(pilot, armored), "A second stomp cannot overlap the first.")
	armored.forceMove(get_step(near, NORTH))
	sleep(0.3 SECONDS)
	TEST_ASSERT_NOT(body.stomping, "Moving the target interrupts a stomp.")
	TEST_ASSERT_EQUAL(chest.brute_dam, chest_before, "An interrupted stomp deals no torso damage.")
	armored.forceMove(near)
	TEST_ASSERT(body.kick(pilot, armored), "A stationary prone target can be stomped.")
	var/organ_damage = 0
	for(var/obj/item/organ/internal/organ as anything in chest.internal_organs)
		organ_damage += organ.damage
	TEST_ASSERT_EQUAL(chest.brute_dam - chest_before + organ_damage, 70, "The torso takes 70 damage through the riot suit.")
	TEST_ASSERT_EQUAL(armored.loc, near, "Stomping does not throw a prone victim.")
	TEST_ASSERT(COOLDOWN_FINISHED(body, next_kick), "Stomping does not start the kick cooldown.")
	var/mob/living/carbon/human/injured = allocate(/mob/living/carbon/human, get_step(body, EAST))
	var/obj/item/organ/external/head = injured.get_organ(BODY_ZONE_HEAD)
	var/obj/item/organ/internal/brain/brain = injured.get_int_organ(/obj/item/organ/internal/brain)
	injured.Knockdown(5 SECONDS)
	TEST_ASSERT_EQUAL(head.crush_damage(), 0, "A fresh limb can be crushed by a stomp.")
	var/turf/impact = get_turf(injured)
	COOLDOWN_RESET(body, next_kick)
	pilot.next_click = 0
	pilot.next_move = 0
	pilot.zone_selected = BODY_ZONE_HEAD
	pilot.ClickOn(injured, "button=right;right=1")
	TEST_ASSERT_NULL(injured.get_organ(BODY_ZONE_HEAD), "Stomping crushes the selected healthy part.")
	TEST_ASSERT(locate(/obj/effect/temp_visual/dir_setting/bloodsplatter) in impact, "Crushing an organic limb produces visible blood spray.")
	TEST_ASSERT_EQUAL(injured.loc, impact, "A crushed prone target stays on the impact tile.")
	TEST_ASSERT_EQUAL(brain.loc, impact, "Internal organs must fall at the point of impact.")
	TEST_ASSERT(locate(/obj/effect/decal/cleanable/blood/gibs) in impact, "A crushed part leaves remains on the impact tile.")
	sleep(0.5 SECONDS)
	TEST_ASSERT(locate(/obj/effect/decal/cleanable/blood) in get_step(impact, EAST), "Crushing sprays blood onto the next tile.")
	var/mob/living/carbon/human/standing = allocate(/mob/living/carbon/human, near)
	var/obj/item/organ/external/damaged = standing.get_organ(BODY_ZONE_R_LEG)
	damaged.external_receive_damage(91, forced = TRUE, silent = TRUE)
	pilot.zone_selected = BODY_ZONE_R_LEG
	TEST_ASSERT(body.kick(pilot, standing), "The mech can kick immediately after stomping.")
	TEST_ASSERT_NULL(standing.get_organ(BODY_ZONE_R_LEG), "A standing kick can still crush a sufficiently damaged limb.")


/datum/unit_test/room_test/modular_mech_tracks/Run()
	var/obj/structure/modular_mech/heavy/ready/tracks/body = allocate(/obj/structure/modular_mech/heavy/ready/tracks)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	TEST_ASSERT(body.board_mech(pilot), "The pilot should board.")
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, get_step(body, NORTH))
	victim.Knockdown(10 SECONDS)
	TEST_ASSERT(body.relaymove(pilot, NORTH), "Tracks must be able to cross a prone target.")
	var/obj/item/organ/external/chest = victim.get_organ(BODY_ZONE_CHEST)
	var/internal_damage = 0
	for(var/obj/item/organ/internal/organ as anything in chest.internal_organs)
		internal_damage += organ.damage
	TEST_ASSERT(chest.brute_dam + internal_damage == 70, "A track crossing deals 70 damage to an uninjured target.")
	TEST_ASSERT_NOT(chest.can_mech_crush(), "The torso must never be a crush candidate.")
	var/mob/living/carbon/human/injured = allocate(/mob/living/carbon/human, get_step(body, NORTH))
	injured.Knockdown(10 SECONDS)
	for(var/zone in list(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
		var/obj/item/organ/external/leg = injured.get_organ(zone)
		leg.external_receive_damage(90 - leg.crush_damage(), forced = TRUE, silent = TRUE)
		TEST_ASSERT_EQUAL(leg.crush_damage(), 90, "Tracks must also consider limbs at the threshold.")
	COOLDOWN_RESET(body, next_step)
	TEST_ASSERT(body.relaymove(pilot, NORTH), "Tracks must drive over the injured target.")
	TEST_ASSERT(!!injured.get_organ(BODY_ZONE_L_LEG) != !!injured.get_organ(BODY_ZONE_R_LEG), "One of the two eligible legs must be crushed.")

/datum/unit_test/room_test/modular_mech_open_cockpit
	var/mob/punched

/datum/unit_test/room_test/modular_mech_open_cockpit/proc/record_punch(datum/source, mob/target)
	SIGNAL_HANDLER
	punched = target

/datum/unit_test/room_test/modular_mech_open_cockpit/Run()
	var/obj/structure/modular_mech/light/ready/body = allocate(/obj/structure/modular_mech/light/ready)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	TEST_ASSERT(body.board_mech(pilot), "The pilot must board.")
	var/image/health_indicator = pilot.hud_list[HEALTH_HUD]
	TEST_ASSERT(pilot in body.seat_view.vis_contents, "The open seat must display the real human atom.")
	TEST_ASSERT_EQUAL(health_indicator.loc, body, "Subscribed medical HUDs follow the occupied chassis.")
	body.set_hatch_open(FALSE)
	TEST_ASSERT_NULL(body.seat_view, "Closing hides the pilot hitbox.")
	TEST_ASSERT_EQUAL(health_indicator.loc, pilot, "Closing also hides the external medical indicator.")
	body.set_hatch_open(TRUE)
	body.setDir(NORTH)
	var/turf/front = get_step(body, NORTH)
	TEST_ASSERT(body.through_open_hatch(locate(body.x + 5, body.y + 1, body.z)), "A target at 78.7 degrees must be inside.")
	TEST_ASSERT_NOT(body.through_open_hatch(locate(body.x + 6, body.y + 1, body.z)), "A target at 80.5 degrees must be outside.")
	TEST_ASSERT(body.angle_in_hatch(280) && !body.angle_in_hatch(279), "The other edge includes exactly 80 degrees.")
	var/obj/item/wrench/tool = allocate(/obj/item/wrench, front)
	body.setDir(SOUTH)
	pilot.ClickOn(tool, "button=left;left=1")
	TEST_ASSERT_EQUAL(tool.loc, front, "The pilot cannot pick things up behind the cockpit.")
	body.setDir(NORTH)
	pilot.next_click = 0
	pilot.ClickOn(tool, "button=left;left=1")
	TEST_ASSERT_EQUAL(pilot.get_active_hand(), tool, "The pilot should pick up a floor item with their own hand.")
	pilot.drop_item_ground(tool)
	var/mob/living/carbon/human/opponent = allocate(/mob/living/carbon/human, front)
	pilot.a_intent = INTENT_HARM
	opponent.a_intent = INTENT_HARM
	RegisterSignal(pilot, COMSIG_HUMAN_UNARMED_ATTACK, PROC_REF(record_punch))
	RegisterSignal(opponent, COMSIG_HUMAN_UNARMED_ATTACK, PROC_REF(record_punch))
	pilot.next_click = 0
	pilot.next_move = 0
	pilot.ClickOn(opponent, "button=left;left=1")
	TEST_ASSERT_EQUAL(punched, opponent, "The pilot's normal unarmed attack must reach the person in front.")
	punched = null
	opponent.ClickOn(body, "button=left;left=1")
	TEST_ASSERT_NULL(punched, "Clicking armor must not redirect to the person.")
	opponent.next_click = 0
	opponent.ClickOn(body, "button=right")
	TEST_ASSERT(opponent.next_move > world.time, "A hit on the real pilot uses native melee cooldown.")
	TEST_ASSERT_EQUAL(punched, pilot, "An outside punch should target the seated human.")
	body.setDir(SOUTH)
	punched = null
	pilot.next_click = 0
	pilot.next_move = 0
	pilot.ClickOn(opponent, "button=left;left=1")
	TEST_ASSERT_NULL(punched, "Personal unarmed attacks cannot reach behind the seat.")
	opponent.next_click = 0
	opponent.next_move = 0
	opponent.ClickOn(body, "button=left;left=1")
	TEST_ASSERT_NULL(punched, "A punch on the rear armor cannot reach the pilot.")
	var/obj/machinery/door/airlock/door = allocate(/obj/machinery/door/airlock, get_step(body, EAST))
	pilot.a_intent = INTENT_HELP
	pilot.next_click = 0
	pilot.next_move = 0
	pilot.ClickOn(door, "button=left;left=1")
	TEST_ASSERT(door.density && !door.operating, "The pilot cannot operate machinery to the side.")
	body.setDir(EAST)
	pilot.next_click = 0
	pilot.ClickOn(door, "button=left;left=1")
	sleep(1.5 SECONDS)
	TEST_ASSERT_NOT(door.density, "The pilot should open the door through the hatch.")
	TEST_ASSERT_EQUAL(pilot.shared_living_ui_distance(door), UI_INTERACTIVE, "Machinery interfaces should work within reach through the hatch.")
	body.setDir(WEST)
	TEST_ASSERT_EQUAL(pilot.shared_living_ui_distance(door, FALSE), UI_CLOSE, "Turning away must also disable an already open machinery UI.")

/datum/unit_test/room_test/modular_mech_pilot_targeting/Run()
	var/obj/structure/modular_mech/combat/ready/body = allocate(/obj/structure/modular_mech/combat/ready)
	var/mob/living/carbon/human/operator = allocate(/mob/living/carbon/human)
	TEST_ASSERT(body.board_mech(operator), "Board the attacking chassis.")
	body.setDir(NORTH)
	var/obj/item/mech_hand_controller/controller = body.controllers[1]
	TEST_ASSERT(operator.put_in_active_hand(controller), "Hold the manipulator controller.")
	var/turf/front = get_step(body, NORTH)
	var/obj/structure/modular_mech/light/ready/enemy = allocate(/obj/structure/modular_mech/light/ready, front)
	enemy.setDir(SOUTH)
	operator.a_intent = INTENT_GRAB
	for(var/arm_type in list(/obj/item/modular_mech_part, /obj/item/modular_mech_part/heavy_left_arm, /obj/item/modular_mech_part/combat_left_arm))
		qdel(body.installed_part(BODY_ZONE_L_ARM))
		var/obj/item/modular_mech_part/arm = allocate(arm_type, body)
		arm.mount_stage = MECH_PART_READY
		var/mob/living/carbon/human/driver = allocate(/mob/living/carbon/human, front)
		TEST_ASSERT(enemy.board_mech(driver), "Seat a driver for each arm profile.")
		operator.next_click = 0
		operator.next_move = 0
		operator.ClickOn(enemy, "button=right;right=1")
		TEST_ASSERT_EQUAL(operator.pulling, driver, "Clicking the hull should select the exposed human.")
		TEST_ASSERT_EQUAL(operator.grab_state, arm.arm_profile.carbon_grab, "The first click uses the arm's carbon grab strength.")
		if(arm_type == /obj/item/modular_mech_part)
			controller.attack_self(operator)
			TEST_ASSERT(enemy.pilot == driver && !enemy.can_control(driver), "Industrial holds in blue and cannot upgrade.")
		else
			TEST_ASSERT(!enemy.pilot && driver.loc == front && body.held_target == driver, "Combat and heavy arms extract in red on the first click.")
			COOLDOWN_RESET(body, next_step)
			TEST_ASSERT_NOT(body.relaymove(operator, NORTH), "The empty enemy chassis still blocks forward movement.")
			TEST_ASSERT(body.held_target == driver && driver.loc == front, "A blocked step cannot push the extracted pilot away.")
		operator.stop_pulling()
		qdel(driver)
	var/mob/living/carbon/human/defender = allocate(/mob/living/carbon/human, front)
	TEST_ASSERT(enemy.board_mech(defender), "Seat a fresh pilot for kick priority.")
	operator.a_intent = INTENT_HARM
	operator.zone_selected = BODY_ZONE_L_ARM
	var/obj/item/organ/external/limb = defender.get_organ(BODY_ZONE_L_ARM)
	operator.next_click = 0
	operator.next_move = 0
	operator.ClickOn(enemy, "button=right")
	TEST_ASSERT_EQUAL(limb.brute_dam, 30, "A ready kick takes priority and hits the exposed pilot once.")
	TEST_ASSERT(enemy.pilot == defender && !COOLDOWN_FINISHED(body, next_kick), "Kicking does not eject the pilot and starts recovery.")
	operator.next_click = 0
	operator.ClickOn(enemy, "button=right;right=1")
	TEST_ASSERT_EQUAL(limb.brute_dam, 30, "The fallback cannot bypass normal attack recovery.")
	operator.zone_selected = BODY_ZONE_R_ARM
	limb = defender.get_organ(BODY_ZONE_R_ARM)
	operator.next_click = 0
	operator.next_move = 0
	operator.ClickOn(enemy, "button=right;right=1")
	TEST_ASSERT_EQUAL(limb.brute_dam, 35, "During kick recovery the combat arm punches the newly selected limb.")
	body.setDir(SOUTH)
	operator.next_click = 0
	operator.next_move = 0
	operator.ClickOn(enemy, "button=right")
	TEST_ASSERT_EQUAL(limb.brute_dam, 35, "The fallback punch respects the attacker's forward arc.")
	body.setDir(NORTH)
	for(var/closed_hatch in list(FALSE, TRUE))
		enemy.setDir(closed_hatch ? SOUTH : NORTH)
		enemy.set_hatch_open(!closed_hatch)
		operator.next_click = 0
		operator.next_move = 0
		operator.ClickOn(enemy, "button=right;right=1")
		TEST_ASSERT_EQUAL(limb.brute_dam, 35, "Rear armor and a closed hatch both protect the seated pilot.")
	operator.a_intent = INTENT_GRAB
	controller.mech_act(operator, MECH_HAND_INTERACT, enemy)
	var/obj/item/modular_mech_part/leg = body.installed_part(BODY_ZONE_L_LEG)
	COOLDOWN_RESET(body, next_step)
	TEST_ASSERT(body.turn_in_place(operator, EAST), "The combat drive can rotate with a captured chassis.")
	TEST_ASSERT_EQUAL(COOLDOWN_TIMELEFT(body, next_step), leg.turn_delay * 2, "A paid turn also takes twice as long while holding a mech.")

/datum/unit_test/room_test/modular_mech_cockpit_fire/Run()
	var/obj/structure/modular_mech/ready/body = allocate(/obj/structure/modular_mech/ready)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	TEST_ASSERT(body.board_mech(pilot), "The pilot must board.")
	var/turf/front = get_step(body, NORTH)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, front)
	var/obj/item/gun/projectile/revolver/gun = allocate(/obj/item/gun/projectile/revolver)
	TEST_ASSERT(pilot.put_in_active_hand(gun), "The pilot should hold a loaded personal firearm.")
	body.setDir(SOUTH)
	var/shots = gun.shots_counter
	gun.fast_fire(target, pilot)
	TEST_ASSERT_EQUAL(gun.shots_counter, shots, "A rearward shot must not expend a round.")
	body.setDir(NORTH)
	SEND_SIGNAL(pilot, COMSIG_MOB_MOUSEDOWN, target, front, "mapwindow.map", "left=1;button=left")
	sleep(world.tick_lag)
	TEST_ASSERT_EQUAL(gun.shots_counter, shots + 1, "MouseDown must fire a forward shot.")
	TEST_ASSERT(target.getBruteLoss() > 0, "The shot must hit the adjacent person outside the cabin.")
	gun.set_gun_user(pilot)
	gun.set_target(target)
	body.setDir(WEST)
	TEST_ASSERT_NOT(gun.try_process_fire(), "Held fire must stop if the target moves out of the cone.")
	body.setDir(NORTH)
	body.set_hatch_open(FALSE)
	TEST_ASSERT_NOT(gun.try_process_fire(), "Closing the hatch must stop ongoing personal fire.")
	body.set_hatch_open(TRUE)
	var/obj/projectile/bullet/bullet = allocate(/obj/projectile/bullet/weakbullet2, front)
	bullet.damage = 15
	bullet.starting = front
	var/before = pilot.getBruteLoss()
	body.bullet_act(bullet, BODY_ZONE_L_LEG)
	TEST_ASSERT(pilot.getBruteLoss() > before, "A point-blank shot through the hatch must wound the pilot.")
	TEST_ASSERT(locate(/obj/effect/temp_visual/dir_setting/bloodsplatter) in get_turf(body), "A penetrating brute round must produce the human blood effect on the chassis tile.")

/datum/unit_test/room_test/modular_mech_cockpit_throws
	var/atom/movable/last_impact

/datum/unit_test/room_test/modular_mech_cockpit_throws/proc/record_impact(datum/source, atom/movable/thrown)
	SIGNAL_HANDLER
	last_impact = thrown

/datum/unit_test/room_test/modular_mech_cockpit_throws/Run()
	var/obj/structure/modular_mech/ready/body = allocate(/obj/structure/modular_mech/ready)
	var/mob/living/carbon/human/pilot = allocate(/mob/living/carbon/human)
	TEST_ASSERT(body.board_mech(pilot), "The pilot must board.")
	var/turf/origin = get_step(get_step(body, NORTH), NORTH)
	var/obj/item/wrench/tool = allocate(/obj/item/wrench, origin)
	RegisterSignal(pilot, COMSIG_ATOM_HITBY, PROC_REF(record_impact))
	tool.throwforce = 12
	tool.w_class = WEIGHT_CLASS_BULKY
	body.setDir(NORTH)
	var/plate = body.module_bay.plate_integrity
	tool.throw_at(body, 3, 2)
	sleep(0.8 SECONDS)
	TEST_ASSERT_EQUAL(last_impact, tool, "The pilot receives the incoming frontal impact.")
	TEST_ASSERT(pilot.getBruteLoss() > 0, "A thrown tool should hit the person through the open hatch.")
	TEST_ASSERT_EQUAL(body.module_bay.plate_integrity, plate, "The tool cannot hit both the person and their armor.")
	TEST_ASSERT_EQUAL(body.pilot, pilot, "Impact push must not move a seated pilot out of the cockpit.")
	last_impact = null
	body.setDir(SOUTH)
	tool.forceMove(origin)
	tool.throw_at(body, 3, 2)
	sleep(0.8 SECONDS)
	TEST_ASSERT_NULL(last_impact, "A rear throw must never strike the seated pilot.")
	TEST_ASSERT(body.module_bay.plate_integrity < plate, "The armor must take the rear impact.")
