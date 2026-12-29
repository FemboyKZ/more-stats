void InitializeBhopStats(int client)
{
	ResetBhopTrackingVariables(client);
	gB_BhopStatsLoaded[client] = false;

	for (int mode = 0; mode < MODE_COUNT; mode++)
	{
		for (int scope = Scope_AllTime; scope < BHOPSTATS_MAXSCOPE; scope++)
		{
			ClearScope(gI_BhopTicks[client][mode], sizeof(gI_BhopTicks[][]), scope);
			ClearScope(gI_PerfStreaks[client][mode], sizeof(gI_PerfStreaks[][]), scope);
		}
		for (int type = 0; type < SCROLLEFF_COUNT; type++)
		{
			ResetVariable(gI_ScrollStats[client][mode][type], sizeof(gI_ScrollStats[][][]));
		}
		ResetVariable(gI_GOKZPerfCount[client][mode], sizeof(gI_GOKZPerfCount[][]));
	}
}

void ResetBhopTrackingVariables(int client)
{
	gI_CmdNum[client] = 0;
	gI_LastPlusJumpCmdNum[client] = 0;
	gB_Scrolling[client] = false;
	gI_ScrollGroundTicks[client] = -1;
	gI_ScrollBhopCmdNum[client] = 0;
	gI_ScrollStartCmdNum[client] = 0;
	gI_RegisteredScrolls[client] = 0;
	gI_FastScrolls[client] = 0;
	gI_SlowScrolls[client] = 0;
	gI_IdleTicks[client] = 0;
	gI_LastButtons[client] = 0;
	for (int mode = 0; mode < MODE_COUNT; mode++)
	{
		ResetVariable(gI_CurrentPerfStreak[client][mode], sizeof(gI_CurrentPerfStreak[][]));
	}
}

void OnPlayerRunCmd_BhopStats(int client, int &buttons, int &cmdnum)
{
	gI_CmdNum[client] = cmdnum;

	if (gCV_sv_autobunnyhopping.BoolValue)
	{
		gB_Scrolling[client] = false;
		gI_LastButtons[client] = buttons;
		return;
	}

	// Scroll stats, we eating spaghettios tonight
	int lastButtons = gI_LastButtons[client];

	bool inJump = (buttons & IN_JUMP) != 0;
	bool lastInJump = (lastButtons & IN_JUMP) != 0;

	if (gB_Scrolling[client] && cmdnum > gI_LastPlusJumpCmdNum[client] + MAX_SCROLL_TICKS)
	{
		FinishScroll(client);
	}

	if (gB_Scrolling[client])
	{
		if (inJump && !lastInJump)
		{
			gI_RegisteredScrolls[client]++;
			gI_SlowScrolls[client] += gI_IdleTicks[client];
			gI_IdleTicks[client] = 0;
		}
		else if (inJump && lastInJump)
		{
			gI_FastScrolls[client]++;
		}
		else if (!inJump && !lastInJump)
		{
			// Only slow if another scroll follows: lost or repeated commands distort the count after the last one.
			gI_IdleTicks[client]++;
		}
	}

	if (inJump)
	{
		if (!gB_Scrolling[client])
		{
			// Started scrolling
			gB_Scrolling[client] = true;
			gI_ScrollGroundTicks[client] = -1;
			gI_ScrollStartCmdNum[client] = cmdnum;
			gI_RegisteredScrolls[client] = 1;
			gI_FastScrolls[client] = 0;
			gI_SlowScrolls[client] = 0;
			gI_IdleTicks[client] = 0;
		}
		gI_LastPlusJumpCmdNum[client] = cmdnum;
	}

	gI_LastButtons[client] = buttons;
}

void FinishScroll(int client)
{
	gB_Scrolling[client] = false;

	bool scrollCausedBhop = (gI_ScrollGroundTicks[client] >= 0);
	int registeredScrolls = gI_RegisteredScrolls[client];
	if (registeredScrolls > 2 && scrollCausedBhop)
	{
		int fastScrolls = gI_FastScrolls[client];
		int slowScrolls = gI_SlowScrolls[client];

		int timingOffset = GetScrollTimingOffset(gI_ScrollStartCmdNum[client], gI_LastPlusJumpCmdNum[client], gI_ScrollBhopCmdNum[client]);

		if (gB_ChatScrollStats[client])
		{
			float effectivenessPercent = GetScrollEffectivenessPercent(registeredScrolls, fastScrolls, slowScrolls);
			int groundTicks = gI_ScrollGroundTicks[client];
			GOKZ_PrintToChat(client, true, "{lime}%d {grey}Scrolls ({lime}%0.0f%%%%{grey}) | {lime}%d {grey}/ {lime}%d {grey}Speed | {lime}%s%d {grey}Time | {lime}%d {grey}Ground",
				registeredScrolls, effectivenessPercent,
				slowScrolls, fastScrolls,
				timingOffset >= 0 ? "+" : "", timingOffset,
				groundTicks);
		}

		int mode = GOKZ_GetCoreOption(client, Option_Mode);
		AddToVariable(client, gI_ScrollStats[client][mode][ScrollEff_RegisteredScrolls], registeredScrolls);
		AddToVariable(client, gI_ScrollStats[client][mode][ScrollEff_FastScrolls], fastScrolls);
		AddToVariable(client, gI_ScrollStats[client][mode][ScrollEff_SlowScrolls], slowScrolls);
		AddToVariable(client, gI_ScrollStats[client][mode][ScrollEff_TimingTotal], timingOffset);
		IncrementVariable(client, gI_ScrollStats[client][mode][ScrollEff_TimingSamples]);
	}
}

