/obj/structure/modular_mech
	bubble_icon = "machine"
	var/loudspeaker_enabled = TRUE
	var/cabin_speaker_enabled = TRUE

/obj/structure/modular_mech/proc/comms_powered()
	return boards[/obj/item/modular_mech_board] && available_charge() > 0

/// Snapshot the current pilot's local TTS voice for this spoken line.
/mob/living/proc/pilot_loudspeaker()
	var/obj/structure/modular_mech/body = loc
	if(!istype(body) || body.pilot != src || body.hatch_open || !body.loudspeaker_enabled || !body.comms_powered())
		return null
	body.tts_seed = tts_seed
	return body

/// Start at the container. The exterior of the chassis is on the street side.
/proc/sealed_mech_cabin(atom/endpoint)
	var/atom/container = endpoint?.loc
	while(istype(container, /atom/movable))
		if(istype(container, /obj/structure/modular_mech))
			var/obj/structure/modular_mech/body = container
			if(!body.hatch_open)
				return body
		container = container.loc
	return null

/// Local speech only. The two boundaries of a mech-to-mech conversation are independent.
/proc/mech_speech_effect(atom/speaker, atom/listener, obj/structure/modular_mech/loudspeaker = null)
	if(loudspeaker && listener == speaker)
		return SOUND_EFFECT_MECH_PA
	if(isturf(speaker?.loc) && isturf(listener?.loc))
		return SOUND_EFFECT_NONE
	var/obj/structure/modular_mech/from_cabin = sealed_mech_cabin(speaker)
	var/obj/structure/modular_mech/to_cabin = sealed_mech_cabin(listener)
	if(from_cabin == to_cabin)
		return SOUND_EFFECT_NONE
	if(from_cabin && from_cabin != loudspeaker)
		return MECH_SPEECH_BLOCKED
	if(to_cabin && (!to_cabin.cabin_speaker_enabled || !to_cabin.comms_powered()))
		return MECH_SPEECH_BLOCKED
	return from_cabin ? SOUND_EFFECT_MECH_PA : SOUND_EFFECT_NONE
