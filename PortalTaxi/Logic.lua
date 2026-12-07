local _, PT = ...

PT.VERSION = "1.2.0"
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

local UTF8_LOWER_MAP = {
    ["Ä"] = "ä", ["Ö"] = "ö", ["Ü"] = "ü",
    ["Á"] = "á", ["À"] = "à", ["Â"] = "â", ["Ã"] = "ã",
    ["É"] = "é", ["È"] = "è", ["Ê"] = "ê",
    ["Í"] = "í", ["Ì"] = "ì", ["Î"] = "î",
    ["Ó"] = "ó", ["Ò"] = "ò", ["Ô"] = "ô", ["Õ"] = "õ",
    ["Ú"] = "ú", ["Ù"] = "ù", ["Û"] = "û",
    ["Ç"] = "ç", ["Ñ"] = "ñ", ["Ё"] = "ё",
    ["А"] = "а", ["Б"] = "б", ["В"] = "в", ["Г"] = "г", ["Д"] = "д",
    ["Е"] = "е", ["Ж"] = "ж", ["З"] = "з", ["И"] = "и", ["Й"] = "й",
    ["К"] = "к", ["Л"] = "л", ["М"] = "м", ["Н"] = "н", ["О"] = "о",
    ["П"] = "п", ["Р"] = "р", ["С"] = "с", ["Т"] = "т", ["У"] = "у",
    ["Ф"] = "ф", ["Х"] = "х", ["Ц"] = "ц", ["Ч"] = "ч", ["Ш"] = "ш",
    ["Щ"] = "щ", ["Ъ"] = "ъ", ["Ы"] = "ы", ["Ь"] = "ь", ["Э"] = "э",
    ["Ю"] = "ю", ["Я"] = "я",
}

function L.LowerUTF8(str)
    if type(str) ~= "string" then return "" end
    local s = string.lower(str)
    s = s:gsub("[\192-\255][\128-\191]+", function(ch)
        return UTF8_LOWER_MAP[ch] or ch
    end)
    return s
end

