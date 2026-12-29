void InitializeAirStats(int client)
{
	gB_AirStatsLoaded[client] = false;

	for (int i = 0; i < sizeof(gF_OldVelocity[]); i++)
	{
		gF_OldVelocity[client][i] = 0.0;
	}
	gI_StrafeDirection[client] = 0;
	gB_InAir[client] = false;

	for (int mode = 0; mode < MODE_COUNT; mode++)
	{
		for (int type = 0; type < AIRTYPE_COUNT; type++)
		{
			ResetVariable(gI_AirStats[client][mode][type], sizeof(gI_AirStats[][][]));
		}
	}

}

void OnPlayerRunCmdPost_AirStats(int client, int buttons, const float vel[3], const float angles[3])
{
	int mode = GOKZ_GetCoreOption(client, Option_Mode);
	// Waist deep the engine swims instead of air strafing.
	if (Movement_GetMovetype(client) == MOVETYPE_WALK && !Movement_GetOnGround(client) && GetEntProp(client, Prop_Data, "m_nWaterLevel") < 2)
	{
		if (!gB_InAir[client])
		{
			gB_InAir[client] = true;
			// The mode can change mid-air.
			for (int i = 0; i < MODE_COUNT; i++)
			{
				ClearScope(gI_AirStats[client][i], sizeof(gI_AirStats[][]), Scope_InAir);
			}
		}
		UpdateAirStats(client, mode, buttons, vel, angles);
		UpdateStrafes(client, mode);
	}
	else
	{
		gI_StrafeDirection[client] = StrafeDirection_None;
		if (gB_ChatAirStats[client] && gB_InAir[client])
		{
			PrintChatAirStats(client, mode);
		}
		gB_InAir[client] = false;
	}

	Movement_GetVelocity(client, gF_OldVelocity[client]);
}

void UpdateAirStats(int client, int mode, int buttons, const float vel[3], const float angles[3])
{
	IncrementVariable(client, gI_AirStats[client][mode][AirType_AirTime], true);

	// Sync2 is ratio between ticks where horizontal speed is increased over tick in air
	// Sync3 is ratio between ticks where client air acceleration would have an impact on velocity over ticks in air.
	// Most of the time, Sync2 would be smaller than Sync3...
	// ... except for the first tick acceleration, where you can still gain speed from previous tick's ground acceleration.
	// Sync3 doesn't decrease if player's air accleration doesn't ultimately cause a velocity change (airstrafing into wall).

	// CalculateSync3 also calculates dead air, overlaps and bad angles.
	CalculateSync2(client, mode);
	CalculateSync3(client, mode, buttons, vel, angles);
}

void CalculateSync2(int client, int mode)
{
	if (Movement_GetSpeed(client) > GetVectorHorizontalLength(gF_OldVelocity[client]))
	{
		IncrementVariable(client, gI_AirStats[client][mode][AirType_AirAccelTime], true);
	}
}

void CalculateSync3(int client, int mode, int buttons, const float vel[3], const float angles[3])
{
	// Mirrored from the SDK, but we don't care how much the acceleration value is, we only care if there is any acceleration (or deceleration) at all.

	float wishvel[3];
	float fmove, smove;
	float fwrd[3];
	float right[3];

	fmove = vel[0];
	smove = vel[1];

	GetAngleVectors(angles, fwrd, right, NULL_VECTOR);
	fwrd[2] = 0.0;
	right[2] = 0.0;
	NormalizeVector(fwrd, fwrd);
	NormalizeVector(right, right);

	for (int i = 0; i < 2; i++)
	{
		wishvel[i] = fwrd[i] * fmove + right[i] * smove;
	}
	wishvel[2] = 0.0;
	float wishspeed = NormalizeVector(wishvel, wishvel);

	if (wishspeed > 30.0) wishspeed = 30.0;
	// If player tries to accelerate

	float currentspeed = GetVectorDotProduct(gF_OldVelocity[client], wishvel);
	float addspeed = wishspeed - currentspeed;
	if (addspeed > 0)
	{
		IncrementVariable(client, gI_AirStats[client][mode][AirType_AirVelChangeTime], true);
	}
	else
	{
		if (wishspeed > 0)
		{
			// There is acceleration applied, but due to bad angles it has no effect.
			// Example: late W release causes acceleration direction to be incorrect.
			IncrementVariable(client, gI_AirStats[client][mode][AirType_BadAngles], true);
		}
		else
		{
			if (buttons & IN_MOVELEFT || buttons & IN_MOVERIGHT || buttons & IN_FORWARD || buttons & IN_BACK)
			{
				// The player is pressing at least one strafe key
				// But since their acceleration value is 0, it must be overlapping with another key.
				IncrementVariable(client, gI_AirStats[client][mode][AirType_OverLap], true);
			}
			else
			{
				// No movement key, dead air
				IncrementVariable(client, gI_AirStats[client][mode][AirType_DeadAir], true);
			}
		}
	}
}

