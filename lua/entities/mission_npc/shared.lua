ENT.Type = "ai"
ENT.Base = "base_ai"
ENT.PrintName = "Mission NPC"
ENT.Author = "Zengy"
ENT.Category = "Mission"
ENT.Spawnable = true
ENT.AdminOnly = false
ENT.AutomaticFrameAdvance = true

function ENT:SetupDataTables()
    self:NetworkVar("Bool", 0, "IsBusy")
end