function L.Matches(text, search)
    if not search or search == "" then return true end
    return string.find(L.LowerUTF8(tostring(text or "")), L.LowerUTF8(search), 1, true) ~= nil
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
        label = "Stormwind",
        shortLabel = "SW",
        faction = "Alliance",
        spellID = 10059,
        icon = "Interface\\Icons\\Spell_Arcane_PortalStormWind",
        alwaysShow = true,
        aliases = { "sturmwind", "stormwind", "ventormenta", "ventobravo", "hurlevent", "roccavento", "штормград", "шторм", "sw" },
    },
    {
        code = "IF",
        label = "Ironforge",
        shortLabel = "IF",
        faction = "Alliance",
        spellID = 11416,
        icon = "Interface\\Icons\\Spell_Arcane_PortalIronForge",
        alwaysShow = true,
        aliases = { "ironforge", "eisenschmiede", "forjaz", "altaforja", "forgefer", "forgiardente", "стальгорн", "иф", "if" },
    },
    {
        code = "DARN",
        label = "Darnassus",
        shortLabel = "Darn",
        faction = "Alliance",
        spellID = 11419,
        icon = "Interface\\Icons\\Spell_Arcane_PortalDarnassus",
        alwaysShow = true,
        aliases = { "darnassus", "darna", "darn", "дарнас", "дарнасус" },
    },
    {
        code = "THER",
        label = "Theramore",
        shortLabel = "Thera",
        faction = "Alliance",
        spellID = 49360,
        icon = "Interface\\Icons\\Spell_Arcane_PortalTheramore",
        alwaysShow = false,
        aliases = { "theramore", "терамор" },
    },
    {
        code = "EXO",
        label = "Exodar",
        shortLabel = "Exo",
        faction = "Alliance",
        spellID = 32266,
        icon = "Interface\\Icons\\Spell_Arcane_PortalExodar",
        alwaysShow = false,
        aliases = { "exodar", "el exodar", "экзодар", "exo" },
    },
    {
        code = "OG",
        label = "Orgrimmar",
        shortLabel = "OG",
        faction = "Horde",
        spellID = 11417,
        icon = "Interface\\Icons\\Spell_Arcane_PortalOrgrimmar",
        alwaysShow = true,
        aliases = { "orgrimmar", "оргриммар", "оргри", "org", "og" },
    },
    {
        code = "UC",
        label = "Undercity",
        shortLabel = "UC",
        faction = "Horde",
        spellID = 11418,
        icon = "Interface\\Icons\\Spell_Arcane_PortalUnderCity",
        alwaysShow = true,
        aliases = { "undercity", "unterstadt", "entrañas", "entranas", "cidade baixa", "fossoyeuse", "sepulcra", "подгород", "андерсити", "uc" },
    },
    {
        code = "TB",
        label = "Thunder Bluff",
        shortLabel = "TB",
        faction = "Horde",
        spellID = 11420,
        icon = "Interface\\Icons\\Spell_Arcane_PortalThunderBluff",
        alwaysShow = true,
        aliases = { "thunder bluff", "thunderbluff", "donnerfels", "cima del trueno", "penhasco do trovão", "penhasco do trovao", "les pitons", "pitons du tonnerre", "picco del tuono", "громовой утес", "громовой утёс", "tb", "df" },
    },
    {
        code = "SM",
        label = "Silvermoon",
        shortLabel = "SM",
        faction = "Horde",
        spellID = 32267,
        icon = "Interface\\Icons\\Spell_Arcane_PortalSilvermoon",
        alwaysShow = false,
        aliases = { "silvermoon", "silbermond", "lunargenta", "luaprata", "lune-d'argent", "луносвет", "sm" },
    },
    {
        code = "DALA",
        label = "Dalaran",
        shortLabel = "Dala",
        faction = "Neutral",
        spellID = 53142,
        icon = "Interface\\Icons\\Spell_Arcane_PortalDalaran",
        alwaysShow = false,
        aliases = { "dalaran", "dala", "даларан" },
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
    local lo = L.LowerUTF8(L.Clean(token))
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
    local s = L.LowerUTF8(text):gsub(",", "."):gsub("%s+", " ")
    local total = 0
    local matched = false
    for num in s:gmatch("(%d+%.?%d*)%s*[gг]") do
        total = total + math.floor((tonumber(num) or 0) * 10000 + 0.5)
        matched = true
    end
    for num in s:gmatch("(%d+%.?%d*)%s*oro") do
        total = total + math.floor((tonumber(num) or 0) * 10000 + 0.5)
        matched = true
    end
    for num in s:gmatch("(%d+%.?%d*)%s*ouro") do
        total = total + math.floor((tonumber(num) or 0) * 10000 + 0.5)
        matched = true
    end
    for num in s:gmatch("(%d+)%s*[sс]") do
        total = total + (tonumber(num) or 0) * 100
        matched = true
    end
    for num in s:gmatch("(%d+)%s*[ck]") do
        total = total + (tonumber(num) or 0)
        matched = true
    end
    if not matched then
        return nil
    end
    return total > 0 and total or nil
end

function L.BuildOrderMessage(location, dest, bountyCopper, resting)
    local loc = L.Clean(location)
    if loc == "" then loc = PT:T("CHAT_REST_YES") end
    local destLabel = PT.GetDestLabel and PT:GetDestLabel(dest) or (dest and dest.label or "Stormwind")
    local priceStr = L.FormatMoney(bountyCopper, false)
    local restTag = resting and PT:T("CHAT_REST_YES") or PT:T("CHAT_REST_NO")
    local msg = string.format(PT:T("CHAT_ORDER"), loc, restTag, destLabel, priceStr)
    if #msg > 255 then
        msg = string.sub(msg, 1, 255)
    end
    return msg
end

function L.BuildMageRequestWhisper(location, dest, bountyCopper, resting)
    local loc = L.Clean(location)
    if loc == "" then loc = PT:T("CHAT_REST_YES") end
    local destLabel = PT.GetDestLabel and PT:GetDestLabel(dest) or (dest and dest.label or "Stormwind")
    local priceStr = (tonumber(bountyCopper) or 0) > 0 and L.FormatMoney(bountyCopper, false) or PT:T("NEGOTIABLE")
    local restTag = resting and PT:T("CHAT_REST_YES") or PT:T("CHAT_REST_WALK")
    local msg = string.format(PT:T("CHAT_MAGE_REQUEST"), loc, restTag, destLabel, priceStr)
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

    local lo = L.LowerUTF8(text)
    if lo:find("wtb ", 1, true) or lo:find("suche ", 1, true) or lo:find("need port", 1, true)
        or lo:find("busco port", 1, true) or lo:find("cerco port", 1, true) or lo:find("cherche port", 1, true)
        or lo:find("куплю порт", 1, true) or lo:find("нужен порт", 1, true) then
        return nil
    end

    local isPTAd = lo:find("[portaltaxi]", 1, true) and (
        lo:find("magier", 1, true) or lo:find("mage", 1, true) or lo:find("mago", 1, true) or lo:find("маг", 1, true)
        or lo:find("im dienst", 1, true) or lo:find("on duty", 1, true) or lo:find("en servicio", 1, true)
        or lo:find("de plantao", 1, true) or lo:find("en service", 1, true) or lo:find("in servizio", 1, true)
        or lo:find("на смене", 1, true) or lo:find("schwellen", 1, true) or lo:find("liminal", 1, true)
    )
    local isGenericMageAd = (lo:find("wts ", 1, true) and (lo:find("port", 1, true) or lo:find("порт", 1, true)))
        or lo:find("biete port", 1, true) or lo:find("verkaufe port", 1, true)
        or lo:find("selling port", 1, true) or lo:find("mage taxi service", 1, true)
        or lo:find("vendo port", 1, true) or lo:find("vend port", 1, true) or lo:find("продам порт", 1, true)

    if not isPTAd and not isGenericMageAd then return nil end

    local loc = text:match("[Ii]m Dienst in ([^|%(]+)")
        or text:match("[Oo]n Duty at ([^|%(]+)")
        or text:match("[Ee]n servicio en ([^|%(]+)")
        or text:match("[Dd]e plantao em ([^|%(]+)")
        or text:match("[Ee]n service a ([^|%(]+)")
        or text:match("[Ii]n servizio a ([^|%(]+)")
        or text:match("[Нн]а смене в ([^|%(]+)")
        or text:match("[Ii]n ([A-ZÄÖÜ%w%-']+%s?[A-ZÄÖÜ%w%-']*)")
        or (channelLabel or "Trade")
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
        channel = channelLabel or "Trade",
        raw = text,
        seenAt = GetTime(),
    }
