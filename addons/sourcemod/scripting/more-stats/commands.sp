// ===== [ COMMANDS ] =====

void RegisterCommands()
{
	RegConsoleCmd("sm_morestats", CommandMoreStats);

	RegConsoleCmd("sm_bhopstats", CommandBhopStats);
	RegConsoleCmd("sm_perfstats", CommandBhopStats);
	RegConsoleCmd("sm_perfstreaks", CommandPerfStreaks);
	RegConsoleCmd("sm_scrollstats", CommandScrollStats);

	RegConsoleCmd("sm_chatscrollstats", CommandChatScrollStats);

	RegConsoleCmd("sm_chatbhopstats", CommandChatBhopStats);

	RegConsoleCmd("sm_postrunstats", CommandPostRunStats);
	RegConsoleCmd("sm_resetsegment", CommandSegmentReset);
	RegConsoleCmd("sm_pausesegment", CommandSegmentPause);
	RegConsoleCmd("sm_unpausesegment", CommandSegmentPause);
	RegConsoleCmd("sm_togglesegment", CommandSegmentPause);
	RegConsoleCmd("sm_resumesegment", CommandSegmentPause);

	RegConsoleCmd("sm_resetcount", CommandResetCount);
	RegConsoleCmd("sm_completioncount", CommandCompletionCount);
	RegConsoleCmd("sm_procompletioncount", CommandProCompletionCount);

	RegConsoleCmd("sm_rcount", CommandResetCount);
	RegConsoleCmd("sm_ccount", CommandCompletionCount);
	RegConsoleCmd("sm_pccount", CommandProCompletionCount);

	RegConsoleCmd("sm_chatairstats", CommandChatAirStats);
	RegConsoleCmd("sm_airstats", CommandAirStats);

	RegAdminCmd("sm_morestatsdelete", CommandMoreStatsDelete, ADMFLAG_ROOT);
}

Action CommandPostRunStats(int client, int argc)
{
	if (client == 0)
	{
		return Plugin_Handled;
	}
	gB_PostRunStats[client] = !gB_PostRunStats[client];
	if (gB_PostRunStats[client])
	{
		GOKZ_PrintToChat(client, true, "{grey}Post-run stats enabled. Check console at the end of the run for more statistics.");
	}
	else
	{
		GOKZ_PrintToChat(client, true, "{grey}Post-run stats disabled.");
	}
	if (AreClientCookiesCached(client))
	{
		char buffer[2];
		IntToString(gB_PostRunStats[client], buffer, sizeof(buffer));
		SetClientCookie(client, gH_MoreStatsCookie, buffer);
	}
	return Plugin_Handled;
}

Action CommandSegmentReset(int client, int argc)
{
	if (client == 0)
	{
		return Plugin_Handled;
	}
	for (int mode = 0; mode < MODE_COUNT; mode++)
	{
		EndPerfStreak(client, mode, Scope_Segment);
		ClearScope(gI_BhopTicks[client][mode], sizeof(gI_BhopTicks[][]), Scope_Segment);
		ClearScope(gI_PerfStreaks[client][mode], sizeof(gI_PerfStreaks[][]), Scope_Segment);
		ClearScope(gI_ScrollStats[client][mode], sizeof(gI_ScrollStats[][]), Scope_Segment);
		ClearScope(gI_AirStats[client][mode], sizeof(gI_AirStats[][]), Scope_Segment);
		gI_GOKZPerfCount[client][mode][Scope_Segment] = 0;
		for (int course = 0; course < GOKZ_MAX_COURSES; course++)
		{
			ClearScope(gI_ResetStats[client][course][mode], sizeof(gI_ResetStats[][][]), Scope_Segment);
		}
	}
	GOKZ_PrintToChat(client, true, "{grey}Segment stats have been reset.");
	return Plugin_Handled;
}

Action CommandSegmentPause(int client, int argc)
{
	if (client == 0)
	{
		return Plugin_Handled;
	}
	gB_SegmentPaused[client] = !gB_SegmentPaused[client];
	if (gB_SegmentPaused[client])
	{
		GOKZ_PrintToChat(client, true, "{grey}Segment stats paused.");
	}
	else
	{
		GOKZ_PrintToChat(client, true, "{grey}Segment stats resumed.");
	}
	return Plugin_Handled;
}

