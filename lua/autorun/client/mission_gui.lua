if not CLIENT then return end

local function FormatDuration(seconds)
    local mins = math.floor(seconds / 60)
    local secs = math.floor(seconds % 60)
    return string.format("%02d:%02d", mins, secs)
end

-- Кастомная функция для красивых кнопок
local function StyleButton(btn, color)
    btn:SetText("")
    btn.Paint = function(self, w, h)
        local alpha = self:IsHovered() and 255 or 200
        if self:GetDisabled() then alpha = 100 end
        
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(color, alpha))
        draw.SimpleText(self.TextValue or "Button", "DermaDefaultBold", w/2, h/2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

local function OpenMissionMenu(missions, state, supplies, isArmy, budget, budgetName)
    local frame = vgui.Create("DFrame")
    frame:SetSize(600, 500)
    frame:SetTitle("")
    frame:Center()
    frame:MakePopup()
    frame.startTime = SysTime()

    frame.Paint = function(self, w, h)
        Derma_DrawBackgroundBlur(self, self.startTime)
        draw.RoundedBox(8, 0, 0, w, h, Color(25, 25, 30, 245))
        draw.RoundedBoxEx(8, 0, 0, w, 40, Color(40, 45, 55, 255), true, true, false, false)
        draw.SimpleText("COMMAND CENTER", "DermaLarge", 15, 20, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        
        -- Бюджет в правом верхнем углу
        local budgetText = (budgetName or "Army") .. " Treasury: $" .. tostring(budget or 0)
        draw.SimpleText(budgetText, "DermaDefaultBold", w - 40, 20, Color(100, 255, 100), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local closeBtn = vgui.Create("DButton", frame)
    closeBtn:SetPos(frame:GetWide() - 35, 10)
    closeBtn:SetSize(20, 20)
    closeBtn:SetText("")
    closeBtn.Paint = function(self, w, h)
        draw.SimpleText("X", "DermaDefaultBold", w/2, h/2, self:IsHovered() and Color(255,100,100) or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    closeBtn.DoClick = function() frame:Close() end

    local list = vgui.Create("DScrollPanel", frame)
    list:Dock(FILL)
    list:DockMargin(10, 45, 10, 10)

    -- Стилизация скроллбара
    local sbar = list:GetVBar()
    sbar:SetWide(6)
    sbar:SetHideButtons(true)
    sbar.Paint = function() end
    sbar.btnGrip.Paint = function(self, w, h) draw.RoundedBox(3, 0, 0, w, h, Color(100, 100, 100, 150)) end

    if not isArmy then
        local warning = vgui.Create("DLabel", list)
        warning:Dock(TOP)
        warning:DockMargin(0, 0, 0, 10)
        warning:SetTall(30)
        warning:SetFont("DermaDefaultBold")
        warning:SetText("  Warning: Only army teams can accept missions.")
        warning:SetTextColor(Color(255, 100, 100))
        warning.Paint = function(self, w, h) draw.RoundedBox(4, 0, 0, w, h, Color(255, 50, 50, 20)) end
    end

    -- МИССИИ
    local missionHeader = vgui.Create("DLabel", list)
    missionHeader:Dock(TOP)
    missionHeader:DockMargin(5, 5, 0, 5)
    missionHeader:SetFont("DermaLarge")
    missionHeader:SetText("Available Missions")
    missionHeader:SetTextColor(Color(180, 220, 255))
    missionHeader:SizeToContents()

    for _, mission in ipairs(missions) do
        local panel = vgui.Create("DPanel", list)
        panel:Dock(TOP)
        panel:DockMargin(0, 0, 0, 10)
        panel:SetTall(90)

        panel.Paint = function(self, w, h)
            draw.RoundedBox(6, 0, 0, w, h, Color(40, 45, 50, 255))
            draw.SimpleText(mission.title, "DermaLarge", 15, 10, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText(mission.description, "DermaDefault", 15, 35, Color(180, 180, 180), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText("Reward: $" .. mission.reward, "DermaDefaultBold", 15, 65, Color(120, 220, 120), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText("Duration: " .. FormatDuration(mission.duration), "DermaDefault", 120, 65, Color(170, 170, 230), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end

        local action = vgui.Create("DButton", panel)
        action:SetSize(120, 36)
        action:SetPos(430, 27)
        
        local hasActiveMission = state and state.id ~= nil
        local isThisMissionActive = hasActiveMission and state.id == mission.id

        if not isArmy then
            action:SetEnabled(false)
            action.TextValue = "Locked"
            StyleButton(action, Color(100, 100, 100))
        elseif isThisMissionActive then
            if state.canComplete then
                action.TextValue = "Turn In"
                StyleButton(action, Color(50, 200, 50))
            else
                action.TextValue = "Active"
                action:SetEnabled(false)
                StyleButton(action, Color(200, 150, 50))
            end
        elseif hasActiveMission then
            action:SetEnabled(false)
            action.TextValue = "Busy"
            StyleButton(action, Color(100, 100, 100))
        else
            action.TextValue = "Accept Mission"
            StyleButton(action, Color(50, 150, 255))
        end

        action.DoClick = function()
            if isThisMissionActive and state.canComplete then
                net.Start("MissionSystem_CompleteMission")
                net.WriteString(mission.id)
                net.SendToServer()
                frame:Close()
                return
            end
            if hasActiveMission or not isArmy then return end

            net.Start("MissionSystem_AcceptMission")
            net.WriteString(mission.id)
            net.SendToServer()
            frame:Close()
        end

        if isThisMissionActive and not state.canComplete then
            local timerLabel = vgui.Create("DLabel", panel)
            timerLabel:SetPos(430, 70)
            timerLabel:SetSize(120, 20)
            timerLabel:SetFont("DermaDefaultBold")
            timerLabel:SetText("Time Left: " .. FormatDuration(state.remaining))
            timerLabel:SetTextColor(Color(255, 210, 120))
            timerLabel:SetContentAlignment(5)
        end
    end

    -- СНАБЖЕНИЕ
    local supplyHeader = vgui.Create("DLabel", list)
    supplyHeader:Dock(TOP)
    supplyHeader:DockMargin(5, 15, 0, 5)
    supplyHeader:SetFont("DermaLarge")
    supplyHeader:SetText("Army Supplies")
    supplyHeader:SetTextColor(Color(180, 255, 180))
    supplyHeader:SizeToContents()

    for _, supply in ipairs(supplies) do
        local panel = vgui.Create("DPanel", list)
        panel:Dock(TOP)
        panel:DockMargin(0, 0, 0, 10)
        panel:SetTall(80)

        panel.Paint = function(self, w, h)
            draw.RoundedBox(6, 0, 0, w, h, Color(35, 50, 40, 255))
            draw.SimpleText(supply.title, "DermaLarge", 15, 10, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText(supply.description, "DermaDefault", 15, 35, Color(180, 220, 180), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText("Cost: $" .. supply.cost, "DermaDefaultBold", 15, 55, Color(120, 255, 120), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end

        local buy = vgui.Create("DButton", panel)
        buy:SetSize(120, 36)
        buy:SetPos(430, 22)

        local canBuy = isArmy and (budget or 0) >= (supply.cost or 0)
        if not isArmy then
            buy:SetEnabled(false)
            buy.TextValue = "Locked"
            StyleButton(buy, Color(100, 100, 100))
        elseif not canBuy then
            buy:SetEnabled(false)
            buy.TextValue = "No Funds"
            StyleButton(buy, Color(200, 50, 50))
        else
            buy.TextValue = "Requisition"
            StyleButton(buy, Color(50, 200, 100))
        end

        buy.DoClick = function()
            if not canBuy then return end
            net.Start("MissionSystem_BuySupply")
            net.WriteString(supply.id)
            net.SendToServer()
            frame:Close()
        end
    end
end

net.Receive("MissionSystem_OpenMenu", function()
    net.Start("MissionSystem_RequestMissions")
    net.SendToServer()
end)

net.Receive("MissionSystem_MissionList", function()
    local isArmy = net.ReadBool()
    local budget = net.ReadUInt(32)
    local budgetName = net.ReadString()
    local count = net.ReadUInt(8)
    local missions = {}

    for i = 1, count do
        missions[i] = {
            id = net.ReadString(),
            title = net.ReadString(),
            description = net.ReadString(),
            reward = net.ReadUInt(16),
            duration = net.ReadUInt(16),
        }
    end

    local hasState = net.ReadBool()
    local state
    if hasState then
        state = {
            id = net.ReadString(),
            remaining = net.ReadUInt(16),
            canComplete = net.ReadBool(),
        }
    end

    local supplyCount = net.ReadUInt(8)
    local supplies = {}
    for i = 1, supplyCount do
        supplies[i] = {
            id = net.ReadString(),
            title = net.ReadString(),
            description = net.ReadString(),
            cost = net.ReadUInt(32),
            kind = net.ReadString(),
        }
    end

    OpenMissionMenu(missions, state, supplies, isArmy, budget, budgetName)
end)

net.Receive("MissionSystem_MissionComplete", function()
    surface.PlaySound("buttons/button14.wav")
end)