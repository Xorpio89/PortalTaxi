local _, PT = ...
local L = PT.Logic

local C = {
    bg      = { 0.035, 0.04, 0.065, 0.99 },
    panel   = { 0.075, 0.085, 0.12, 1 },
    panelHi = { 0.115, 0.125, 0.185, 1 },
    edge    = { 0.20, 0.23, 0.31, 1 },
    text    = { 0.93, 0.94, 0.98 },
    muted   = { 0.61, 0.67, 0.77 },
    accent  = { 0.68, 0.57, 1.0 },
    gold    = { 0.96, 0.77, 0.42 },
    green   = { 0.45, 0.86, 0.67 },
    red     = { 1.0, 0.40, 0.40 },
}

local I = {
    scroll  = "Interface\\Icons\\INV_Scroll_03",
    rune    = "Interface\\Icons\\INV_Misc_Rune_08",
    rest    = "Interface\\Icons\\Spell_Nature_Sleep",
    coin    = "Interface\\Icons\\INV_Misc_Coin_02",
    chat    = "Interface\\Icons\\UI_Chat",
    whisper = "Interface\\Icons\\INV_Letter_15",
    party   = "Interface\\Icons\\INV_Misc_GroupLooking",
    portal  = "Interface\\Icons\\Spell_Arcane_PortalStormWind",
    logo    = "Interface\\AddOns\\PortalTaxi\\Media\\logo",
    Alliance = "Interface\\Icons\\INV_BannerPVP_02",
    Horde    = "Interface\\Icons\\INV_BannerPVP_01",
}

local function backdrop(frame, bgColor, edgeColor)
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    frame:SetBackdropColor(unpack(bgColor or C.panel))
    frame:SetBackdropBorderColor(unpack(edgeColor or C.edge))
end

local function makeIcon(parent, texture, x, y, size)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetPoint("TOPLEFT", x, -y)
    t:SetSize(size, size)
    t:SetTexture(texture)
    t:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    return t
end

local function makeLabel(parent, text, x, y, width, font, color, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
    fs:SetPoint("TOPLEFT", x, -y)
    fs:SetWidth(width)
    fs:SetJustifyH(justify or "LEFT")
    fs:SetTextColor(unpack(color or C.text))
    fs:SetText(text or "")
    return fs
end

local function styleButton(b, text, texture, primary)
    b.primary = primary
    backdrop(b, primary and { 0.28, 0.20, 0.48, 1 } or C.panel, primary and C.accent or C.edge)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.text:SetText(text or "")
    b.text:SetTextColor(unpack(C.text))
    if texture then
        b.icon = makeIcon(b, texture, 8, math.floor((b:GetHeight() - 16) / 2), 16)
        b.text:SetPoint("LEFT", 30, 0)
        b.text:SetWidth(math.max(10, b:GetWidth() - 36))
        b.text:SetJustifyH("CENTER")
    else
        b.text:SetPoint("CENTER")
        b.text:SetWidth(math.max(10, b:GetWidth() - 12))
    end
    b:SetScript("OnEnter", function(self)
        if not self:IsEnabled() then return end
        self:SetBackdropBorderColor(unpack(C.accent))
        self:SetBackdropColor(0.22, 0.19, 0.34, 1)
    end)
    b:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(unpack(self.customEdge or (self.activeTab and C.accent or (self.primary and C.accent or C.edge))))
        if self.customBg then
            self:SetBackdropColor(unpack(self.customBg))
        elseif self.activeTab then
            self:SetBackdropColor(0.24, 0.18, 0.42, 1)
        elseif self.primary then
            self:SetBackdropColor(0.28, 0.20, 0.48, 1)
        else
            self:SetBackdropColor(unpack(C.panel))
        end
    end)
    return b
end

local function makeButton(parent, text, x, y, width, height, fn, texture, primary)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetPoint("TOPLEFT", x, -y)
    b:SetSize(width, height or 28)
    styleButton(b, text, texture, primary)
    if fn then b:SetScript("OnClick", fn) end
    return b
end

local function makeSecureButton(parent, globalName, text, x, y, width, height, texture, primary)
    local b = CreateFrame("Button", globalName, parent, "SecureActionButtonTemplate, BackdropTemplate")
    b:SetPoint("TOPLEFT", x, -y)
    b:SetSize(width, height or 34)
    b:RegisterForClicks("AnyUp", "AnyDown")
    styleButton(b, text, texture, primary)
    return b
end

local function makeEdit(parent, x, y, width, height, placeholder, numeric)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    box:SetPoint("TOPLEFT", x, -y)
    box:SetSize(width, height or 28)
    backdrop(box, C.bg)
    box:SetFontObject("GameFontHighlightSmall")
    box:SetTextInsets(8, 8, 5, 5)
    box:SetAutoFocus(false)
    if numeric then box:SetNumeric(true) end
    box:SetMaxLetters(numeric and 6 or 120)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    if placeholder then
        box.placeholder = makeLabel(box, placeholder, 9, 8, width - 18, "GameFontHighlightSmall", C.muted)
        box:SetScript("OnTextChanged", function(self)
            if self.placeholder then self.placeholder:SetShown(self:GetText() == "") end
        end)
    end
    return box
end

local function setEnabledSafe(btn, enabled)
    if not btn then return end
    btn:SetEnabled(not not enabled)
    btn:SetAlpha(enabled and 1 or 0.5)
    if btn.text then
        btn.text:SetTextColor(unpack(enabled and C.text or C.muted))
    end
end

local function formatAge(ts)
    if not ts then return "" end
    local d = math.max(0, math.floor(GetTime() - ts))
    if d < 60 then return d .. "s" end
    return math.floor(d / 60) .. "m " .. (d % 60) .. "s"
end