Action CommandMoreStats(int client, int argc)
{
	PrintCheckConsole(client);
	PrintToConsole(client, "More Stats commands:");
	PrintToConsole(client, "Scope <s>: all (alltime / overall) / session (current map) / run (not available for ResetStats) / segment / jump (current or last jump, exclusive to AirStats) (all by default)");
	PrintToConsole(client, "Mode <m>: kzt / skz / vnl (current mode by default)");
	PrintToConsole(client, "Course <c>: 0 (main course), 1-99 (bonuses) (current course by default)");

	PrintToConsole(client, "========================== General ===========================");
	PrintToConsole(client, "!postrunstats - Show all statistics at the end of a run");
	PrintToConsole(client, "!pausesegment / !unpausesegment / !resumesegment / !togglesegment - Toggle recording of the segment");
	PrintToConsole(client, "!resetsegment - Reset all statistics of the segment");

	PrintToConsole(client, "========================= BhopStats ==========================");
	PrintToConsole(client, "!bhopstats / !perfstats <s> <m> - Display bhop stats");
	PrintToConsole(client, "!perfstreaks <s> <m> - Display perf streaks");
	PrintToConsole(client, "!scrollstats <s> <m> - Display scroll statistics");
	PrintToConsole(client, "!chatbhopstats <s> <m> - Display bhop statistics in chat");
	PrintToConsole(client, "!chatscrollstats - Display real time scroll stats in chat");

	PrintToConsole(client, "========================= ResetStats =========================");
	PrintToConsole(client, "!resetcount / !rcount <s/map> <c> <m> - Display reset count in chat");
	PrintToConsole(client, "!completioncount / !ccount <s/map> <c> <m> - Display reset and completion count in chat");
	PrintToConsole(client, "!procompletioncount / !pccount <s/map> <c> <m> - Display reset and pro completion count in chat");

	PrintToConsole(client, "========================= AirStats =========================");
	PrintToConsole(client, "!airstats <s> <m> - Display airstrafe statistics");
	PrintToConsole(client, "!chatairstats - Display real time airstrafe statistics in chat");
	if (client == 0 || GetAdminFlag(GetUserAdmin(client), Admin_Root))
	{
		PrintToConsole(client, "======================= Admin Commands =======================");
		PrintToConsole(client, "!morestatsdelete <UID> <all/bhop/reset/air>. UID is the number found in player SteamID3: [U:1:XXXXXXXXX]");
	}
	return Plugin_Handled;
}

int ParseScope(const char[] arg)
{
	if (StrEqual(arg, "all", false) || StrEqual(arg, "alltime", false) || StrEqual(arg, "overall", false))
	{
		return Scope_AllTime;
	}
	if (StrEqual(arg, "session", false))
	{
		return Scope_Session;
	}
	if (StrEqual(arg, "run", false))
	{
		return Scope_Run;
	}
	if (StrEqual(arg, "segment", false))
	{
		return Scope_Segment;
	}
	if (StrEqual(arg, "jump", false))
	{
		return Scope_InAir;
	}
	return -1;
}

int ParseMode(const char[] arg)
{
	if (StrEqual(arg, "kzt", false))
	{
		return Mode_KZTimer;
	}
	if (StrEqual(arg, "skz", false))
	{
		return Mode_SimpleKZ;
	}
	if (StrEqual(arg, "vnl", false))
	{
		return Mode_Vanilla;
	}
	return -1;
}

bool CheckStatsLoaded(int client, bool loaded)
{
	if (!loaded && client != 0)
	{
		GOKZ_PrintToChat(client, true, "Your stats haven't loaded yet.");
	}
	return loaded;
}

bool GetScopeAndModeArgs(int client, int argc, int maxScope, int &scope, int &mode)
{
	char buffer[10];
	scope = Scope_AllTime;
	mode = GOKZ_GetCoreOption(client, Option_Mode);

	if (argc >= 1)
	{
		GetCmdArg(1, buffer, sizeof(buffer));
		scope = ParseScope(buffer);
		if (scope == -1 || scope >= maxScope)
		{
			GOKZ_PrintToChat(client, true, "Invalid scope.");
			return false;
		}
	}
	if (argc >= 2)
	{
		GetCmdArg(2, buffer, sizeof(buffer));
		mode = ParseMode(buffer);
		if (mode == -1)
		{
			GOKZ_PrintToChat(client, true, "Invalid gamemode.");
			return false;
		}
	}
	return true;
}

