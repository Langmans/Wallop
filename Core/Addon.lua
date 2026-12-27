local addonName, ns = ...

-- The addon object and its saved data. The addon object is the namespace the client hands every
-- file (`Addon`), and other addons reach it through AceAddon. Every name the game and other addons
-- see is made from the folder's name, NAME (README > Renaming).

---@type Addon
local Addon = LibStub("AceAddon-3.0"):NewAddon(ns, addonName, "AceConsole-3.0", "AceEvent-3.0")
Addon.L = LibStub("AceLocale-3.0"):GetLocale(addonName)

-- The folder's name; the slash command is NAME in lower case, plus SLASH_ALIAS.
Addon.NAME = addonName
Addon.SLASH_ALIAS = "wal"

-- Classic Era; else WoW: Forever.
Addon.isEra = WOW_PROJECT_ID == WOW_PROJECT_CLASSIC

-- Where text shows: what you deal, what you take, heals, what you kill with, one blow on several, buffs and debuffs.
Addon.AREAS = { "dealt", "taken", "heals", "kills", "sweeps", "auras" }

---A global name of the addon's own (a frame's, the saved variables'), NAME first.
---@param suffix string
---@return string
function Addon.Global(suffix)
    return addonName .. suffix
end

-- The saved data: the settings per profile, what is the same for every character in global.
-- least: smaller numbers stay out; merge: the seconds in which the same adds up, 0 for never; unsure: an UNSURE
-- value (Hits.lua); wallop: how many times your average; critMove, wallopMove: an animation of LibAnimate, or
-- NO_MOVE; motion: a MOTIONS value (Area.lua); plates: over nameplates; overX, overY: where the text
-- starts there, from a nameplate's middle; font: nil for ElvUI's or the usual one;
-- fonts: crit, wallop, kills or a school -> its own; ko: a skull and K.O. with a killing blow; reactions: name what
-- two schools make together; healers: name who heals you; sounds: by LibSharedMedia's names; buffs: spell -> whether
-- it has the sound; mover: a LibPutItThere way, nil for the best there is; places: area -> its spot -> where it stands.
---@type { profile: AddonProfile, global: AddonGlobal }
Addon.DEFAULTS = {
    profile = {
        others = true,
        unsure = "dim",
        misses = true,
        power = false,
        least = 0,
        merge = 0.4,
        icons = true,
        shortFrom = 10000, -- 12K; 0 for never
        fonts = {},
        outline = "thin",
        schools = true,
        colors = {
            dealt = { 1, 1, 1 },
            taken = { 1, 0.25, 0.2 },
            heal = { 0.3, 1, 0.3 },
            power = { 0.4, 0.6, 1 },
            miss = { 0.75, 0.75, 0.75 },
            kills = { 1, 0.82, 0 },
            buff = { 0.55, 0.9, 1 },
            debuff = { 1, 0.45, 0.75 },
        },
        debuffs = true,
        fades = false, -- say what ends, too
        critSize = 1.5,
        critMove = "bounceIn",
        wallops = true,
        wallop = 2,
        wallopMove = "tada",
        ko = true,
        reactions = true,
        healers = true,
        sounds = {
            crit = "None", -- those come all the time
            wallop = addonName .. ": Wallop",
            kill = addonName .. ": Knockout",
            buff = addonName .. ": Chime",
        },
        -- Blessing of Freedom, Power Infusion and Innervate.
        buffs = { [1044] = true, [10060] = true, [29166] = true },
        areas = {
            dealt = {
                on = true,
                motion = "up",
                size = 22,
                seconds = 1.8,
                distance = 160,
                plates = true,
                overX = 0,
                overY = 40,
            },
            taken = { on = true, motion = "down", size = 20, seconds = 1.8, distance = 160 },
            heals = {
                on = true,
                motion = "up",
                size = 18,
                seconds = 1.8,
                distance = 100,
                plates = true,
                overX = 0,
                overY = 40,
            },
            kills = { on = true, motion = "still", size = 34, seconds = 1.8, distance = 120 },
            sweeps = { on = true, motion = "still", size = 28, seconds = 1.8, distance = 80 },
            auras = { on = true, motion = "up", size = 18, seconds = 2.5, distance = 80 },
        },
        places = { ["*"] = {} },
    },
    -- game: what the game's own settings were before the addon turned them off (GameText.lua); schools: LibOldSchool's.
    global = { game = {}, schools = {} },
}

function Addon:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New(Addon.Global("DB"), Addon.DEFAULTS, true) --[[@as AddonDB]]
    for _, event in ipairs({ "OnProfileChanged", "OnProfileCopied", "OnProfileReset" }) do
        self.db.RegisterCallback(self, event, "Apply")
    end
    self:SetupSchools()
    self:SetupCommands()
    self:SetupOptions()
end

function Addon:OnEnable()
    self:SetupAreas()
    self:SetupPlaces()
    self:Apply()
    self:SetupHits()
    self:SetupPlates()
    self:SetupKills()
    self:SetupSweeps()
    self:SetupAuras()
    self:SetupHealers()
    self:SetupSounds()
    self:SetupTest()
end

---Has everything follow the settings.
function Addon:Apply()
    self:ReadFont()
    for _, key in ipairs(self.AREAS) do
        self.areas[key]:Fit()
        self.places[key]:Use()
    end
    self.AskForBuffs()
    self.FitTest()
end

---@param key string the profile's
---@param value boolean|number|string|number[]
function Addon:Set(key, value)
    self.db.profile[key] = value
    self:Apply()
end

---@param area string of AREAS
---@param key string
---@param value boolean|number|string
function Addon:SetArea(area, key, value)
    self.db.profile.areas[area][key] = value
    self:Apply()
end
