include("shared.lua")

local fadeAlpha = 0

function ENT:Draw()
    self:DrawModel()

    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local distSqr = self:GetPos():DistToSqr(ply:GetPos())
    
    -- Плавное появление (радиус 300 юнитов)
    local targetAlpha = distSqr < (300 * 300) and 255 or 0
    fadeAlpha = Lerp(FrameTime() * 8, fadeAlpha, targetAlpha)

    if fadeAlpha > 1 then
        -- Текст всегда смотрит на игрока
        local ang = EyeAngles()
        ang:RotateAroundAxis(ang:Forward(), 90)
        ang:RotateAroundAxis(ang:Right(), 90)
        
        -- Анимация левитации (вверх-вниз)
        local floatOffset = math.sin(CurTime() * 2) * 3
        local pos = self:GetPos() + Vector(0, 0, 80 + floatOffset)

        cam.Start3D2D(pos, ang, 0.06)
            surface.SetAlphaMultiplier(fadeAlpha / 255)
            
            -- Темная подложка
            draw.RoundedBox(8, -150, -40, 300, 90, Color(0, 0, 0, 200))
            
            -- Текст
            draw.SimpleText("ARMY OFFICER", "DermaLarge", 0, -15, Color(255, 210, 50), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Press [E] to receive a mission", "DermaDefaultBold", 0, 25, Color(200, 220, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            
            surface.SetAlphaMultiplier(1)
        cam.End3D2D()
    end
end