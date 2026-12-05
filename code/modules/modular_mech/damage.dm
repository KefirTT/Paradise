/// The projectile's incoming direction points from the chassis toward the shooter.
/obj/structure/modular_mech/proc/projectile_target(zone, incoming_dir)
	if(pilot && hatch_open && frontal_hit(incoming_dir))
		return pilot
	return part_at_zone(zone) || src

/obj/structure/modular_mech/proc/frontal_hit(incoming_dir)
	return incoming_dir && angle_in_hatch(dir2angle(incoming_dir))

/obj/structure/modular_mech/proceed_attack_results(obj/item/item, mob/living/user, list/modifiers, def_zone)
	var/incoming = direction_from_source(item.hand_interaction_origin(user))
	var/atom/movable/target = projectile_target(user.zone_selected, incoming)
	if(target != src)
		return target.proceed_attack_results(item, user, modifiers, user.zone_selected)
	return ..(item, user, modifiers, def_zone, incoming)

/obj/structure/modular_mech/proc/direction_from_source(atom/source)
	return in_front_arc(source) ? dir : turn(dir, 180)

/obj/structure/modular_mech/hitby(atom/movable/AM, skipcatch, hitpush, blocked, datum/thrownthing/throwingdatum)
	return ..(AM, skipcatch, hitpush, blocked, throwingdatum, direction_from_source(throwingdatum?.starting_turf || AM))

/// Only fitted equipment is in the line of fire. The cockpit floor, rails and battery contents are separate.
/obj/structure/modular_mech/proc/torso_components()
	var/list/modules = module_bay.contents.Copy()
	for(var/path in boards)
		modules += boards[path]
	modules += rods
	return modules

/obj/structure/modular_mech/proc/torso_internal_target(from_front)
	var/list/modules = torso_components()
	if(!length(modules))
		return pilot
	if(pilot && prob(from_front ? 80 : 20))
		return pilot
	return pick(modules)

/datum/mech_torso_hit
	var/atom/target
	var/damage = 0

/datum/mech_torso_hit/proc/apply_to_object(obj/structure/modular_mech/body, damage_type, damage_flag)
	if(!damage || !isobj(target) || QDELETED(target))
		return
	if(target == body)
		body.update_integrity(body.get_integrity() - damage, damage_flag)
	else
		var/obj/module = target
		module.take_damage(damage, damage_type, sound_effect = FALSE)

/// Roll the plate once and commit the whole hit to one target, even if that target is destroyed.
/obj/structure/modular_mech/proc/resolve_torso_hit(damage, damage_type, damage_flag, attack_dir, armour_penetration)
	var/datum/mech_torso_hit/hit = new
	var/from_front = frontal_hit(attack_dir)
	if(hatch_open && from_front)
		hit.target = pilot || torso_internal_target(TRUE)
		if(hit.target)
			hit.damage = damage
			return hit
		// A completely stripped cockpit exposes the far wall of the hull.
		damage *= 2
	var/already_breached = module_bay.accessible()
	hit.damage = module_bay.strike(damage, damage_type, damage_flag, attack_dir, armour_penetration)
	// A projectile can still affect the occupant of a breached hull even if its structural damage is zero.
	if(already_breached || hit.damage)
		hit.target = torso_internal_target(from_front) || src
	return hit

/obj/structure/modular_mech/proc/part_at_zone(zone)
	RETURN_TYPE(/obj/item/modular_mech_part)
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
	return installed_part(zone)

/obj/structure/modular_mech/bullet_act(obj/projectile/projectile, def_zone)
	def_zone = def_zone || projectile.def_zone || BODY_ZONE_CHEST
	var/incoming = projectile_impact_direction(projectile)
	var/atom/target = projectile_target(def_zone, incoming)
	if(target != src)
		return target.bullet_act(projectile, def_zone)
	var/damage = projectile.damage_to_object(src)
	var/datum/mech_torso_hit/hit = resolve_torso_hit(damage, projectile.damage_type, projectile.flag, incoming, projectile.armour_penetration)
	if(ismob(hit.target))
		return hit.target.bullet_act(projectile, def_zone)
	. = ..(projectile, def_zone, TRUE)
	hit.apply_to_object(src, projectile.damage_type, projectile.flag)

