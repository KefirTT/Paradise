#define MECH_CRUSH_THRESHOLD 90

/obj/structure/modular_mech
	COOLDOWN_DECLARE(next_kick)
	var/stomping = FALSE

/obj/structure/modular_mech/proc/can_strike_with_legs(mob/living/user, atom/target)
	var/obj/item/modular_mech_part/leg = installed_part(BODY_ZONE_L_LEG)
	return (leg?.series in list("loader", "combat", "heavy")) && can_control(user) && !fallen && isturf(loc) && can_rise() && !QDELETED(target) && target != src && !contains(target) && target.IsReachableBy(src) && !GLOB.pacifism_after_gt && !HAS_TRAIT(user, TRAIT_PACIFISM)

/obj/structure/modular_mech/proc/kick(mob/living/user, atom/target)
	if(stomping || !COOLDOWN_FINISHED(src, next_kick) || !can_strike_with_legs(user, target))
		return FALSE
	var/obj/item/modular_mech_part/leg = installed_part(BODY_ZONE_L_LEG)

	var/mob/living/victim = isliving(target) ? target : null
	var/zone = user.zone_selected
	if(victim?.body_position == LYING_DOWN)
		return stomp(user, victim, zone, leg)

	if(!send_neural_command(2, MECH_LOAD_DRIVE))
		return FALSE
	COOLDOWN_START(src, next_step, max(COOLDOWN_TIMELEFT(src, next_step), 1 SECONDS))
	COOLDOWN_START(src, next_kick, 4 SECONDS)
	user.changeNext_move(CLICK_CD_MELEE)
	do_attack_animation(target, no_effect = TRUE)
	describe_action("бьёт", "бьёте", "[target.declent_ru(ACCUSATIVE)] ногой", target, "Мех бьёт вас ногой!")
	playsound(src, 'sound/mecha/modular/mech_punch_fast.ogg', 65, FALSE)
	if(victim)
		var/armor = victim.run_armor_check(zone, MELEE)
		victim.apply_damage(30, BRUTE, zone, armor)
		add_attack_logs(user, victim, "Kicked with [src] (30 base brute, [armor]% armor, [zone])")
		var/direction = get_dir(src, get_turf(victim)) || dir
		var/mob/living/carbon/human/human = astype(victim)
		var/obj/item/organ/external/limb = human?.get_organ(zone)
		if(armor < 100 && limb?.can_mech_crush() && limb.crush_damage() > MECH_CRUSH_THRESHOLD)
			describe_action("дробит", "дробите", "[limb.declent_ru(ACCUSATIVE)] ударом ноги", victim, "Удар меха дробит вашу конечность!")
			limb.mech_crush(direction)
		victim.Knockdown(2 SECONDS)
		if(isturf(victim.loc))
			victim.throw_at(get_step(get_turf(victim), direction), 1, 2, user, spin = FALSE)
	else if(iswallturf(target))
		var/turf/simulated/wall/wall = target
		wall.take_damage(wall.mech_object_damage(35))
		playsound(target, 'sound/weapons/smash.ogg', 65, TRUE)
	else if(isobj(target))
		var/obj/obstacle = target
		obstacle.take_damage(obstacle.mech_object_damage(80), BRUTE, MELEE)
	return TRUE

/obj/structure/modular_mech/proc/stomp(mob/living/user, mob/living/victim, zone, obj/item/modular_mech_part/leg)
	var/mob/living/carbon/human/human = astype(victim)
	var/obj/item/organ/external/limb
	if(human && !(zone in list(BODY_ZONE_CHEST, BODY_ZONE_PRECISE_GROIN)))
		limb = human.get_organ(zone)
		if(!limb?.can_mech_crush())
			return FALSE

	if(!send_neural_command(0, MECH_LOAD_DRIVE))
		return FALSE
	stomping = TRUE
	describe_action("заносит", "заносите", "ногу над [victim.declent_ru(INSTRUMENTAL)]", victim, "Мех заносит над вами ногу!")
	playsound(src, 'sound/mecha/hydraulic.ogg', 45, TRUE)
	var/list/stomp_targets = list(victim, src)
	if(limb)
		stomp_targets += limb
	if(istype(victim.loc, /obj/structure/modular_mech))
		stomp_targets |= victim.loc
	var/finished = do_after(user, 2 SECONDS, stomp_targets, DEFAULT_DOAFTER_IGNORE | DA_IGNORE_HELD_ITEM | DA_IGNORE_SLOWDOWNS, extra_checks = CALLBACK(src, PROC_REF(can_finish_stomp), user, victim, leg))
	stomping = FALSE
	if(!finished || !can_finish_stomp(user, victim, leg))
		return FALSE
	if(limb && (limb.owner != victim || !limb.can_mech_crush()))
		return FALSE
	if(!draw_power(2, MECH_LOAD_DRIVE))
		return FALSE
	do_attack_animation(victim, no_effect = TRUE)
	playsound(src, 'sound/mecha/modular/mech_punch_fast.ogg', 65, FALSE)
	if(limb)
		describe_action("раздавливает", "раздавливаете", "ногой [limb.declent_ru(ACCUSATIVE)]", victim, "Мех раздавливает вашу конечность!")
		limb.mech_crush(get_dir(src, get_turf(victim)) || dir)
		add_attack_logs(user, victim, "Crushed [zone] under [src]")
	else
		describe_action("наступает", "наступаете", "на грудь [victim.declent_ru(GENITIVE)]", victim, "Мех наступает вам на грудь!")
		victim.apply_damage(70, BRUTE, BODY_ZONE_CHEST)
		add_attack_logs(user, victim, "Stomped with [src] (70 brute to torso)")
	return TRUE

