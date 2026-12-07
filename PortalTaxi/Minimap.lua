local _, PT = ...

function PT:PositionMinimapButton()
    local b = self.minimapButton
    if not b then return end
    local s = self.db.minimap
    local x, y = s.x, s.y
    local div = math.sqrt(x * x + y * y)
    if GetMinimapShape and GetMinimapShape() == "SQUARE" then
        div = math.max(math.abs(x), math.abs(y))
    end
    b:ClearAllPoints()
    b:SetPoint("CENTER", Minimap, "CENTER", x / div * (Minimap:GetWidth() / 2 + 5), y / div * (Minimap:GetHeight() / 2 + 5))
end

function PT:InitMinimap()
    if not self.db or not Minimap then return end
    if not self.minimapButton then
        local s = type(self.db.minimap) == "table" and self.db.minimap or {}
        local function valid(n) return type(n) == "number" and n == n and math.abs(n) <= 1 end
        if not valid(s.x) or not valid(s.y) or (s.x * s.x + s.y * s.y) < 0.01 then
            s.x, s.y = -0.78, 0.62
        end
        self.db.minimap = s

        local b = CreateFrame("Button", "PortalTaxiMinimapButton", Minimap)
        self.minimapButton = b
        b:SetSize(32, 32)
        b:SetFrameStrata("MEDIUM")
        b:SetFrameLevel(Minimap:GetFrameLevel() + 8)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:RegisterForDrag("LeftButton")
        b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(20, 20)
        b.icon:SetPoint("CENTER", 0, 1)
        b.icon:SetTexture("Interface\\AddOns\\PortalTaxi\\Media\\logo")
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

        b.border = b:CreateTexture(nil, "OVERLAY")
        b.border:SetSize(54, 54)
        b.border:SetPoint("TOPLEFT", 0, 0)
        b.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

        b:SetScript("OnClick", function(self, which)
            if self.dragging or (self.ignoreClickUntil and GetTime() < self.ignoreClickUntil) then return end
            if which == "RightButton" then
                PT.db.ui.activeTab = (PT.db.ui.activeTab == "MAGE") and "CUSTOMER" or "MAGE"
                if PT.ui then PT.ui:Show() end
                if PT.RefreshUI then PT:RefreshUI() end
            else
                PT:Toggle()
            end
        end)

        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText("PortalTaxi")
            GameTooltip:AddLine("Linksklick: Fenster oeffnen/schliessen", 0.9, 0.9, 1)
            GameTooltip:AddLine("Rechtsklick: Zwischen Kunde / Magier-Board wechseln", 0.9, 0.9, 1)
            GameTooltip:AddLine("Offene Bounties: " .. #PT.state.bounties, 0.96, 0.77, 0.42)
            GameTooltip:AddLine("Magier im Dienst: " .. #(PT.state.mages or {}), 0.45, 0.86, 0.67)
            if PT:IsMage() and PT.db and PT.db.mage then
                GameTooltip:AddLine("Dein Dienst-Status: " .. (PT.db.mage.onDuty and "IM DIENST ✓" or "Offline"), 0.85, 0.85, 0.95)
            end
            GameTooltip:AddLine("Ziehen: Button um die Minimap bewegen", 0.7, 0.7, 0.8)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)

        local function stopDrag(self)
            if self.dragging then self.ignoreClickUntil = GetTime() + 0.15 end
            self.dragging = nil
            self:SetScript("OnUpdate", nil)
        end
        b:SetScript("OnDragStart", function(self)
            self.dragging = true
            GameTooltip:Hide()
            self:SetScript("OnUpdate", function()
                local cx, cy = Minimap:GetCenter()
                if not cx or not cy then return end
                local px, py = GetCursorPosition()
                local scale = Minimap:GetEffectiveScale()
                local dx, dy = px / scale - cx, py / scale - cy
                local len = math.sqrt(dx * dx + dy * dy)
                if len > 0 then
                    s.x, s.y = dx / len, dy / len
                    PT:PositionMinimapButton()
                end
            end)
        end)
        b:SetScript("OnDragStop", stopDrag)
        b:SetScript("OnHide", stopDrag)
    end
    self:PositionMinimapButton()
    self.minimapButton:SetShown(not self.db.minimap.hide)
end

function PT:ToggleMinimap()
    self:InitMinimap()
    if not self.minimapButton then return end
    self.db.minimap.hide = not self.db.minimap.hide
    self.minimapButton:SetShown(not self.db.minimap.hide)
    self:Print(self.db.minimap.hide and "Minimap-Button ausgeblendet (/pt minimap zum Einblenden)." or "Minimap-Button eingeblendet.")
end
