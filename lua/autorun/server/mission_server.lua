if not SERVER then return end

AddCSLuaFile("autorun/mission_config.lua")
include("autorun/mission_config.lua")

util.AddNetworkString("MissionSystem_OpenMenu")
util.AddNetworkString("MissionSystem_RequestMissions")
util.AddNetworkString("MissionSystem_MissionList")
util.AddNetworkString("MissionSystem_AcceptMission")
util.AddNetworkString("MissionSystem_CompleteMission")
util.AddNetworkString("MissionSystem_MissionComplete")
util.AddNetworkString("MissionSystem_BuySupply")

MissionSystem.PlayerMissions = MissionSystem.PlayerMissions or {}

local function GetMissionState(ply)
    local active = MissionSystem.PlayerMissions[ply]
    if not active then return nil end

    local mission = MissionSystem.FindMission(active.id)
    if not mission then
        MissionSystem.PlayerMissions[ply] = nil
        return nil
    end

    local duration = math.max(tonumber(mission.duration) or 0, 0)
    local elapsed = math.max(CurTime() - active.startedAt, 0)
    local remaining = math.max(math.ceil(duration - elapsed), 0)

    return {
        id = active.id,
        startedAt = active.startedAt,
        remaining = remaining,
        canComplete = remaining <= 0,
    }
end

