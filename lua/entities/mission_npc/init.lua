AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:Initialize()
    self:SetModel("models/Humans/Group01/Male_04.mdl")
    self:SetHullType(HULL_HUMAN)
    self:SetHullSizeNormal()
    self:SetNPCState(NPC_STATE_SCRIPT)
    self:SetSolid(SOLID_BBOX)
    self:CapabilitiesAdd(bit.bor(CAP_ANIMATEDFACE, CAP_TURN_HEAD))
    self:SetUseType(SIMPLE_USE)
    self:DropToFloor()
end

function ENT:AcceptInput(name, activator, caller)
    if name == "Use" and IsValid(activator) and activator:IsPlayer() then
        if MissionSystem and MissionSystem.IsArmyPlayer and not MissionSystem.IsArmyPlayer(activator) then
            activator:ChatPrint("[Mission] Army missions are only available to army teams.")
            return true
        end

        net.Start("MissionSystem_OpenMenu")
        net.Send(activator)
        return true
    end
end

function ENT:Think()
    local closestDist = 400 * 400 -- Радиус реакции (400 юнитов)
    local closestPly = nil

    -- Ищем ближайшего игрока
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or not ply:Alive() then continue end
        local dist = self:GetPos():DistToSqr(ply:GetPos())
        if dist < closestDist then
            closestDist = dist
            closestPly = ply
        end
    end

    -- Если игрок рядом, плавно поворачиваемся к нему
    if IsValid(closestPly) then
        local targetPos = closestPly:EyePos()
        local dir = (targetPos - self:GetPos()):GetNormalized()
        local targetAngles = dir:Angle()
        
        targetAngles.p = 0 -- Запрещаем наклоняться вперед/назад
        targetAngles.r = 0
        
        local currentAngles = self:GetAngles()
        local newAngles = LerpAngle(0.1, currentAngles, targetAngles)
        
        self:SetAngles(newAngles)
    end

    self:NextThink(CurTime() + 0.1)
    return true
end