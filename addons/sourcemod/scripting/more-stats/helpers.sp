void ClearScope(int[][] array, int length, int scope)
{
	for (int i = 0; i < length; i++)
	{
		array[i][scope] = 0;
	}
}

void AddToVariable(int client, int[] variable, int val, bool jump = false, int cap = 2147483647)
{
	// cap - val overflows for a negative val.
	int max = val > 0 ? cap - val : cap;
	if (variable[Scope_AllTime] <= max)
	{
		variable[Scope_AllTime] += val;
	}
	if (variable[Scope_Session] <= max)
	{
		variable[Scope_Session] += val;
	}
	if (GOKZ_GetTimerRunning(client) && variable[Scope_Run] <= max)
	{
		variable[Scope_Run] += val;
	}
	if (!gB_SegmentPaused[client] && variable[Scope_Segment] <= max)
	{
		variable[Scope_Segment] += val;
	}
	if (jump && variable[Scope_InAir] <= max)
	{
		variable[Scope_InAir] += val;
	}
}

void IncrementVariable(int client, int[] variable, bool jump = false, int cap = 2147483647)
{
	AddToVariable(client, variable, 1, jump, cap);
}

void ResetVariable(int[] variable, int length)
{
	for (int i = 0; i < length; i++)
	{
		variable[i] = 0;
	}
}

void PrintCheckConsole(int client)
{
	GOKZ_PrintToChat(client, true, "Check console for results!");
}