function PT:BuildUI()
    if self.ui then return end
    local W, H = 940, 620
    local f = CreateFrame("Frame", "PortalTaxiFrame", UIParent, "BackdropTemplate")
    self.ui = f
    f:SetSize(W, H)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetScale(math.min(1, (UIParent:GetWidth() - 24) / W, (UIParent:GetHeight() - 24) / H))
    backdrop(f, C.bg)
    tinsert(UISpecialFrames, "PortalTaxiFrame")

    -- Header
    makeIcon(f, I.logo, 22, 18, 42)
    makeLabel(f, "PORTAL TAXI  v" .. PT.VERSION, 76, 20, 260, "GameFontNormalLarge", C.text)
    makeLabel(f, "Rolle des Schwellenuebergangs  ·  Bounty & Mage-Service", 76, 44, 340, "GameFontHighlightSmall", C.muted)

    -- Tabs im Header
    f.tabCustomer = makeButton(f, "Taxi rufen (Kunde)", 416, 22, 146, 28, function()
        PT.db.ui.activeTab = "CUSTOMER"
        PT:RefreshUI()
    end, I.rest)
    f.tabMage = makeButton(f, "Bounty-Board (0)", 568, 22, 152, 28, function()
        PT.db.ui.activeTab = "MAGE"
        PT:RefreshUI()
    end, I.scroll)
    f.tabStats = makeButton(f, "Historie", 726, 22, 92, 28, function()
        PT.db.ui.activeTab = "STATS"
        PT:RefreshUI()
    end, I.coin)
    makeButton(f, "Close", 844, 22, 74, 28, function() f:Hide() end)

    -- 4 Status Chips
    local function makeChip(x, w, iconTex)
        local c = CreateFrame("Button", nil, f, "BackdropTemplate")
        c:SetPoint("TOPLEFT", x, -74)
        c:SetSize(w, 34)
        backdrop(c, C.panel)
        c.icon = makeIcon(c, iconTex, 8, 7, 20)
        c.label = makeLabel(c, "", 35, 11, w - 42, "GameFontHighlightSmall", C.text)
        c.label:SetMaxLines(1)
        return c
    end
    f.chipRest = makeChip(22, 228, I.rest)
    f.chipBags = makeChip(258, 200, I.scroll)
    f.chipChan = makeChip(466, 214, I.chat)
    f.chipStats = makeChip(688, 230, I.coin)

    f.chipChan:SetScript("OnClick", function()
        PT:JoinTaxiChannel()
        PT:Notify("Trete Channel #" .. PT.CHANNEL_NAME .. " bei...")
    end)
    f.chipChan:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Cross-Layer Channel #" .. PT.CHANNEL_NAME)
        GameTooltip:AddLine("Klicken zum Beitreten, falls noch nicht aktiv.", 0.85, 0.85, 0.95, true)
        GameTooltip:Show()
    end)
    f.chipChan:SetScript("OnLeave", function() GameTooltip:Hide() end)

    f.chipStats:SetScript("OnEnter", function(self)
        local sc, ru, tot, live = PT:GetMaterialCosts()
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Materialkosten pro Fahrt")
        GameTooltip:AddLine("Rolle des Schwellenuebergangs: " .. L.FormatMoney(sc), 0.9, 0.9, 1)
        GameTooltip:AddLine("Rune der Portale: " .. L.FormatMoney(ru), 0.9, 0.9, 1)
        GameTooltip:AddLine("Gesamt: " .. L.FormatMoney(tot) .. (live and " (Auctionator)" or " (Richtwert)"), 0.96, 0.77, 0.42)
        GameTooltip:Show()
    end)
    f.chipStats:SetScript("OnLeave", function() GameTooltip:Hide() end)

    ---------------------------------------------------------------------------
    -- TAB 1: KUNDE ("Taxi rufen")
    ---------------------------------------------------------------------------
    local pCust = CreateFrame("Frame", nil, f)
    pCust:SetPoint("TOPLEFT", 22, -124)
    pCust:SetSize(896, 446)
    f.pCust = pCust

    -- Linke Spalte: Standort & Zielstadt
    makeLabel(pCust, "1   DEIN AKTUELLER STANDORT", 0, 0, 434, "GameFontNormal", C.accent)
    local locBox = CreateFrame("Frame", nil, pCust, "BackdropTemplate")
    locBox:SetPoint("TOPLEFT", 0, -24)
    locBox:SetSize(434, 88)
    backdrop(locBox, C.panel)
    f.custLocText = makeLabel(locBox, "", 12, 12, 300, "GameFontNormal", C.text)
    f.custRestNote = makeLabel(locBox, "", 12, 34, 410, "GameFontHighlightSmall", C.green)
    f.custLocCustom = makeEdit(locBox, 12, 54, 300, 24, "Optionaler Orts-Hinweis (z. B. Everlook Gasthaus)...")
    f.custLocCustom:SetScript("OnTextChanged", function(self)
        if self.placeholder then self.placeholder:SetShown(self:GetText() == "") end
        PT:RefreshPreview()
    end)
    makeButton(locBox, "Aktualisieren", 320, 54, 102, 24, function()
        f.custLocCustom:SetText("")
        PT:RefreshUI()
    end)

    makeLabel(pCust, "2   ZIELSTADT WAEHLEN", 0, 128, 434, "GameFontNormal", C.accent)
    f.destCards = {}
    local destContainer = CreateFrame("Frame", nil, pCust)
    destContainer:SetPoint("TOPLEFT", 0, -152)
    destContainer:SetSize(434, 290)
    f.destContainer = destContainer

    -- Rechte Spalte: Bounty, Absenden & Aktive Magier im Dienst
    makeLabel(pCust, "3   BOUNTY (FESTPREIS) FESTLEGEN", 460, 0, 436, "GameFontNormal", C.accent)
    local priceBox = CreateFrame("Frame", nil, pCust, "BackdropTemplate")
    priceBox:SetPoint("TOPLEFT", 460, -24)
    priceBox:SetSize(436, 128)
    backdrop(priceBox, C.panel)

    makeLabel(priceBox, "Schnellwahl (inkl. Trinkgeld fuer Rolle + Rune):", 14, 10, 408, "GameFontHighlightSmall", C.muted)
    local presets = {
        { label = "50s",    copper = 5000 },
        { label = "1g",     copper = 10000 },
        { label = "1g 50s", copper = 15000 },
        { label = "2g",     copper = 20000 },
        { label = "3g",     copper = 30000 },
        { label = "5g",     copper = 50000 },
    }
    f.presetBtns = {}
    for idx, pr in ipairs(presets) do
        local bx = 14 + (idx - 1) * 69
        local pb = makeButton(priceBox, pr.label, bx, 30, 63, 26, function()
            PT.db.customer.bountyCopper = pr.copper
            PT:SyncBountyInputs()
            PT:RefreshUI()
        end)
        pb.copperVal = pr.copper
        f.presetBtns[#f.presetBtns + 1] = pb
    end

    makeLabel(priceBox, "Eigener Betrag:", 14, 68, 110, "GameFontHighlightSmall", C.text)
    f.goldEdit = makeEdit(priceBox, 124, 64, 64, 24, "0", true)
    makeLabel(priceBox, "Gold", 194, 68, 40, "GameFontHighlightSmall", C.gold)
    f.silverEdit = makeEdit(priceBox, 240, 64, 64, 24, "0", true)
    makeLabel(priceBox, "Silber", 310, 68, 50, "GameFontHighlightSmall", C.muted)
    makeButton(priceBox, "Setzen", 364, 64, 58, 24, function()
        local g = tonumber(f.goldEdit:GetText()) or 0
        local s = tonumber(f.silverEdit:GetText()) or 0
        local tot = g * 10000 + s * 100
        if tot > 0 then
            PT.db.customer.bountyCopper = tot
            PT:RefreshUI()
        end
    end)

    f.custMarginHint = makeLabel(priceBox, "", 14, 98, 408, "GameFontNormalSmall", C.muted)

    makeLabel(pCust, "4   TAXI RUFEN", 460, 164, 436, "GameFontNormal", C.accent)
    local postBox = CreateFrame("Frame", nil, pCust, "BackdropTemplate")
    postBox:SetPoint("TOPLEFT", 460, -188)
    postBox:SetSize(436, 142)
    backdrop(postBox, C.panel)

    makeLabel(postBox, "Nachrichten-Vorschau (im Chat mit Enter bestaetigen):", 14, 8, 408, "GameFontHighlightSmall", C.muted)
    local prevBg = CreateFrame("Frame", nil, postBox, "BackdropTemplate")
    prevBg:SetPoint("TOPLEFT", 14, -26)
    prevBg:SetSize(408, 40)
    backdrop(prevBg, C.bg)
    f.custPreview = makeLabel(prevBg, "", 8, 6, 392, "GameFontHighlightSmall", C.gold)
    f.custPreview:SetHeight(30)
    f.custPreview:SetJustifyV("TOP")

    f.btnPostTaxi = makeButton(postBox, "In #PortalTaxi posten (Enter)", 14, 72, 214, 30, function()
        PT:PostCustomerOrder(false)
    end, I.chat, true)
    f.btnPostTrade = makeButton(postBox, "In /2 Handelschat posten", 236, 72, 186, 30, function()
        PT:PostCustomerOrder(true)
    end, I.whisper)

    f.custOrderStatus = makeLabel(postBox, "", 14, 108, 408, "GameFontHighlightSmall", C.text)
    f.custOrderStatus:SetHeight(30)
    f.custOrderStatus:SetJustifyV("TOP")

    -- Aktive Magier im Dienst (Live-Roster)
    f.custMageHeader = makeLabel(pCust, "5   MAGIER IM DIENST (0)", 460, 342, 360, "GameFontNormal", C.accent)
    f.mageOffset = 0
    f.magePrev = makeButton(pCust, "<", 844, 338, 24, 20, function()
        f.mageOffset = math.max(0, f.mageOffset - 2)
        PT:RefreshUI()
    end)
    f.mageNext = makeButton(pCust, ">", 872, 338, 24, 20, function()
        f.mageOffset = f.mageOffset + 2
        PT:RefreshUI()
    end)

    local mageRosterBox = CreateFrame("Frame", nil, pCust, "BackdropTemplate")
    mageRosterBox:SetPoint("TOPLEFT", 460, -364)
    mageRosterBox:SetSize(436, 78)
    backdrop(mageRosterBox, C.bg)
    f.mageEmpty = makeLabel(mageRosterBox,
        "Noch kein Magier im Dienst gemeldet.\nPoste dein Bounty — Magier sehen es live in #PortalTaxi & /2!",
        14, 20, 408, "GameFontHighlightSmall", C.muted, "CENTER")
    f.mageEmpty:SetHeight(42)

    f.mageRows = {}
    for i = 1, 2 do
        local mr = CreateFrame("Button", nil, mageRosterBox)
        mr:SetPoint("TOPLEFT", 1, -1 - (i - 1) * 38)
        mr:SetSize(434, 38)
        mr.fill = mr:CreateTexture(nil, "BACKGROUND")
        mr.fill:SetAllPoints()
        mr.icon = makeIcon(mr, I.portal, 8, 7, 24)
        mr.title = makeLabel(mr, "", 38, 5, 286, "GameFontHighlightSmall", C.text)
        mr.detail = makeLabel(mr, "", 38, 21, 286, "GameFontNormalSmall", C.muted)
        mr.title:SetMaxLines(1)
        mr.detail:SetMaxLines(1)
        mr.reqBtn = makeButton(mr, "Anfragen", 336, 7, 88, 24, function()
            if mr.mage then PT:RequestMageTaxi(mr.mage) end
        end, I.whisper, true)
        mr:SetScript("OnEnter", function(self)
            if not self.mage then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(self.mage.sender .. (self.mage.isSelf and " (Du)" or ""))
            GameTooltip:AddLine("Standort: " .. (self.mage.location or "?"), 0.9, 0.9, 1)
            local minStr = (self.mage.minCopper and self.mage.minCopper > 0) and L.FormatMoney(self.mage.minCopper) or "VB"
            GameTooltip:AddLine("Ab-Preis: " .. minStr, 0.96, 0.77, 0.42)
            if self.mage.scrolls ~= nil then
                GameTooltip:AddLine(string.format("Vorrat: %dx Rollen | %dx Runen", self.mage.scrolls or 0, self.mage.runes or 0), 0.45, 0.86, 0.67)
            end
            GameTooltip:AddLine("Klicke 'Anfragen' fuer direkte Whisper-Bestellung.", 0.7, 0.75, 0.85)
            GameTooltip:Show()
        end)
        mr:SetScript("OnLeave", function() GameTooltip:Hide() end)
        f.mageRows[i] = mr
    end

    ---------------------------------------------------------------------------
    -- TAB 2: MAGIER ("Bounty-Board")
    ---------------------------------------------------------------------------
    local pMage = CreateFrame("Frame", nil, f)
    pMage:SetPoint("TOPLEFT", 22, -124)
    pMage:SetSize(896, 446)
    f.pMage = pMage

    makeLabel(pMage, "OFFENE BOUNTIES", 0, 0, 150, "GameFontNormal", C.accent)
    f.btnSortMode = makeButton(pMage, "Sort: Neueste", 156, -4, 120, 22, function() PT:CycleMageSort() end)
    f.mageDemoBtn = makeButton(pMage, "Demo testen", 282, -4, 96, 22, function() PT:InjectDemoBounties() end)
    f.mageClearBtn = makeButton(pMage, "Leeren", 384, -4, 96, 22, function() PT:ClearBounties() end)

    f.mageSearch = makeEdit(pMage, 0, 24, 216, 26, "Filter (Ort, Stadt, Spieler)...")
    f.mageSearch:SetScript("OnTextChanged", function(self)
        if self.placeholder then self.placeholder:SetShown(self:GetText() == "") end
        f.bountyOffset = 0
        PT:RefreshUI()
    end)
    f.btnFilterAll = makeButton(pMage, "Alle", 224, 24, 62, 26, function()
        PT.db.mage.filter = "ALL"; f.bountyOffset = 0; PT:RefreshUI()
    end)
    f.btnFilterAddon = makeButton(pMage, "Nur Taxi", 292, 24, 92, 26, function()
        PT.db.mage.filter = "ADDON"; f.bountyOffset = 0; PT:RefreshUI()
    end)
    f.btnFilterPriced = makeButton(pMage, "Mit Gold", 390, 24, 90, 26, function()
        PT.db.mage.filter = "PRICED"; f.bountyOffset = 0; PT:RefreshUI()
    end)

    -- Bounty List Container (7 rows x 50px + pager)
    local ROW_COUNT = 7
    local ROW_H = 50
    local listFrame = CreateFrame("Frame", nil, pMage, "BackdropTemplate")
    listFrame:SetPoint("TOPLEFT", 0, -58)
    listFrame:SetSize(480, ROW_COUNT * ROW_H + 34)
    backdrop(listFrame, C.bg)
    f.bountyListFrame = listFrame
    f.bountyOffset = 0
    f.bountyRows = {}
    f.bountyEmpty = makeLabel(listFrame,
        "Noch keine Portal-Anfragen empfangen.\n\nLausche automatisch in #PortalTaxi, /2 Handelschat, Allgemein & Sagen.\nKlicke oben auf 'Demo testen' fuer eine Vorschau!",
        24, 110, 432, "GameFontHighlightSmall", C.muted, "CENTER")
    f.bountyEmpty:SetHeight(120)

    for i = 1, ROW_COUNT do
        local row = CreateFrame("Button", nil, listFrame)
        row:SetPoint("TOPLEFT", 1, -1 - (i - 1) * ROW_H)
        row:SetSize(478, ROW_H)
        row.fill = row:CreateTexture(nil, "BACKGROUND")
        row.fill:SetAllPoints()
        row.selBar = row:CreateTexture(nil, "OVERLAY")
        row.selBar:SetPoint("TOPLEFT")
        row.selBar:SetSize(3, ROW_H)
        row.selBar:SetColorTexture(unpack(C.accent))
        row.icon = makeIcon(row, I.portal, 10, 10, 30)
        row.title = makeLabel(row, "", 48, 7, 290, "GameFontHighlightSmall", C.text)
        row.detail = makeLabel(row, "", 48, 26, 290, "GameFontNormalSmall", C.muted)
        row.title:SetMaxLines(1)
        row.detail:SetMaxLines(1)
        row.price = makeLabel(row, "", 340, 7, 128, "GameFontNormal", C.gold, "RIGHT")
        row.profit = makeLabel(row, "", 340, 26, 128, "GameFontNormalSmall", C.green, "RIGHT")
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        row:SetScript("OnClick", function(self, btn)
            if not self.bounty then return end
            if btn == "RightButton" then
                PT:DismissBounty(self.bounty.id)
            else
                PT:SelectBounty(self.bounty.id)
            end
        end)
        row:SetScript("OnEnter", function(self)
            if not self.bounty then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.bounty.sender .. " -> " .. self.bounty.dest.label)
            GameTooltip:AddLine("Ort: " .. self.bounty.location, 0.9, 0.9, 1)
            GameTooltip:AddLine("Quelle: " .. (self.bounty.channel or "?"), 0.7, 0.75, 0.85)
            GameTooltip:AddLine("\"" .. self.bounty.raw .. "\"", 0.96, 0.77, 0.42, true)
            GameTooltip:AddLine("Linksklick: Auswaehlen  |  Rechtsklick: Ausblenden", 0.65, 0.7, 0.8)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        f.bountyRows[i] = row
    end

    f.bountyPrev = makeButton(listFrame, "<", 6, ROW_COUNT * ROW_H + 3, 28, 26, function()
        f.bountyOffset = math.max(0, f.bountyOffset - ROW_COUNT)
        PT:RefreshUI()
    end)
    f.bountyNext = makeButton(listFrame, ">", 446, ROW_COUNT * ROW_H + 3, 28, 26, function()
        f.bountyOffset = f.bountyOffset + ROW_COUNT
        PT:RefreshUI()
    end)
    f.bountyCounter = makeLabel(listFrame, "0 Auftraege", 44, ROW_COUNT * ROW_H + 9, 392, "GameFontNormalSmall", C.muted, "CENTER")
    listFrame:EnableMouseWheel(true)
    listFrame:SetScript("OnMouseWheel", function(_, delta)
        f.bountyOffset = math.max(0, f.bountyOffset - delta * 2)
        PT:RefreshUI()
    end)

    -- Rechte Spalte: Aktiver Auftrag & Secure 1-Klick-Buttons
    makeLabel(pMage, "AUFTRAGS-COCKPIT", 498, 0, 150, "GameFontNormal", C.accent)
    f.btnDutyToggle = makeButton(pMage, "Im Dienst: AUS", 654, -4, 136, 22, function()
        PT:SetMageOnDuty(not PT.db.mage.onDuty)
    end)
    f.btnSoundToggle = makeButton(pMage, "Ton: AN", 796, -4, 100, 22, function()
        PT.db.mage.soundAlert = not PT.db.mage.soundAlert
        PT:RefreshUI()
    end)
    local dock = CreateFrame("Frame", nil, pMage, "BackdropTemplate")
    dock:SetPoint("TOPLEFT", 498, -24)
    dock:SetSize(398, 418)
    backdrop(dock, C.panel)

    f.jobIcon = makeIcon(dock, I.portal, 14, 14, 38)
    f.jobTitle = makeLabel(dock, "Kein Auftrag ausgewaehlt", 62, 14, 322, "GameFontNormal", C.text)
    f.jobSub = makeLabel(dock, "Waehle links ein Bounty aus der Liste.", 62, 34, 322, "GameFontHighlightSmall", C.muted)

    -- 4-Step Progress Bar
    f.stepBadges = {}
    local stepNames = { "1. Invite", "2. Rolle", "3. Trade", "4. Portal" }
    for idx, sName in ipairs(stepNames) do
        local sb = CreateFrame("Frame", nil, dock, "BackdropTemplate")
        sb:SetPoint("TOPLEFT", 14 + (idx - 1) * 94, -64)
        sb:SetSize(88, 24)
        backdrop(sb, C.bg)
        sb.lbl = makeLabel(sb, sName, 4, 6, 80, "GameFontNormalSmall", C.muted, "CENTER")
        f.stepBadges[idx] = sb
    end

    local detailBg = CreateFrame("Frame", nil, dock, "BackdropTemplate")
    detailBg:SetPoint("TOPLEFT", 14, -98)
    detailBg:SetSize(370, 92)
    backdrop(detailBg, C.bg)
    f.jobDetails = makeLabel(detailBg, "", 10, 10, 350, "GameFontHighlightSmall", C.text)
    f.jobDetails:SetHeight(74)
    f.jobDetails:SetJustifyV("TOP")

    -- Actions: Invite + Whisper
    f.btnInvite = makeButton(dock, "Kunde einladen", 14, 202, 182, 30, function()
        PT:InviteSelectedCustomer()
    end, I.party, true)
    f.btnWhisper = makeButton(dock, "Whisper oeffnen", 204, 202, 180, 30, function()
        PT:WhisperSelectedCustomer()
    end, I.whisper)

    -- Secure 1-Click Cast Buttons (Combat-protected)
    makeLabel(dock, "1-KLICK AKTIONEN (AUSSERHALB DES KAMPFES)", 14, 244, 370, "GameFontNormalSmall", C.muted)
    f.btnCastScroll = makeSecureButton(dock, "PortalTaxiScrollBtn", "Rolle nutzen", 14, 264, 182, 36, I.scroll, false)
    f.btnCastPortal = makeSecureButton(dock, "PortalTaxiCastBtn", "Portal stellen", 204, 264, 180, 36, I.portal, true)

    f.btnMarkDone = makeButton(dock, "Manuell abschliessen (+Umsatz)", 14, 310, 214, 26, function()
        if PT.state.activeJob then
            PT:CompleteActiveJob(PT.state.activeJob.paidCopper or PT.state.activeJob.bounty.bountyCopper)
        end
    end, I.coin)
    f.btnAdTrade = makeButton(dock, "Werbung in /2", 236, 310, 148, 26, function()
        PT:PostMageAd()
    end, I.chat)

    f.btnAutoWhisper = makeButton(dock, "Auto-Whisper nach Invite: AUS", 14, 342, 370, 22, function()
        PT.db.mage.autoWhisper = not PT.db.mage.autoWhisper
        PT:RefreshUI()
    end, I.whisper)

    f.mageBagNote = makeLabel(dock, "", 14, 370, 370, "GameFontHighlightSmall", C.muted)
    f.mageBagNote:SetHeight(42)
    f.mageBagNote:SetJustifyV("TOP")

    ---------------------------------------------------------------------------
    -- TAB 3: HISTORIE & STATISTIK
    ---------------------------------------------------------------------------
    local pStats = CreateFrame("Frame", nil, f)
    pStats:SetPoint("TOPLEFT", 22, -124)
    pStats:SetSize(896, 446)
    f.pStats = pStats

    makeLabel(pStats, "FAHRTEN-HISTORIE & UMSATZ", 0, 0, 400, "GameFontNormal", C.accent)
    f.statsSummary = makeLabel(pStats, "", 0, 24, 600, "GameFontHighlightSmall", C.gold)
    makeButton(pStats, "Historie zuruecksetzen", 716, 14, 180, 26, function()
        PT.db.stats = { trips = 0, earnedCopper = 0, history = {} }
        PT:RefreshUI()
    end)

    local statList = CreateFrame("Frame", nil, pStats, "BackdropTemplate")
    statList:SetPoint("TOPLEFT", 0, -52)
    statList:SetSize(896, 390)
    backdrop(statList, C.bg)
    f.statRows = {}
    f.statEmpty = makeLabel(statList, "Noch keine abgeschlossenen Taxi-Fahrten geloggt.", 20, 160, 856, "GameFontHighlightSmall", C.muted, "CENTER")
    for i = 1, 9 do
        local sr = CreateFrame("Frame", nil, statList)
        sr:SetPoint("TOPLEFT", 1, -1 - (i - 1) * 42)
        sr:SetSize(894, 42)
        sr.fill = sr:CreateTexture(nil, "BACKGROUND"); sr.fill:SetAllPoints()
        sr.icon = makeIcon(sr, I.portal, 12, 9, 24)
        sr.title = makeLabel(sr, "", 46, 7, 560, "GameFontHighlightSmall", C.text)
        sr.detail = makeLabel(sr, "", 46, 24, 560, "GameFontNormalSmall", C.muted)
        sr.price = makeLabel(sr, "", 620, 13, 254, "GameFontNormal", C.gold, "RIGHT")
        f.statRows[i] = sr
    end

    -- Footer Statusbar
    local footer = CreateFrame("Frame", nil, f, "BackdropTemplate")
    footer:SetPoint("TOPLEFT", 22, -578)
    footer:SetSize(896, 28)
    backdrop(footer, C.panel)
    f.statusText = makeLabel(footer, "", 10, 7, 876, "GameFontHighlightSmall", C.text)
    f.statusText:SetMaxLines(1)

    -- Live-Timer fuer Alter der Bounties/Magier + Secure-Attributes Update
    local elapsed = 0
    f:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed >= 1.5 then
            elapsed = 0
            PT:PruneBounties()
            if PT.PruneMages then PT:PruneMages() end
            if f:IsShown() then PT:RefreshUI() end
        end
    end)
    f:SetScript("OnShow", function()
        PT:SyncBountyInputs()
        PT:RefreshUI()
    end)

    self:BuildDestCards()
    self:SyncBountyInputs()
    self:RefreshUI()
    f:Hide()
