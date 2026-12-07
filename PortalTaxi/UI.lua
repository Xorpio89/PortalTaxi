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
    makeLabel(f, "PORTAL TAXI  v" .. PT.VERSION, 76, 20, 298, "GameFontNormalLarge", C.text)
    f.lblSubtitle = makeLabel(f, "", 76, 44, 298, "GameFontHighlightSmall", C.muted)

    -- Tabs im Header + Language Switcher
    f.tabCustomer = makeButton(f, "", 382, 22, 142, 28, function()
        PT.db.ui.activeTab = "CUSTOMER"
        PT:RefreshUI()
    end, I.rest)
    f.tabMage = makeButton(f, "", 530, 22, 148, 28, function()
        PT.db.ui.activeTab = "MAGE"
        PT:RefreshUI()
    end, I.scroll)
    f.tabStats = makeButton(f, "", 684, 22, 94, 28, function()
        PT.db.ui.activeTab = "STATS"
        PT:RefreshUI()
    end, I.coin)
    f.btnLang = makeButton(f, "", 784, 22, 74, 28, function()
        PT:CycleLanguage()
    end)
    f.btnLang:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(unpack(C.accent))
        self:SetBackdropColor(0.22, 0.19, 0.34, 1)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(PT:T("LANG_TIP_TITLE"))
        local pref = PT:GetLocalePreference()
        local active = PT:GetActiveLocale()
        GameTooltip:AddLine(PT:T("LANG_TIP_CURR", PT.LOCALE_NAMES[pref] or pref, PT.LOCALE_NAMES[active] or active), 0.9, 0.9, 1)
        GameTooltip:AddLine(PT:T("LANG_TIP_CLICK"), 0.96, 0.77, 0.42, true)
        GameTooltip:Show()
    end)
    f.btnLang:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
        self:SetBackdropBorderColor(unpack(C.edge))
        self:SetBackdropColor(unpack(C.panel))
    end)
    f.btnClose = makeButton(f, "Close", 864, 22, 54, 28, function() f:Hide() end)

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
        PT:Notify(PT:T("MSG_JOINING", PT.CHANNEL_NAME))
    end)
    f.chipChan:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(PT:T("TIP_CHAN_TITLE", PT.CHANNEL_NAME))
        GameTooltip:AddLine(PT:T("TIP_CHAN_BODY"), 0.85, 0.85, 0.95, true)
        GameTooltip:Show()
    end)
    f.chipChan:SetScript("OnLeave", function() GameTooltip:Hide() end)

    f.chipStats:SetScript("OnEnter", function(self)
        local sc, ru, tot, live = PT:GetMaterialCosts()
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(PT:T("TIP_COSTS_TITLE"))
        GameTooltip:AddLine(PT:T("TIP_COSTS_SCROLL", L.FormatMoney(sc)), 0.9, 0.9, 1)
        GameTooltip:AddLine(PT:T("TIP_COSTS_RUNE", L.FormatMoney(ru)), 0.9, 0.9, 1)
        GameTooltip:AddLine(PT:T("TIP_COSTS_TOTAL", L.FormatMoney(tot), live and PT:T("TIP_COSTS_AUC") or PT:T("TIP_COSTS_EST")), 0.96, 0.77, 0.42)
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
    f.lblCustStep1 = makeLabel(pCust, "", 0, 0, 434, "GameFontNormal", C.accent)
    local locBox = CreateFrame("Frame", nil, pCust, "BackdropTemplate")
    locBox:SetPoint("TOPLEFT", 0, -24)
    locBox:SetSize(434, 88)
    backdrop(locBox, C.panel)
    f.custLocText = makeLabel(locBox, "", 12, 12, 300, "GameFontNormal", C.text)
    f.custRestNote = makeLabel(locBox, "", 12, 34, 410, "GameFontHighlightSmall", C.green)
    f.custLocCustom = makeEdit(locBox, 12, 54, 300, 24, "...")
    f.custLocCustom:SetScript("OnTextChanged", function(self)
        if self.placeholder then self.placeholder:SetShown(self:GetText() == "") end
        PT:RefreshPreview()
    end)
    f.btnCustRefresh = makeButton(locBox, "", 320, 54, 102, 24, function()
        f.custLocCustom:SetText("")
        PT:RefreshUI()
    end)

    f.lblCustStep2 = makeLabel(pCust, "", 0, 128, 434, "GameFontNormal", C.accent)
    f.destCards = {}
    local destContainer = CreateFrame("Frame", nil, pCust)
    destContainer:SetPoint("TOPLEFT", 0, -152)
    destContainer:SetSize(434, 290)
    f.destContainer = destContainer

    -- Rechte Spalte: Bounty, Absenden & Aktive Magier im Dienst
    f.lblCustStep3 = makeLabel(pCust, "", 460, 0, 436, "GameFontNormal", C.accent)
    local priceBox = CreateFrame("Frame", nil, pCust, "BackdropTemplate")
    priceBox:SetPoint("TOPLEFT", 460, -24)
    priceBox:SetSize(436, 128)
    backdrop(priceBox, C.panel)

    f.lblPresetHint = makeLabel(priceBox, "", 14, 10, 408, "GameFontHighlightSmall", C.muted)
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

    f.lblCustomAmt = makeLabel(priceBox, "", 14, 68, 110, "GameFontHighlightSmall", C.text)
    f.goldEdit = makeEdit(priceBox, 124, 64, 64, 24, "0", true)
    f.lblWordGold = makeLabel(priceBox, "", 194, 68, 40, "GameFontHighlightSmall", C.gold)
    f.silverEdit = makeEdit(priceBox, 240, 64, 64, 24, "0", true)
    f.lblWordSilver = makeLabel(priceBox, "", 310, 68, 50, "GameFontHighlightSmall", C.muted)
    f.btnSetBounty = makeButton(priceBox, "", 364, 64, 58, 24, function()
        local g = tonumber(f.goldEdit:GetText()) or 0
        local s = tonumber(f.silverEdit:GetText()) or 0
        local tot = g * 10000 + s * 100
        if tot > 0 then
            PT.db.customer.bountyCopper = tot
            PT:RefreshUI()
        end
    end)

    f.custMarginHint = makeLabel(priceBox, "", 14, 98, 408, "GameFontNormalSmall", C.muted)

    f.lblCustStep4 = makeLabel(pCust, "", 460, 164, 436, "GameFontNormal", C.accent)
    local postBox = CreateFrame("Frame", nil, pCust, "BackdropTemplate")
    postBox:SetPoint("TOPLEFT", 460, -188)
    postBox:SetSize(436, 142)
    backdrop(postBox, C.panel)

    f.lblPreviewHint = makeLabel(postBox, "", 14, 8, 408, "GameFontHighlightSmall", C.muted)
    local prevBg = CreateFrame("Frame", nil, postBox, "BackdropTemplate")
    prevBg:SetPoint("TOPLEFT", 14, -26)
    prevBg:SetSize(408, 40)
    backdrop(prevBg, C.bg)
    f.custPreview = makeLabel(prevBg, "", 8, 6, 392, "GameFontHighlightSmall", C.gold)
    f.custPreview:SetHeight(30)
    f.custPreview:SetJustifyV("TOP")

    f.btnPostTaxi = makeButton(postBox, "", 14, 72, 214, 30, function()
        PT:PostCustomerOrder(false)
    end, I.chat, true)
    f.btnPostTrade = makeButton(postBox, "", 236, 72, 186, 30, function()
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
    f.mageEmpty = makeLabel(mageRosterBox, "", 14, 20, 408, "GameFontHighlightSmall", C.muted, "CENTER")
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
        mr.reqBtn = makeButton(mr, "", 336, 7, 88, 24, function()
            if mr.mage then PT:RequestMageTaxi(mr.mage) end
        end, I.whisper, true)
        mr:SetScript("OnEnter", function(self)
            if not self.mage then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(self.mage.sender .. (self.mage.isSelf and PT:T("YOU_TAG") or ""))
            GameTooltip:AddLine(PT:T("TIP_MAGE_LOC", self.mage.location or "?"), 0.9, 0.9, 1)
            local minStr = (self.mage.minCopper and self.mage.minCopper > 0) and L.FormatMoney(self.mage.minCopper) or PT:T("OBO_SHORT")
            GameTooltip:AddLine(PT:T("TIP_MAGE_PRICE", minStr), 0.96, 0.77, 0.42)
            if self.mage.scrolls ~= nil then
                GameTooltip:AddLine(PT:T("TIP_MAGE_MATS", self.mage.scrolls or 0, self.mage.runes or 0), 0.45, 0.86, 0.67)
            end
            GameTooltip:AddLine(PT:T("TIP_MAGE_ACT"), 0.7, 0.75, 0.85)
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

    f.lblMageBoardTitle = makeLabel(pMage, "", 0, 0, 150, "GameFontNormal", C.accent)
    f.btnSortMode = makeButton(pMage, "", 156, -4, 120, 22, function() PT:CycleMageSort() end)
    f.mageDemoBtn = makeButton(pMage, "", 282, -4, 96, 22, function() PT:InjectDemoBounties() end)
    f.mageClearBtn = makeButton(pMage, "", 384, -4, 96, 22, function() PT:ClearBounties() end)

    f.mageSearch = makeEdit(pMage, 0, 24, 216, 26, "...")
    f.mageSearch:SetScript("OnTextChanged", function(self)
        if self.placeholder then self.placeholder:SetShown(self:GetText() == "") end
        f.bountyOffset = 0
        PT:RefreshUI()
    end)
    f.btnFilterAll = makeButton(pMage, "", 224, 24, 62, 26, function()
        PT.db.mage.filter = "ALL"; f.bountyOffset = 0; PT:RefreshUI()
    end)
    f.btnFilterAddon = makeButton(pMage, "", 292, 24, 92, 26, function()
        PT.db.mage.filter = "ADDON"; f.bountyOffset = 0; PT:RefreshUI()
    end)
    f.btnFilterPriced = makeButton(pMage, "", 390, 24, 90, 26, function()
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
    f.bountyEmpty = makeLabel(listFrame, "", 24, 110, 432, "GameFontHighlightSmall", C.muted, "CENTER")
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
            GameTooltip:SetText(self.bounty.sender .. " -> " .. PT:GetDestLabel(self.bounty.dest))
            GameTooltip:AddLine(PT:T("TIP_BOUNTY_LOC", self.bounty.location), 0.9, 0.9, 1)
            GameTooltip:AddLine(PT:T("TIP_BOUNTY_SRC", self.bounty.channel or "?"), 0.7, 0.75, 0.85)
            GameTooltip:AddLine("\"" .. self.bounty.raw .. "\"", 0.96, 0.77, 0.42, true)
            GameTooltip:AddLine(PT:T("TIP_BOUNTY_ACT"), 0.65, 0.7, 0.8)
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
    f.lblCockpitTitle = makeLabel(pMage, "", 498, 0, 150, "GameFontNormal", C.accent)
    f.btnDutyToggle = makeButton(pMage, "", 654, -4, 136, 22, function()
        PT:SetMageOnDuty(not PT.db.mage.onDuty)
    end)
    f.btnSoundToggle = makeButton(pMage, "", 796, -4, 100, 22, function()
        PT.db.mage.soundAlert = not PT.db.mage.soundAlert
        PT:RefreshUI()
    end)
    local dock = CreateFrame("Frame", nil, pMage, "BackdropTemplate")
    dock:SetPoint("TOPLEFT", 498, -24)
    dock:SetSize(398, 418)
    backdrop(dock, C.panel)

    f.jobIcon = makeIcon(dock, I.portal, 14, 14, 38)
    f.jobTitle = makeLabel(dock, "", 62, 14, 322, "GameFontNormal", C.text)
    f.jobSub = makeLabel(dock, "", 62, 34, 322, "GameFontHighlightSmall", C.muted)

    -- 4-Step Progress Bar
    f.stepBadges = {}
    for idx = 1, 4 do
        local sb = CreateFrame("Frame", nil, dock, "BackdropTemplate")
        sb:SetPoint("TOPLEFT", 14 + (idx - 1) * 94, -64)
        sb:SetSize(88, 24)
        backdrop(sb, C.bg)
        sb.lbl = makeLabel(sb, "", 4, 6, 80, "GameFontNormalSmall", C.muted, "CENTER")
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
    f.btnInvite = makeButton(dock, "", 14, 202, 182, 30, function()
        PT:InviteSelectedCustomer()
    end, I.party, true)
    f.btnWhisper = makeButton(dock, "", 204, 202, 180, 30, function()
        PT:WhisperSelectedCustomer()
    end, I.whisper)

    -- Secure 1-Click Cast Buttons (Combat-protected)
    f.lblOneClickHdr = makeLabel(dock, "", 14, 244, 370, "GameFontNormalSmall", C.muted)
    f.btnCastScroll = makeSecureButton(dock, "PortalTaxiScrollBtn", "", 14, 264, 182, 36, I.scroll, false)
    f.btnCastPortal = makeSecureButton(dock, "PortalTaxiCastBtn", "", 204, 264, 180, 36, I.portal, true)

    f.btnMarkDone = makeButton(dock, "", 14, 310, 214, 26, function()
        if PT.state.activeJob then
            PT:CompleteActiveJob(PT.state.activeJob.paidCopper or PT.state.activeJob.bounty.bountyCopper)
        end
    end, I.coin)
    f.btnAdTrade = makeButton(dock, "", 236, 310, 148, 26, function()
        PT:PostMageAd()
    end, I.chat)

    f.btnAutoWhisper = makeButton(dock, "", 14, 342, 370, 22, function()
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

    f.lblStatsTitle = makeLabel(pStats, "", 0, 0, 400, "GameFontNormal", C.accent)
    f.statsSummary = makeLabel(pStats, "", 0, 24, 600, "GameFontHighlightSmall", C.gold)
    f.btnStatsReset = makeButton(pStats, "", 716, 14, 180, 26, function()
        PT.db.stats = { trips = 0, earnedCopper = 0, history = {} }
        PT:RefreshUI()
    end)

    local statList = CreateFrame("Frame", nil, pStats, "BackdropTemplate")
    statList:SetPoint("TOPLEFT", 0, -52)
    statList:SetSize(896, 390)
    backdrop(statList, C.bg)
    f.statRows = {}
    f.statEmpty = makeLabel(statList, "", 20, 160, 856, "GameFontHighlightSmall", C.muted, "CENTER")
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
    self:ApplyLocaleToUI()
    f:Hide()
end

function PT:ApplyLocaleToUI()
    local f = self.ui
    if not f then return end
    f.lblSubtitle:SetText(self:T("SUBTITLE"))
    f.btnClose.text:SetText(self:T("CLOSE"))
    f.tabStats.text:SetText(self:T("TAB_STATS"))
    local pref = self:GetLocalePreference()
    local tag = pref == "AUTO" and (PT.LOCALE_CODES[self:GetActiveLocale()] or "EN") or (PT.LOCALE_CODES[pref] or "EN")
    f.btnLang.text:SetText(self:T("LANG_BTN", tag))

    f.lblCustStep1:SetText(self:T("CUST_STEP1"))
    if f.custLocCustom.placeholder then f.custLocCustom.placeholder:SetText(self:T("CUST_LOC_PH")) end
    f.btnCustRefresh.text:SetText(self:T("BTN_REFRESH"))
    f.lblCustStep2:SetText(self:T("CUST_STEP2"))
    f.lblCustStep3:SetText(self:T("CUST_STEP3"))
    f.lblPresetHint:SetText(self:T("CUST_PRESET_HINT"))
    f.lblCustomAmt:SetText(self:T("CUST_CUSTOM_AMT"))
    f.lblWordGold:SetText(self:T("WORD_GOLD"))
    f.lblWordSilver:SetText(self:T("WORD_SILVER"))
    f.btnSetBounty.text:SetText(self:T("BTN_SET"))
    f.lblCustStep4:SetText(self:T("CUST_STEP4"))
    f.lblPreviewHint:SetText(self:T("CUST_PREVIEW_HINT"))
    f.btnPostTaxi.text:SetText(self:T("BTN_POST_TAXI"))
    f.btnPostTrade.text:SetText(self:T("BTN_POST_TRADE"))
    f.mageEmpty:SetText(self:T("CUST_MAGE_EMPTY"))
    for _, mr in ipairs(f.mageRows) do
        mr.reqBtn.text:SetText(self:T("BTN_REQUEST"))
    end

    for _, card in ipairs(f.destCards or {}) do
        card.title:SetText(self:GetDestLabel(card.dest))
    end

    f.lblMageBoardTitle:SetText(self:T("MAGE_BOARD_TITLE"))
    f.mageDemoBtn.text:SetText(self:T("BTN_DEMO"))
    f.mageClearBtn.text:SetText(self:T("BTN_CLEAR"))
    if f.mageSearch.placeholder then f.mageSearch.placeholder:SetText(self:T("MAGE_SEARCH_PH")) end
    f.btnFilterAll.text:SetText(self:T("FILTER_ALL"))
    f.btnFilterAddon.text:SetText(self:T("FILTER_ADDON"))
    f.btnFilterPriced.text:SetText(self:T("FILTER_PRICED"))
    f.bountyEmpty:SetText(self:T("MAGE_EMPTY"))

    f.lblCockpitTitle:SetText(self:T("COCKPIT_TITLE"))
    for idx, sb in ipairs(f.stepBadges) do
        sb.lbl:SetText(self:T("STEP" .. idx))
    end
    f.btnInvite.text:SetText(self:T("BTN_INVITE"))
    f.btnWhisper.text:SetText(self:T("BTN_WHISPER"))
    f.lblOneClickHdr:SetText(self:T("ONECLICK_HDR"))
    f.btnCastScroll.text:SetText(self:T("BTN_SCROLL"))
    f.btnCastPortal.text:SetText(self:T("BTN_PORTAL"))
    f.btnMarkDone.text:SetText(self:T("BTN_DONE"))
    f.btnAdTrade.text:SetText(self:T("BTN_AD"))

    f.lblStatsTitle:SetText(self:T("STATS_TITLE"))
    f.btnStatsReset.text:SetText(self:T("STATS_RESET"))
    f.statEmpty:SetText(self:T("STATS_EMPTY"))

    self:RefreshUI()
end

function PT:BuildDestCards(refreshNamesOnly)
    local f = self.ui
    if not f then return end
    if f.destCardsBuilt then
        if refreshNamesOnly then
            for _, card in ipairs(f.destCards or {}) do
                card.title:SetText(self:GetDestLabel(card.dest))
            end
        end
        return
    end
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
        card.title = makeLabel(card, self:GetDestLabel(d), 6, 52, 128, "GameFontHighlightSmall", C.text, "CENTER")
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
        portalBtn.text:SetText(self:T("BTN_PORTAL_FMT", job.bounty.dest.shortLabel))
        if portalBtn.icon then portalBtn.icon:SetTexture(job.bounty.dest.icon or I.portal) end
    else
        portalBtn:SetAttribute("type", nil)
        portalBtn.text:SetText(self:T("BTN_PORTAL_MISSING"))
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
    f.chipRest.label:SetText(resting and self:T("CHIP_REST_OK", locText) or self:T("CHIP_REST_NO"))
    f.chipRest.label:SetTextColor(unpack(resting and C.green or C.red))

    if isMage then
        f.chipBags.label:SetText(self:T("CHIP_BAGS_MAGE", scrollCnt, runeCnt))
        f.chipBags.label:SetTextColor(unpack((scrollCnt > 0 and runeCnt > 0) and C.text or C.gold))
    else
        f.chipBags.label:SetText(self:T("CHIP_BAGS_CUST"))
        f.chipBags.label:SetTextColor(unpack(C.muted))
    end

    if chanId then
        f.chipChan.label:SetText(self:T("CHIP_CHAN_OK", PT.CHANNEL_NAME, chanId))
        f.chipChan.label:SetTextColor(unpack(C.green))
    else
        f.chipChan.label:SetText(self:T("CHIP_CHAN_JOIN", PT.CHANNEL_NAME))
        f.chipChan.label:SetTextColor(unpack(C.gold))
    end

    f.chipStats.label:SetText(self:T("CHIP_STATS", L.FormatMoney(self.db.stats.earnedCopper), self.db.stats.trips))
    f.chipStats.label:SetTextColor(unpack(C.gold))

    -- Tab-Buttons
    local activeTab = self.db.ui.activeTab or (isMage and "MAGE" or "CUSTOMER")
    f.tabCustomer.text:SetText((#self.state.mages > 0) and self:T("TAB_CUSTOMER_MAGES", #self.state.mages) or self:T("TAB_CUSTOMER"))
    f.tabMage.text:SetText(self:T("TAB_MAGE", #self.state.bounties))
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
        f.custRestNote:SetText(self:T(resting and "CUST_REST_OK_NOTE" or "CUST_REST_NO_NOTE"))
        f.custRestNote:SetTextColor(unpack(resting and C.green or C.red))

        for _, pb in ipairs(f.presetBtns) do
            local sel = (self.db.customer.bountyCopper == pb.copperVal)
            pb:SetBackdropBorderColor(unpack(sel and C.accent or C.edge))
            pb:SetBackdropColor(unpack(sel and { 0.24, 0.18, 0.42, 1 } or C.panel))
        end
        local profitEst = (self.db.customer.bountyCopper or 0) - matTotal
        f.custMarginHint:SetText(self:T("CUST_MARGIN_HINT", L.FormatMoney(matTotal), L.FormatMoneyColored(profitEst)))
        self:RefreshPreview()

        local ord = self.state.activeOrder
        if ord and ord.mageStatus then
            local statusDesc = (ord.mageStatus == "PORTING") and self:T("LIVE_PORTING")
                or (ord.mageStatus == "DONE" and self:T("LIVE_DONE") or self:T("LIVE_ACCEPTED"))
            f.custOrderStatus:SetText(self:T("CUST_ORDER_LIVE", ord.assignedMage or "?", statusDesc, ord.location, self:GetDestLabel(ord.dest)))
        elseif ord then
            f.custOrderStatus:SetText(self:T(
                "CUST_ORDER_ACTIVE",
                formatAge(ord.postedAt), ord.location, self:GetDestLabel(ord.dest), L.FormatMoneyColored(ord.bountyCopper),
                ord.assignedMage and (" -> " .. ord.assignedMage) or ""
            ))
        else
            f.custOrderStatus:SetText(self:T("CUST_ORDER_DEFAULT"))
        end

        -- Magier im Dienst Roster aktualisieren
        local mages = self.state.mages or {}
        f.custMageHeader:SetText(self:T("CUST_STEP5", #mages))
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
                local matBadge = (m.scrolls and m.scrolls > 0) and self:T("SCROLL_OK_TAG") or (m.scrolls == 0 and self:T("SCROLL_NONE_TAG") or "")
                mr.title:SetText((m.sender or "?") .. (m.isSelf and self:T("MAGE_SELF_TAG") or "") .. matBadge)
                local priceStr = (m.minCopper and m.minCopper > 0) and self:T("MIN_PRICE_AB", L.FormatMoney(m.minCopper, true)) or self:T("OBO_SHORT")
                mr.detail:SetText(string.format("%s  ·  %s  ·  %s", m.location or "?", priceStr, formatAge(m.seenAt)))
                setEnabledSafe(mr.reqBtn, not InCombatLockdown() and not L.ChatLocked())
            else
                mr:Hide()
            end
        end
    elseif activeTab == "MAGE" then
        local onDuty = not not self.db.mage.onDuty
        f.btnDutyToggle.text:SetText(self:T(onDuty and "DUTY_ON" or "DUTY_OFF"))
        f.btnDutyToggle.customEdge = onDuty and C.green or C.edge
        f.btnDutyToggle.customBg = onDuty and { 0.10, 0.28, 0.20, 1 } or C.panel
        f.btnDutyToggle:SetBackdropBorderColor(unpack(f.btnDutyToggle.customEdge))
        f.btnDutyToggle:SetBackdropColor(unpack(f.btnDutyToggle.customBg))
        setEnabledSafe(f.btnDutyToggle, isMage)

        local snd = not not self.db.mage.soundAlert
        f.btnSoundToggle.text:SetText(self:T(snd and "SOUND_ON" or "SOUND_OFF"))
        f.btnSoundToggle.customEdge = snd and C.accent or C.edge
        f.btnSoundToggle:SetBackdropBorderColor(unpack(f.btnSoundToggle.customEdge))

        local autoW = not not self.db.mage.autoWhisper
        f.btnAutoWhisper.text:SetText(self:T(autoW and "AUTOWHISPER_ON" or "AUTOWHISPER_OFF"))
        f.btnAutoWhisper.customEdge = autoW and C.accent or C.edge
        f.btnAutoWhisper:SetBackdropBorderColor(unpack(f.btnAutoWhisper.customEdge))

        local sortMode = self.db.mage.sortMode or "TIME"
        f.btnSortMode.text:SetText(sortMode == "PRICE" and self:T("SORT_PRICE") or (sortMode == "REST" and self:T("SORT_REST") or self:T("SORT_TIME")))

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
        f.bountyCounter:SetText(#filtered == 0 and self:T("COUNTER_NONE")
            or self:T("COUNTER_FMT", f.bountyOffset + 1, math.min(#filtered, f.bountyOffset + ROW_COUNT), #filtered))

        for i, row in ipairs(f.bountyRows) do
            local b = filtered[i + f.bountyOffset]
            row.bounty = b
            if b then
                row:Show()
                local sel = (self.state.selectedId == b.id)
                row.selBar:SetShown(sel)
                row.fill:SetColorTexture(sel and 0.22 or 0.08, sel and 0.17 or 0.095, sel and 0.35 or 0.14, sel and 1 or (i % 2 == 0 and 0.8 or 0.35))
                row.icon:SetTexture(b.dest.icon or I.portal)
                row.title:SetText(b.sender .. "  →  " .. self:GetDestLabel(b.dest))
                local restBadge = b.resting and self:T("TAG_INN_OK") or (b.restingUnknown and self:T("TAG_INN_UNKNOWN") or self:T("TAG_INN_NO"))
                row.detail:SetText(string.format("%s %s · %s · %s", restBadge, b.location, b.source == "addon" and "#PortalTaxi" or (b.channel or "Chat"), formatAge(b.seenAt)))
                if b.bountyCopper > 0 then
                    row.price:SetText(L.FormatMoneyColored(b.bountyCopper))
                    local net = b.bountyCopper - matTotal
                    row.profit:SetText((net >= 0 and "+" or "") .. L.FormatMoney(net) .. self:T("NET_SUFFIX"))
                    row.profit:SetTextColor(unpack(net >= 0 and C.green or C.red))
                else
                    row.price:SetText(self:T("PRICE_OBO"))
                    row.profit:SetText(self:T("CHAT_REQ"))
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
            f.jobTitle:SetText(b.sender .. "  →  " .. self:GetDestLabel(b.dest))
            f.jobSub:SetText(b.location .. self:T(b.resting and "RESTING_YES" or "RESTING_NO"))
            for idx, sb in ipairs(f.stepBadges) do
                local done = job.step > idx
                local curr = job.step == idx
                sb:SetBackdropBorderColor(unpack(done and C.green or (curr and C.accent or C.edge)))
                sb:SetBackdropColor(unpack(done and { 0.10, 0.24, 0.18, 1 } or (curr and { 0.24, 0.18, 0.42, 1 } or C.bg)))
                sb.lbl:SetTextColor(unpack(done and C.green or (curr and C.text or C.muted)))
            end
            local profit = (b.bountyCopper > 0) and (b.bountyCopper - matTotal) or nil
            f.jobDetails:SetText(self:T(
                "JOB_DETAILS_FMT",
                b.bountyCopper > 0 and L.FormatMoneyColored(b.bountyCopper) or self:T("NEGOTIABLE"),
                L.FormatMoney(matTotal),
                profit and L.FormatMoneyColored(profit) or "–",
                job.inParty and self:T("IN_PARTY") or (job.invited and self:T("INVITED") or self:T("NOT_INVITED")),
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
            f.jobTitle:SetText(self:T("JOB_NONE_TITLE"))
            f.jobSub:SetText(self:T("JOB_NONE_SUB"))
            for _, sb in ipairs(f.stepBadges) do
                sb:SetBackdropBorderColor(unpack(C.edge)); sb:SetBackdropColor(unpack(C.bg)); sb.lbl:SetTextColor(unpack(C.muted))
            end
            f.jobDetails:SetText(self:T("JOB_NONE_DETAILS"))
            setEnabledSafe(f.btnInvite, false); setEnabledSafe(f.btnWhisper, false)
            setEnabledSafe(f.btnCastScroll, false); setEnabledSafe(f.btnCastPortal, false); setEnabledSafe(f.btnMarkDone, false)
        end

        if not isMage then
            f.mageBagNote:SetText(self:T("BAG_NOT_MAGE"))
        elseif scrollCnt == 0 or runeCnt == 0 then
            f.mageBagNote:SetText(self:T("BAG_MISSING", scrollCnt, runeCnt))
        else
            f.mageBagNote:SetText(self:T("BAG_READY", scrollCnt, runeCnt))
        end
        self:UpdateSecureButtons()
    elseif activeTab == "STATS" then
        f.statsSummary:SetText(self:T("STATS_SUMMARY", self.db.stats.trips, L.FormatMoneyColored(self.db.stats.earnedCopper)))
        local hist = self.db.stats.history or {}
        f.statEmpty:SetShown(#hist == 0)
        for i, sr in ipairs(f.statRows) do
            local entry = hist[i]
            if entry then
                sr:Show()
                sr.fill:SetColorTexture(0.08, 0.095, 0.14, i % 2 == 0 and 0.8 or 0.35)
                local dest = PT.DEST_BY_CODE[entry.destCode]
                sr.icon:SetTexture(dest and dest.icon or I.portal)
                sr.title:SetText((entry.customer or "?") .. "  →  " .. (dest and self:GetDestLabel(dest) or entry.destLabel or "?"))
                sr.detail:SetText((entry.location or "?") .. "  ·  " .. (entry.at and date("%d.%m. %H:%M", entry.at) or ""))
                sr.price:SetText("+" .. L.FormatMoneyColored(entry.copper or 0))
            else
                sr:Hide()
            end
        end
    end

    f.statusText:SetText(self.state.status or self:T("STATUS_READY"))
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
        bar.text:SetText(self:T("TRADE_MAGE_HDR", L.FormatMoneyColored(expected)))
        if offered >= expected then
            bar.sub:SetText(self:T("TRADE_MAGE_OK", L.FormatMoney(offered)))
            bar.sub:SetTextColor(unpack(C.green))
        elseif offered > 0 then
            bar.sub:SetText(self:T("TRADE_MAGE_LOW", L.FormatMoney(offered)))
            bar.sub:SetTextColor(unpack(C.red))
        else
            bar.sub:SetText(self:T("TRADE_MAGE_WAIT"))
            bar.sub:SetTextColor(unpack(C.gold))
        end
    elseif order and order.bountyCopper > 0 then
        bar:Show()
        bar.text:SetWidth(174); bar.sub:SetWidth(174)
        bar.btn:Show()
        bar.text:SetText(self:T("TRADE_CUST_HDR", L.FormatMoneyColored(order.bountyCopper)))
        bar.sub:SetText(self:T("TRADE_CUST_DEST", self:GetDestLabel(order.dest)))
        bar.sub:SetTextColor(unpack(C.muted))
        bar.btn.text:SetText(self:T("TRADE_CUST_BTN", L.FormatMoney(order.bountyCopper, true)))
    else
        bar:Hide()
    end
end