local function SendMissionList(ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end

    local isArmy = MissionSystem.IsArmyPlayer(ply)
    local state = GetMissionState(ply)
    local budgetTeamId = MissionSystem.GetArmyBudgetKey(ply)
    local budget = budgetTeamId and MissionSystem.GetArmyBudget(budgetTeamId) or 0
    local budgetName = budgetTeamId and MissionSystem.GetArmyBudgetName(budgetTeamId) or "Army"

    net.Start("MissionSystem_MissionList")
    net.WriteBool(isArmy)
    net.WriteUInt(math.max(0, budget), 32)
    net.WriteString(budgetName)
    net.WriteUInt(#MissionSystem.Missions, 8)

    for _, mission in ipairs(MissionSystem.Missions) do
        net.WriteString(mission.id)
        net.WriteString(mission.title)
        net.WriteString(mission.description)
        net.WriteUInt(mission.reward, 16)
        net.WriteUInt(math.max(tonumber(mission.duration) or 0, 0), 16)
    end

    net.WriteBool(state ~= nil)
    if state then
        net.WriteString(state.id)
        net.WriteUInt(state.remaining, 16)
        net.WriteBool(state.canComplete)
    end

    net.WriteUInt(#MissionSystem.Supplies, 8)
    for _, supply in ipairs(MissionSystem.Supplies) do
        net.WriteString(supply.id)
        net.WriteString(supply.title)
        net.WriteString(supply.description or "")
        net.WriteUInt(math.max(tonumber(supply.cost) or 0, 0), 32)
        net.WriteString(supply.kind or "unknown")
    end

    net.Send(ply)
end

local function GrantSupply(ply, supply)
    local kind = supply.kind
    if kind == "armor" then
        local maxArmor = math.max(tonumber(MissionSystem.MaxArmor) or 100, 0)
        local currentArmor = ply:Armor()
        local add = math.max(tonumber(supply.amount) or 0, 0)
        local newArmor = math.Clamp(currentArmor + add, 0, maxArmor)
        ply:SetArmor(newArmor)
        return true
    end

    if kind == "health" then
        local add = math.max(tonumber(supply.amount) or 0, 0)
        local maxHealth = ply:GetMaxHealth()
        local newHealth = math.Clamp(ply:Health() + add, 1, math.max(maxHealth, 1))
        ply:SetHealth(newHealth)
        return true
    end

    if kind == "weapon" then
        local class = tostring(supply.class or "")
        if class == "" then return false end

        ply:Give(class)

        local ammo = math.max(tonumber(supply.ammo) or 0, 0)
        local ammoType = tostring(supply.ammoType or "")
        if ammo > 0 and ammoType ~= "" then
            ply:GiveAmmo(ammo, ammoType, true)
        end

        return true
    end

    return false
end

net.Receive("MissionSystem_RequestMissions", function(len, ply)
    SendMissionList(ply)
end)

net.Receive("MissionSystem_AcceptMission", function(len, ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    if not MissionSystem.IsArmyPlayer(ply) or not MissionSystem.RequireArmyTeam then
        ply:ChatPrint("[Mission] Available only for army teams.")
        return
    end

    if MissionSystem.PlayerMissions[ply] then
        ply:ChatPrint("[Mission] Finish your active mission first.")
        SendMissionList(ply)
        return
    end

    local missionId = net.ReadString()
    local mission = MissionSystem.FindMission(missionId)
    if not mission then return end

    MissionSystem.PlayerMissions[ply] = {
        id = mission.id,
        startedAt = CurTime(),
    }

    ply:ChatPrint("[Mission] Accepted mission: " .. mission.title)
    SendMissionList(ply)
end)

net.Receive("MissionSystem_CompleteMission", function(len, ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    if not MissionSystem.IsArmyPlayer(ply) then return end

    local missionId = net.ReadString()
    local mission = MissionSystem.FindMission(missionId)
    if not mission then return end

    local active = GetMissionState(ply)
    if not active or active.id ~= mission.id then
        ply:ChatPrint("[Mission] This mission is not your active mission.")
        SendMissionList(ply)
        return
    end

    if not active.canComplete then
        ply:ChatPrint("[Mission] Mission is not ready to turn in yet.")
        SendMissionList(ply)
        return
    end

    MissionSystem.PlayerMissions[ply] = nil

    local totalBudget = MissionSystem.AddBudget(ply, mission.reward)
    ply:ChatPrint("[Mission] Mission complete: " .. mission.title .. " | Reward: $" .. mission.reward)
    ply:ChatPrint("[Mission] Army treasury: $" .. totalBudget)

    net.Start("MissionSystem_MissionComplete")
    net.WriteString(mission.id)
    net.WriteUInt(mission.reward, 16)
    net.Send(ply)

    SendMissionList(ply)
end)

hook.Add("PlayerDisconnected", "MissionSystem_CleanupPlayerMission", function(ply)
    MissionSystem.PlayerMissions[ply] = nil
end)

net.Receive("MissionSystem_BuySupply", function(len, ply)
    if not IsValid(ply) or not ply:IsPlayer() then return end
    if not MissionSystem.IsArmyPlayer(ply) then return end

    local supplyId = net.ReadString()
    local supply = MissionSystem.FindSupply(supplyId)
    if not supply then return end

    local cost = math.max(math.floor(tonumber(supply.cost) or 0), 0)
    local spent, budgetAfter = MissionSystem.SpendBudget(ply, cost)
    if not spent then
        ply:ChatPrint("[Mission] Not enough army budget for " .. supply.title .. ".")
        SendMissionList(ply)
        return
    end

    local granted = GrantSupply(ply, supply)
    if not granted then
        MissionSystem.AddBudget(ply, cost)
        ply:ChatPrint("[Mission] Supply failed to apply. Budget was refunded.")
        SendMissionList(ply)
        return
    end

    ply:ChatPrint("[Mission] Purchased: " .. supply.title .. " (-$" .. cost .. ")")
    ply:ChatPrint("[Mission] Army treasury: $" .. budgetAfter)
    SendMissionList(ply)
end)

-- ДОБАВЛЕН КОД ДЛЯ DEBUG СПАВНА NPC
hook.Add("PlayerSay", "MissionSystem_DebugSpawn", function(ply, text)
    if text == "!debugnpc" then
        if not ply:IsSuperAdmin() then 
            ply:ChatPrint("[Mission] Доступно только администраторам.")
            return ""
        end
        
        local tr = ply:GetEyeTrace()
        if not tr.Hit then return "" end
        
        local npc = ents.Create("mission_npc")
        if not IsValid(npc) then return "" end
        
        npc:SetPos(tr.HitPos + Vector(0, 0, 10))
        -- Поворачиваем лицом к создателю
        local ang = (ply:GetPos() - tr.HitPos):Angle()
        ang.p = 0
        ang.r = 0
        npc:SetAngles(ang)
        npc:Spawn()
        
        ply:ChatPrint("[Mission] [DEBUG] NPC заспавнен!")
        return ""
    end
end)