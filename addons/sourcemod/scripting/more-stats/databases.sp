// ===== [ DATABASE ] =====

void SetupDatabase()
{
	char error[512];

	gH_DB = SQL_Connect("more-stats", true, error, sizeof(error));

	if (gH_DB == null)
	{
		SetFailState("Database connection failed. Error: \"%s\".", error);
	}

	Transaction txn = new Transaction();

	// Setup tables
	txn.AddQuery("CREATE TABLE IF NOT EXISTS BhopStats (" ...
		"SteamID32 INTEGER NOT NULL, " ...
		"Mode INTEGER NOT NULL, " ...
		"StatType1 INTEGER NOT NULL, " ...
		"StatType2 INTEGER NOT NULL, " ...
		"StatCount INTEGER NOT NULL, " ...
		"PRIMARY KEY(SteamID32, Mode, StatType1, StatType2))");

	txn.AddQuery("CREATE TABLE IF NOT EXISTS ResetStats (" ...
		"SteamID32 INTEGER NOT NULL, " ...
		"Map VARCHAR(128) NOT NULL, " ...
		"Course INTEGER NOT NULL, " ...
		"Mode INTEGER NOT NULL, " ...
		"ResetType INTEGER NOT NULL, " ...
		"ResetCount INTEGER NOT NULL, " ...
		"PRIMARY KEY(SteamID32, Course, Mode, Map, ResetType))");

	txn.AddQuery("CREATE TABLE IF NOT EXISTS AirStats (" ...
		"SteamID32 INTEGER NOT NULL, " ...
		"Mode INTEGER NOT NULL, " ...
		"AirType INTEGER NOT NULL, " ...
		"Count INTEGER NOT NULL, " ...
		"PRIMARY KEY(SteamID32, Mode, AirType))");

	gH_DB.Execute(txn, _, SQLTxnFailure_LogError, _, DBPrio_High);
}

void LoadClientStats(int client)
{
	int userid = GetClientUserId(client);
	int steamid = GetSteamAccountID(client);
	if (steamid == 0)
	{
		return;
	}

	LoadClientBhopStats(userid, steamid);
	LoadClientResetStats(userid, steamid);
	LoadClientAirStats(userid, steamid);
}

void LoadClientBhopStats(int userid, int steamid)
{
	char query[256];

	FormatEx(query, sizeof(query),
		"SELECT Mode, StatType1, StatType2, StatCount " ...
		"FROM BhopStats " ...
		"WHERE SteamID32 = %d", steamid);

	gH_DB.Query(SQLQuery_LoadClientBhopStats, query, userid);
}

void LoadClientResetStats(int userid, int steamid)
{
	char query[512];

	char map[128];
	GetCurrentMapDisplayName(map, sizeof(map));

	gH_DB.Format(query, sizeof(query),
		"SELECT Course, Mode, ResetType, ResetCount " ...
		"FROM ResetStats " ...
		"WHERE SteamID32 = %d " ...
		"AND Map = '%s'", steamid, map);
	gH_DB.Query(SQLQuery_LoadClientResetStats, query, userid);
}

void LoadClientResetStatsForMap(int userid, int steamid, const char[] map, int course, int mode, int resetType)
{
	char query[1024];
	Transaction txn = new Transaction();

	gH_DB.Format(query, sizeof(query),
		"SELECT ResetCount, ResetType, Map " ...
		"FROM ResetStats " ...
		"WHERE SteamID32 = %d " ...
		"AND Course = %d " ...
		"AND Mode = %d " ...
		"AND Map = (" ...
			"SELECT Map " ...
			"FROM ResetStats " ...
			"WHERE SteamID32 = %d " ...
			"AND Course = %d " ...
			"AND Mode = %d " ...
			"AND Map LIKE '%%%s%%' " ...
			"ORDER BY (Map='%s') DESC, LENGTH(Map) " ...
			"LIMIT 1)", steamid, course, mode, steamid, course, mode, map, map);

	txn.AddQuery(query, resetType);
	gH_DB.Execute(txn, SQLTxnSuccess_LoadClientResetStatsForMap, SQLTxnFailure_LogError, userid, DBPrio_Normal);
}

