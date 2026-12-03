/// Combat against another chassis uses its own limb and hull damage values.
/atom/proc/mech_object_damage(base_damage)
	return base_damage

/obj/mech_object_damage(base_damage)
	return base_damage * MECH_OBJECT_DAMAGE_MULTIPLIER

/turf/simulated/wall/mech_object_damage(base_damage)
	return base_damage * MECH_OBJECT_DAMAGE_MULTIPLIER

/obj/structure/modular_mech/mech_object_damage(base_damage)
	return base_damage

/obj/mecha/mech_object_damage(base_damage)
	return base_damage

/obj/item/modular_mech_part/mech_object_damage(base_damage)
	return istype(loc, /obj/structure/modular_mech) ? base_damage : ..()

/obj/proc/throw_impact_damage(base_damage, datum/thrownthing/flight)
	return flight?.mech_throw ? mech_object_damage(base_damage) : base_damage

/obj/projectile/proc/damage_to_object(obj/target, base_damage = damage)
	return fired_from_mech_arm ? target.mech_object_damage(base_damage) : base_damage

/obj/item/modular_mech_part/proc/strike_fixture(mob/living/carbon/human/user, atom/target)
	if(GLOB.pacifism_after_gt || HAS_TRAIT(user, TRAIT_PACIFISM))
		return FALSE
	var/obj/structure/modular_mech/body = loc
	user.changeNext_move(CLICK_CD_MELEE * arm_profile.strike_cooldown)
	body.do_attack_animation(target)
	body.describe_action("бьёт", "бьёте", "кулаком по [target.declent_ru(DATIVE)]", target)
	playsound(body, 'sound/mecha/modular/powerloader_attack.ogg', 55, FALSE)
	var/damage = target.mech_object_damage(arm_profile.punch)
	if(iswallturf(target))
		var/turf/simulated/wall/wall = target
		playsound(wall, 'sound/weapons/smash.ogg', 65, TRUE)
		wall.take_damage(damage)
	else
		var/obj/fixture = target
		fixture.take_damage(damage, BRUTE, MELEE, attack_dir = get_dir(body, target))
	return TRUE

/obj/item/modular_mech_part/proc/carbon_action(mob/living/carbon/human/user, mob/living/carbon/victim)
	var/obj/structure/modular_mech/body = loc
	if(user.a_intent == INTENT_GRAB)
		return grip(user, victim)
	if(user.a_intent == INTENT_HELP)
		if(!arm_profile.help_power || victim.body_position != LYING_DOWN)
			return FALSE
		body.do_attack_animation(victim, no_effect = TRUE)
		user.changeNext_move(CLICK_CD_MELEE * arm_profile.strike_cooldown)
		victim.help_shake_act(user, arm_profile.help_power)
		return TRUE
	if(GLOB.pacifism_after_gt || HAS_TRAIT(user, TRAIT_PACIFISM))
		return FALSE
	var/shove = user.a_intent == INTENT_DISARM
	if(shove && !arm_profile.shove_distance)
		return FALSE
	var/zone = user.zone_selected
	var/damage = shove ? arm_profile.shove_brute : arm_profile.punch
	user.changeNext_move(CLICK_CD_MELEE * arm_profile.strike_cooldown)
	body.do_attack_animation(victim)
	playsound(body, shove ? SFX_BLUNT_SWING_HEAVY : 'sound/mecha/modular/powerloader_attack.ogg', 55, shove)
	if(shove)
		body.describe_action("толкает", "толкаете", "[victim.declent_ru(ACCUSATIVE)] манипулятором", victim, "Мех с силой толкает вас манипулятором!")
	else
		body.describe_action("бьёт", "бьёте", "[victim.declent_ru(ACCUSATIVE)] кулаком", victim, "Кулак меха ударяет вас!")
	victim.apply_damage(damage, BRUTE, zone, victim.run_armor_check(zone, MELEE))
	add_attack_logs(user, victim, "[shove ? "Shoved" : "Punched"] with [src] ([damage] brute)")
	if(shove)
		victim.adjustStaminaLoss(arm_profile.shove_stamina)
		if(series == "combat" && victim.get_active_hand())
			var/obj/item/item = victim.get_active_hand()
			var/item_name = item.declent_ru(ACCUSATIVE)
			if(victim.drop_item_ground(item))
				body.describe_action("выбивает", "выбиваете", "[item_name] из рук [victim.declent_ru(GENITIVE)]", victim)
		if(isturf(victim.loc) && !victim.buckled)
			var/direction = get_dir(body, victim) || body.dir
			for(var/i in 1 to arm_profile.shove_distance)
				var/turf/next = get_step(victim, direction)
				if(!next || !next.can_enter(victim) || !victim.Move(next, direction))
					victim.Knockdown(2 SECONDS)
					playsound(victim, 'sound/weapons/smash.ogg', 55, TRUE)
					break
	return TRUE