float GetScrollEffectivenessPercent(int registeredScrolls, int fastScrolls, int slowScrolls)
{
	int badScrolls = fastScrolls + slowScrolls;
	if (registeredScrolls + badScrolls == 0)
	{
		return 0.0;
	}

	float effectiveness = registeredScrolls / (float(registeredScrolls) + (float(badScrolls) / 1.5));
	return effectiveness * 100.0;
}

int GetScrollTimingOffset(int begin, int end, int bhop)
{
	int middle = RoundFloat((begin + end) / 2.0);
	int rawOffset = (middle - bhop);
	if (rawOffset >= -1 && rawOffset <= 1)
	{
		return 0;
	}
	return (rawOffset > 1) ? rawOffset - 1 : rawOffset + 1;
}

void EndPerfStreaks(int client)
{
	for (int mode = 0; mode < MODE_COUNT; mode++)
	{
		for (int scope = 0; scope < BHOPSTATS_MAXSCOPE; scope++)
		{
			EndPerfStreak(client, mode, scope);
		}
	}
}

void EndPerfStreak(int client, int mode, int scope)
{
	int streak = gI_CurrentPerfStreak[client][mode][scope];
	if (streak > 0)
	{
		gI_PerfStreaks[client][mode][streak - 1][scope]++;
	}
	gI_CurrentPerfStreak[client][mode][scope] = 0;
}

void PrintBhopStats(int client, int mode, int scope)
{
	int sum = 0;
	for (int i = 0; i < MAX_BHOP_TICKS; i++)
	{
		sum += gI_BhopTicks[client][mode][i][scope];
	}
	float percent = (sum == 0) ? 0.0 : float(gI_GOKZPerfCount[client][mode][scope]) / sum * 100;
	PrintToConsole(client, "-----------------------");
	PrintToConsole(client, "Bhop Stats (%d bhops)", sum);
	PrintToConsole(client, "-----------------------");
	PrintToConsole(client, "Perfs: %7d | %.2f%%", gI_GOKZPerfCount[client][mode][scope], percent);

	for (int i = 0; i < MAX_BHOP_TICKS; i++)
	{
		int tick = i + 1;
		int count = gI_BhopTicks[client][mode][i][scope];
		percent = (sum == 0) ? 0.0 : count / float(sum) * 100.0;
		PrintToConsole(client, "Tick %d: %6d | %.2f%%", tick, count, percent);
	}
}

void PrintShortBhopStats(int client, int mode, int scope)
{
	int sum = 0;
	for (int i = 0; i < MAX_BHOP_TICKS; i++)
	{
		sum += gI_BhopTicks[client][mode][i][scope];
	}
	int count = gI_GOKZPerfCount[client][mode][scope];
	float percent = (sum == 0) ? 0.0: count / float(sum) * 100.0;
	GOKZ_PrintToChat(client, true, "{lime}%N{grey}: {lime}%.2f{grey}%%%% Perfs (%d/%d)", client, percent, count, sum);
}

void PrintPerfStreaks(int client, int mode, int scope)
{
	int sum = 0;
	for (int i = 0; i < MAX_PERF_STREAK; i++)
	{
		sum += gI_PerfStreaks[client][mode][i][scope];
	}

	PrintToConsole(client, "Perf Streaks (%d streaks)", sum);
	PrintToConsole(client, "-------------------------");
	for (int i = 0; i < MAX_PERF_STREAK; i++)
	{
		int streak = i + 1;
		int count = gI_PerfStreaks[client][mode][i][scope];
		float percent = (sum == 0) ? 0.0 : count / float(sum) * 100.0;
		if (count != 0)
		{
			if (streak < 10)
			{
				PrintToConsole(client, "Perfs %1d: %7d | %5.2f%%", streak, count, percent);
			}
			else
			{
				PrintToConsole(client, "Perfs %2d: %6d | %5.2f%%", streak, count, percent);
			}
		}
	}
}

