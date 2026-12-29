void CreateNatives()
{
	CreateNative("MoreStats_GetResetCount", Native_GetResetCount);
	CreateNative("MoreStats_GetCompletionCount", Native_GetCompletionCount);

	CreateNative("MoreStats_GetBhopTicks", Native_GetBhopTicks);
	CreateNative("MoreStats_GetPerfStreaks", Native_GetPerfStreaks);
	CreateNative("MoreStats_GetScrollStats", Native_GetScrollStats);
	CreateNative("MoreStats_GetPerfCount", Native_GetPerfCount);

	CreateNative("MoreStats_GetAirTime", Native_GetAirTime);
	CreateNative("MoreStats_GetStrafeCount", Native_GetStrafeCount);
	CreateNative("MoreStats_GetOverlap", Native_GetOverlap);
	CreateNative("MoreStats_GetDeadAir", Native_GetDeadAir);
	CreateNative("MoreStats_GetBadAngles", Native_GetBadAngles);
	CreateNative("MoreStats_GetAirAccelTime", Native_GetAirAccelTime);
	CreateNative("MoreStats_GetAirVelChangeTime", Native_GetAirVelChangeTime);
}

public int Native_GetResetCount(Handle plugin, int numParams)
{
	return gI_ResetStats[GetNativeCell(1)][GetNativeCell(2)][GetNativeCell(3)][ResetType_ResetCount][GetNativeCell(4)];
}

public int Native_GetCompletionCount(Handle plugin, int numParams)
{
	int type = GetNativeCell(5) ? ResetType_ProCompletionCount : ResetType_CompletionCount;
	return gI_ResetStats[GetNativeCell(1)][GetNativeCell(2)][GetNativeCell(3)][type][GetNativeCell(4)];
}

public int Native_GetBhopTicks(Handle plugin, int numParams)
{
	return gI_BhopTicks[GetNativeCell(1)][GetNativeCell(2)][GetNativeCell(3)][GetNativeCell(4)];
}

public int Native_GetPerfStreaks(Handle plugin, int numParams)
{
	return gI_PerfStreaks[GetNativeCell(1)][GetNativeCell(2)][GetNativeCell(3) - 1][GetNativeCell(4)];
}

public int Native_GetScrollStats(Handle plugin, int numParams)
{
	return gI_ScrollStats[GetNativeCell(1)][GetNativeCell(2)][GetNativeCell(3)][GetNativeCell(4)];
}

public int Native_GetPerfCount(Handle plugin, int numParams)
{
	return gI_GOKZPerfCount[GetNativeCell(1)][GetNativeCell(2)][GetNativeCell(3)];
}

public int Native_GetAirTime(Handle plugin, int numParams)
{
	return gI_AirStats[GetNativeCell(1)][GetNativeCell(2)][AirType_AirTime][GetNativeCell(3)];
}

public int Native_GetStrafeCount(Handle plugin, int numParams)
{
	return gI_AirStats[GetNativeCell(1)][GetNativeCell(2)][AirType_Strafes][GetNativeCell(3)];
}

public int Native_GetOverlap(Handle plugin, int numParams)
{
	return gI_AirStats[GetNativeCell(1)][GetNativeCell(2)][AirType_OverLap][GetNativeCell(3)];
}

public int Native_GetDeadAir(Handle plugin, int numParams)
{
	return gI_AirStats[GetNativeCell(1)][GetNativeCell(2)][AirType_DeadAir][GetNativeCell(3)];
}

public int Native_GetBadAngles(Handle plugin, int numParams)
{
	return gI_AirStats[GetNativeCell(1)][GetNativeCell(2)][AirType_BadAngles][GetNativeCell(3)];
}

public int Native_GetAirAccelTime(Handle plugin, int numParams)
{
	return gI_AirStats[GetNativeCell(1)][GetNativeCell(2)][AirType_AirAccelTime][GetNativeCell(3)];
}

public int Native_GetAirVelChangeTime(Handle plugin, int numParams)
{
	return gI_AirStats[GetNativeCell(1)][GetNativeCell(2)][AirType_AirVelChangeTime][GetNativeCell(3)];
}