/obj/structure/modular_mech/mech_attack_hand(mob/living/carbon/human/user, obj/item/modular_mech_part/arm)
	var/obj/structure/modular_mech/attacker = arm.loc
	if(user.a_intent == INTENT_GRAB)
		return arm.grip(user, src)
	user.changeNext_move(CLICK_CD_MELEE * arm.arm_profile.strike_cooldown)
	if(user.a_intent == INTENT_HELP)
		if(!fallen)
			return FALSE
		playsound(src, 'sound/mecha/hydraulic.ogg', 55, TRUE)
		user.do_attack_animation(src, no_effect = TRUE)
		set_fallen(FALSE)
		check_support()
		attacker.describe_action("поднимает", "поднимаете", "[declent_ru(ACCUSATIVE)][fallen ? ", но без опоры корпус снова падает" : " на ноги"]", src)
		return !fallen
	if(GLOB.pacifism_after_gt || HAS_TRAIT(user, TRAIT_PACIFISM))
		return FALSE
	if(user.a_intent == INTENT_DISARM && !arm.arm_profile.tear_time)
		return FALSE
	user.do_attack_animation(src)
	if(user.a_intent == INTENT_HARM)
		playsound(attacker, 'sound/mecha/modular/powerloader_attack.ogg', 55, FALSE)
		var/obj/impact = part_at_zone(user.zone_selected) || src
		attacker.describe_action("бьёт", "бьёте", "кулаком по [impact.declent_ru(DATIVE)]", src)
		impact.take_damage(arm.arm_profile.punch, BRUTE, MELEE, attack_dir = get_dir(src, attacker))
	else if(arm.series == "combat")
		playsound(src, 'sound/effects/metalhit.ogg', 65, TRUE)
		var/list/arms = list()
		var/list/loaded = list()
		for(var/obj/item/modular_mech_part/part in contents)
			if(!part.arm_profile || part.mount_stage == MECH_PART_STAGED)
				continue
			arms += part
			if(!part.fixed_tool_type && (locate(/obj/item) in part))
				loaded += part
		var/obj/item/modular_mech_part/struck = part_at_zone(user.zone_selected)
		if(!(struck in arms) && length(arms))
			struck = pick(arms)
		attacker.describe_action("наносит", "наносите", "сбивающий удар по [struck?.declent_ru(DATIVE) || declent_ru(DATIVE)]", src)
		if(length(loaded) && prob(30))
			var/obj/item/modular_mech_part/disarmed = (struck in loaded) ? struck : pick(loaded)
			var/obj/item/dropped = locate() in disarmed
			attacker.describe_action("выбивает", "выбиваете", "[dropped.declent_ru(ACCUSATIVE)] из манипулятора [declent_ru(GENITIVE)]", src)
			dropped.forceMove(get_turf(src))
			if(pilot)
				dropped.dropped(pilot, disarmed.mount_slot == BODY_ZONE_L_ARM ? ITEM_SLOT_HAND_LEFT : ITEM_SLOT_HAND_RIGHT)
			else
				playsound(src, dropped.get_drop_sound(), DROP_SOUND_VOLUME, TRUE)
		if(struck in arms)
			struck.take_damage(20, BRUTE, MELEE)
		if(prob(20))
			set_fallen(TRUE)
	else
		playsound(src, 'sound/effects/metalhit.ogg', 65, TRUE)
		attacker.describe_action("таранит", "тараните", "[declent_ru(ACCUSATIVE)] тяжёлым манипулятором", src)
		take_damage(30, BRUTE, MELEE, attack_dir = get_dir(src, attacker))
		if(prob(60))
			set_fallen(TRUE)
		shove_chassis(get_dir(arm.loc, src) || user.dir, user)
	return TRUE

/obj/structure/modular_mech/proc/shove_chassis(direction, mob/living/attacker)
	var/turf/destination = get_step(src, direction)
	if(!destination || !isturf(loc))
		return FALSE
	var/list/bystanders = list()
	for(var/mob/living/carbon/person in destination)
		bystanders += person
	var/atom/obstacle = LinkBlocked(src, loc, destination, bystanders)
	if(!obstacle)
		for(var/obj/object in destination)
			if(!object.CanPass(src, REVERSE_DIR(direction)))
				obstacle = object
				break
	if(destination.density)
		obstacle = destination
	if(obstacle)
		var/turf/simulated/wall/wall = astype(obstacle)
		var/obj/object = astype(obstacle)
		describe_action("ударяется", "ударяетесь", "о [obstacle.declent_ru(ACCUSATIVE)]")
		if(wall)
			wall.take_damage(wall.mech_object_damage(90))
		else if(object && (object.anchored || object.move_resist >= move_force))
			object.take_damage(object.mech_object_damage(90), BRUTE, MELEE, armour_penetration = 100)
		set_fallen(TRUE)
		playsound(src, 'sound/weapons/smash.ogg', 70, TRUE)
		return FALSE
	for(var/mob/living/carbon/person as anything in bystanders)
		var/turf/beyond = get_step(person, direction)
		if(!person.buckled && beyond?.can_enter(person) && person.Move(beyond, direction))
			continue
		describe_action("придавливает", "придавливаете", "[person.declent_ru(ACCUSATIVE)] корпусом", person, "Падающий мех придавливает вас к полу!")
		person.apply_damage(100, BRUTE, BODY_ZONE_CHEST)
		person.Knockdown(2 SECONDS)
		add_attack_logs(attacker, person, "Pinned under a displaced [src] (100 brute)")
		set_fallen(TRUE)
		playsound(person, 'sound/weapons/smash.ogg', 70, TRUE)
	return Move(destination, direction)