void LoadClientAirStats(int userid, int steamid)
{
	char query[256];

	FormatEx(query, sizeof(query),
		"SELECT Mode, AirType, Count " ...
		"FROM AirStats " ...
		"WHERE SteamID32 = %d", steamid);

	gH_DB.Query(SQLQuery_LoadClientAirStats, query, userid);
}

void SaveClientBhopStats(int client)
{
	int steamid = GetSteamAccountID(client);
	if (steamid == 0 || !gB_BhopStatsLoaded[client])
	{
		return;
	}
	bool emptyQuery = true;
	char query[8192];
	char buffer[128];
	Transaction txn = new Transaction();

	FormatEx(query, sizeof(query), "DELETE FROM BhopStats WHERE SteamID32 = %d", steamid);
	txn.AddQuery(query);

	FormatEx(query, sizeof(query), "INSERT INTO BhopStats (SteamID32, Mode, StatType1, StatType2, StatCount) VALUES ");
	for (int mode = 0; mode < MODE_COUNT; mode++)
	{
		for (int i = 0; i < MAX_BHOP_TICKS; i++)
		{
			if (gI_BhopTicks[client][mode][i][Scope_AllTime] > 0)
			{
				emptyQuery = false;
				FormatEx(buffer, sizeof(buffer), "(%d,%d,%d,%d,%d),", steamid, mode, StatType_BhopStats, i, gI_BhopTicks[client][mode][i][Scope_AllTime]);
				StrCat(query, sizeof(query), buffer);
			}
		}

		for (int i = 0; i < MAX_PERF_STREAK; i++)
		{
			if (gI_PerfStreaks[client][mode][i][Scope_AllTime] > 0)
			{
				emptyQuery = false;
				FormatEx(buffer, sizeof(buffer), "(%d,%d,%d,%d,%d),", steamid, mode, StatType_PerfStreaks, i, gI_PerfStreaks[client][mode][i][Scope_AllTime]);
				StrCat(query, sizeof(query), buffer);
			}
		}
		for (int type = 0; type < SCROLLEFF_COUNT; type++)
		{
			// The timing total can be negative.
			if (gI_ScrollStats[client][mode][type][Scope_AllTime] != 0)
			{
				emptyQuery = false;
				FormatEx(buffer, sizeof(buffer), "(%d,%d,%d,%d,%d),", steamid, mode, StatType_ScrollEff, type, gI_ScrollStats[client][mode][type][Scope_AllTime]);
				StrCat(query, sizeof(query), buffer);
			}
		}
		if (gI_GOKZPerfCount[client][mode][Scope_AllTime] > 0)
		{
			emptyQuery = false;
			FormatEx(buffer, sizeof(buffer), "(%d,%d,%d,%d,%d),", steamid, mode, StatType_GOKZPerfCount, 0, gI_GOKZPerfCount[client][mode][Scope_AllTime]);
			StrCat(query, sizeof(query), buffer);
		}
	}
	if (!emptyQuery)
	{
		query[strlen(query) - 1] = 0; // Remove last comma...
		txn.AddQuery(query);
		gH_DB.Execute(txn, _, SQLTxnFailure_LogError, _, DBPrio_Normal);
	}
	else
	{
		delete txn;
	}
}

