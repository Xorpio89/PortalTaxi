local _, PT = ...
local L = PT.Logic

PT.state = {
    bounties = {},      -- Liste aktiver Bounties (absteigend nach Zeitpunkt/Bounty)
    bountyById = {},
    selectedId = nil,
    mages = {},         -- Liste aktiver "Magier im Dienst"
    mageById = {},
    lastDutyBroadcast = 0,
    activeOrder = nil,  -- Eigene Kunden-Bestellung: { dest, bountyCopper, location, postedAt, assignedMage, mageStatus, mageLocation }
    activeJob = nil,    -- Angenommener Magier-Auftrag: { bounty, step, inParty, scrolled, paid, portalCast, startedAt }
    trade = {
        open = false,
        partner = nil,
        playerCopper = 0,
        targetCopper = 0,
        playerAccepted = false,
        targetAccepted = false,
    },
    status = "Bereit. Waehle Kunden-Bestellung oder das Magier Bounty-Board.",
}

function PT:Print(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffad92ffPortalTaxi:|r " .. tostring(text))
end

function PT:Notify(text)
    self.state.status = tostring(text)
    if self.RefreshUI then self:RefreshUI() end
end

function PT:IsMage()
    local _, classToken = UnitClass("player")
    return L.Public(classToken) == "MAGE"
end

function PT:GetPlayerFaction()
    return L.Public(UnitFactionGroup("player"))
end

function PT:GetChannelNumber(channelName)
    local id = GetChannelName and GetChannelName(channelName or PT.CHANNEL_NAME)
    id = L.Public(id)
    if type(id) == "number" and id > 0 then
        return id
    end
    return nil
end

function PT:GetTradeChannelNumber()
    -- Standard-Handelschannel auf Classic/Forever ist meist ID 2 oder heisst "Handel ..." / "Trade ..."
    if GetChannelList then
        local list = { GetChannelList() }
        for i = 1, #list, 3 do
            local id, name = L.Public(list[i]), L.Public(list[i + 1])
            if type(id) == "number" and type(name) == "string" then
                local lo = string.lower(name)
                if lo:find("^handel") or lo:find("^trade") then
                    return id
                end
            end
        end
    end
    return self:GetChannelNumber("Trade") or self:GetChannelNumber("Handel") or 2
end

function PT:JoinTaxiChannel()
    if self:GetChannelNumber() then return true end
    local join = JoinTemporaryChannel or JoinPermanentChannel or JoinChannelByName
    if type(join) ~= "function" then return false end
    local ok = pcall(join, PT.CHANNEL_NAME)
    C_Timer.After(1.0, function()
        if PT.RefreshUI then PT:RefreshUI() end
    end)
    return ok
end

function PT:GetCurrentLocationText()
    local sub = L.Clean(GetSubZoneText and GetSubZoneText())
    local zone = L.Clean(GetRealZoneText and GetRealZoneText() or (GetZoneText and GetZoneText()))
    local text = ""
    if sub ~= "" and zone ~= "" and sub ~= zone then
        text = sub .. " - " .. zone
    elseif zone ~= "" then
        text = zone
    elseif sub ~= "" then
        text = sub
    else
        text = "Unbekannter Ort"
    end
    -- Klammern entfernen damit unser Chat-Parser Ort & (Gasthaus)-Tag eindeutig trennt
    return (text:gsub("[%(%)]", ""))
end

function PT:GetMaterialCosts()
    local scrollPrice, runePrice = nil, nil
    if Auctionator and Auctionator.API and Auctionator.API.v1 and Auctionator.API.v1.GetAuctionPriceByItemID then
        local ok1, p1 = pcall(Auctionator.API.v1.GetAuctionPriceByItemID, "PortalTaxi", PT.SCROLL_ITEM)
        local ok2, p2 = pcall(Auctionator.API.v1.GetAuctionPriceByItemID, "PortalTaxi", PT.RUNE_ITEM)
        if ok1 and type(p1) == "number" and p1 > 0 then scrollPrice = p1 end
        if ok2 and type(p2) == "number" and p2 > 0 then runePrice = p2 end
    end
    -- Fallback falls kein Auctionator-Scan vorliegt (typische Forever-Richtwerte / Haendlerpreise)
    local hasLive = (scrollPrice ~= nil or runePrice ~= nil)
    scrollPrice = scrollPrice or 1000
    runePrice = runePrice or 2000
    return scrollPrice, runePrice, (scrollPrice + runePrice), hasLive
end

function PT:OpenChatWithText(line)
    if InCombatLockdown() then
        self:Notify("Im Kampf kann kein Chat-Entwurf geoeffnet werden.")
        return false
    end
    if L.ChatLocked() then
        self:Notify("Chat-Eingabe ist momentan vom Client gesperrt.")
        return false
    end
    local open = (ChatFrameUtil and ChatFrameUtil.OpenChat) or ChatFrame_OpenChat
    if type(open) ~= "function" then
        self:Print("Kopiere in den Chat: " .. tostring(line))
        return false
    end
    C_Timer.After(0, function()
        pcall(open, line, DEFAULT_CHAT_FRAME)
    end)
    return true
end

function PT:PostCustomerOrder(useTradeChannel)
    local dest = PT.DEST_BY_CODE[self.db.customer.destCode] or PT.DESTINATIONS[1]
    local bountyCopper = tonumber(self.db.customer.bountyCopper) or 15000
    if bountyCopper <= 0 then
        return self:Notify("Bitte erst einen gueltigen Bounty-Betrag waehlen (> 0).")
    end
    local resting = not not L.Public(IsResting and IsResting())
    local customLoc = self.ui and self.ui.custLocCustom and (L.Clean(self.ui.custLocCustom:GetText()):gsub("[%(%)]", "")) or ""
    local loc = (customLoc ~= "" and customLoc) or self:GetCurrentLocationText()
    local body = L.BuildOrderMessage(loc, dest, bountyCopper, resting)

    local prefix = ""
    if useTradeChannel then
        local tid = self:GetTradeChannelNumber()
        prefix = "/" .. tostring(tid) .. " "
    else
        local cid = self:GetChannelNumber()
        if not cid then
            self:JoinTaxiChannel()
            cid = self:GetChannelNumber()
        end
        prefix = cid and ("/" .. tostring(cid) .. " ") or ("/" .. tostring(self:GetTradeChannelNumber()) .. " ")
    end

    self.state.activeOrder = {
        dest = dest,
        bountyCopper = bountyCopper,
        location = loc,
        resting = resting,
        postedAt = GetTime(),
    }

    if self:OpenChatWithText(prefix .. body) then
        if not resting then
            self:Notify("Entwurf geoeffnet — ACHTUNG: Du bist aktuell NICHT in einem Gasthaus! Bitte Enter druecken oder erst ins Inn gehen.")
        else
            self:Notify("Bounty-Entwurf in der Chatzeile geoeffnet! Einfach Enter druecken zum Senden.")
        end
    end
end

function PT:PostMageAd()
    local tid = self:GetTradeChannelNumber()
    local minPrice = L.FormatMoney(self.db.mage.adCopper or 15000, false)
    local loc = self:GetCurrentLocationText()
    local msg = string.format(
        "/%d [PortalTaxi] Magier im Dienst in %s (Rolle des Schwellenuebergangs bereit)! Port ins Gasthaus + Portal ab %s – /pt oder whisper!",
        tid,
        loc,
        minPrice
    )
    if #msg > 255 then
        msg = string.format("/%d [PortalTaxi] Mage-Taxi bereit (Rolle des Schwellenuebergangs)! Port ins Gasthaus + Portal SW/IF/Darnassus ab %s!", tid, minPrice)
    end
    if self:OpenChatWithText(msg) then
        self:Notify("Mage-Werbung fuer /" .. tid .. " geoeffnet — mit Enter absenden.")
    end
end

function PT:AddOrUpdateBounty(entry)
    if not entry or not entry.id then return end
    local existing = self.state.bountyById[entry.id]
    if existing then
        existing.location = entry.location
        existing.resting = entry.resting
        if entry.bountyCopper > 0 then existing.bountyCopper = entry.bountyCopper end
        existing.source = entry.source
        existing.channel = entry.channel
        existing.raw = entry.raw
        existing.seenAt = entry.seenAt or GetTime()
    else
        self.state.bountyById[entry.id] = entry
        table.insert(self.state.bounties, 1, entry)
    end
    if not self.state.selectedId then
        self.state.selectedId = entry.id
    end
    self:PruneBounties()
    if self.RefreshUI then self:RefreshUI() end
end

function PT:PruneBounties()
    local now = GetTime()
    local kept = {}
    local byId = {}
    for _, b in ipairs(self.state.bounties) do
        if (now - (b.seenAt or 0)) <= PT.BOUNTY_TTL then
            kept[#kept + 1] = b
            byId[b.id] = b
        end
    end
    self.state.bounties = kept
    self.state.bountyById = byId
    if self.state.selectedId and not byId[self.state.selectedId] then
        self.state.selectedId = kept[1] and kept[1].id or nil
    end
end

function PT:GetSelectedBounty()
    if not self.state.selectedId then return nil end
    return self.state.bountyById[self.state.selectedId]
end

function PT:SelectBounty(bountyId)
    self.state.selectedId = bountyId
    local b = self:GetSelectedBounty()
    if b and (not self.state.activeJob or self.state.activeJob.bounty.id ~= b.id) then
        -- Bereite aktiven Job-Kontext vor (noch ohne Invite)
        self.state.activeJob = {
            bounty = b,
            step = 1,
            invited = false,
            inParty = self:IsPlayerInGroup(b.sender),
            scrolled = false,
            paid = false,
            portalCast = false,
            startedAt = GetTime(),
        }
        if self.state.activeJob.inParty then
            self.state.activeJob.step = 2
        end
    end
    if self.RefreshUI then self:RefreshUI() end
end

function PT:DismissBounty(bountyId)
    if not bountyId then return end
    for idx, item in ipairs(self.state.bounties) do
        if item.id == bountyId then
            table.remove(self.state.bounties, idx)
            self.state.bountyById[item.id] = nil
            break
        end
    end
    if self.state.selectedId == bountyId then
        self.state.selectedId = self.state.bounties[1] and self.state.bounties[1].id or nil
        if self.state.selectedId then
            self:SelectBounty(self.state.selectedId)
        else
            self.state.activeJob = nil
        end
    end
    if self.RefreshUI then self:RefreshUI() end
end

function PT:CycleMageSort()
    local cur = self.db and self.db.mage and self.db.mage.sortMode or "TIME"
    if cur == "TIME" then
        self.db.mage.sortMode = "PRICE"
    elseif cur == "PRICE" then
        self.db.mage.sortMode = "REST"
    else
        self.db.mage.sortMode = "TIME"
    end
    if self.RefreshUI then self:RefreshUI() end
end

function PT:ClearBounties()
    self.state.bounties = {}
    self.state.bountyById = {}
    self.state.selectedId = nil
    self.state.activeJob = nil
    self.state.mages = {}
    self.state.mageById = {}
    self:Notify("Bounty- & Magier-Liste geleert.")
end

function PT:AddOrUpdateMage(entry)
    if not entry or not entry.id then return end
    local existing = self.state.mageById[entry.id]
    if existing then
        existing.sender = entry.sender or existing.sender
        existing.location = entry.location or existing.location
        if entry.minCopper and entry.minCopper > 0 then existing.minCopper = entry.minCopper end
        if entry.scrolls ~= nil then existing.scrolls = entry.scrolls end
        if entry.runes ~= nil then existing.runes = entry.runes end
        existing.source = entry.source or existing.source
        existing.channel = entry.channel or existing.channel
        existing.isSelf = entry.isSelf or existing.isSelf
        existing.onDuty = true
        existing.seenAt = entry.seenAt or GetTime()
    else
        self.state.mageById[entry.id] = entry
        table.insert(self.state.mages, 1, entry)
    end
    self:PruneMages()
    if self.RefreshUI then self:RefreshUI() end
end

function PT:RemoveMage(mageId)
    if not mageId or not self.state.mageById[mageId] then return end
    self.state.mageById[mageId] = nil
    for idx, m in ipairs(self.state.mages) do
        if m.id == mageId then
            table.remove(self.state.mages, idx)
            break
        end
    end
    if self.RefreshUI then self:RefreshUI() end
end

function PT:PruneMages()
    local now = GetTime()
    local kept = {}
    local byId = {}
    for _, m in ipairs(self.state.mages) do
        local ttl = m.source == "demo" and PT.BOUNTY_TTL or PT.MAGE_TTL
        if (now - (m.seenAt or 0)) <= ttl then
            kept[#kept + 1] = m
            byId[m.id] = m
        end
    end
    self.state.mages = kept
    self.state.mageById = byId
end

function PT:BroadcastMageDuty(forceOff)
    if not self.db or not self:IsMage() then return end
    local onDuty = (not forceOff) and (not not self.db.mage.onDuty)
    local myName = L.Public(UnitName("player")) or "Ich"
    local selfId = string.lower(L.ShortName(myName))

    if onDuty then
        local loc = self:GetCurrentLocationText()
        local scrolls = L.GetItemCountSafe(PT.SCROLL_ITEM)
        local runes = L.GetItemCountSafe(PT.RUNE_ITEM)
        local minCopper = tonumber(self.db.mage.adCopper) or 15000
        self:AddOrUpdateMage({
            id = selfId,
            sender = myName,
            location = loc,
            minCopper = minCopper,
            scrolls = scrolls,
            runes = runes,
            source = "addon",
            channel = "Im Dienst",
            isSelf = true,
            onDuty = true,
            seenAt = GetTime(),
        })
    else
        self:RemoveMage(selfId)
    end

    if L.ChatLocked() or not C_ChatInfo or not C_ChatInfo.SendAddonMessage then return end
    local payload = L.BuildDutyAddonMessage(
        onDuty,
        self:GetCurrentLocationText(),
        self.db.mage.adCopper or 15000,
        L.GetItemCountSafe(PT.SCROLL_ITEM),
        L.GetItemCountSafe(PT.RUNE_ITEM),
        self:GetPlayerFaction()
    )
    local cid = self:GetChannelNumber()
    if cid then
        pcall(C_ChatInfo.SendAddonMessage, PT.ADDON_PREFIX, payload, "CHANNEL", cid)
    end
    if IsInGuild and IsInGuild() then
        pcall(C_ChatInfo.SendAddonMessage, PT.ADDON_PREFIX, payload, "GUILD")
    end
    self.state.lastDutyBroadcast = GetTime()
end

function PT:SetMageOnDuty(flag)
    if not self.db then return end
    if flag and not self:IsMage() then
        return self:Notify("Nur Magier koennen den Dienst-Status aktivieren.")
    end
    self.db.mage.onDuty = not not flag
    self:BroadcastMageDuty(not self.db.mage.onDuty)
    self:Notify(self.db.mage.onDuty
        and "Magier-Status: IM DIENST ✓ (fuer Kunden im Taxi-Tab sichtbar)."
        or "Magier-Status: Feierabend / Offline.")
end

function PT:SendJobStatusWhisper(targetName, status, destCode)
    if not targetName or targetName == "" or L.ChatLocked() then return end
    if not C_ChatInfo or not C_ChatInfo.SendAddonMessage then return end
    local target = L.ShortName(targetName)
    if target == "" then return end
    local payload = L.BuildJobAddonMessage(status, destCode, self:GetCurrentLocationText())
    pcall(C_ChatInfo.SendAddonMessage, PT.ADDON_PREFIX, payload, "WHISPER", target)
end

function PT:RequestMageTaxi(mage)
    if not mage or not mage.sender then return end
    if InCombatLockdown() then return self:Notify("Im Kampf nicht moeglich.") end
    if L.ChatLocked() then return self:Notify("Whisper ist momentan vom Client gesperrt.") end
    local dest = PT.DEST_BY_CODE[self.db.customer.destCode] or PT.DESTINATIONS[1]
    local bountyCopper = tonumber(self.db.customer.bountyCopper) or 15000
    local resting = not not L.Public(IsResting and IsResting())
    local customLoc = self.ui and self.ui.custLocCustom and (L.Clean(self.ui.custLocCustom:GetText()):gsub("[%(%)]", "")) or ""
    local loc = (customLoc ~= "" and customLoc) or self:GetCurrentLocationText()
    local msg = L.BuildMageRequestWhisper(loc, dest, bountyCopper, resting)

    self.state.activeOrder = {
        dest = dest,
        bountyCopper = bountyCopper,
        location = loc,
        resting = resting,
        postedAt = GetTime(),
        assignedMage = mage.sender,
    }
    if self.RefreshUI then self:RefreshUI() end

    if ChatFrameUtil and ChatFrameUtil.SendTellWithMessage then
        C_Timer.After(0, function()
            pcall(ChatFrameUtil.SendTellWithMessage, mage.sender, msg)
        end)
        self:Notify("Anfrage an Magier " .. mage.sender .. " geoeffnet — mit Enter absenden.")
    elseif ChatFrame_SendTell then
        C_Timer.After(0, function()
            pcall(ChatFrame_SendTell, mage.sender)
            local open = (ChatFrameUtil and ChatFrameUtil.OpenChat) or ChatFrame_OpenChat
            if open then pcall(open, msg, DEFAULT_CHAT_FRAME) end
        end)
        self:Notify("Anfrage an Magier " .. mage.sender .. " geoeffnet — mit Enter absenden.")
    end
end

function PT:InjectDemoBounties()
    local now = GetTime()
    local isHorde = self:GetPlayerFaction() == "Horde"
    local d1 = PT.DEST_BY_CODE[isHorde and "OG" or "SW"]
    local d2 = PT.DEST_BY_CODE[isHorde and "UC" or "IF"]
    local d3 = PT.DEST_BY_CODE[isHorde and "TB" or "DARN"]
    self:AddOrUpdateBounty({
        id = "Demojaeger:1",
        sender = "Kaelen Frostwind",
        location = "Everlook - Winterquell",
        resting = true,
        dest = d1,
        bountyCopper = 20000,
        source = "addon",
        channel = PT.CHANNEL_NAME,
        raw = "[PortalTaxi] Everlook - Winterquell (Gasthaus) -> " .. d1.label .. " | Bounty: 2g | Inv fuer Rolle!",
        seenAt = now - 18,
    })
    self:AddOrUpdateBounty({
        id = "Demojaeger:2",
        sender = "Bramwell Steel",
        location = "Booty Bay - Schlingendorntal",
        resting = true,
        dest = d2,
        bountyCopper = 15000,
        source = "addon",
        channel = PT.CHANNEL_NAME,
        raw = "[PortalTaxi] Booty Bay - Schlingendorntal (Gasthaus) -> " .. d2.label .. " | Bounty: 1g 50s | Inv fuer Rolle!",
        seenAt = now - 65,
    })
    self:AddOrUpdateBounty({
        id = "Demojaeger:3",
        sender = "Lyrath Moon",
        location = "Gadgetzan - Tanaris",
        resting = true,
        dest = d3,
        bountyCopper = 25000,
        source = "chat",
        channel = "Handel",
        raw = "wtb port nach " .. d3.label .. " zahle 2g 50s bin in Gadgetzan",
        seenAt = now - 142,
    })
    self:AddOrUpdateMage({
        id = "demo:lyra",
        sender = "Archmage Lyra",
        location = "Sturmwind - Magierviertel",
        minCopper = 15000,
        scrolls = 8,
        runes = 14,
        source = "demo",
        channel = "Im Dienst",
        onDuty = true,
        seenAt = now - 12,
    })
    self:AddOrUpdateMage({
        id = "demo:torin",
        sender = "Magister Torin",
        location = "Eisenschmiede - Mystikerviertel",
        minCopper = 20000,
        scrolls = 4,
        runes = 9,
        source = "demo",
        channel = "Im Dienst",
        onDuty = true,
        seenAt = now - 40,
    })
    self:SelectBounty("Demojaeger:1")
    self:Notify("3 Test-Bounties & 2 Test-Magier geladen. Du kannst alle Tabs durchklicken.")
end

function PT:IsPlayerInGroup(fullName)
    if not fullName or fullName == "" then return false end
    local targetLower = string.lower(L.ShortName(fullName))
    local count = GetNumGroupMembers and GetNumGroupMembers() or 0
    if count <= 1 then return false end
    local prefix = IsInRaid() and "raid" or "party"
    local maxIdx = IsInRaid() and count or (count - 1)
    for i = 1, maxIdx do
        local u = prefix .. i
        if UnitExists(u) then
            local name, realm = UnitName(u)
            name = L.Public(name)
            if name then
                local full = realm and realm ~= "" and (name .. "-" .. realm) or name
                if string.lower(L.ShortName(full)) == targetLower then
                    return true, u
                end
            end
        end
    end
    return false
end

function PT:InviteSelectedCustomer()
    local b = self:GetSelectedBounty()
    if not b then return self:Notify("Bitte erst einen Auftrag aus der Liste waehlen.") end
    if InCombatLockdown() then return self:Notify("Im Kampf nicht moeglich.") end
    if not self.state.activeJob or self.state.activeJob.bounty.id ~= b.id then
        self:SelectBounty(b.id)
    end
    local inv = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
    if type(inv) == "function" then
        pcall(inv, b.sender)
        self.state.activeJob.invited = true
        self:SendJobStatusWhisper(b.sender, "ACCEPTED", b.dest.code)
        self:Notify("Einladung an " .. b.sender .. " gesendet. Sobald er annimmt: Rolle nutzen!")
        if self.db.mage.autoWhisper then
            self:WhisperSelectedCustomer()
        end
    else
        self:Notify("InviteUnit nicht verfuegbar. Lade " .. b.sender .. " manuell ein.")
    end
end

function PT:WhisperSelectedCustomer()
    local b = self:GetSelectedBounty()
    if not b then return self:Notify("Bitte erst einen Auftrag waehlen.") end
    if InCombatLockdown() then return self:Notify("Im Kampf nicht moeglich.") end
    if L.ChatLocked() then return self:Notify("Whisper ist momentan vom Client gesperrt.") end
    local priceStr = b.bountyCopper > 0 and L.FormatMoney(b.bountyCopper) or "abgemachtem Preis"
    local msg = string.format(
        "Hi! Bin mit PortalTaxi unterwegs zu dir (%s) fuer Portal nach %s (%s). Bitte im Gasthaus bleiben – Einladung ist raus!",
        b.location or "Gasthaus",
        b.dest.label,
        priceStr
    )
    if ChatFrameUtil and ChatFrameUtil.SendTellWithMessage then
        C_Timer.After(0, function()
            pcall(ChatFrameUtil.SendTellWithMessage, b.sender, msg)
        end)
        self:Notify("Whisper an " .. b.sender .. " geoeffnet — mit Enter absenden.")
    elseif ChatFrame_SendTell then
        C_Timer.After(0, function()
            pcall(ChatFrame_SendTell, b.sender)
            local open = (ChatFrameUtil and ChatFrameUtil.OpenChat) or ChatFrame_OpenChat
            if open then pcall(open, msg, DEFAULT_CHAT_FRAME) end
        end)
        self:Notify("Whisper an " .. b.sender .. " geoeffnet — mit Enter absenden.")
    else
        self:Notify("Whisper-API nicht verfuegbar. Nutze /w \"" .. b.sender .. "\" manuell.")
    end
end

function PT:SyncJobProgress()
    local job = self.state.activeJob
    if not job then return end
    local inParty = self:IsPlayerInGroup(job.bounty.sender)
    job.inParty = inParty
    if job.portalCast then
        job.step = 5
    elseif job.paid then
        job.step = 4
    elseif job.scrolled then
        job.step = 3
    elseif inParty then
        job.step = math.max(job.step, 2)
    end
end

function PT:CompleteActiveJob(earnedCopper)
    local job = self.state.activeJob
    if not job or job.counted then return end
    job.counted = true
    job.step = 5
    local gain = tonumber(earnedCopper) or job.bounty.bountyCopper or 0
    self.db.stats.trips = (self.db.stats.trips or 0) + 1
    self.db.stats.earnedCopper = (self.db.stats.earnedCopper or 0) + gain
    table.insert(self.db.stats.history, 1, {
        at = time(),
        customer = job.bounty.sender,
        location = job.bounty.location,
        destCode = job.bounty.dest.code,
        destLabel = job.bounty.dest.label,
        copper = gain,
    })
    while #self.db.stats.history > 50 do
        table.remove(self.db.stats.history)
    end
    -- Auftrag aus offener Liste entfernen
    for idx, item in ipairs(self.state.bounties) do
        if item.id == job.bounty.id then
            table.remove(self.state.bounties, idx)
            self.state.bountyById[item.id] = nil
            break
        end
    end
    self:Notify(string.format("Fahrt nach %s abgeschlossen! (+%s)", job.bounty.dest.label, L.FormatMoney(gain)))
end

function PT:InsertTradeBounty(overrideCopper)
    if not self.state.trade.open then return end
    local copper = tonumber(overrideCopper)
        or (self.state.activeOrder and self.state.activeOrder.bountyCopper)
        or self.db.customer.bountyCopper
        or 0
    if copper > 0 and SetTradeMoney then
        SetTradeMoney(copper)
        self.state.trade.playerCopper = copper
        if self.RefreshTradeBar then self:RefreshTradeBar() end
    end
end

function PT:OnChatMessage(event, text, author, _, channelString, _, _, _, channelIndex, channelBaseName)
    text = L.Public(text)
    author = L.Public(author)
    if not text or not author then return end
    local myName = L.Public(UnitName("player"))
    if myName and string.lower(L.ShortName(author)) == string.lower(L.ShortName(myName)) then
        -- Eigene Test-/Bestellnachricht nicht doppelt als fremdes Bounty parsen
        return
    end
    local chanLabel = L.Clean(channelBaseName)
    if chanLabel == "" then chanLabel = L.Clean(channelString) end
    if event == "CHAT_MSG_YELL" then chanLabel = "Schreien"
    elseif event == "CHAT_MSG_SAY" then chanLabel = "Sagen"
    elseif event == "CHAT_MSG_GUILD" then chanLabel = "Gilde"
    elseif event == "CHAT_MSG_WHISPER" then chanLabel = "Whisper" end

    -- 1) Magier-Anzeigen erkennen ("Magier im Dienst" Roster fuer Kunden)
    local mageAd = L.ParseChatMageAd(text, author, chanLabel)
    if mageAd then
        if string.lower(chanLabel):find("portaltaxi", 1, true) then
            mageAd.source = "addon"
        end
        self:AddOrUpdateMage(mageAd)
        return
    end

    -- 2) Kunden-Bounties parsen
    local bounty = L.ParseChatBounty(text, author, chanLabel)
    if not bounty then return end

    -- Wenn wir in den Channel #PortalTaxi schauen, bevorzuge sauberen Addon-Tag
    if string.lower(chanLabel):find("portaltaxi", 1, true) then
        bounty.source = "addon"
    end
    self:AddOrUpdateBounty(bounty)

    if self:IsMage() and self.db.mage.soundAlert and bounty.source == "addon" and PlaySound then
        pcall(PlaySound, 8959) -- dezentes RaidWarning/Ping-Feedback falls an
    end
end

function PT:OnAddonMessage(prefix, rawMsg, distribution, sender)
    prefix = L.Public(prefix)
    if prefix ~= PT.ADDON_PREFIX then return end
    sender = L.Clean(sender)
    local myName = L.Public(UnitName("player"))
    if myName and string.lower(L.ShortName(sender)) == string.lower(L.ShortName(myName)) then
        return
    end
    local parsed = L.ParseAddonMessage(rawMsg, sender, distribution)
    if not parsed then return end

    if parsed.kind == "DUTY" then
        local myFaction = self:GetPlayerFaction()
        if parsed.faction and myFaction and parsed.faction ~= myFaction then
            return
        end
        local id = string.lower(L.ShortName(sender))
        if parsed.onDuty then
            parsed.id = id
            parsed.source = "addon"
            parsed.channel = "Im Dienst"
            self:AddOrUpdateMage(parsed)
        else
            self:RemoveMage(id)
        end
    elseif parsed.kind == "JOB" then
        if self.state.activeOrder then
            self.state.activeOrder.assignedMage = sender
            self.state.activeOrder.mageStatus = parsed.status
            self.state.activeOrder.mageLocation = parsed.location
            self.state.activeOrder.updatedAt = GetTime()
        end
        if parsed.status == "ACCEPTED" then
            self:Notify("Magier " .. sender .. " hat deinen Auftrag uebernommen und ist unterwegs!")
            if self.db.mage.soundAlert and PlaySound then pcall(PlaySound, 8959) end
        elseif parsed.status == "PORTING" then
            self:Notify("Magier " .. sender .. " portet jetzt mit Rolle des Schwellenuebergangs zu dir!")
        elseif parsed.status == "DONE" then
            self:Notify("Portal durch " .. sender .. " gestellt — gute Reise!")
        end
    end
end

function PT:Init()
    PortalTaxiDB = type(PortalTaxiDB) == "table" and PortalTaxiDB or {}
    self.db = PortalTaxiDB
    self.db.customer = type(self.db.customer) == "table" and self.db.customer or {}
    if not PT.DEST_BY_CODE[self.db.customer.destCode] then
        self.db.customer.destCode = (self:GetPlayerFaction() == "Horde") and "OG" or "SW"
    end
    if type(self.db.customer.bountyCopper) ~= "number" or self.db.customer.bountyCopper <= 0 then
        self.db.customer.bountyCopper = 15000 -- 1g 50s Standard
    end

    self.db.mage = type(self.db.mage) == "table" and self.db.mage or {}
    if not self.db.mage.filter then self.db.mage.filter = "ALL" end
    if not self.db.mage.sortMode then self.db.mage.sortMode = "TIME" end
    if type(self.db.mage.adCopper) ~= "number" then self.db.mage.adCopper = 15000 end
    if self.db.mage.soundAlert == nil then self.db.mage.soundAlert = true end
    if self.db.mage.onDuty == nil then self.db.mage.onDuty = false end
    if self.db.mage.autoWhisper == nil then self.db.mage.autoWhisper = false end

    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        pcall(C_ChatInfo.RegisterAddonMessagePrefix, PT.ADDON_PREFIX)
    end

    self.db.stats = type(self.db.stats) == "table" and self.db.stats or {}
    self.db.stats.trips = tonumber(self.db.stats.trips) or 0
    self.db.stats.earnedCopper = tonumber(self.db.stats.earnedCopper) or 0
    self.db.stats.history = type(self.db.stats.history) == "table" and self.db.stats.history or {}

    self.db.minimap = type(self.db.minimap) == "table" and self.db.minimap or { x = -0.78, y = 0.62, hide = false }
    self.db.ui = type(self.db.ui) == "table" and self.db.ui or {}
    if not self.db.ui.activeTab then
        self.db.ui.activeTab = self:IsMage() and "MAGE" or "CUSTOMER"
    end

    C_Item.RequestLoadItemDataByID(PT.SCROLL_ITEM)
    C_Item.RequestLoadItemDataByID(PT.RUNE_ITEM)

    if self.BuildUI then self:BuildUI() end
    if self.BuildTradeBar then self:BuildTradeBar() end
    if self.InitMinimap then self:InitMinimap() end

    -- Erst joinen wenn Allgemein (/1) schon verbunden ist, damit PortalTaxi nie Slot 1 belegt
    local function tryDelayedJoin(attempt)
        if PT:GetChannelNumber() then
            if PT:IsMage() and PT.db.mage.onDuty then
                PT:BroadcastMageDuty()
            end
            return
        end
        local ch1 = GetChannelName and L.Public(GetChannelName(1))
        if (type(ch1) == "number" and ch1 > 0) or attempt >= 3 then
            PT:JoinTaxiChannel()
            C_Timer.After(2.0, function()
                if PT:IsMage() and PT.db.mage.onDuty then
                    PT:BroadcastMageDuty()
                end
            end)
        else
            C_Timer.After(3.0, function() tryDelayedJoin(attempt + 1) end)
        end
    end
    C_Timer.After(4.0, function() tryDelayedJoin(1) end)

    if C_Timer and C_Timer.NewTicker then
        C_Timer.NewTicker(15, function()
            if not PT.db then return end
            PT:PruneBounties()
            PT:PruneMages()
            if PT:IsMage() and PT.db.mage.onDuty and (GetTime() - (PT.state.lastDutyBroadcast or 0)) >= 55 then
                PT:BroadcastMageDuty()
            end
            if PT.ui and PT.ui:IsShown() and PT.RefreshUI then
                PT:RefreshUI()
            end
        end)
    end

    self:Print("Bereit! v" .. PT.VERSION .. " · /pt zum Oeffnen (" .. (self:IsMage() and "Magier Bounty-Board" or "Kunden-Taxi") .. ").")
end

local ev = CreateFrame("Frame")
for _, eventName in ipairs({
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "PLAYER_UPDATE_RESTING",
    "ZONE_CHANGED",
    "ZONE_CHANGED_INDOORS",
    "ZONE_CHANGED_NEW_AREA",
    "BAG_UPDATE_DELAYED",
    "GROUP_ROSTER_UPDATE",
    "PLAYER_REGEN_ENABLED",
    "PLAYER_REGEN_DISABLED",
    "CHAT_MSG_CHANNEL",
    "CHAT_MSG_SAY",
    "CHAT_MSG_YELL",
    "CHAT_MSG_GUILD",
    "CHAT_MSG_WHISPER",
    "CHAT_MSG_ADDON",
    "TRADE_SHOW",
    "TRADE_MONEY_CHANGED",
    "TRADE_ACCEPT_UPDATE",
    "TRADE_CLOSED",
    "UNIT_SPELLCAST_SUCCEEDED",
    "UI_INFO_MESSAGE",
    "UI_SCALE_CHANGED",
}) do
    pcall(ev.RegisterEvent, ev, eventName)
end

ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9)
    if event == "PLAYER_LOGIN" then
        PT:Init()
        return
    end
    if not PT.db then return end

    if event == "CHAT_MSG_CHANNEL" or event == "CHAT_MSG_SAY" or event == "CHAT_MSG_YELL"
        or event == "CHAT_MSG_GUILD" or event == "CHAT_MSG_WHISPER" then
        PT:OnChatMessage(event, arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9)
    elseif event == "CHAT_MSG_ADDON" then
        PT:OnAddonMessage(arg1, arg2, arg3, arg4)
    elseif event == "GROUP_ROSTER_UPDATE" then
        PT:SyncJobProgress()
        if PT.RefreshUI then PT:RefreshUI() end
    elseif event == "TRADE_SHOW" then
        PT.state.trade.open = true
        PT.state.trade.partner = L.Public(UnitName and UnitName("NPC"))
        PT.state.trade.playerCopper = GetPlayerTradeMoney and (L.Public(GetPlayerTradeMoney()) or 0) or 0
        PT.state.trade.targetCopper = GetTargetTradeMoney and (L.Public(GetTargetTradeMoney()) or 0) or 0
        PT.state.trade.playerAccepted = false
        PT.state.trade.targetAccepted = false
        if PT.RefreshTradeBar then PT:RefreshTradeBar() end
    elseif event == "TRADE_MONEY_CHANGED" then
        PT.state.trade.playerCopper = GetPlayerTradeMoney and (L.Public(GetPlayerTradeMoney()) or 0) or 0
        PT.state.trade.targetCopper = GetTargetTradeMoney and (L.Public(GetTargetTradeMoney()) or 0) or 0
        if PT.RefreshTradeBar then PT:RefreshTradeBar() end
    elseif event == "TRADE_ACCEPT_UPDATE" then
        PT.state.trade.playerAccepted = (arg1 == 1)
        PT.state.trade.targetAccepted = (arg2 == 1)
        if PT.RefreshTradeBar then PT:RefreshTradeBar() end
    elseif event == "TRADE_CLOSED" then
        PT.state.trade.open = false
        if PT.RefreshTradeBar then PT:RefreshTradeBar() end
    elseif event == "UI_INFO_MESSAGE" then
        -- ERR_TRADE_COMPLETE pruefen
        if arg2 == ERR_TRADE_COMPLETE and PT.state.activeJob then
            local paidAmount = PT.state.trade.targetCopper or 0
            if paidAmount > 0 then
                PT.state.activeJob.paid = true
                PT.state.activeJob.paidCopper = paidAmount
                PT:SyncJobProgress()
                PT:Notify("Handel abgeschlossen (" .. L.FormatMoney(paidAmount) .. ") — jetzt Portal stellen!")
            end
        end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if L.Public(arg1) == "player" and PT.state.activeJob then
            local spellID = L.Public(arg3)
            local job = PT.state.activeJob
            -- Check ob Rolle (Item 213548) gecastet wurde (Name-Check) oder Portal-Spell der Zielstadt
            local spellName = spellID and L.GetSpellNameSafe(spellID) or ""
            if spellID == job.bounty.dest.spellID then
                job.portalCast = true
                PT:SendJobStatusWhisper(job.bounty.sender, "DONE", job.bounty.dest.code)
                PT:CompleteActiveJob(job.paidCopper or job.bounty.bountyCopper)
            elseif spellName ~= "" and (spellName:lower():find("schwellen", 1, true) or spellName:lower():find("liminal", 1, true)) then
                job.scrolled = true
                PT:SendJobStatusWhisper(job.bounty.sender, "PORTING", job.bounty.dest.code)
                PT:SyncJobProgress()
                PT:Notify("Zum Kunden geportet! Jetzt Bounty handeln & Portal stellen.")
            end
        end
    elseif event == "UI_SCALE_CHANGED" then
        if PT.InitMinimap then PT:InitMinimap() end
    else
        if PT.ui and PT.ui:IsShown() and PT.RefreshUI then
            PT:RefreshUI()
        end
    end
end)

SLASH_PORTALTAXI1 = "/pt"
SLASH_PORTALTAXI2 = "/portaltaxi"
SlashCmdList.PORTALTAXI = function(raw)
    raw = L.Clean(raw):lower()
    if raw == "demo" then
        PT:InjectDemoBounties()
        PT.db.ui.activeTab = "MAGE"
        if PT.ui then PT.ui:Show() end
        if PT.RefreshUI then PT:RefreshUI() end
    elseif raw == "minimap" then
        if PT.ToggleMinimap then PT:ToggleMinimap() end
    elseif raw == "join" then
        PT:JoinTaxiChannel()
        PT:Notify("Versuche Channel #" .. PT.CHANNEL_NAME .. " beizutreten...")
    elseif raw == "clear" then
        PT:ClearBounties()
    elseif raw == "duty" then
        if PT.db and PT.db.mage then
            PT:SetMageOnDuty(not PT.db.mage.onDuty)
        end
    elseif raw == "help" then
        PT:Print("Befehle: /pt | /pt duty (Im Dienst AN/AUS) | /pt demo | /pt join | /pt clear | /pt minimap")
    else
        if PT.Toggle then PT:Toggle() end
    end
end
