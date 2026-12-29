#pragma newdecls required
#pragma semicolon 1

#include <sourcemod>
#include <movementapi>
#include <gokz/core>
#include <clientprefs>
#include <more-stats>

#include "more-stats/globals.sp"
#include "more-stats/helpers.sp"
#include "more-stats/bhopstats.sp"
#include "more-stats/resetstats.sp"
#include "more-stats/airstats.sp"
#include "more-stats/databases.sp"
#include "more-stats/commands.sp"
#include "more-stats/natives.sp"


public Plugin myinfo =
{
	name = "More Stats",
	author = "Szwagi, zer0.k, jvnipers",
	description = "Tracks various KZ related statistics, FKZ Fork",
	version = "v4.0.0",
	url = "https://github.com/FemboyKZ/more-stats"
};

// ===== [ PLUGIN EVENTS ] =====

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int err_max)
{
	CreateNatives();
	RegPluginLibrary("more-stats");
	return APLRes_Success;
}

public void OnPluginStart()
{
	gH_MoreStatsCookie = RegClientCookie("morestats-cookie", "cookie for more-stats", CookieAccess_Private);
	RegisterCommands();
	SetupDatabase();
	SetupConVars();
	// Late-loading support
	for (int client = 1; client <= MaxClients; client++)
	{
		if (!IsClientConnected(client))
		{
			continue;
		}
		InitializeClientStats(client);
		LoadClientStats(client);
		if (AreClientCookiesCached(client))
		{
			OnClientCookiesCached(client);
		}
	}
}

public void OnPluginEnd()
{
	for (int client = 1; client <= MaxClients; client++)
	{
		if (IsClientInGame(client))
		{
			EndPerfStreaks(client);
			SaveClientBhopStats(client);
			SaveClientResetStats(client);
			SaveClientAirStats(client);
		}
	}
}

// ===== [ CLIENT EVENTS ] =====

public void OnClientConnected(int client)
{
	InitializeClientStats(client);
}

public void OnClientAuthorized(int client, const char[] auth)
{
	if (IsFakeClient(client))
	{
		return;
	}

	LoadClientStats(client);
}

public void OnClientDisconnect(int client)
{
	if (IsFakeClient(client))
	{
		return;
	}

	EndPerfStreaks(client);
	SaveClientBhopStats(client);
	SaveClientResetStats(client);
	SaveClientAirStats(client);
}

public void OnClientCookiesCached(int client)
{
	char buffer[2];
	GetClientCookie(client, gH_MoreStatsCookie, buffer, sizeof(buffer));
	gB_PostRunStats[client] = StringToInt(buffer) != 0;
}

public Action OnPlayerRunCmd(int client, int &buttons, int &impulse, float vel[3], float angles[3], int &weapon, int &subtype, int &cmdnum, int &tickcount, int &seed, int mouse[2])
{
	if (IsFakeClient(client))
	{
		return Plugin_Continue;
	}

	OnPlayerRunCmd_BhopStats(client, buttons, cmdnum);
	return Plugin_Continue;
}

public void OnPlayerRunCmdPost(int client, int buttons, int impulse, const float vel[3], const float angles[3], int weapon, int subtype, int cmdnum, int tickcount, int seed, const int mouse[2])
{
	if (IsFakeClient(client))
	{
		return;
	}

	OnPlayerRunCmdPost_AirStats(client, buttons, vel, angles);
}

public void GOKZ_OnOptionChanged(int client, const char[] option, any newValue)
{
	GOKZ_OnOptionChanged_BhopStats(client, option);
}

public Action Movement_OnJumpPost(int client)
{
	if (IsFakeClient(client))
	{
		return Plugin_Continue;
	}

	Movement_OnJumpPost_BhopStats(client);
	return Plugin_Continue;
}

public Action GOKZ_OnTimerStart(int client, int course)
{
	GOKZ_OnTimerStart_ResetStats(client);
	return Plugin_Continue;
}

public void GOKZ_OnTimerStart_Post(int client, int course)
{
	GOKZ_OnTimerStart_Post_ResetStats(client, course);
	GOKZ_OnTimerStart_Post_BhopStats(client);
	GOKZ_OnTimerStart_Post_AirStats(client);
}

public void GOKZ_OnTimerEnd_Post(int client, int course, float time, int teleportsUsed)
{
	GOKZ_OnTimerEnd_Post_ResetStats(client, course, teleportsUsed);
	if (gB_PostRunStats[client])
	{
		PrintToConsole(client, "Player: %N, Course: %i, Time: %f, TPs: %i", client, course, time, teleportsUsed);
		GOKZ_OnTimerEnd_Post_BhopStats(client);
		GOKZ_OnTimerEnd_Post_AirStats(client);
	}
}

// ===== [ HELPERS ] =====

void InitializeClientStats(int client)
{
	gB_SegmentPaused[client] = false;
	gB_PostRunStats[client] = false;
	gB_ChatScrollStats[client] = false;
	gB_ChatAirStats[client] = false;
	InitializeBhopStats(client);
	InitializeResetStats(client);
	InitializeAirStats(client);
}

void SetupConVars()
{
	gCV_sv_autobunnyhopping = FindConVar("sv_autobunnyhopping");
}