/obj/structure/modular_mech/projectile_impact_direction(obj/projectile/projectile)
	if(isnull(projectile.Angle))
		if(projectile.starting && projectile.starting != loc)
			return direction_from_source(projectile.starting)
		return ..()
	var/incoming_angle = REVERSE_ANGLE(projectile.Angle)
	return angle_in_hatch(incoming_angle) ? dir : turn(dir, 180)

/obj/structure/modular_mech/take_damage(damage_amount, damage_type = BRUTE, damage_flag = "", sound_effect = TRUE, attack_dir, armour_penetration = 0)
	var/before = module_bay.plate_integrity
	if(sound_effect)
		play_attack_sound(damage_amount, damage_type, damage_flag)
	if(damage_amount <= 0 || (damage_type != BRUTE && damage_type != BURN))
		return 0
	var/datum/mech_torso_hit/hit = resolve_torso_hit(damage_amount, damage_type, damage_flag, attack_dir, armour_penetration)
	. = max(before - module_bay.plate_integrity, hit.damage)
	if(ismob(hit.target) && damage_flag)
		var/datum/armor_hit/pilot_hit = pilot.resolve_attack_armor(hit.damage, damage_type, BODY_ZONE_CHEST, damage_flag, armour_penetration)
		pilot.apply_damage(pilot_hit.damage, damage_type, BODY_ZONE_CHEST, pilot_hit.blocked)
	else if(ismob(hit.target))
		pilot.apply_damage(hit.damage, damage_type, BODY_ZONE_CHEST)
	else
		hit.apply_to_object(src, damage_type, damage_flag)

/obj/item/modular_mech_part/take_damage(damage_amount, damage_type = BRUTE, damage_flag = "", sound_effect = TRUE, attack_dir, armour_penetration = 0)
	var/before = module_bay.plate_integrity
	if(sound_effect)
		play_attack_sound(damage_amount, damage_type, damage_flag)
	var/damage = module_bay.strike(damage_amount, damage_type, damage_flag, attack_dir, armour_penetration)
	var/plate_damage = before - module_bay.plate_integrity
	if(damage)
		if(length(module_bay.contents))
			var/obj/module = pick(module_bay.contents)
			module.take_damage(damage, damage_type, sound_effect = FALSE)
		else
			update_integrity(get_integrity() - damage, damage_flag)
	return max(plate_damage, damage)

/obj/structure/modular_mech/examine(mob/user)
	. = ..()
	. += span_notice("[module_bay.condition_text()] Люк [hatch_open ? "открыт" : "закрыт"].")
	. += span_notice(hardware_summary())
	for(var/obj/item/modular_mech_part/part in contents)
		if(part.mounted)
			. += span_notice("[DECLENT_RU_CAP(part, NOMINATIVE)] — [part.module_bay.condition_text()]")

/obj/item/modular_mech_part/examine(mob/user)
	. = ..()
	. += span_notice(module_bay.condition_text())

/obj/item/modular_mech_part/on_update_integrity(old_value, new_value)
	. = ..()
	var/obj/structure/modular_mech/body = loc
	if(mounted && istype(body) && !QDELETED(body))
		body.check_support()
		if(mount_slot == BODY_ZONE_HEAD)
			body.update_pilot_view()

/obj/item/modular_mech_part/Destroy()
	QDEL_NULL(module_bay)
	var/turf/ground = get_turf(src)
	if(ground && !fixed_tool_type)
		for(var/obj/item/held in contents)
			held.forceMove(ground)
	return ..()