void SaveClientResetStats(int client)
{
	int steamid = GetSteamAccountID(client);
	if (steamid == 0 || !gB_ResetStatsLoaded[client])
	{
		return;
	}

	char query[4096];
	char buffer[320];
	Transaction txn = new Transaction();

	char map[128];
	GetCurrentMapDisplayName(map, sizeof(map));
	bool emptyQuery = true;

	gH_DB.Format(query, sizeof(query), "DELETE FROM ResetStats WHERE SteamID32 = %d AND Map = '%s'", steamid, map);
	txn.AddQuery(query);

	for (int course = 0; course < GOKZ_MAX_COURSES; course++)
	{
		// One insert per course: all of them together don't fit the buffer.
		bool emptyCourse = true;
		FormatEx(query, sizeof(query), "INSERT INTO ResetStats (SteamID32, Map, Course, Mode, ResetType, ResetCount) VALUES ");
		for (int mode = 0; mode < MODE_COUNT; mode++)
		{
			for (int type = 0; type < RESETTYPE_COUNT; type++)
			{
				if (gI_ResetStats[client][course][mode][type][Scope_AllTime] > 0)
				{
					emptyCourse = false;
					gH_DB.Format(buffer, sizeof(buffer), "(%d,'%s',%d,%d,%d,%d),", steamid, map, course, mode, type, gI_ResetStats[client][course][mode][type][Scope_AllTime]);
					StrCat(query, sizeof(query), buffer);
				}
			}
		}
		if (!emptyCourse)
		{
			emptyQuery = false;
			query[strlen(query) - 1] = 0;
			txn.AddQuery(query);
		}
	}
	if (!emptyQuery)
	{
		gH_DB.Execute(txn, _, SQLTxnFailure_LogError, _, DBPrio_Normal);
	}
	else
	{
		delete txn;
	}
}

void SaveClientAirStats(int client)
{
	int steamid = GetSteamAccountID(client);
	if (steamid == 0 || !gB_AirStatsLoaded[client])
	{
		return;
	}

	char query[1024];
	char buffer[128];
	Transaction txn = new Transaction();
	bool emptyQuery = true;

	FormatEx(query, sizeof(query), "DELETE FROM AirStats WHERE SteamID32 = %d", steamid);
	txn.AddQuery(query);

	FormatEx(query, sizeof(query), "INSERT INTO AirStats (SteamID32, Mode, AirType, Count) VALUES ");
	for (int mode = 0; mode < MODE_COUNT; mode++)
	{
		for (int type = 0; type < AIRTYPE_COUNT; type++)
		{
			if (gI_AirStats[client][mode][type][Scope_AllTime] > 0)
			{
				emptyQuery = false;
				FormatEx(buffer, sizeof(buffer), "(%d,%d,%d,%d),", steamid, mode, type, gI_AirStats[client][mode][type][Scope_AllTime]);
				StrCat(query, sizeof(query), buffer);
			}
		}
	}

	if (!emptyQuery)
	{
		query[strlen(query) - 1] = 0; // Remove last comma...
		txn.AddQuery(query);
		gH_DB.Execute(txn, _, SQLTxnFailure_LogError, _, DBPrio_Normal);
	}
	else
	{
		delete txn;
	}
}

void DeleteStats(int uid, char[] stats)
{
	int client = 0;
	for (int i = 1; i <= MaxClients; i++)
	{
		if (IsClientConnected(i) && !IsFakeClient(i) && GetSteamAccountID(i) == uid)
		{
			client = i;
			break;
		}
	}
	Transaction txn = new Transaction();
	char query[1024];
	bool all = StrEqual(stats, "all", false);
	if (all || StrEqual(stats, "bhop", false))
	{
		if (client)
		{
			// Marked as loaded, so a load still in flight drops the old rows.
			InitializeBhopStats(client);
			gB_BhopStatsLoaded[client] = true;
		}
		FormatEx(query, sizeof(query), "DELETE FROM BhopStats WHERE SteamID32 = %d", uid);
		txn.AddQuery(query);
	}
	if (all || StrEqual(stats, "reset", false))
	{
		if (client)
		{
			InitializeResetStats(client);
			gB_ResetStatsLoaded[client] = true;
		}
		FormatEx(query, sizeof(query), "DELETE FROM ResetStats WHERE SteamID32 = %d", uid);
		txn.AddQuery(query);
	}
	if (all || StrEqual(stats, "air", false))
	{
		if (client)
		{
			InitializeAirStats(client);
			gB_AirStatsLoaded[client] = true;
		}
		FormatEx(query, sizeof(query), "DELETE FROM AirStats WHERE SteamID32 = %d", uid);
		txn.AddQuery(query);
	}
	gH_DB.Execute(txn, _, SQLTxnFailure_LogError, _, DBPrio_Normal);
}