// ===== [ BhopStats ] =====

Action CommandBhopStats(int client, int argc)
{
	int scope, mode;
	if (!CheckStatsLoaded(client, gB_BhopStatsLoaded[client]) || !GetScopeAndModeArgs(client, argc, BHOPSTATS_MAXSCOPE, scope, mode))
	{
		return Plugin_Handled;
	}
	PrintBhopStats(client, mode, scope);
	PrintCheckConsole(client);
	return Plugin_Handled;
}

Action CommandChatBhopStats(int client, int argc)
{
	int scope, mode;
	if (!CheckStatsLoaded(client, gB_BhopStatsLoaded[client]) || !GetScopeAndModeArgs(client, argc, BHOPSTATS_MAXSCOPE, scope, mode))
	{
		return Plugin_Handled;
	}
	PrintShortBhopStats(client, mode, scope);
	return Plugin_Handled;
}

Action CommandPerfStreaks(int client, int argc)
{
	int scope, mode;
	if (!CheckStatsLoaded(client, gB_BhopStatsLoaded[client]) || !GetScopeAndModeArgs(client, argc, BHOPSTATS_MAXSCOPE, scope, mode))
	{
		return Plugin_Handled;
	}
	PrintPerfStreaks(client, mode, scope);
	PrintCheckConsole(client);
	return Plugin_Handled;
}

Action CommandScrollStats(int client, int argc)
{
	int scope, mode;
	if (!CheckStatsLoaded(client, gB_BhopStatsLoaded[client]) || !GetScopeAndModeArgs(client, argc, BHOPSTATS_MAXSCOPE, scope, mode))
	{
		return Plugin_Handled;
	}
	PrintScrollStats(client, mode, scope);
	PrintCheckConsole(client);
	return Plugin_Handled;
}

Action CommandChatScrollStats(int client, int argc)
{
	if (client == 0)
	{
		return Plugin_Handled;
	}
	gB_ChatScrollStats[client] = !gB_ChatScrollStats[client];
	if (gB_ChatScrollStats[client])
	{
		GOKZ_PrintToChat(client, true, "{grey}Chat scroll stats enabled. Check console for more information.");

		PrintToConsole(client, "*0 Scrolls (*1) | *2 / *3 Speed | *4 Time | *5 Ground");
		PrintToConsole(client, "=====================================================");
		PrintToConsole(client, "*0 = How many fresh +jump commands were registered during the scroll");
		PrintToConsole(client, "*1 = The effectiveness of the scroll speed (3 jump commands like so +-+-+- is 100%%)");
		PrintToConsole(client, "*2 = Ticks wasted on slow scrolling (-jump twice or more in a row)");
		PrintToConsole(client, "*3 = Ticks wasted on fast scrolling (+jump twice or more in a row)");
		PrintToConsole(client, "*4 = The timing in ticks of the scroll 'middle' relative to the bhop (negative means early, positive means late)");
		PrintToConsole(client, "*5 = Amount of ticks spent on the ground");
	}
	else
	{
		GOKZ_PrintToChat(client, true, "{grey}Chat scroll stats disabled.");
	}
	return Plugin_Handled;
}

// ===== [ ResetStats ] =====

Action CommandResetCount(int client, int argc)
{
	return PrintCount(client, argc, ResetType_ResetCount);
}

Action CommandCompletionCount(int client, int argc)
{
	return PrintCount(client, argc, ResetType_CompletionCount);
}

Action CommandProCompletionCount(int client, int argc)
{
	return PrintCount(client, argc, ResetType_ProCompletionCount);
}

