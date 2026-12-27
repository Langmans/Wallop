-- A simulated WoW client, Forever or Classic Era: the API the addon and the Ace3 libraries touch, with
-- every value a test may want to vary exposed on the client object. NewClient() resets the globals
-- and loads the .toc's files (Ace3 included) into a fresh namespace, so tests never share state.
-- The load order and the .toc's metadata come from tests/helper.lua. Grow it with the addon: a new
-- call the addon makes gets its stand-in here, spec first.

-- What a hidden value looks like to the addon: only issecretvalue tells it apart.
SECRET = setmetatable({}, {
    __tostring = function()
        return "<secret>"
    end,
})

---A file's source as a release has it: the packager (BigWigsMods) comments out the lines
---between `--@debug@` and `--@end-debug@`, unless `dev` (a copy straight from the repository).
---The line count stays, so coverage still points at the right lines.
---@param file string
---@param dev boolean
---@return string
local function AsPackaged(file, dev)
    local handle = assert(io.open(file, "rb"))
    local source = handle:read("*a")
    handle:close()
    if dev or not source:find("--@debug@", 1, true) then return source end
    local lines, inDebug = {}, false
    for line in (source .. "\n"):gmatch("(.-)\r?\n") do
        if line:match("^%s*%-%-@end%-debug@") then
            inDebug = false
        elseif inDebug then
            line = "--" .. line
        elseif line:match("^%s*%-%-@debug@") then
            inDebug = true
        end
        lines[#lines + 1] = line
    end
    return table.concat(lines, "\n")
end

---Compiled once per run and kind of copy: a file's chunk runs again for every client, each time
---from the top.
---@type table<string, function>
local chunks = {}
---@param file string
---@param dev boolean
---@return function
local function Chunk(file, dev)
    local key = (dev and "dev:" or "release:") .. file
    chunks[key] = chunks[key] or assert(loadstring(AsPackaged(file, dev), "@" .. file))
    return chunks[key]
end

---Packs varargs with their count, nils included (Lua 5.1 has no table.pack).
local function pack(...)
    return { n = select("#", ...), ... }
end

-- WoW's Lua 5.1 passes xpcall's extra arguments on to the function, as Lua 5.2 does; plain 5.1
-- drops them. Ace3 relies on it (AceAddon calls OnInitialize as xpcall(func, handler, addon)).
local plainXpcall = xpcall
function xpcall(func, handler, ...)
    local args = pack(...)
    return plainXpcall(function()
        return func(unpack(args, 1, args.n))
    end, handler)
end

---@class TestClientOptions
---@field saved table? the saved variables as the saved file left them
---@field addonName string? the addon's folder name: every name it shows the game comes from it
---@field dev boolean? a copy straight from the repository: `--@debug@` blocks run
---@field era boolean? Classic Era instead of WoW: Forever; by default Forever when the addon has
---a Forever .toc
---@field locale string? the client's language, enUS by default
---@field elvui boolean? ElvUI is loaded
---@field addons table<string, string>? the other addons that are on, name -> title

---@param opts TestClientOptions?
function NewClient(opts)
    opts = opts or {}
    local addonName = opts.addonName or TOC_NAME
    local function noop() end
    local era = opts.era
    if era == nil then era = TOCS.forever == nil end
    local toc = era and TOCS.era or TOCS.forever
    local client = {
        regions = {}, -- every frame, texture and text made
        time = 1000,
        frames = {},
        printed = {},
        errors = {},
        loggedIn = false,
        inCombat = false,
        screenshots = 0,
    }

    WOW_PROJECT_MAINLINE, WOW_PROJECT_CLASSIC, WOW_PROJECT_CAMELOT = 1, 2, 18
    WOW_PROJECT_ID = era and WOW_PROJECT_CLASSIC or WOW_PROJECT_CAMELOT
    function GetLocale()
        return opts.locale or "enUS"
    end
    function GetTime()
        return client.time
    end
    date = os.date
    function Screenshot()
        client.screenshots = client.screenshots + 1
    end
    function IsLoggedIn()
        return client.loggedIn
    end
    -- An error the addon or a library reports without raising is kept for the test to check.
    function geterrorhandler()
        return function(err)
            client.errors[#client.errors + 1] = tostring(err)
        end
    end
    function time()
        return 1700000000 + math.floor(client.time)
    end
    function securecallfunction(func, ...)
        return func(...)
    end
    function hooksecurefunc(target, name, hook)
        if type(target) ~= "table" then
            target, name, hook = _G, target, name
        end
        local original = target[name]
        target[name] = function(...)
            local results = pack(original(...))
            hook(...)
            return unpack(results, 1, results.n)
        end
    end
    function InCombatLockdown()
        return client.inCombat
    end
    C_EventUtils = {
        IsEventValid = function()
            return true
        end,
    }
    issecretvalue = not era and function(value)
        return value == SECRET
    end or nil

    -- The player, as AceDB names its sections.
    function UnitName()
        return "Aldo"
    end
    UnitNameUnmodified = UnitName
    function UnitClass()
        return "Paladin", "PALADIN"
    end
    function UnitRace()
        return "Human", "Human", 1
    end
    function UnitFactionGroup()
        return "Alliance", "Alliance"
    end
    function GetRealmName()
        return "Doomhowl"
    end
    GetNormalizedRealmName = GetRealmName
    function GetCurrentRegion()
        return 3
    end
    function GetCurrentRegionName()
        return "EU"
    end

    -- The client's bit library; plain Lua 5.1 has none.
    bit = {
        band = function(a, b)
            local result, place = 0, 1
            while a > 0 and b > 0 do
                if a % 2 == 1 and b % 2 == 1 then result = result + place end
                a, b, place = math.floor(a / 2), math.floor(b / 2), place * 2
            end
            return result
        end,
    }

    -- WoW's string and table shorthands.
    strmatch, strfind, strsub, strlower, strupper, strlen, format, gsub =
        string.match, string.find, string.sub, string.lower, string.upper, string.len, string.format, string.gsub
    tinsert, tremove, tconcat = table.insert, table.remove, table.concat
    min, max, floor = math.min, math.max, math.floor
    -- Counts characters, not bytes; the names in the tests are ASCII, so bytes will do.
    strlenutf8 = string.len
    function strtrim(text, chars)
        chars = chars or " \t\r\n"
        local set = "[" .. chars:gsub("[%]%%%-%^]", "%%%0") .. "]"
        return (text:gsub("^" .. set .. "+", ""):gsub(set .. "+$", ""))
    end
    function strsplit(sep, text, limit)
        local parts, start = {}, 1
        while true do
            if limit and #parts == limit - 1 then break end
            local at = text:find(sep, start, true)
            if not at then break end
            parts[#parts + 1] = text:sub(start, at - 1)
            start = at + #sep
        end
        parts[#parts + 1] = text:sub(start)
        return unpack(parts)
    end
    string.split = strsplit
    function strjoin(sep, ...)
        return table.concat({ ... }, sep)
    end
    function tContains(list, wanted)
        for _, value in ipairs(list) do
            if value == wanted then return true end
        end
        return false
    end
    function wipe(tbl)
        for key in pairs(tbl) do
            tbl[key] = nil
        end
        return tbl
    end
    table.wipe = wipe
    function tostringall(...)
        local out = pack(...)
        for i = 1, out.n do
            out[i] = tostring(out[i])
        end
        return unpack(out, 1, out.n)
    end
    function CopyTable(source)
        local copy = {}
        for key, value in pairs(source) do
            copy[key] = type(value) == "table" and CopyTable(value) or value
        end
        return copy
    end

    -- Frames: a frame keeps its events, scripts, shown state, points, size, text and the like; any
    -- other capitalised method is a no-op.
    local Region = {}
    Region.__index = function(_, key)
        if Region[key] then return Region[key] end
        if type(key) == "string" and key:match("^%u") then return noop end
    end
    function Region:Show()
        if self.shown then return end
        self.shown = true
        if self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    -- Hiding a shown frame runs its OnHide script and hooks, as on the client.
    function Region:Hide()
        if not self.shown then return end
        self.shown = false
        if self.scripts.OnHide then self.scripts.OnHide(self) end
        for _, hook in ipairs(self.hooks.OnHide or {}) do
            hook(self)
        end
    end
    function Region:SetShown(shown)
        if shown then
            self:Show()
        else
            self:Hide()
        end
    end
    function Region:IsShown()
        return self.shown
    end
    function Region:IsVisible()
        return self.shown and (not self.parent or self.parent:IsVisible())
    end
    function Region:SetResizeBounds(minWidth, minHeight)
        self.resizeBounds = { minWidth, minHeight }
    end
    function Region:RegisterEvent(event)
        assert(C_EventUtils.IsEventValid(event), "unknown event " .. event)
        self.events[event] = true
    end
    function Region:RegisterUnitEvent(event, ...)
        self:RegisterEvent(event)
        self.events[event] = { ... }
    end
    function Region:UnregisterEvent(event)
        self.events[event] = nil
    end
    function Region:UnregisterAllEvents()
        self.events = {}
    end
    function Region:SetScript(script, handler)
        self.scripts[script] = handler
    end
    function Region:GetScript(script)
        return self.scripts[script]
    end
    function Region:HookScript(script, handler)
        self.hooks[script] = self.hooks[script] or {}
        table.insert(self.hooks[script], handler)
    end
    function Region:GetName()
        return self.name
    end
    function Region:GetParent()
        return self.parent
    end
    -- Sizes: what was set, else a plausible number, so layout code that does arithmetic on them
    -- (AceGUI's) runs.
    function Region:SetWidth(width)
        self:SetSize(width, self.height)
    end
    function Region:SetHeight(height)
        self:SetSize(self.width, height)
    end
    function Region:SetSize(width, height)
        self.width, self.height = width, height
        for _, hook in ipairs(self.hooks and self.hooks.OnSizeChanged or {}) do
            hook(self, width, height)
        end
    end
    function Region:GetWidth()
        return self.width or 100
    end
    function Region:GetHeight()
        return self.height or 20
    end
    function Region:GetSize()
        return self:GetWidth(), self:GetHeight()
    end
    function Region:GetStringWidth()
        return #(self.text or "") * 6
    end
    Region.GetTextWidth = Region.GetStringWidth
    for _, getter in ipairs({ "GetStringHeight", "GetLeft", "GetBottom", "GetRight", "GetTop" }) do
        Region[getter] = function()
            return 0
        end
    end
    function Region:SetFrameStrata(strata)
        self.strata = strata
    end
    function Region:SetFrameLevel(level)
        self.level = level
    end
    -- One above its parent until it is set.
    function Region:GetFrameLevel()
        return self.level or self.parent and self.parent:GetFrameLevel() + 1 or 0
    end
    function Region:GetEffectiveScale()
        return 1
    end
    function Region:GetScale()
        return 1
    end
    function Region:GetAttribute(name)
        return self.attributes and self.attributes[name]
    end
    function Region:SetAlpha(alpha)
        self.alpha = alpha
    end
    function Region:GetAlpha()
        return 1
    end
    function Region:SetPoint(point, relativeTo, relativePoint, x, y)
        self.points[#self.points + 1] = { point, relativeTo, relativePoint, x, y }
    end
    -- The game does not let an addon measure what hangs from a nameplate: it raises an error.
    function Region:GetCenter()
        for _, point in ipairs(self.points) do
            if type(point[2]) == "table" and point[2].isNameplate then
                error("Frame:GetCenter(): Action[FrameMeasurement] failed because[Can't measure restricted regions]", 2)
            end
        end
        local center = self.center or client.center -- its own, or anyone's
        if center then return unpack(center) end
    end
    function Region:ClearAllPoints()
        self.points = {}
    end
    function Region:GetPoint(index)
        local p = self.points[index or 1]
        if p then return p[1], p[2], p[3], p[4], p[5] end
    end
    function Region:GetText()
        return self.text
    end
    function Region:SetText(text)
        if self.kind == "FontString" and not self.font then error("FontString:SetText(): Font not set", 2) end
        self.text = text
    end
    -- Also takes hidden values; the text then is hidden, which shows here as "<secret>" in it.
    function Region:SetFormattedText(pattern, ...)
        self:SetText(pattern:format(tostringall(...)))
    end
    function Region:SetTextColor(...)
        self.color = { ... }
    end
    function Region:GetFont()
        if self.font then return unpack(self.font, 1, 3) end
    end
    function Region:SetFont(path, size, flags)
        self.font = { path, size, flags }
        return true
    end
    local function newRegion(fields)
        fields = fields or {}
        fields.shown = true
        fields.events, fields.scripts, fields.hooks, fields.points = {}, {}, {}, {}
        client.regions[#client.regions + 1] = fields
        return setmetatable(fields, Region)
    end
    function Region:CreateTexture()
        return newRegion({ parent = self, kind = "Texture" })
    end
    -- A template brings a font; without one the text needs SetFont before SetText.
    function Region:CreateFontString(_, _, template)
        return newRegion({ parent = self, kind = "FontString", font = template and { template } })
    end
    -- LibComeAlive's templates (its lib.xml) are a group with the one animation in it.
    function Region:CreateAnimationGroup(_, template)
        local group = newRegion({ parent = self, kind = "AnimationGroup", template = template, plays = 0 })
        if template then group.Slide = newRegion() end
        group.animations = {}
        return group
    end
    function Region:CreateAnimation(kind)
        local animation = newRegion({ kind = kind, parent = self })
        self.animations[#self.animations + 1] = animation
        return animation
    end
    function Region:SetDuration(duration)
        self.duration = duration
    end
    function Region:SetToFinalAlpha(on)
        self.finalAlpha = on
    end
    function Region:SetStartDelay(delay)
        self.delay = delay
    end
    function Region:SetOffset(x, y)
        self.offset = { x, y }
    end
    -- How long a group takes, for animations that all start together (the addon's own groups).
    function Region:Play()
        self.plays, self.playing = self.plays + 1, true
        local longest = 0
        for _, animation in ipairs(self.animations) do
            longest = math.max(longest, (animation.delay or 0) + (animation.duration or 0))
        end
        self.ends = client.time + longest
    end
    function Region:Stop()
        self.playing = false
    end
    function Region:IsPlaying()
        return self.playing == true
    end
    -- A button's textures and label, made on first ask, as AceGUI's widgets style them.
    for _, getter in ipairs({
        "GetNormalTexture",
        "GetPushedTexture",
        "GetHighlightTexture",
        "GetDisabledTexture",
        "GetCheckedTexture",
        "GetFontString",
    }) do
        Region[getter] = function(self)
            local key = "_" .. getter
            if not rawget(self, key) then rawset(self, key, newRegion()) end
            return rawget(self, key)
        end
    end

    -- A status bar, and what else the tracker sets: kept as it was given.
    function Region:SetMinMaxValues(least, most)
        self.least, self.most = least, most
    end
    function Region:SetValue(value, interpolation)
        self.value, self.interpolation = value, interpolation
    end
    function Region:SetStatusBarTexture(texture)
        self.barTexture = texture
    end
    function Region:SetStatusBarColor(...)
        self.barColor = { ... }
    end
    function Region:GetStatusBarTexture()
        self.fill = self.fill or newRegion({ parent = self, kind = "Texture" })
        return self.fill
    end
    function Region:SetTexture(texture)
        self.texture = texture
    end
    function Region:SetVertexColor(...)
        self.color = { ... }
    end
    function Region:CreateMaskTexture()
        return newRegion({ parent = self, kind = "MaskTexture" })
    end
    function Region:AddMaskTexture(mask)
        assert(mask.kind == "MaskTexture")
        self.masks = self.masks or {}
        self.masks[#self.masks + 1] = mask
    end
    function Region:SetAllPoints(to)
        self.points = { { "ALL", to or self.parent } }
    end
    function Region:SetClipsChildren(clips)
        self.clips = clips
    end
    if opts.elvui then
        function Region:SetTemplate(template, _, ignoreUpdates)
            self.elvTemplate, self.ignoreUpdates = template, ignoreUpdates
        end
    end
    -- ElvUI's engine: its fonts and its movers.
    ElvUI = nil
    -- One level deep: enough for a mover's holder, whose frames stay the same.
    local function CopyTable(from)
        local copy = {}
        for key, value in pairs(from) do
            copy[key] = value
        end
        return copy
    end
    if opts.elvui then
        -- Its example nameplate: on or off, and styled for a kind of unit. Not to be touched in combat.
        local testPlate = newRegion({ kind = "Button", __unit = "player", on = false })
        local function allowed()
            assert(not client.inCombat, "a protected frame, in combat")
        end
        function testPlate:Enable()
            allowed()
            self.on = true
        end
        function testPlate:Disable()
            allowed()
            self.on = false
        end
        ElvUI = {
            {
                NamePlates = {
                    Initialized = true,
                    TestFrame = testPlate,
                    NAME_PLATE_UNIT_ADDED = function(plate, event, unit)
                        assert(plate.on and event == "NAME_PLATE_UNIT_ADDED" and unit == "player")
                        plate.styled = plate.frameType
                    end,
                    DisablePlate = function(_, plate)
                        plate.styled = nil
                    end,
                },
                media = { normFont = "elv-font", combatFont = "elv-combat" },
                db = {},
                -- Its movers by name: each with its button, the frame it carries and where that began.
                CreatedMovers = {},
                DisabledMovers = {},
                CreateMover = function(E, parent, name, text)
                    assert(not E.CreatedMovers[name] and not E.DisabledMovers[name], "a mover twice")
                    local mover = CreateFrame("Button", name)
                    mover.text, mover.shown = text, false
                    E.CreatedMovers[name] = { mover = mover, parent = parent, originPoint = { parent:GetPoint(1) } }
                    E:SetMoverPoints(name, parent)
                end,
                SetMoverPoints = function(E, name, parent)
                    local holder = E.CreatedMovers[name]
                    holder.mover.points = { E.db.movers and E.db.movers[name] or holder.originPoint }
                    if parent then parent.points = { { "CENTER", holder.mover } } end
                end,
                DisableMover = function(E, name)
                    if E.DisabledMovers[name] then return end
                    local holder = assert(E.CreatedMovers[name], "no such mover")
                    E.DisabledMovers[name], E.CreatedMovers[name] = CopyTable(holder), nil
                    if E.configMode then holder.mover:Hide() end
                end,
                EnableMover = function(E, name)
                    if E.CreatedMovers[name] then return end
                    local holder = assert(E.DisabledMovers[name], "no such mover")
                    E.CreatedMovers[name], E.DisabledMovers[name] = CopyTable(holder), nil
                    if E.configMode then holder.mover:Show() end
                end,
                ToggleMovers = function(E, show, which)
                    E.configMode = show
                    for name, holder in pairs(E.CreatedMovers) do
                        holder.mover:SetShown(show and (which == "all" or which == name))
                    end
                end,
                -- With a mover's name: on, for that one. Without: on or off, for all.
                ToggleMoveMode = function(E, which)
                    E.ConfigurationMode = which ~= nil or not E.ConfigurationMode
                    E:ToggleMovers(E.ConfigurationMode, which or "all")
                end,
            },
        }
    end

    -- Who is who: client.group, client.units[token] = { friend =, threat =, same = the token it also is }.
    client.group, client.units = false, { target = { threat = 3, guid = "Creature-1" } }
    function UnitGUID(unit)
        if unit == "player" then return "Player-1" end
        return client.units[unit] and client.units[unit].guid
    end
    ---Something dies, by the player's hand or another's.
    function client:kill(guid, by)
        return self:fire("PARTY_KILL", by or "Player-1", guid)
    end
    function IsInGroup()
        return client.group
    end
    function UnitClassBase()
        return "PALADIN"
    end
    function UnitCanAttack(_, unit)
        local who = client.units[unit]
        return who ~= nil and not who.friend
    end
    function UnitIsUnit(unit, other)
        local who = client.units[unit] or {}
        if who.same == SECRET then return SECRET end
        return unit == other or who.same == other
    end
    function UnitThreatSituation(unit, mob)
        assert(unit == "player")
        return client.units[mob] and client.units[mob].threat
    end
    function UnitIsDead(unit)
        return client.units[unit] ~= nil and client.units[unit].dead or false
    end
    function UnitExists(unit)
        return client.units[unit] ~= nil
    end
    -- client.plates: a token -> its nameplate. client.center: where any frame's middle is.
    client.plates, client.center = {}, { 700, 500 }
    C_NamePlate = {
        GetNamePlateForUnit = function(unit)
            return client.plates[unit]
        end,
        GetNamePlateSize = function()
            return 190, 63
        end,
    }
    -- What the game lays its nameplates out by, in its modern style.
    NamePlateConstants = {
        NAME_ANCHOR_STYLES = { InsideHealthBar = 1, AboveHealthBar = 2, CenteredAboveHealthBar = 3 },
    }
    NamePlateSetupOptions = {
        verticalScale = 1,
        insetWidth = 12,
        healthBarHeight = 20,
        healthBarFontHeight = 14,
        healthBarToNameAboveSpacing = 2,
        castBarHeight = 16,
        castBarFontHeight = 10,
        castBarToHealthBarSpacing = 2,
        unitNameAnchorStyle = 1,
        spellNameInsideCastBar = true,
    }
    function client:addPlate(...)
        local plate = CreateFrame("Frame")
        plate.isNameplate = true
        for _, unit in ipairs({ ... }) do
            self.plates[unit] = plate
        end
        return plate
    end
    ---The unit is gone. The game still knows the nameplate while it says so.
    function client:removePlate(unit)
        self:fire("NAME_PLATE_UNIT_REMOVED", unit)
        local plate = self.plates[unit]
        for token, other in pairs(self.plates) do
            if other == plate then self.plates[token] = nil end
        end
        plate:Hide()
        return self
    end
    Enum = {
        PlayerSwingType = { MainHand = 0, OffHand = 1, Ranged = 2 },
        StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 },
        Damageclass = {
            MaskPhysical = 1,
            MaskHoly = 2,
            MaskFire = 4,
            MaskNature = 8,
            MaskFrost = 16,
            MaskShadow = 32,
            MaskArcane = 64,
        },
    }
    -- The combat log with the filter "My actions": client:line() is one of its lines, which only say that something was
    -- the player's.
    Enum.CombatLogMessageOrder = { Newest = 0, Oldest = 1 }
    COMBATLOG_FILTER_MINE, COMBATLOG_FILTER_MY_PET = 0x511, 0x1111
    Blizzard_CombatLog_CurrentSettings = { filters = { { sourceFlags = { [COMBATLOG_FILTER_MINE] = true } } } }
    COMBATLOG = newRegion({ shown = false })
    client.linesOn = false
    C_CombatLog = {
        AreFilteredEventsEnabled = function()
            return client.linesOn
        end,
        SetFilteredEventsEnabled = function(on)
            client.linesOn = on
        end,
    }
    function client:line()
        if not self.linesOn then return self end
        return self:fire("COMBAT_LOG_MESSAGE", SECRET, 1, 1, 1, Enum.CombatLogMessageOrder.Newest)
    end
    INVSLOT_MAINHAND, INVSLOT_OFFHAND, INVSLOT_RANGED = 16, 17, 18
    function GetInventoryItemTexture(_, slot)
        return "weapon " .. slot
    end
    client.schoolNames =
        { [2] = "Holy", [4] = "Fire", [8] = "Nature", [16] = "Frost", [32] = "Shadow", [64] = "Arcane" }
    for mask in pairs({ [6] = 1, [10] = 1, [12] = 1, [18] = 1, [24] = 1, [34] = 1, [40] = 1, [48] = 1 }) do
        client.schoolNames[mask] = "both " .. mask
    end
    for mask in pairs({ [66] = 1, [68] = 1, [72] = 1, [80] = 1, [96] = 1 }) do
        client.schoolNames[mask] = "both " .. mask
    end
    client.schoolNames[20], client.schoolNames[36] = "Frostfire", "Shadowflame"
    C_Spell = {
        GetSpellTexture = function(id)
            assert(id ~= SECRET, "a hidden spell")
            return "icon " .. id
        end,
        GetSpellName = function(id)
            local names = { [1044] = "Blessing of Freedom", [10060] = "Power Infusion", [29166] = "Innervate" }
            return names[id] or "spell " .. id
        end,
        -- client.schoolNames: of several schools together.
        GetSchoolString = function(mask)
            return client.schoolNames[mask]
        end,
        -- By name only for what the player knows.
        GetSpellInfo = function(spell)
            if spell == 1044 or spell == "Blessing of Freedom" then return { spellID = 1044 } end
        end,
        IsSpellHelpful = function(id)
            assert(id ~= SECRET, "a hidden spell")
            return id == 1044
        end,
    }
    C_CombatText = {
        GetCurrentEventInfo = function()
            return client.aboutAura
        end,
        SetActiveUnit = function(unit)
            client.combatTextUnit = unit
        end,
    }
    ---The game's own combat text says something about you, such as a buff or who heals you: only for the unit that was
    ---asked for.
    function client:aura(kind, name)
        if self.combatTextUnit ~= "player" then return self end
        self.aboutAura = name
        return self:fire("COMBAT_TEXT_UPDATE", kind)
    end
    -- Both take a hidden number; what they make of it is hidden too.
    function AbbreviateNumbers(number)
        return number == SECRET and SECRET or number >= 1000 and (number / 1000) .. "K" or tostring(number)
    end
    function BreakUpLargeNumbers(number)
        return number == SECRET and SECRET or (tostring(number):gsub("^(%d+)(%d%d%d)$", "%1,%2"))
    end
    CombatFeedbackText = {
        MISS = "Miss",
        DODGE = "Dodge",
        PARRY = "Parry",
        BLOCK = "Block",
        ABSORB = "Absorb",
        RESIST = "Resist",
        IMMUNE = "Immune",
    }
    -- client.cvars: the game's settings, as text; one it does not know is nil.
    client.cvars = {
        enableFloatingCombatText = "1",
        floatingCombatTextCombatDamage_v2 = "1",
        floatingCombatTextCombatHealing_v2 = "0",
        floatingCombatTextPetMeleeDamage_v2 = "1",
    }
    C_CVar = {
        GetCVar = function(name)
            return client.cvars[name]
        end,
        SetCVar = function(name, value)
            assert(client.cvars[name], "no such setting: " .. name)
            client.cvars[name] = value
        end,
    }
    -- What was played, "file channel" each, and the handles of what was stopped: a sound's place in client.played.
    client.played, client.stopped = {}, {}
    function PlaySoundFile(file, channel)
        client.played[#client.played + 1] = file .. " " .. channel
        return true, #client.played
    end
    function StopSound(handle)
        client.stopped[#client.stopped + 1] = handle
    end
    -- What the game is asked to play for an aura, by its handle, and how often it was asked. It copies what it is given.
    client.auraSounds, client.asks = {}, 0
    Enum.UnitAuraSoundTrigger = { Added = 0, ApplicationsIncreased = 1, Removed = 2 }
    C_UnitAuras = {
        AddAuraSound = function(trigger, sound)
            assert(trigger == Enum.UnitAuraSoundTrigger.Added and not client.inCombat)
            assert((sound.soundFileName ~= nil) ~= (sound.soundFileID ~= nil), "one file")
            client.asks = client.asks + 1
            local copy = {}
            for key, value in pairs(sound) do
                copy[key] = value
            end
            client.auraSounds[client.asks] = copy
            return client.asks
        end,
        RemoveAuraSound = function(handle)
            assert(client.auraSounds[handle] and not client.inCombat)
            client.auraSounds[handle] = nil
        end,
    }
    C_UIFileAsset = {
        IsKnownFile = function()
            return true
        end,
    }
    ---Something happens to a unit, as the game tells it.
    function client:hit(unit, action, flag, amount, school)
        return self:fire("UNIT_COMBAT", unit, action, flag, amount, school)
    end
    ---The player casts something that works at once.
    function client:cast(spell)
        return self:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-guid", spell)
    end
    function client:swing(hand)
        return self:fire("PLAYER_SWING", 2, hand or 0)
    end
    ---The lines an area shows, the oldest first.
    function client:lines(area)
        local shown = {}
        for _, line in ipairs(self.Addon.areas[area].lines) do
            if line.frame.shown then shown[#shown + 1] = line end
        end
        table.sort(shown, function(a, b)
            return a.number < b.number
        end)
        return shown
    end
    ---What those lines say.
    function client:texts(area)
        local texts = {}
        for index, line in ipairs(self:lines(area)) do
            texts[index] = line.text.text
        end
        return texts
    end

    function CreateFrame(kind, name, parent, template)
        local frame = newRegion({ kind = kind, name = name, parent = parent, template = template })
        client.frames[#client.frames + 1] = frame
        if name then _G[name] = frame end
        return frame
    end
    UIParent = newRegion({ name = "UIParent", width = 1920, height = 1080 })
    WorldFrame = newRegion()
    GameTooltip = newRegion({ name = "GameTooltip", shown = false })

    -- Global strings and constants the Ace3 GUI reads.
    FONT_COLOR_CODE_CLOSE, NORMAL_FONT_COLOR_CODE = "|r", "|cffffd200"
    NORMAL_FONT_COLOR = { r = 1, g = 0.82, b = 0 }
    STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
    ACCEPT, CANCEL, CLOSE, OKAY, NOT_BOUND, YES, NO = "Accept", "Cancel", "Close", "Okay", "Not Bound", "Yes", "No"

    -- The settings window: every page added, by ID; client.pageNames in the order they came.
    client.categories, client.pageNames = {}, {}
    local nextID = 1
    local function newCategory(frame, name, parent)
        local category = { frame = frame, name = name, parent = parent, ID = nextID }
        nextID = nextID + 1
        function category:GetID()
            return self.ID
        end
        return category
    end
    Settings = {
        RegisterCanvasLayoutCategory = newCategory,
        RegisterCanvasLayoutSubcategory = function(parent, frame, name)
            local category = newCategory(frame, name, parent)
            client.categories[category.ID] = category
            client.pageNames[#client.pageNames + 1] = name
            return category
        end,
        RegisterAddOnCategory = function(category)
            client.categories[category.ID] = category
            client.pageNames[#client.pageNames + 1] = category.name
        end,
        GetCategory = function(id)
            return client.categories[id]
        end,
        OpenToCategory = noop,
    }

    -- client.timers: pending C_Timer callbacks; client:advance runs the ones that come due.
    client.timers = {}
    C_Timer = {
        After = function(seconds, callback)
            client.timers[#client.timers + 1] = { at = client.time + seconds, callback = callback }
        end,
        NewTicker = function(seconds, callback)
            local timer = { at = client.time + seconds, callback = callback, every = seconds }
            client.timers[#client.timers + 1] = timer
            function timer:Cancel()
                self.cancelled = true
            end
            return timer
        end,
    }

    -- client.printed: every chat line, whether through print or the default chat frame.
    DEFAULT_CHAT_FRAME = newRegion()
    function DEFAULT_CHAT_FRAME:AddMessage(text)
        client.printed[#client.printed + 1] = text
    end
    function print(...)
        client.printed[#client.printed + 1] = table.concat({ tostringall(...) }, " ")
    end

    C_AddOns = {
        GetAddOnMetadata = function(name, key)
            if name == addonName then return toc.metadata[key] end
            return key == "Title" and opts.addons and opts.addons[name] or nil
        end,
        IsAddOnLoaded = function(name)
            local loaded = opts.addons ~= nil and opts.addons[name] ~= nil
            return loaded, loaded
        end,
    }

    -- What the client was asked to reload.
    client.reloads = 0
    C_UI = {
        Reload = function()
            client.reloads = client.reloads + 1
        end,
    }

    SlashCmdList = {}
    hash_SlashCmdList = {}
    _G[addonName .. "DB"] = opts.saved
    UISpecialFrames = {}

    -- LibEditMode drives Blizzard's Edit Mode, which this client does not have; a stand-in with
    -- the same calls takes its place. client.editMode: the frames added, their default position,
    -- settings and move callback, and the layout callbacks. client:loadLayout, :enterEditMode,
    -- :exitEditMode and :moveInEditMode act as the game would.
    local editMode = {
        frames = {},
        layout = {},
        enter = {},
        exit = {},
        active = nil,
        SettingType = { Dropdown = 0, Checkbox = 1, Slider = 2, ColorPicker = 10 },
    }
    client.editMode = editMode
    function editMode:AddFrame(frame, callback, default, name)
        self.frames[frame] = { callback = callback, default = default, name = name, settings = {} }
    end
    function editMode:AddFrameSettings(frame, settings)
        assert(self.frames[frame], "frame must be registered")
        self.frames[frame].settings = settings
    end
    function editMode:RegisterCallback(event, callback)
        table.insert(self[event], callback)
        if event == "layout" and self.active then callback(self.active) end
    end
    function editMode:GetActiveLayoutName()
        return self.active
    end
    ---The game loads an Edit Mode layout (at login, or the player picks another).
    function client:loadLayout(name)
        editMode.active = name
        for _, callback in ipairs(editMode.layout) do
            callback(name)
        end
        return self
    end
    function client:enterEditMode()
        for _, callback in ipairs(editMode.enter) do
            callback()
        end
        return self
    end
    function client:exitEditMode()
        for _, callback in ipairs(editMode.exit) do
            callback()
        end
        return self
    end
    ---The player drags a frame in Edit Mode; LibEditMode then anchors it to UIParent.
    function client:moveInEditMode(frame, point, x, y)
        frame:ClearAllPoints()
        frame:SetPoint(point, x, y)
        editMode.frames[frame].callback(frame, editMode.active, point, x, y)
        return self
    end
    ---A setting of a frame's Edit Mode dialog, by name.
    function client:editModeSetting(frame, name)
        for _, setting in ipairs(editMode.frames[frame].settings) do
            if setting.name == name then return setting end
        end
    end

    -- The libraries keep themselves in globals; a fresh client starts without any.
    LibStub = nil
    local ns = {}
    for _, file in ipairs(toc.files) do
        local path = file:gsub("^%./", "")
        if not path:match("^Libs/LibEditMode/") then Chunk(file, opts.dev == true)(addonName, ns) end
        if path:match("LibStub%.lua$") and not LibStub:GetLibrary("LibEditMode", true) then
            local lib = LibStub:NewLibrary("LibEditMode", 1)
            for key, value in pairs(editMode) do
                lib[key] = value
            end
            client.editMode, editMode = lib, lib
        end
    end
    -- client.Addon: the addon object, which is also the namespace the client hands its files.
    client.Addon = ns

    ---Delivers an event to every frame registered for it.
    function client:fire(event, ...)
        for _, frame in ipairs(self.frames) do
            local wanted = frame.events[event]
            if type(wanted) == "table" and not tContains(wanted, (...)) then wanted = nil end
            if wanted and frame.scripts.OnEvent then frame.scripts.OnEvent(frame, event, ...) end
        end
        return self
    end

    ---Moves the clock on in steps of a tenth of a second: each step runs the timers that came due (a
    ---timer set by another one too) and draws a frame, so every shown frame's OnUpdate runs.
    function client:advance(seconds)
        local till = self.time + seconds
        while self.time < till - 0.001 do
            self.time = math.min(till, self.time + 0.1)
            local due = {}
            for i = #self.timers, 1, -1 do
                local timer = self.timers[i]
                if timer.cancelled then
                    table.remove(self.timers, i)
                elseif timer.at <= self.time + 0.001 then
                    table.insert(due, 1, timer)
                    if timer.every then
                        timer.at = timer.at + timer.every
                    else
                        table.remove(self.timers, i)
                    end
                end
            end
            for _, timer in ipairs(due) do
                timer.callback()
            end
            for _, group in ipairs(self.regions) do
                if group.playing and group.ends <= self.time + 0.001 then
                    group.playing = false
                    -- SetToFinalAlpha: what it moved stays as faint as the animation left it.
                    if group.finalAlpha then group.parent:SetAlpha(0) end
                    if group.scripts.OnFinished then group.scripts.OnFinished(group) end
                end
            end
            for _, frame in ipairs(self.frames) do
                local onUpdate = frame.scripts.OnUpdate
                if frame.shown and onUpdate then onUpdate(frame, 0.1) end
            end
        end
        return self
    end

    ---What the client does at login: ADDON_LOADED, PLAYER_LOGIN, then the loading screen ends.
    function client:login()
        self:fire("ADDON_LOADED", "SomeOtherAddon")
        self:fire("ADDON_LOADED", addonName)
        self.loggedIn = true
        self:fire("PLAYER_LOGIN")
        self:fire("PLAYER_ENTERING_WORLD", true, false)
        return self:advance(1)
    end

    function client:logout()
        return self:fire("PLAYER_LOGOUT")
    end

    ---Runs a line of the addon's slash command the way the chat box does; `command` picks another
    ---of its commands (the alias), the addon's own name by default.
    function client:slash(message, command)
        SlashCmdList["ACECONSOLE_" .. (command or addonName):upper()](message)
        return self:advance(0.5)
    end

    function client:printedContains(text)
        for _, line in ipairs(self.printed) do
            if line:find(text, 1, true) then return true end
        end
        return false
    end

    return client
end

function Saved()
    return _G[TOC_SAVED]
end