end

local function isRestingTag(tag)
    if not tag or tag == "" then return true end
    local lo = L.LowerUTF8(tag)
    return lo:find("gasthaus", 1, true) ~= nil
        or lo:find("inn", 1, true) ~= nil
        or lo:find("rest", 1, true) ~= nil
        or lo:find("posada", 1, true) ~= nil
        or lo:find("estalagem", 1, true) ~= nil
        or lo:find("auberge", 1, true) ~= nil
        or lo:find("locanda", 1, true) ~= nil
        or lo:find("таверн", 1, true) ~= nil
end

local function matchAliasSafe(lo, alias)
    -- UTF-8 non-ASCII or >=4 char names use safe plain match; short codes like "sw"/"if"/"og" enforce word boundaries
    if alias:find("[\128-\255]") or #alias >= 4 then
        return lo:find(alias, 1, true) ~= nil
    end
    return lo:match("%f[%a]" .. alias .. "%f[%A]") ~= nil
end

-- Parst sowohl strukturierte [PortalTaxi]-Nachrichten als auch normale Trade/LFG-Anfragen in 7 Sprachen
function L.ParseChatBounty(text, sender, channelLabel)
    text = L.Clean(text)
    sender = L.Clean(sender)
    if text == "" or sender == "" then return nil end

    -- 1) Strukturiertes Format: [PortalTaxi] Booty Bay (Inn) -> Stormwind | Bounty: 1g 50s | ...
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
                resting = isRestingTag(restTag),
                dest = dest,
                bountyCopper = copper,
                source = "addon",
                channel = channelLabel or PT.CHANNEL_NAME,
                raw = text,
                seenAt = GetTime(),
            }
        end
    end

    -- 2) Hybrid-Scanner fuer normale Spieler im /2 Handelschat / Allgemein / LFG (DE/EN/ES/PT/FR/IT/RU)
    local lo = L.LowerUTF8(text)
    if lo:find("wts ", 1, true) or lo:find("biete port", 1, true) or lo:find("verkaufe port", 1, true)
        or lo:find("selling port", 1, true) or lo:find("mage taxi service", 1, true)
        or lo:find("vendo port", 1, true) or lo:find("vend port", 1, true) or lo:find("продам порт", 1, true)
        or lo:find("magier mit rolle", 1, true) or lo:find("mage-taxi", 1, true)
        or lo:find("magier im dienst", 1, true) or lo:find("im dienst in", 1, true)
        or lo:find("mage on duty", 1, true) or lo:find("mago en servicio", 1, true)
        or lo:find("mago de plantao", 1, true) or lo:find("mage en service", 1, true)
        or lo:find("mago in servizio", 1, true) or lo:find("маг на смене", 1, true) then
        return nil
    end

    local wantsPortal = lo:find("portal", 1, true) or lo:find("portail", 1, true) or lo:find("portale", 1, true) or lo:find("портал", 1, true)
        or lo:find("wtb port", 1, true) or lo:find("need port", 1, true)
        or lo:find("lf mage", 1, true) or lo:find("suche mage", 1, true) or lo:find("suche magier", 1, true)
        or lo:find("busco port", 1, true) or lo:find("necesito port", 1, true)
        or lo:find("compro port", 1, true) or lo:find("preciso port", 1, true)
        or lo:find("cherche port", 1, true) or lo:find("besoin port", 1, true)
        or lo:find("cerco port", 1, true) or lo:find("куплю порт", 1, true) or lo:find("нужен порт", 1, true) or lo:find("ищу мага", 1, true)
        or lo:find("schwellen", 1, true) or lo:find("liminal", 1, true) or lo:find("погранич", 1, true)
        or (lo:find("port ", 1, true) and (lo:find("nach ", 1, true) or lo:find("to ", 1, true) or lo:find("para ", 1, true) or lo:find("a ", 1, true) or lo:find("bitte", 1, true) or lo:find("pls", 1, true)))

    if not wantsPortal then return nil end

    local matchedDest = nil
    for _, d in ipairs(PT.DESTINATIONS) do
        for _, alias in ipairs(d.aliases) do
            if matchAliasSafe(lo, alias) then
                matchedDest = d
                break
            end
        end
        if matchedDest then break end
    end
    if not matchedDest then return nil end

    local copper = L.ParseMoney(lo) or 0
    local guessedLoc = "Chat (" .. (channelLabel or "General") .. ")"
    local fromSpot = text:match("[Vv]on%s+([A-ZÄÖÜ%w%-']+%s?[A-ZÄÖÜ%w%-']*)")
        or text:match("[Ff]rom%s+([A-Z%w%-']+%s?[A-Z%w%-']*)")
        or text:match("[Dd]esde%s+([A-ZÁÉÍÓÚÑ%w%-']+%s?[A-ZÁÉÍÓÚÑ%w%-']*)")
        or text:match("[Ii]n%s+([A-ZÄÖÜ%w%-']+%s?[A-ZÄÖÜ%w%-']*)")
    if fromSpot and #fromSpot >= 3 and #fromSpot <= 30 then
        guessedLoc = L.Clean(fromSpot)
    end

    local explicitlyResting = isRestingTag(lo) and (
        lo:find("gasthaus", 1, true) ~= nil or lo:find("inn", 1, true) ~= nil
        or lo:find("ruhebereich", 1, true) ~= nil or lo:find("resting", 1, true) ~= nil
        or lo:find("posada", 1, true) ~= nil or lo:find("estalagem", 1, true) ~= nil
        or lo:find("auberge", 1, true) ~= nil or lo:find("locanda", 1, true) ~= nil
        or lo:find("таверн", 1, true) ~= nil
    )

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