void PrintScrollStats(int client, int mode, int scope)
{
	int registeredScrolls = gI_ScrollStats[client][mode][ScrollEff_RegisteredScrolls][scope];
	int fastScrolls = gI_ScrollStats[client][mode][ScrollEff_FastScrolls][scope];
	int slowScrolls = gI_ScrollStats[client][mode][ScrollEff_SlowScrolls][scope];
	int timingTotal = gI_ScrollStats[client][mode][ScrollEff_TimingTotal][scope];
	int timingSamples = gI_ScrollStats[client][mode][ScrollEff_TimingSamples][scope];

	PrintToConsole(client, "Scroll Stats (%d scrolls)", registeredScrolls);
	PrintToConsole(client, "-------------------------");
	PrintToConsole(client, "Effectiveness: %0.2f%%", GetScrollEffectivenessPercent(registeredScrolls, fastScrolls, slowScrolls));
	PrintToConsole(client, "Speed: %d / %d", slowScrolls, fastScrolls);

	float timingOffset = (timingSamples == 0) ? 0.0 : timingTotal / float(timingSamples);
	PrintToConsole(client, "Time: %s%0.2f", timingOffset >= 0.0 ? "+" : "", timingOffset);
}

void GOKZ_OnTimerEnd_Post_BhopStats(int client)
{
	int mode = GOKZ_GetCoreOption(client, Option_Mode);
	EndPerfStreak(client, mode, Scope_Run);
	PrintBhopStats(client, mode, Scope_Run);
	PrintToConsole(client, "-----------------------");
	PrintPerfStreaks(client, mode, Scope_Run);
	PrintToConsole(client, "-----------------------");
	PrintScrollStats(client, mode, Scope_Run);
}

void GOKZ_OnTimerStart_Post_BhopStats(int client)
{
	int mode = GOKZ_GetCoreOption(client, Option_Mode);
	EndPerfStreak(client, mode, Scope_Run);
	ClearScope(gI_BhopTicks[client][mode], sizeof(gI_BhopTicks[][]), Scope_Run);
	ClearScope(gI_PerfStreaks[client][mode], sizeof(gI_PerfStreaks[][]), Scope_Run);
	ClearScope(gI_ScrollStats[client][mode], sizeof(gI_ScrollStats[][]), Scope_Run);
	gI_GOKZPerfCount[client][mode][Scope_Run] = 0;
}

public Action Movement_OnPlayerMovePre(int client, float origin[3], float velocity[3])
{
	gB_WalkMoveCalled[client] = false;
	gB_WasOnLadder[client] = Movement_GetMovetype(client) == MOVETYPE_LADDER;
	return Plugin_Continue;
}

public Action Movement_OnWalkMovePre(int client, float origin[3], float velocity[3])
{
	gB_WalkMoveCalled[client] = true;
	gI_GroundTicks[client]++;
	return Plugin_Continue;
}

public Action Movement_OnPlayerMovePost(int client, float origin[3], float velocity[3])
{
	if (!gB_WalkMoveCalled[client])
	{
		gI_GroundTicks[client] = 0;
	}
	return Plugin_Continue;
}

void Movement_OnJumpPost_BhopStats(int client)
{
	// Ground ticks stay 0 on a ladder, so a ladderhop would pass for a perf.
	if (gCV_sv_autobunnyhopping.BoolValue || gB_WasOnLadder[client])
	{
		EndPerfStreaks(client);
		return;
	}

	int mode = GOKZ_GetCoreOption(client, Option_Mode);
	if (GOKZ_GetHitPerf(client))
	{
		IncrementVariable(client, gI_GOKZPerfCount[client][mode]);
	}

	int groundTicks = gI_GroundTicks[client];
	if (groundTicks < MAX_BHOP_TICKS)
	{
		gI_ScrollGroundTicks[client] = groundTicks;
		gI_ScrollBhopCmdNum[client] = gI_CmdNum[client];
		IncrementVariable(client, gI_BhopTicks[client][mode][groundTicks]);
	}

	// Perf streaks
	if (groundTicks == 0)
	{
		IncrementVariable(client, gI_CurrentPerfStreak[client][mode], false, MAX_PERF_STREAK);
	}
	else
	{
		EndPerfStreaks(client);
	}
}

void GOKZ_OnOptionChanged_BhopStats(int client, const char[] option)
{
	if (StrEqual(option, gC_CoreOptionNames[Option_Mode]))
	{
		EndPerfStreaks(client);
		ResetBhopTrackingVariables(client);
	}
}