Action PrintCount(int client, int argc, int resetType)
{
	if (!CheckStatsLoaded(client, gB_ResetStatsLoaded[client]))
	{
		return Plugin_Handled;
	}

	int course = GOKZ_GetCourse(client);
	int mode = GOKZ_GetCoreOption(client, Option_Mode);
	int scope = Scope_AllTime;
	char map[128];
	char buffer[128];
	if (argc >= 1)
	{
		GetCmdArg(1, map, sizeof(map));
		scope = ParseScope(map);
	}
	if (argc >= 2)
	{
		GetCmdArg(2, buffer, sizeof(buffer));
		course = IsCharNumeric(buffer[0]) ? StringToInt(buffer) : -1;
		if (!GOKZ_IsValidCourse(course))
		{
			GOKZ_PrintToChat(client, true, "Invalid course number.");
			return Plugin_Handled;
		}
	}
	if (argc >= 3)
	{
		GetCmdArg(3, buffer, sizeof(buffer));
		mode = ParseMode(buffer);
		if (mode == -1)
		{
			GOKZ_PrintToChat(client, true, "Invalid gamemode.");
			return Plugin_Handled;
		}
	}

	if (scope == Scope_Run || scope == Scope_InAir)
	{
		GOKZ_PrintToChat(client, true, "Invalid scope.");
		return Plugin_Handled;
	}
	if (scope == -1)
	{
		// The current map's latest counts are only in memory.
		SaveClientResetStats(client);
		LoadClientResetStatsForMap(GetClientUserId(client), GetSteamAccountID(client), map, course, mode, resetType);
		return Plugin_Handled;
	}

	PrintResetStats(client, resetType, gI_ResetStats[client][course][mode][ResetType_ResetCount][scope], gI_ResetStats[client][course][mode][resetType][scope]);
	return Plugin_Handled;
}

// ===== [ AirStats ] =====

Action CommandAirStats(int client, int argc)
{
	int scope, mode;
	if (!CheckStatsLoaded(client, gB_AirStatsLoaded[client]) || !GetScopeAndModeArgs(client, argc, AIRSTATS_MAXSCOPE, scope, mode))
	{
		return Plugin_Handled;
	}
	PrintCheckConsole(client);
	PrintAirStats(client, mode, scope);
	return Plugin_Handled;
}

Action CommandChatAirStats(int client, int argc)
{
	if (client == 0)
	{
		return Plugin_Handled;
	}
	gB_ChatAirStats[client] = !gB_ChatAirStats[client];
	if (gB_ChatAirStats[client])
	{
		GOKZ_PrintToChat(client, true, "{grey}Chat air stats enabled. Check console for more information.");

		PrintToConsole(client, "*0 Strafes | Sync: *1%% / *2%% | Air: *3 | OL: *4 | DA: *5 | BA: *6");
		PrintToConsole(client, "=====================================================");
		PrintToConsole(client, "*0 = Strafe count in the air, determined by mouse movements");
		PrintToConsole(client, "*1 = Percentage of ticks gaining speed in the air");
		PrintToConsole(client, "*2 = Percentage of ticks air acceleration would have an impact on velocity");
		PrintToConsole(client, "*3 = Ticks spent in the air");
		PrintToConsole(client, "*4 = Ticks spent in the air where strafe keys are overlapped, resulting in no acceleration");
		PrintToConsole(client, "*5 = Ticks spent in the air where no strafe key is pressed");
		PrintToConsole(client, "*6 = Ticks spent in the air where air acceleration has no impact on velocity due to bad angles");
	}
	else
	{
		GOKZ_PrintToChat(client, true, "{grey}Chat air stats disabled.");
	}
	return Plugin_Handled;
}

// ===== [ Admin Commands ] =====

Action CommandMoreStatsDelete(int client, int argc)
{
	char steamID[32];
	GetCmdArg(1, steamID, sizeof(steamID));
	int uid = StringToInt(steamID);
	char stats[8];
	GetCmdArg(2, stats, sizeof(stats));
	if (uid == 0 || !StrEqual(stats, "all", false) && !StrEqual(stats, "bhop", false) && !StrEqual(stats, "reset", false) && !StrEqual(stats, "air", false))
	{
		GOKZ_PrintToChat(client, true, "Usage: !morestatsdelete <UID> <all/bhop/reset/air>. UID is the number found in player SteamID3: [U:1:XXXXXXXXX]");
		return Plugin_Handled;
	}
	DeleteStats(uid, stats);
	GOKZ_PrintToChat(client, true, "Deleting %s statistics for {default}U:1:%i{grey}.", stats, uid);
	return Plugin_Handled;
}
