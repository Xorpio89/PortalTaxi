local _, PT = ...

PT.VERSION = "1.1.0"
PT.CHANNEL_NAME = "PortalTaxi"
PT.ADDON_PREFIX = "PTAXI"
PT.SCROLL_ITEM = 213548 -- Rolle des Schwellenübergangs / Scroll of Liminal Passage
PT.RUNE_ITEM = 17032    -- Rune der Portale / Rune of Portals
PT.BOUNTY_TTL = 900     -- 15 Minuten Ablaufzeit für offene Aufträge
PT.MAGE_TTL = 180       -- 3 Minuten Timeout für Magier-Heartbeat im Dienst

PT.Logic = {}
local L = PT.Logic

function L.Public(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

function L.Clean(value)
    local v = L.Public(value)
    if v == nil then return "" end
    return tostring(v):gsub("[\r\n\t]", " "):gsub("|", ""):match("^%s*(.-)%s*$")
end

function L.ChatLocked()
    return C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown()
end

function L.Matches(text, search)
    if not search or search == "" then return true end
    return string.find(string.lower(tostring(text or "")), string.lower(search), 1, true) ~= nil
end

function L.SafeName(name)
    name = L.Public(name)
    return type(name) == "string" and name ~= "" and not name:find("[%c|/]")
end

function L.ShortName(name)
    name = L.Clean(name)
    return (name:gsub("%-[^%-]+$", ""))
end

function L.GetSpellNameSafe(spellID)
    if C_Spell and C_Spell.GetSpellName then
        local n = L.Public(C_Spell.GetSpellName(spellID))
        if n and n ~= "" then return n end
    end
    if GetSpellInfo then
        local n = L.Public(GetSpellInfo(spellID))
        if n and n ~= "" then return n end
    end
    return nil
end

function L.IsSpellKnownSafe(spellID)
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local ok, res = pcall(C_SpellBook.IsSpellKnown, spellID)
        if ok then return not not L.Public(res) end
    end
    if IsSpellKnown then
        local ok, res = pcall(IsSpellKnown, spellID)
        if ok then return not not L.Public(res) end
    end
    if IsPlayerSpell then
        local ok, res = pcall(IsPlayerSpell, spellID)
        if ok then return not not L.Public(res) end
    end
    return false
end

function L.GetItemCountSafe(itemID)
    if C_Item and C_Item.GetItemCount then
        return L.Public(C_Item.GetItemCount(itemID, false, false)) or 0
    elseif GetItemCount then
        return L.Public(GetItemCount(itemID, false)) or 0
    end
    return 0
end

-- Zielstädte (Allianz + Horde + optionale Forever/TBC/WotLK-Portale falls bekannt)
PT.DESTINATIONS = {
    {
        code = "SW",
        label = "Sturmwind",
        shortLabel = "SW",
        faction = "Alliance",
        spellID = 10059,
        icon = "Interface\\Icons\\Spell_Arcane_PortalStormWind",
        alwaysShow = true,
        aliases = { "sturmwind", "stormwind", "sw" },
    },
    {
        code = "IF",
        label = "Ironforge",
        shortLabel = "IF",
        faction = "Alliance",
        spellID = 11416,
        icon = "Interface\\Icons\\Spell_Arcane_PortalIronForge",
        alwaysShow = true,
        aliases = { "ironforge", "eisenschmiede", "if" },
    },
    {
        code = "DARN",
        label = "Darnassus",
        shortLabel = "Darn",
        faction = "Alliance",
        spellID = 11419,
        icon = "Interface\\Icons\\Spell_Arcane_PortalDarnassus",
        alwaysShow = true,
        aliases = { "darnassus", "darn", "darna" },
    },
    {
        code = "THER",
        label = "Theramore",
        shortLabel = "Thera",
        faction = "Alliance",
        spellID = 49360,
        icon = "Interface\\Icons\\Spell_Arcane_PortalTheramore",
        alwaysShow = false,
        aliases = { "theramore" },
    },
    {
        code = "EXO",
        label = "Exodar",
        shortLabel = "Exo",
        faction = "Alliance",
        spellID = 32266,
        icon = "Interface\\Icons\\Spell_Arcane_PortalExodar",
        alwaysShow = false,
        aliases = { "exodar", "exo" },
    },
    {
        code = "OG",
        label = "Orgrimmar",
        shortLabel = "OG",
        faction = "Horde",
        spellID = 11417,
        icon = "Interface\\Icons\\Spell_Arcane_PortalOrgrimmar",
        alwaysShow = true,
        aliases = { "orgrimmar", "og", "org" },
    },
    {
        code = "UC",
        label = "Undercity",
        shortLabel = "UC",
        faction = "Horde",
        spellID = 11418,
        icon = "Interface\\Icons\\Spell_Arcane_PortalUnderCity",
        alwaysShow = true,
        aliases = { "undercity", "unterstadt", "uc" },
    },
    {
        code = "TB",
        label = "Thunder Bluff",
        shortLabel = "TB",
        faction = "Horde",
        spellID = 11420,
        icon = "Interface\\Icons\\Spell_Arcane_PortalThunderBluff",
        alwaysShow = true,
        aliases = { "thunder bluff", "thunderbluff", "donnerfels", "tb", "df" },
    },
    {
        code = "SM",
        label = "Silbermond",
        shortLabel = "SM",
        faction = "Horde",
        spellID = 32267,
        icon = "Interface\\Icons\\Spell_Arcane_PortalSilvermoon",
        alwaysShow = false,
        aliases = { "silvermoon", "silbermond", "sm" },
    },
    {
        code = "DALA",
        label = "Dalaran",
        shortLabel = "Dala",
        faction = "Neutral",
        spellID = 53142,
        icon = "Interface\\Icons\\Spell_Arcane_PortalDalaran",
        alwaysShow = false,
        aliases = { "dalaran", "dala" },
    },
}

PT.DEST_BY_CODE = {}
for _, d in ipairs(PT.DESTINATIONS) do
    PT.DEST_BY_CODE[d.code] = d
end

function L.GetDestinationsForPlayer(faction, isMage)
    local out = {}
    for _, d in ipairs(PT.DESTINATIONS) do
        if d.faction == "Neutral" or not faction or d.faction == faction then
            if d.alwaysShow or (isMage and L.IsSpellKnownSafe(d.spellID)) then
                out[#out + 1] = d
            end
        end
    end
    return out
end

function L.ResolveDest(token)
    if not token or token == "" then return nil end
    local lo = string.lower(L.Clean(token))
    for _, d in ipairs(PT.DESTINATIONS) do
        if string.lower(d.code) == lo then return d end
        for _, alias in ipairs(d.aliases) do
            if lo == alias then return d end
        end
    end
    return nil
end

function L.FormatMoney(copper, compact)
    copper = math.floor(tonumber(copper) or 0)
    local neg = copper < 0
    copper = math.abs(copper)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. "g" end
    if s > 0 or (g > 0 and c > 0) then parts[#parts + 1] = s .. "s" end
    if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
    local res = table.concat(parts, compact and "" or " ")
    return neg and ("-" .. res) or res
end

function L.FormatMoneyColored(copper)
    copper = math.floor(tonumber(copper) or 0)
    local neg = copper < 0
    copper = math.abs(copper)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = "|cffffd700" .. g .. "g|r" end
    if s > 0 or (g > 0 and c > 0) then parts[#parts + 1] = "|cffc7c7cf" .. s .. "s|r" end
    if c > 0 or #parts == 0 then parts[#parts + 1] = "|cffeda55f" .. c .. "c|r" end
    return (neg and "|cffff5555-|r" or "") .. table.concat(parts, " ")
end

function L.ParseMoney(text)
    if type(text) ~= "string" then return nil end
    local s = string.lower(text):gsub(",", "."):gsub("%s+", " ")
    local total = 0
    local matched = false
    for num in s:gmatch("(%d+%.?%d*)%s*g") do
        total = total + math.floor((tonumber(num) or 0) * 10000 + 0.5)
        matched = true
    end
    for num in s:gmatch("(%d+)%s*s") do
        total = total + (tonumber(num) or 0) * 100
        matched = true
    end
    for num in s:gmatch("(%d+)%s*[ck]") do
        total = total + (tonumber(num) or 0)
        matched = true
    end
    if not matched then
        -- z. B. "biete 2" oder reine Zahl = Gold? Nur bei explizitem Kontext parsen, hier nil
        return nil
    end
    return total > 0 and total or nil
end

function L.BuildOrderMessage(location, dest, bountyCopper, resting)
    local loc = L.Clean(location)
    if loc == "" then loc = "Gasthaus" end
    local destLabel = dest and dest.label or "Sturmwind"
    local priceStr = L.FormatMoney(bountyCopper, false)
    local restTag = resting and "Gasthaus" or "unterwegs"
    local msg = string.format("[PortalTaxi] %s (%s) -> %s | Bounty: %s | Inv fuer Rolle!", loc, restTag, destLabel, priceStr)
    if #msg > 255 then
        msg = string.sub(msg, 1, 255)
    end
    return msg
end

function L.BuildMageRequestWhisper(location, dest, bountyCopper, resting)
    local loc = L.Clean(location)
    if loc == "" then loc = "Gasthaus" end
    local destLabel = dest and dest.label or "Sturmwind"
    local priceStr = (tonumber(bountyCopper) or 0) > 0 and L.FormatMoney(bountyCopper, false) or "Trinkgeld"
    local restTag = resting and "Gasthaus" or "unterwegs - gehe sofort ins Inn"
    local msg = string.format("[PortalTaxi] Hi! Stehe in %s (%s) und suche Portal nach %s fuer %s. Bist du frei fuer Rolle?", loc, restTag, destLabel, priceStr)
    if #msg > 255 then
        msg = string.sub(msg, 1, 255)
    end
    return msg
end

local function sanitizeField(value)
    return (L.Clean(value):gsub("[%^\r\n\t]", " "))
end

function L.BuildDutyAddonMessage(onDuty, location, minCopper, scrolls, runes, faction)
    return table.concat({
        "DUTY",
        onDuty and "1" or "0",
        PT.VERSION,
        sanitizeField(location),
        tostring(math.floor(tonumber(minCopper) or 0)),
        tostring(math.floor(tonumber(scrolls) or 0)),
        tostring(math.floor(tonumber(runes) or 0)),
        sanitizeField(faction or ""),
    }, "^")
end

function L.BuildJobAddonMessage(status, destCode, location)
    return table.concat({
        "JOB",
        sanitizeField(status or "ACCEPTED"),
        sanitizeField(destCode or ""),
        sanitizeField(location or ""),
    }, "^")
end

function L.ParseAddonMessage(rawMsg, sender, distribution)
    rawMsg = L.Public(rawMsg)
    sender = L.Clean(sender)
    if type(rawMsg) ~= "string" or rawMsg == "" or sender == "" then return nil end

    local parts = {}
    for part in (rawMsg .. "^"):gmatch("(.-)%^") do
        parts[#parts + 1] = L.Clean(part)
    end
    local kind = parts[1]
    if kind == "DUTY" then
        return {
            kind = "DUTY",
            sender = sender,
            onDuty = (parts[2] == "1"),
            version = parts[3] or "?",
            location = (parts[4] and parts[4] ~= "") and parts[4] or "Azeroth",
            minCopper = tonumber(parts[5]) or 0,
            scrolls = tonumber(parts[6]),
            runes = tonumber(parts[7]),
            faction = (parts[8] and parts[8] ~= "") and parts[8] or nil,
            distribution = distribution or "ADDON",
            seenAt = GetTime(),
        }
    elseif kind == "JOB" then
        return {
            kind = "JOB",
            sender = sender,
            status = parts[2] or "ACCEPTED",
            destCode = parts[3] or "",
            location = parts[4] or "",
            seenAt = GetTime(),
        }
    end
    return nil
end

function L.ParseChatMageAd(text, sender, channelLabel)
    text = L.Clean(text)
    sender = L.Clean(sender)
    if text == "" or sender == "" then return nil end

    local lo = string.lower(text)
    if lo:find("wtb ", 1, true) or lo:find("suche ", 1, true) or lo:find("need port", 1, true) then
        return nil
    end

    local isPTAd = lo:find("[portaltaxi]", 1, true) and (
        lo:find("magier", 1, true)
        or lo:find("mage-taxi", 1, true)
        or lo:find("im dienst", 1, true)
        or lo:find("rolle des schwellen", 1, true)
    )
    local isGenericMageAd = lo:find("wts ", 1, true) and lo:find("port", 1, true)
        or lo:find("biete port", 1, true)
        or lo:find("verkaufe port", 1, true)
        or lo:find("selling port", 1, true)
        or lo:find("mage taxi service", 1, true)

    if not isPTAd and not isGenericMageAd then return nil end

    local loc = text:match("[Ii]m Dienst in ([^|%(]+)") or text:match("[Ii]n ([A-ZÄÖÜ%w%-']+%s?[A-ZÄÖÜ%w%-']*)") or (channelLabel or "Handel")
    local minCopper = L.ParseMoney(lo) or 0

    return {
        id = string.lower(L.ShortName(sender)),
        sender = sender,
        location = L.Clean(loc),
        minCopper = minCopper,
        scrolls = nil,
        runes = nil,
        onDuty = true,
        source = isPTAd and "addon" or "chat",
        channel = channelLabel or "Handel",
        raw = text,
        seenAt = GetTime(),
    }
end

-- Parst sowohl strukturierte [PortalTaxi]-Nachrichten als auch normale Trade/LFG-Anfragen
function L.ParseChatBounty(text, sender, channelLabel)
    text = L.Clean(text)
    sender = L.Clean(sender)
    if text == "" or sender == "" then return nil end

    -- 1) Strukturiertes Format: [PortalTaxi] Booty Bay (Gasthaus) -> Sturmwind | Bounty: 1g 50s | Inv fuer Rolle!
    local loc, restTag, destRaw, priceRaw = text:match("^%[PortalTaxi%]%s*(.-)%s*%(([^)]+)%)%s*%->%s*(.-)%s*|%s*Bounty:%s*([^|]+)")
    if not loc then
        loc, destRaw, priceRaw = text:match("^%[PortalTaxi%]%s*(.-)%s*%->%s*(.-)%s*|%s*Bounty:%s*([^|]+)")
    end
    if loc and destRaw then
        local dest = L.ResolveDest(destRaw)
        if dest then
            local copper = L.ParseMoney(priceRaw) or 0
            return {
                id = sender .. ":" .. dest.code,
                sender = sender,
                location = L.Clean(loc),
                resting = not restTag or restTag:lower():find("gasthaus", 1, true) ~= nil or restTag:lower():find("inn", 1, true) ~= nil or restTag:lower():find("rest", 1, true) ~= nil,
                dest = dest,
                bountyCopper = copper,
                source = "addon",
                channel = channelLabel or PT.CHANNEL_NAME,
                raw = text,
                seenAt = GetTime(),
            }
        end
    end

    -- 2) Hybrid-Scanner fuer normale Spieler im /2 Handelschat / Allgemein / LFG
    local lo = string.lower(text)
    -- Ignoriere Verkaufs-Spam und Magier-Dienstmeldungen
    if lo:find("wts ", 1, true) or lo:find("biete port", 1, true) or lo:find("verkaufe port", 1, true)
        or lo:find("selling port", 1, true) or lo:find("mage taxi service", 1, true)
        or lo:find("magier mit rolle", 1, true) or lo:find("mage-taxi", 1, true)
        or lo:find("magier im dienst", 1, true) or lo:find("im dienst in", 1, true) then
        return nil
    end

    local wantsPortal = lo:find("portal", 1, true) or lo:find("wtb port", 1, true) or lo:find("need port", 1, true)
        or lo:find("lf mage", 1, true) or lo:find("suche mage", 1, true) or lo:find("suche magier", 1, true)
        or lo:find("schwellen", 1, true) or lo:find("liminal", 1, true)
        or (lo:find("port ", 1, true) and (lo:find("nach ", 1, true) or lo:find("to ", 1, true) or lo:find("bitte", 1, true) or lo:find("pls", 1, true)))

    if not wantsPortal then return nil end

    -- Finde gewuenschte Zielstadt im Text
    local matchedDest = nil
    for _, d in ipairs(PT.DESTINATIONS) do
        for _, alias in ipairs(d.aliases) do
            -- Wortgrenze prüfen damit "sw" nicht in "schwert" oder "if" nicht in "griff" matcht
            if lo:match("%f[%a]" .. alias .. "%f[%A]") then
                matchedDest = d
                break
            end
        end
        if matchedDest then break end
    end
    if not matchedDest then return nil end

    local copper = L.ParseMoney(lo) or 0
    -- Versuche Ort grob zu erkennen falls uebliche WoW-Orte genannt sind
    local guessedLoc = "Chat (" .. (channelLabel or "Allgemein") .. ")"
    local fromSpot = text:match("[Vv]on%s+([A-ZÄÖÜ%w%-']+%s?[A-ZÄÖÜ%w%-']*)") or text:match("[Ff]rom%s+([A-Z%w%-']+%s?[A-Z%w%-']*)")
        or text:match("[Ii]n%s+([A-ZÄÖÜ%w%-']+%s?[A-ZÄÖÜ%w%-']*)")
    if fromSpot and #fromSpot >= 3 and #fromSpot <= 30 then
        guessedLoc = L.Clean(fromSpot)
    end

    local explicitlyResting = (lo:find("gasthaus", 1, true) or lo:find("inn", 1, true)
        or lo:find("ruhebereich", 1, true) or lo:find("resting", 1, true)) ~= nil

    return {
        id = sender .. ":" .. matchedDest.code,
        sender = sender,
        location = guessedLoc,
        resting = explicitlyResting,
        restingUnknown = not explicitlyResting,
        dest = matchedDest,
        bountyCopper = copper,
        source = "chat",
        channel = channelLabel or "Chat",
        raw = text,
        seenAt = GetTime(),
    }
end