end

function PT:BuildDestCards()
    local f = self.ui
    if not f or f.destCardsBuilt then return end
    f.destCardsBuilt = true
    f.destCards = {}
    local list = L.GetDestinationsForPlayer(self:GetPlayerFaction(), self:IsMage())
    for idx, d in ipairs(list) do
        local col = (idx - 1) % 3
        local row = math.floor((idx - 1) / 3)
        local card = CreateFrame("Button", nil, f.destContainer, "BackdropTemplate")
        card:SetPoint("TOPLEFT", col * 147, -row * 86)
        card:SetSize(140, 78)
        backdrop(card, C.panel)
        card.dest = d
        card.selBar = card:CreateTexture(nil, "OVERLAY")
        card.selBar:SetPoint("TOPLEFT"); card.selBar:SetSize(140, 3)
        card.selBar:SetColorTexture(unpack(C.accent))
        card.icon = makeIcon(card, d.icon or I.portal, 52, 10, 36)
        card.title = makeLabel(card, d.label, 6, 52, 128, "GameFontHighlightSmall", C.text, "CENTER")
        card:SetScript("OnClick", function()
            PT.db.customer.destCode = d.code
            PT:RefreshUI()
        end)
        card:SetScript("OnEnter", function(self)
            self:SetBackdropBorderColor(unpack(C.accent))
        end)
        card:SetScript("OnLeave", function(self)
            local active = PT.db.customer.destCode == d.code
            self:SetBackdropBorderColor(unpack(active and C.accent or C.edge))
        end)
        f.destCards[#f.destCards + 1] = card
    end
end

function PT:SyncBountyInputs()
    local f = self.ui
    if not f or not self.db then return end
    local c = tonumber(self.db.customer.bountyCopper) or 0
    f.goldEdit:SetText(tostring(math.floor(c / 10000)))
    f.silverEdit:SetText(tostring(math.floor((c % 10000) / 100)))
end

function PT:RefreshPreview()
    local f = self.ui
    if not f or not self.db then return end
    local dest = PT.DEST_BY_CODE[self.db.customer.destCode] or PT.DESTINATIONS[1]
    local custom = L.Clean(f.custLocCustom:GetText()):gsub("[%(%)]", "")
    local loc = (custom ~= "" and custom) or self:GetCurrentLocationText()
    local resting = not not L.Public(IsResting and IsResting())
    f.custPreview:SetText(L.BuildOrderMessage(loc, dest, self.db.customer.bountyCopper, resting))
end

function PT:UpdateSecureButtons()
    local f = self.ui
    if not f or InCombatLockdown() then return end
    local job = self.state.activeJob
    local scrollBtn, portalBtn = f.btnCastScroll, f.btnCastPortal
    if not job or not self:IsMage() then
        scrollBtn:SetAttribute("type", nil)
        scrollBtn:SetAttribute("macrotext", nil)
        portalBtn:SetAttribute("type", nil)
        portalBtn:SetAttribute("macrotext", nil)
        return
    end
    local target = L.ShortName(job.bounty.sender)
    scrollBtn:SetAttribute("type", "macro")
    scrollBtn:SetAttribute("macrotext", "/targetexact " .. target .. "\n/use item:" .. PT.SCROLL_ITEM)

    local spellName = L.GetSpellNameSafe(job.bounty.dest.spellID)
    if spellName then
        portalBtn:SetAttribute("type", "macro")
        portalBtn:SetAttribute("macrotext", "/cast " .. spellName)
        portalBtn.text:SetText("Portal: " .. job.bounty.dest.shortLabel)
        if portalBtn.icon then portalBtn.icon:SetTexture(job.bounty.dest.icon or I.portal) end
    else
        portalBtn:SetAttribute("type", nil)
        portalBtn.text:SetText("Portal fehlt")
    end
end

function PT:RefreshUI()
    local f = self.ui
    if not f or not self.db then return end

    local isMage = self:IsMage()
    local resting = not not L.Public(IsResting and IsResting())
    local scrollCnt = L.GetItemCountSafe(PT.SCROLL_ITEM)
    local runeCnt = L.GetItemCountSafe(PT.RUNE_ITEM)
    local chanId = self:GetChannelNumber()
    local scCost, ruCost, matTotal = self:GetMaterialCosts()

    -- Chips oben
    local locText = self:GetCurrentLocationText()
    f.chipRest.label:SetText(resting and ("Gasthaus: " .. locText) or "Nicht im Gasthaus!")
    f.chipRest.label:SetTextColor(unpack(resting and C.green or C.red))

    if isMage then
        f.chipBags.label:SetText("Rollen: " .. scrollCnt .. "  |  Runen: " .. runeCnt)
        f.chipBags.label:SetTextColor(unpack((scrollCnt > 0 and runeCnt > 0) and C.text or C.gold))
    else
        f.chipBags.label:SetText("Rollen-Check: nur Magier")
        f.chipBags.label:SetTextColor(unpack(C.muted))
    end

    if chanId then
        f.chipChan.label:SetText("#" .. PT.CHANNEL_NAME .. " (/" .. chanId .. ") aktiv")
        f.chipChan.label:SetTextColor(unpack(C.green))
    else
        f.chipChan.label:SetText("#" .. PT.CHANNEL_NAME .. " beitreten")
        f.chipChan.label:SetTextColor(unpack(C.gold))
    end

    f.chipStats.label:SetText(string.format("Umsatz: %s (%dx)", L.FormatMoney(self.db.stats.earnedCopper), self.db.stats.trips))
    f.chipStats.label:SetTextColor(unpack(C.gold))

    -- Tab-Buttons
    local activeTab = self.db.ui.activeTab or (isMage and "MAGE" or "CUSTOMER")
    f.tabCustomer.text:SetText((#self.state.mages > 0) and ("Taxi (" .. #self.state.mages .. " Magier)") or "Taxi rufen (Kunde)")
    f.tabMage.text:SetText("Bounty-Board (" .. #self.state.bounties .. ")")
    for key, btn in pairs({ CUSTOMER = f.tabCustomer, MAGE = f.tabMage, STATS = f.tabStats }) do
        btn.activeTab = (activeTab == key)
        btn:SetBackdropBorderColor(unpack(btn.activeTab and C.accent or C.edge))
        btn:SetBackdropColor(unpack(btn.activeTab and { 0.24, 0.18, 0.42, 1 } or C.panel))
    end

    f.pCust:SetShown(activeTab == "CUSTOMER")
    f.pMage:SetShown(activeTab == "MAGE")
    f.pStats:SetShown(activeTab == "STATS")

    if activeTab == "CUSTOMER" then
        self:BuildDestCards()
        for _, card in ipairs(f.destCards) do
            local sel = (self.db.customer.destCode == card.dest.code)
            card.selBar:SetShown(sel)
            card:SetBackdropBorderColor(unpack(sel and C.accent or C.edge))
            card:SetBackdropColor(unpack(sel and C.panelHi or C.panel))
        end
        f.custLocText:SetText(locText)
        f.custRestNote:SetText(resting
            and "Ruhebereich aktiv ✓ — ein Magier kann die Rolle direkt auf dich wirken."
            or "Achtung: Du bist nicht im Gasthaus! Rolle des Schwellenuebergangs klappt nur dort.")
        f.custRestNote:SetTextColor(unpack(resting and C.green or C.red))

        for _, pb in ipairs(f.presetBtns) do
            local sel = (self.db.customer.bountyCopper == pb.copperVal)
            pb:SetBackdropBorderColor(unpack(sel and C.accent or C.edge))
            pb:SetBackdropColor(unpack(sel and { 0.24, 0.18, 0.42, 1 } or C.panel))
        end
        local profitEst = (self.db.customer.bountyCopper or 0) - matTotal
        f.custMarginHint:SetText(string.format(
            "Eigenkosten des Magiers ca. %s (Rolle+Rune) → Reingewinn fuer Magier: %s",
            L.FormatMoney(matTotal),
            L.FormatMoneyColored(profitEst)
        ))
        self:RefreshPreview()

        local ord = self.state.activeOrder
        if ord and ord.mageStatus then
            local statusDesc = (ord.mageStatus == "PORTING") and "portet jetzt zu dir ins Gasthaus!"
                or (ord.mageStatus == "DONE" and "hat dein Portal gestellt!" or "hat uebernommen & ist unterwegs!")
            f.custOrderStatus:SetText(string.format(
                "|cff73dcabLive:|r Magier %s %s (%s -> %s)",
                ord.assignedMage or "?", statusDesc, ord.location, ord.dest.label
            ))
        elseif ord then
            f.custOrderStatus:SetText(string.format(
                "Bestellung (%s): %s -> %s (%s)%s.\nIm Trade erscheint der 1-Klick-Goldbutton.",
                formatAge(ord.postedAt), ord.location, ord.dest.label, L.FormatMoneyColored(ord.bountyCopper),
                ord.assignedMage and (" an " .. ord.assignedMage) or ""
            ))
        else
            f.custOrderStatus:SetText("So geht's: Ins Gasthaus stellen -> Stadt & Bounty waehlen -> Posten & Enter.\nOder unten einen aktiven Magier im Dienst direkt anfluestern!")
        end

        -- Magier im Dienst Roster aktualisieren
        local mages = self.state.mages or {}
        f.custMageHeader:SetText("5   MAGIER IM DIENST (" .. #mages .. ")")
        f.mageOffset = math.max(0, math.min(f.mageOffset, math.max(0, #mages - 2)))
        f.mageEmpty:SetShown(#mages == 0)
        setEnabledSafe(f.magePrev, f.mageOffset > 0)
        setEnabledSafe(f.mageNext, (f.mageOffset + 2) < #mages)
        for i, mr in ipairs(f.mageRows) do
            local m = mages[i + f.mageOffset]
            mr.mage = m
            if m then
                mr:Show()
                mr.fill:SetColorTexture(0.08, 0.095, 0.14, i % 2 == 0 and 0.85 or 0.4)
                local matBadge = (m.scrolls and m.scrolls > 0) and " |cff73dcab[Rolle ✓]|r" or (m.scrolls == 0 and " |cffff6666[0 Rollen]|r" or "")
                mr.title:SetText((m.sender or "?") .. (m.isSelf and " |cffad92ff(Du)|r" or "") .. matBadge)
                local priceStr = (m.minCopper and m.minCopper > 0) and ("ab " .. L.FormatMoney(m.minCopper, true)) or "VB"
                mr.detail:SetText(string.format("%s  ·  %s  ·  vor %s", m.location or "?", priceStr, formatAge(m.seenAt)))
                setEnabledSafe(mr.reqBtn, not InCombatLockdown() and not L.ChatLocked())
            else
                mr:Hide()
            end
        end
    elseif activeTab == "MAGE" then
        local onDuty = not not self.db.mage.onDuty
        f.btnDutyToggle.text:SetText(onDuty and "Im Dienst: AN ✓" or "Im Dienst: AUS")
        f.btnDutyToggle.customEdge = onDuty and C.green or C.edge
        f.btnDutyToggle.customBg = onDuty and { 0.10, 0.28, 0.20, 1 } or C.panel
        f.btnDutyToggle:SetBackdropBorderColor(unpack(f.btnDutyToggle.customEdge))
        f.btnDutyToggle:SetBackdropColor(unpack(f.btnDutyToggle.customBg))
        setEnabledSafe(f.btnDutyToggle, isMage)

        local snd = not not self.db.mage.soundAlert
        f.btnSoundToggle.text:SetText(snd and "Ton: AN ✓" or "Ton: AUS")
        f.btnSoundToggle.customEdge = snd and C.accent or C.edge
        f.btnSoundToggle:SetBackdropBorderColor(unpack(f.btnSoundToggle.customEdge))

        local autoW = not not self.db.mage.autoWhisper
        f.btnAutoWhisper.text:SetText(autoW and "Auto-Whisper nach Invite: AN ✓" or "Auto-Whisper nach Invite: AUS")
        f.btnAutoWhisper.customEdge = autoW and C.accent or C.edge
        f.btnAutoWhisper:SetBackdropBorderColor(unpack(f.btnAutoWhisper.customEdge))

        local sortMode = self.db.mage.sortMode or "TIME"
        f.btnSortMode.text:SetText(sortMode == "PRICE" and "Sort: Gold" or (sortMode == "REST" and "Sort: Gasthaus" or "Sort: Neueste"))

        for key, btn in pairs({ ALL = f.btnFilterAll, ADDON = f.btnFilterAddon, PRICED = f.btnFilterPriced }) do
            local act = (self.db.mage.filter == key)
            btn:SetBackdropBorderColor(unpack(act and C.accent or C.edge))
            btn:SetBackdropColor(unpack(act and { 0.24, 0.18, 0.42, 1 } or C.panel))
        end

        local q = L.Clean(f.mageSearch:GetText())
        local filtered = {}
        for _, b in ipairs(self.state.bounties) do
            local okFilter = (self.db.mage.filter == "ALL")
                or (self.db.mage.filter == "ADDON" and b.source == "addon")
                or (self.db.mage.filter == "PRICED" and b.bountyCopper > 0)
            local okText = L.Matches(b.sender .. " " .. b.location .. " " .. b.dest.label .. " " .. (b.channel or ""), q)
            if okFilter and okText then
                filtered[#filtered + 1] = b
            end
        end

        if sortMode == "PRICE" then
            table.sort(filtered, function(a, b)
                if (a.bountyCopper or 0) ~= (b.bountyCopper or 0) then
                    return (a.bountyCopper or 0) > (b.bountyCopper or 0)
                end
                return (a.seenAt or 0) > (b.seenAt or 0)
            end)
        elseif sortMode == "REST" then
            table.sort(filtered, function(a, b)
                local ra = a.resting and 1 or 0
                local rb = b.resting and 1 or 0
                if ra ~= rb then return ra > rb end
                if (a.bountyCopper or 0) ~= (b.bountyCopper or 0) then
                    return (a.bountyCopper or 0) > (b.bountyCopper or 0)
                end
                return (a.seenAt or 0) > (b.seenAt or 0)
            end)
        end

        local ROW_COUNT = #f.bountyRows
        f.bountyOffset = math.max(0, math.min(f.bountyOffset, math.max(0, #filtered - ROW_COUNT)))
        f.bountyEmpty:SetShown(#filtered == 0)
        f.bountyCounter:SetText(#filtered == 0 and "Keine offenen Bounties"
            or string.format("%d-%d / %d Auftraege", f.bountyOffset + 1, math.min(#filtered, f.bountyOffset + ROW_COUNT), #filtered))

        for i, row in ipairs(f.bountyRows) do
            local b = filtered[i + f.bountyOffset]
            row.bounty = b
            if b then
                row:Show()
                local sel = (self.state.selectedId == b.id)
                row.selBar:SetShown(sel)
                row.fill:SetColorTexture(sel and 0.22 or 0.08, sel and 0.17 or 0.095, sel and 0.35 or 0.14, sel and 1 or (i % 2 == 0 and 0.8 or 0.35))
                row.icon:SetTexture(b.dest.icon or I.portal)
                row.title:SetText(b.sender .. "  →  " .. b.dest.label)
                local restBadge = b.resting and "|cff73dcab[Inn ✓]|r" or (b.restingUnknown and "|cfff5c46b[Inn?]|r" or "|cffff6666[Kein Inn!]|r")
                row.detail:SetText(string.format("%s %s · %s · %s", restBadge, b.location, b.source == "addon" and "#PortalTaxi" or (b.channel or "Chat"), formatAge(b.seenAt)))
                if b.bountyCopper > 0 then
                    row.price:SetText(L.FormatMoneyColored(b.bountyCopper))
                    local net = b.bountyCopper - matTotal
                    row.profit:SetText((net >= 0 and "+" or "") .. L.FormatMoney(net) .. " Net")
                    row.profit:SetTextColor(unpack(net >= 0 and C.green or C.red))
                else
                    row.price:SetText("|cff9ca3afVB / offen|r")
                    row.profit:SetText("Chat-Anfrage")
                    row.profit:SetTextColor(unpack(C.muted))
                end
            else
                row:Hide()
            end
        end

        -- Job-Dock rechts aktualisieren
        self:SyncJobProgress()
        local job = self.state.activeJob
        if job then
            local b = job.bounty
            f.jobIcon:SetTexture(b.dest.icon or I.portal)
            f.jobTitle:SetText(b.sender .. "  →  " .. b.dest.label)
            f.jobSub:SetText(b.location .. (b.resting and " (Gasthaus ✓)" or " (Ruhe unklar!)"))
            for idx, sb in ipairs(f.stepBadges) do
                local done = job.step > idx
                local curr = job.step == idx
                sb:SetBackdropBorderColor(unpack(done and C.green or (curr and C.accent or C.edge)))
                sb:SetBackdropColor(unpack(done and { 0.10, 0.24, 0.18, 1 } or (curr and { 0.24, 0.18, 0.42, 1 } or C.bg)))
                sb.lbl:SetTextColor(unpack(done and C.green or (curr and C.text or C.muted)))
            end
            local profit = (b.bountyCopper > 0) and (b.bountyCopper - matTotal) or nil
            f.jobDetails:SetText(string.format(
                "Bounty: %s   |   Mats ca.: %s   |   Reingewinn: %s\nStatus: %s\nQuelle: %s (%s)",
                b.bountyCopper > 0 and L.FormatMoneyColored(b.bountyCopper) or "Verhandlungssache",
                L.FormatMoney(matTotal),
                profit and L.FormatMoneyColored(profit) or "–",
                job.inParty and "|cff73dcabIn Gruppe ✓|r" or (job.invited and "|cfff5c46bEingeladen...|r" or "Noch nicht eingeladen"),
                b.channel or "?",
                b.raw
            ))
            setEnabledSafe(f.btnInvite, not InCombatLockdown())
            setEnabledSafe(f.btnWhisper, not InCombatLockdown() and not L.ChatLocked())
            setEnabledSafe(f.btnCastScroll, isMage and scrollCnt > 0 and not InCombatLockdown())
            local knowsPortal = L.IsSpellKnownSafe(b.dest.spellID)
            setEnabledSafe(f.btnCastPortal, isMage and knowsPortal and runeCnt > 0 and not InCombatLockdown())
            setEnabledSafe(f.btnMarkDone, true)
        else
            f.jobIcon:SetTexture(I.portal)
            f.jobTitle:SetText("Kein Auftrag ausgewaehlt")
            f.jobSub:SetText("Waehle links ein Bounty oder klicke 'Demo testen'.")
            for _, sb in ipairs(f.stepBadges) do
                sb:SetBackdropBorderColor(unpack(C.edge)); sb:SetBackdropColor(unpack(C.bg)); sb.lbl:SetTextColor(unpack(C.muted))
            end
            f.jobDetails:SetText("Ablauf:\n1. Kunde einladen -> 2. 'Rolle nutzen' (portet dich direkt ins Gasthaus zum Kunden)\n3. Im Handelsfenster Gold checken -> 4. 'Portal stellen'")
            setEnabledSafe(f.btnInvite, false); setEnabledSafe(f.btnWhisper, false)
            setEnabledSafe(f.btnCastScroll, false); setEnabledSafe(f.btnCastPortal, false); setEnabledSafe(f.btnMarkDone, false)
        end

        if not isMage then
            f.mageBagNote:SetText("|cfff5c46bHinweis:|r Du bist aktuell nicht als Magier eingeloggt — Port/Portal-Buttons sind nur auf deinem Magier aktiv.")
        elseif scrollCnt == 0 or runeCnt == 0 then
            f.mageBagNote:SetText(string.format("|cffff6666Material fehlt:|r Rolle (213548): %dx  |  Rune der Portale (17032): %dx. Bitte im AH/beim Haendler auffuellen!", scrollCnt, runeCnt))
        else
            f.mageBagNote:SetText(string.format("Einsatzbereit ✓  Rollen im Beutel: %dx  |  Runen im Beutel: %dx\nTip: 'Rolle nutzen' visiert den Kunden per /targetexact automatisch an.", scrollCnt, runeCnt))
        end
        self:UpdateSecureButtons()
    elseif activeTab == "STATS" then
        f.statsSummary:SetText(string.format("Abgeschlossene Fahrten: %d   ·   Gesamteinnahmen: %s", self.db.stats.trips, L.FormatMoneyColored(self.db.stats.earnedCopper)))
        local hist = self.db.stats.history or {}
        f.statEmpty:SetShown(#hist == 0)
        for i, sr in ipairs(f.statRows) do
            local entry = hist[i]
            if entry then
                sr:Show()
                sr.fill:SetColorTexture(0.08, 0.095, 0.14, i % 2 == 0 and 0.8 or 0.35)
                local dest = PT.DEST_BY_CODE[entry.destCode]
                sr.icon:SetTexture(dest and dest.icon or I.portal)
                sr.title:SetText((entry.customer or "?") .. "  →  " .. (entry.destLabel or "?"))
                sr.detail:SetText((entry.location or "?") .. "  ·  " .. (entry.at and date("%d.%m. %H:%M", entry.at) or ""))
                sr.price:SetText("+" .. L.FormatMoneyColored(entry.copper or 0))
            else
                sr:Hide()
            end
        end
    end

    f.statusText:SetText(self.state.status or "")
end

function PT:Toggle()
    if not self.ui then return end
    self.ui:SetShown(not self.ui:IsShown())
end

-------------------------------------------------------------------------------
-- Trade-Fenster Assistent (Auto-Gold-Button fuer Kunde / Pruefanzeige Magier)
-------------------------------------------------------------------------------
function PT:BuildTradeBar()
    if self.tradeBar or not TradeFrame then return end
    local bar = CreateFrame("Frame", "PortalTaxiTradeBar", TradeFrame, "BackdropTemplate")
    bar:SetSize(336, 46)
    bar:SetPoint("BOTTOMLEFT", TradeFrame, "TOPLEFT", 0, 4)
    backdrop(bar, C.bg, C.accent)
    makeIcon(bar, I.logo, 8, 9, 28)
    bar.text = makeLabel(bar, "", 42, 7, 178, "GameFontHighlightSmall", C.text)
    bar.sub = makeLabel(bar, "", 42, 24, 178, "GameFontNormalSmall", C.muted)
    bar.btn = makeButton(bar, "Bounty einlegen", 222, 9, 106, 28, function()
        PT:InsertTradeBounty()
    end, I.coin, true)
    bar:Hide()
    self.tradeBar = bar
end

function PT:RefreshTradeBar()
    if not self.tradeBar then self:BuildTradeBar() end
    local bar = self.tradeBar
    if not bar or not self.state.trade.open then
        if bar then bar:Hide() end
        return
    end
    local job = self.state.activeJob
    local order = self.state.activeOrder

    if self:IsMage() and job and job.bounty.bountyCopper > 0 then
        local expected = job.bounty.bountyCopper
        local offered = self.state.trade.targetCopper or 0
        bar:Show()
        bar.btn:Hide()
        bar.text:SetWidth(284); bar.sub:SetWidth(284)
        bar.text:SetText("PortalTaxi Bounty: " .. L.FormatMoneyColored(expected))
        if offered >= expected then
            bar.sub:SetText("Kunde bietet: " .. L.FormatMoney(offered) .. " ✓ (passt!)")
            bar.sub:SetTextColor(unpack(C.green))
        elseif offered > 0 then
            bar.sub:SetText("Achtung: Kunde bietet nur " .. L.FormatMoney(offered) .. "!")
            bar.sub:SetTextColor(unpack(C.red))
        else
            bar.sub:SetText("Warte auf Gold vom Kunden...")
            bar.sub:SetTextColor(unpack(C.gold))
        end
    elseif order and order.bountyCopper > 0 then
        bar:Show()
        bar.text:SetWidth(174); bar.sub:SetWidth(174)
        bar.btn:Show()
        bar.text:SetText("Dein Bounty: " .. L.FormatMoneyColored(order.bountyCopper))
        bar.sub:SetText("Ziel: " .. order.dest.label)
        bar.sub:SetTextColor(unpack(C.muted))
        bar.btn.text:SetText("Einlegen (" .. L.FormatMoney(order.bountyCopper, true) .. ")")
    else
        bar:Hide()
    end
end