void UpdateStrafes(int client, int mode)
{
	if (Movement_GetTurningLeft(client) && gI_StrafeDirection[client] != StrafeDirection_Left)
	{
		gI_StrafeDirection[client] = StrafeDirection_Left;
		IncrementVariable(client, gI_AirStats[client][mode][AirType_Strafes], true);
	}
	else if (Movement_GetTurningRight(client) && gI_StrafeDirection[client] != StrafeDirection_Right)
	{
		gI_StrafeDirection[client] = StrafeDirection_Right;
		IncrementVariable(client, gI_AirStats[client][mode][AirType_Strafes], true);
	}
}

void PrintChatAirStats(int client, int mode)
{
	GOKZ_PrintToChat(client, true, "{lime}%i {grey}Strafes | Sync: {lime}%.2f{grey}%%%% / {lime}%.2f{grey}%%%% | Air: {lime}%i {grey}| OL: {lime}%i {grey}| DA: {lime}%i {grey}| BA: {lime}%i",
		gI_AirStats[client][mode][AirType_Strafes][Scope_InAir],
		GetAirPercent(client, mode, AirType_AirAccelTime, Scope_InAir),
		GetAirPercent(client, mode, AirType_AirVelChangeTime, Scope_InAir),
		gI_AirStats[client][mode][AirType_AirTime][Scope_InAir],
		gI_AirStats[client][mode][AirType_OverLap][Scope_InAir],
		gI_AirStats[client][mode][AirType_DeadAir][Scope_InAir],
		gI_AirStats[client][mode][AirType_BadAngles][Scope_InAir]);
}

void PrintAirStats(int client, int mode, int scope)
{
	PrintToConsole(client, "-----------------------");
	PrintToConsole(client, "Airstats (%i ticks, %i strafes)", gI_AirStats[client][mode][AirType_AirTime][scope], gI_AirStats[client][mode][AirType_Strafes][scope]);
	PrintToConsole(client, "-----------------------");
	PrintToConsole(client, "Acceleration Sync: %11i ticks (%.2f%%)", gI_AirStats[client][mode][AirType_AirAccelTime][scope], GetAirPercent(client, mode, AirType_AirAccelTime, scope));
	PrintToConsole(client, "Velocity Change Sync: %8i ticks (%.2f%%)", gI_AirStats[client][mode][AirType_AirVelChangeTime][scope], GetAirPercent(client, mode, AirType_AirVelChangeTime, scope));
	PrintToConsole(client, "Overlap: %21i ticks (%.2f%%)", gI_AirStats[client][mode][AirType_OverLap][scope], GetAirPercent(client, mode, AirType_OverLap, scope));
	PrintToConsole(client, "Dead Airtime: %16i ticks (%.2f%%)", gI_AirStats[client][mode][AirType_DeadAir][scope], GetAirPercent(client, mode, AirType_DeadAir, scope));
	PrintToConsole(client, "Bad Angles: %18i ticks (%.2f%%)", gI_AirStats[client][mode][AirType_BadAngles][scope], GetAirPercent(client, mode, AirType_BadAngles, scope));
}

float GetAirPercent(int client, int mode, int type, int scope)
{
	int airTime = gI_AirStats[client][mode][AirType_AirTime][scope];
	return airTime == 0 ? 0.0 : float(gI_AirStats[client][mode][type][scope]) / airTime * 100;
}

void GOKZ_OnTimerStart_Post_AirStats(int client)
{
	int mode = GOKZ_GetCoreOption(client, Option_Mode);
	ClearScope(gI_AirStats[client][mode], sizeof(gI_AirStats[][]), Scope_Run);
}

void GOKZ_OnTimerEnd_Post_AirStats(int client)
{
	PrintAirStats(client, GOKZ_GetCoreOption(client, Option_Mode), Scope_Run);
}
