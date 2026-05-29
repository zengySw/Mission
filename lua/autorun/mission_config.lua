MissionSystem = MissionSystem or {}

-- ВРЕМЕННО ОТКЛЮЧЕНО ДЛЯ ТЕСТОВ (поставьте true, когда перенесете на рабочий сервер)
MissionSystem.RequireArmyTeam = false 

MissionSystem.ArmyTeamKeywords = {
    "army", "soldier", "military", "infantry", "navy", "forces",
}

MissionSystem.Missions = {
    {
        id = "recon",
        title = "Recon Patrol",
        description = "Scout the perimeter and report back to command.",
        reward = 500,
        duration = 120,
    },
    {
        id = "convoy",
        title = "Secure Convoy",
        description = "Escort the supply convoy and return to command.",
        reward = 800,
        duration = 180,
    },
    {
        id = "training",
        title = "Training Exercise",
        description = "Run a training drill with recruits and debrief.",
        reward = 300,
        duration = 90,
    },
}

MissionSystem.MaxArmor = MissionSystem.MaxArmor or 100

MissionSystem.Supplies = {
    {
        id = "armor_light",
        title = "Light Armor",
        description = "+25 armor",
        cost = 300,
        kind = "armor",
        amount = 25,
    },
    {
        id = "armor_heavy",
        title = "Heavy Armor",
        description = "+50 armor",
        cost = 550,
        kind = "armor",
        amount = 50,
    },
    {
        id = "rifle_kit",
        title = "Rifle Kit",
        description = "AR2 + 60 rounds",
        cost = 1200,
        kind = "weapon",
        class = "weapon_ar2",
        ammoType = "AR2",
        ammo = 60,
    },
    {
        id = "smg_kit",
        title = "SMG Kit",
        description = "SMG1 + 90 rounds",
        cost = 900,
        kind = "weapon",
        class = "weapon_smg1",
        ammoType = "SMG1",
        ammo = 90,
    },
    {
        id = "shotgun_kit",
        title = "Shotgun Kit",
        description = "Shotgun + 24 shells",
        cost = 1000,
        kind = "weapon",
        class = "weapon_shotgun",
        ammoType = "Buckshot",
        ammo = 24,
    },
    {
        id = "med_support",
        title = "Field Med Support",
        description = "+35 health",
        cost = 250,
        kind = "health",
        amount = 35,
    },
}

MissionSystem.ArmyBudgets = MissionSystem.ArmyBudgets or {}

function MissionSystem.FindMission(id)
    for _, mission in ipairs(MissionSystem.Missions) do
        if mission.id == id then return mission end
    end
end

function MissionSystem.FindSupply(id)
    for _, supply in ipairs(MissionSystem.Supplies) do
        if supply.id == id then return supply end
    end
end

function MissionSystem.IsArmyPlayer(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return false end
    if not MissionSystem.RequireArmyTeam then return true end

    local teamName = string.lower(team.GetName(ply:Team()) or "")
    for _, keyword in ipairs(MissionSystem.ArmyTeamKeywords) do
        if string.find(teamName, string.lower(keyword), 1, true) then
            return true
        end
    end
    return false
end

function MissionSystem.GetArmyBudgetKey(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return nil end
    if not MissionSystem.IsArmyPlayer(ply) then return nil end
    return ply:Team()
end

function MissionSystem.GetArmyBudgetName(teamId)
    local teamName = team.GetName(teamId)
    if teamName == nil or teamName == "" then return "Army" end
    return teamName
end

function MissionSystem.GetArmyBudget(teamId)
    teamId = tonumber(teamId)
    if not teamId then return 0 end
    return MissionSystem.ArmyBudgets[teamId] or 0
end

if SERVER then
    function MissionSystem.AddBudget(ply, amount)
        local teamId = MissionSystem.GetArmyBudgetKey(ply)
        if not teamId then return 0 end

        amount = tonumber(amount) or 0
        if amount <= 0 then return MissionSystem.GetArmyBudget(teamId) end

        MissionSystem.ArmyBudgets[teamId] = MissionSystem.GetArmyBudget(teamId) + amount
        local total = MissionSystem.ArmyBudgets[teamId]
        
        return total
    end

    function MissionSystem.SpendBudget(ply, amount)
        local teamId = MissionSystem.GetArmyBudgetKey(ply)
        if not teamId then return false, 0 end

        amount = math.floor(tonumber(amount) or 0)
        if amount <= 0 then return true, MissionSystem.GetArmyBudget(teamId) end

        local current = MissionSystem.GetArmyBudget(teamId)
        if current < amount then return false, current end

        MissionSystem.ArmyBudgets[teamId] = current - amount
        return true, MissionSystem.ArmyBudgets[teamId]
    end
end