/obj/structure/modular_mech/proc/can_finish_stomp(mob/living/user, mob/living/victim, obj/item/modular_mech_part/leg)
	return !QDELETED(victim) && victim.body_position == LYING_DOWN && can_strike_with_legs(user, victim) && installed_part(BODY_ZONE_L_LEG) == leg

/obj/structure/modular_mech/proc/run_over_prone(mob/living/user, tracked)
	if(GLOB.pacifism_after_gt || HAS_TRAIT(user, TRAIT_PACIFISM))
		return
	for(var/mob/living/victim in loc)
		if(victim.body_position != LYING_DOWN)
			continue
		if(tracked)
			describe_action("наезжает", "наезжаете", "гусеницами на [victim.declent_ru(ACCUSATIVE)]", victim, "Мех наезжает на вас гусеницами!")
		else
			describe_action("наступает", "наступаете", "на [victim.declent_ru(ACCUSATIVE)]", victim, "Мех наступает на вас!")
		victim.apply_damage(tracked ? 70 : 20, BRUTE, BODY_ZONE_CHEST)
		playsound(victim, tracked ? 'sound/effects/squelch1.ogg' : 'sound/effects/hit_kick.ogg', 65, TRUE)
		add_attack_logs(user, victim, "Ran over with [src] ([tracked ? "tracks" : "combat legs"])")
		if(tracked && ishuman(victim))
			var/mob/living/carbon/human/human = victim
			var/list/candidates = list()
			for(var/obj/item/organ/external/limb as anything in human.bodyparts)
				if(limb.can_mech_crush() && limb.crush_damage() >= MECH_CRUSH_THRESHOLD)
					candidates += limb
			if(length(candidates))
				var/obj/item/organ/external/limb = pick(candidates)
				describe_action("раздавливает", "раздавливаете", "[limb.declent_ru(ACCUSATIVE)] гусеницей", victim, "Гусеница раздавливает вашу конечность!")
				limb.mech_crush()

/obj/item/organ/external/proc/can_mech_crush()
	return owner && !cannot_amputate && !(limb_zone in list(BODY_ZONE_CHEST, BODY_ZONE_PRECISE_GROIN)) && !HAS_TRAIT(owner, TRAIT_GODMODE) && !HAS_TRAIT(owner, TRAIT_I_WANT_BRAINS)

/obj/item/organ/external/proc/crush_damage()
	return brute_dam + burn_dam + overflow_damage

/obj/item/organ/external/proc/mech_crush(kick_direction)
	var/turf/ground = get_turf(owner)
	if(is_robotic())
		new /obj/effect/decal/cleanable/blood/gibs/robot(ground)
	else
		var/obj/effect/decal/cleanable/blood/gibs/gibs = new owner.dna.species.single_gib_type(ground)
		gibs.add_mob_blood(owner)
		var/blood_color = kick_direction ? owner.get_blood_color() : null
		if(blood_color)
			for(var/angle in list(-45, 0, 45))
				var/spray_dir = turn(kick_direction, angle)
				new /obj/effect/temp_visual/dir_setting/bloodsplatter(ground, dir2angle(REVERSE_DIR(spray_dir)), blood_color)
				var/turf/landing = get_step(ground, spray_dir)
				if(landing && !landing.density && !isopenspaceturf(landing) && !LinkBlocked(src, ground, landing, list(owner)))
					owner.add_splatter_floor(landing, small_drip = TRUE)
	playsound(ground, is_robotic() ? 'sound/effects/metalhit.ogg' : SFX_BONEBREAK, 70, TRUE)
	disembowel(limb_zone)
	droplimb(disintegrate = DROPLIMB_BLUNT)

#undef MECH_CRUSH_THRESHOLD