void SQLTxnFailure_LogError(Database db, any unused, int numQueries, const char[] error, int failIndex, any[] queryData)
{
	LogError("[MoreStats] %s", error);
}

void SQLQuery_LoadClientResetStats(Database db, DBResultSet results, const char[] error, int userid)
{
	if (results == null)
	{
		LogError("[MoreStats] %s", error);
		return;
	}

	int client = GetClientOfUserId(userid);
	if (client == 0 || gB_ResetStatsLoaded[client])
	{
		return;
	}

	while (results.FetchRow())
	{
		int course = results.FetchInt(0);
		int mode = results.FetchInt(1);
		int resetType = results.FetchInt(2);
		int count = results.FetchInt(3);

		if (resetType >= 0 && resetType < RESETTYPE_COUNT)
		{
			gI_ResetStats[client][course][mode][resetType][Scope_AllTime] += count;
		}
	}

	gB_ResetStatsLoaded[client] = true;
}

void SQLTxnSuccess_LoadClientResetStatsForMap(Database db, int userid, int numQueries, DBResultSet[] results, any[] queryData)
{
	int client = GetClientOfUserId(userid);
	if (client == 0)
	{
		return;
	}
	bool success = false;
	int counts[RESETTYPE_COUNT];
	char map[128];
	while (results[0].FetchRow())
	{
		success = true;
		counts[results[0].FetchInt(1)] = results[0].FetchInt(0);
		results[0].FetchString(2, map, sizeof(map));
	}
	if (!success)
	{
		GOKZ_PrintToChat(client, true, "No reset statistics found.");
		return;
	}

	int resetType = queryData[0];
	PrintResetStats(client, resetType, counts[ResetType_ResetCount], counts[resetType], map);
}

void SQLQuery_LoadClientBhopStats(Database db, DBResultSet results, const char[] error, int userid)
{
	if (results == null)
	{
		LogError("[MoreStats] %s", error);
		return;
	}

	int client = GetClientOfUserId(userid);
	if (client == 0 || gB_BhopStatsLoaded[client])
	{
		return;
	}

	while (results.FetchRow())
	{
		int mode = results.FetchInt(0);
		int type1 = results.FetchInt(1);
		int type2 = results.FetchInt(2);
		int count = results.FetchInt(3);

		switch (type1)
		{
			case StatType_BhopStats:
			{
				if (type2 >= 0 && type2 < MAX_BHOP_TICKS)
				{
					gI_BhopTicks[client][mode][type2][Scope_AllTime] += count;
				}
			}
			case StatType_PerfStreaks:
			{
				if (type2 >= 0 && type2 < MAX_PERF_STREAK)
				{
					gI_PerfStreaks[client][mode][type2][Scope_AllTime] += count;
				}
			}
			case StatType_ScrollEff:
			{
				if (type2 >= 0 && type2 < SCROLLEFF_COUNT)
				{
					gI_ScrollStats[client][mode][type2][Scope_AllTime] += count;
				}
			}
			case StatType_GOKZPerfCount:
			{
				gI_GOKZPerfCount[client][mode][Scope_AllTime] += count;
			}
		}
	}

	gB_BhopStatsLoaded[client] = true;
}

void SQLQuery_LoadClientAirStats(Database db, DBResultSet results, const char[] error, int userid)
{
	if (results == null)
	{
		LogError("[MoreStats] %s", error);
		return;
	}

	int client = GetClientOfUserId(userid);
	if (client == 0 || gB_AirStatsLoaded[client])
	{
		return;
	}

	while (results.FetchRow())
	{
		int mode = results.FetchInt(0);
		int airType = results.FetchInt(1);
		int count = results.FetchInt(2);

		if (airType >= 0 && airType < AIRTYPE_COUNT)
		{
			gI_AirStats[client][mode][airType][Scope_AllTime] += count;
		}
	}

	gB_AirStatsLoaded[client] = true;
}
