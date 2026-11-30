/// The projectile's incoming direction points from the chassis toward the shooter.
/obj/structure/modular_mech/proc/projectile_target(zone, incoming_dir)
	var/from_front = (incoming_dir & dir) != 0
	if(hatch_open && from_front)
		return pilot || src
	switch(zone)
		if(BODY_ZONE_PRECISE_L_HAND)
			zone = BODY_ZONE_L_ARM
		if(BODY_ZONE_PRECISE_R_HAND)
			zone = BODY_ZONE_R_ARM
		if(BODY_ZONE_PRECISE_L_FOOT)
			zone = BODY_ZONE_L_LEG
		if(BODY_ZONE_PRECISE_R_FOOT)
			zone = BODY_ZONE_R_LEG
		if(BODY_ZONE_PRECISE_EYES, BODY_ZONE_PRECISE_MOUTH)
			zone = BODY_ZONE_HEAD
	var/obj/item/modular_mech_part/part = installed_part(zone)
	if(part)
		return part
	if(plate_integrity <= 0 && prob(80))
		if(from_front)
			return pilot || src
		if(length(boards))
			return boards[pick(boards)]
	return src

/obj/structure/modular_mech/bullet_act(obj/projectile/projectile, def_zone)
	def_zone = def_zone || projectile.def_zone || BODY_ZONE_CHEST
	var/atom/target = projectile_target(def_zone, projectile_impact_direction(projectile))
	if(target != src)
		return target.bullet_act(projectile, def_zone)
	return ..()

/obj/structure/modular_mech/projectile_impact_direction(obj/projectile/projectile)
	if(isnull(projectile.Angle))
		return ..()
	return turn(angle2dir(projectile.Angle), 180)

/obj/structure/modular_mech/take_damage(damage_amount, damage_type = BRUTE, damage_flag = "", sound_effect = TRUE, attack_dir, armour_penetration = 0)
	var/damage = run_obj_armor(damage_amount, damage_type, damage_flag, attack_dir, armour_penetration)
	if(sound_effect)
		play_attack_sound(damage, damage_type, damage_flag)
	if(!damage || plate_integrity <= 0)
		return 0
	if(hatch_open && !pilot && (dir & attack_dir))
		damage *= 2
	var/absorbed = min(plate_integrity, damage)
	plate_integrity -= absorbed
	return absorbed

/obj/structure/modular_mech/examine(mob/user)
	. = ..()
	. += span_notice("Бронепластина корпуса: [round(100 * plate_integrity / initial(plate_integrity))]%. Люк [hatch_open ? "открыт" : "закрыт"].")
	for(var/obj/item/modular_mech_part/part in contents)
		if(part.mount_stage != MECH_PART_STAGED)
			. += span_notice("[DECLENT_RU_CAP(part, NOMINATIVE)]: [round(100 * part.get_integrity_percentage())]%.")

/obj/item/modular_mech_part/on_update_integrity(old_value, new_value)
	. = ..()
	var/obj/structure/modular_mech/body = loc
	if(istype(body) && !QDELETED(body))
		body.check_support()

/obj/item/modular_mech_part/Destroy()
	var/turf/ground = get_turf(src)
	if(ground && !fixed_tool_type)
		for(var/obj/item/held in contents)
			held.forceMove(ground)
	return ..()
