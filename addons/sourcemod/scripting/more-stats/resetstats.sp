void InitializeResetStats(int client)
{
	gB_ResetStatsLoaded[client] = false;
	for (int course = 0; course < GOKZ_MAX_COURSES; course++)
	{
		for (int mode = 0; mode < MODE_COUNT; mode++)
		{
			for (int type = 0; type < RESETTYPE_COUNT; type++)
			{
				ResetVariable(gI_ResetStats[client][course][mode][type], sizeof(gI_ResetStats[][][][]));
			}
		}
	}
}

void GOKZ_OnTimerStart_ResetStats(int client)
{
	gF_PreviousTime[client] = GOKZ_GetTime(client);
	gI_PreviousCourse[client] = GOKZ_GetCourse(client);
}

void GOKZ_OnTimerStart_Post_ResetStats(int client, int course)
{
	int mode = GOKZ_GetCoreOption(client, Option_Mode);
	// Only increment if the player starts the timer for the first time or the previous run was longer than a certain duration
	if (gF_PreviousTime[client] == 0.0 || gF_PreviousTime[client] > 0.5 || gI_PreviousCourse[client] != course || gI_PreviousMode[client] != mode)
	{
		IncrementVariable(client, gI_ResetStats[client][course][mode][ResetType_ResetCount]);
	}
	gI_PreviousMode[client] = mode;
}

void GOKZ_OnTimerEnd_Post_ResetStats(int client, int course, int teleports)
{
	int mode = GOKZ_GetCoreOption(client, Option_Mode);
	IncrementVariable(client, gI_ResetStats[client][course][mode][ResetType_CompletionCount]);

	if (teleports == 0)
	{
		IncrementVariable(client, gI_ResetStats[client][course][mode][ResetType_ProCompletionCount]);
	}
}

void PrintResetStats(int client, int resetType, int resets, int count, const char[] map = "")
{
	char mapText[160];
	if (map[0] != '\0')
	{
		FormatEx(mapText, sizeof(mapText), " for {blue}%s{grey}", map);
	}

	if (resetType == ResetType_ResetCount)
	{
		GOKZ_PrintToChat(client, true, "Reset count%s: {lime}%i", mapText, resets);
		return;
	}
	float percent = resets == 0 ? 0.0 : float(count) / resets * 100;
	GOKZ_PrintToChat(client, true, "%s count%s: {lime}%i {grey}/ {lime}%i {grey}| {lime}%.2f{grey}%%%%", resetType == ResetType_ProCompletionCount ? "Pro completion" : "Completion", mapText, count, resets, percent);
}
