#define MAX_SCROLL_TICKS 16

enum
{
	StrafeDirection_None,
	StrafeDirection_Left,
	StrafeDirection_Right
};

// BhopStats variables
Database gH_DB;
ConVar gCV_sv_autobunnyhopping;
bool gB_BhopStatsLoaded[MAXPLAYERS + 1];
int gI_CmdNum[MAXPLAYERS + 1];
int gI_LastPlusJumpCmdNum[MAXPLAYERS + 1];
bool gB_WalkMoveCalled[MAXPLAYERS + 1];
int gI_GroundTicks[MAXPLAYERS + 1];
bool gB_WasOnLadder[MAXPLAYERS + 1];
bool gB_ChatScrollStats[MAXPLAYERS + 1];
bool gB_Scrolling[MAXPLAYERS + 1];
int gI_ScrollGroundTicks[MAXPLAYERS + 1];
int gI_ScrollBhopCmdNum[MAXPLAYERS + 1];
int gI_ScrollStartCmdNum[MAXPLAYERS + 1];
int gI_RegisteredScrolls[MAXPLAYERS + 1];
int gI_FastScrolls[MAXPLAYERS + 1];
int gI_SlowScrolls[MAXPLAYERS + 1];
int gI_IdleTicks[MAXPLAYERS + 1];
int gI_LastButtons[MAXPLAYERS + 1];
int gI_CurrentPerfStreak[MAXPLAYERS + 1][MODE_COUNT][BHOPSTATS_MAXSCOPE];
Handle gH_MoreStatsCookie;

int gI_BhopTicks[MAXPLAYERS + 1][MODE_COUNT][MAX_BHOP_TICKS][BHOPSTATS_MAXSCOPE];
int gI_PerfStreaks[MAXPLAYERS + 1][MODE_COUNT][MAX_PERF_STREAK][BHOPSTATS_MAXSCOPE];
int gI_ScrollStats[MAXPLAYERS + 1][MODE_COUNT][SCROLLEFF_COUNT][BHOPSTATS_MAXSCOPE];

int gI_GOKZPerfCount[MAXPLAYERS + 1][MODE_COUNT][BHOPSTATS_MAXSCOPE];

// Run related BhopStats variables
bool gB_PostRunStats[MAXPLAYERS + 1];

// Segment related BhopStats variables
bool gB_SegmentPaused[MAXPLAYERS + 1];

// Reset counter variables
bool gB_ResetStatsLoaded[MAXPLAYERS + 1];
float gF_PreviousTime[MAXPLAYERS + 1];
int gI_PreviousCourse[MAXPLAYERS + 1];
int gI_PreviousMode[MAXPLAYERS + 1];
int gI_ResetStats[MAXPLAYERS + 1][GOKZ_MAX_COURSES][MODE_COUNT][RESETTYPE_COUNT][RESETSTATS_MAXSCOPE];

// Airstrafe variables

bool gB_AirStatsLoaded[MAXPLAYERS + 1];
float gF_OldVelocity[MAXPLAYERS + 1][3];
int gI_StrafeDirection[MAXPLAYERS + 1];
bool gB_InAir[MAXPLAYERS + 1];

int gI_AirStats[MAXPLAYERS + 1][MODE_COUNT][AIRTYPE_COUNT][AIRSTATS_MAXSCOPE];

bool gB_ChatAirStats[MAXPLAYERS + 1];
