local _, ns = ...

-- What you hear: a crit, a wallop and a killing blow, and the buffs you chose. The addon plays the first three. A buff
-- it cannot tell from another in combat, so the game is asked to play that one, for each chosen spell.

---@type Addon
local Addon = ns
---@type LibSharedMedia-3.0
local LSM = LibStub("LibSharedMedia-3.0")

-- The addon's own, which tools/sounds.mjs makes. Their names begin with the addon's, so other addons show whose they are.
for _, name in ipairs({ "Crack", "Slap", "Wallop", "Boom", "Knockout", "Bell", "Chime", "Rise" }) do
    LSM:Register(
        "sound",
        Addon.NAME .. ": " .. name,
        ("Interface\\AddOns\\%s\\Sounds\\%s.ogg"):format(Addon.NAME, name)
    )
end

local CHANNEL = "Master"
local APART = 0.3 -- in seconds; within it only something weightier is heard
---@type table<string, number>
local WEIGHTS = { crit = 1, wallop = 2, kill = 3 }

local playedAt, playedWeight = 0, 0
---@type number?
local handle

---@param key string of the profile's sounds
---@return (string|number)? nil for none, or when its addon is gone
local function FileOf(key)
    local name = Addon.db.profile.sounds[key]
    if name == "None" then return end
    return LSM:Fetch("sound", name, true) --[[@as (string|number)?]]
end

---Plays a sound, in place of a lesser one that was just heard.
---@param key string
local function Play(key)
    local now, weight = GetTime(), WEIGHTS[key]
    local soon = now - playedAt < APART
    if soon and weight <= playedWeight then return end
    local file = FileOf(key)
    if not file then return end
    if soon and handle then StopSound(handle) end
    playedAt, playedWeight = now, weight
    handle = select(2, PlaySoundFile(file, CHANNEL))
end

---Plays what goes with something that is shown.
---@param area string
---@param shown AddonShown
function Addon.PlayFor(area, shown)
    if shown.dim or Addon.IsEditing() then return end
    if area == "kills" then
        Play("kill")
    elseif area == "sweeps" then
        Play("wallop")
    elseif area == "dealt" and (shown.wallop or shown.crit) then
        Play(shown.wallop and "wallop" or "crit")
    end
end

-- What the game was asked for: spell -> its handle and the file.
---@type table<number, { handle: number, file: string|number }>
local asked = {}
-- What it is told. One table for all.
---@type UnitAuraSoundInfo
local request = { unitToken = "player", spellID = 0, outputChannel = CHANNEL }

---Has the game play the sound for the chosen buffs, and no others. It may refuse that in a fight, so then it waits.
local function AskForBuffs()
    if InCombatLockdown() then return end
    local file = FileOf("buff")
    local buffs = Addon.db.profile.buffs
    for spell, sound in pairs(asked) do
        if not buffs[spell] or sound.file ~= file then
            C_UnitAuras.RemoveAuraSound(sound.handle)
            asked[spell] = nil
        end
    end
    if not file then return end
    for spell, on in pairs(buffs) do
        if on and not asked[spell] then
            request.spellID = spell
            request.soundFileName = type(file) == "string" and file or nil
            request.soundFileID = type(file) == "number" and file or nil
            local given = C_UnitAuras.AddAuraSound(Enum.UnitAuraSoundTrigger.Added, request)
            if given then asked[spell] = { handle = given, file = file } end
        end
    end
end
Addon.AskForBuffs = AskForBuffs

---The spell somebody means by a number, or by a name when it is one of their own.
---@param text string
---@return number?
function Addon.FindSpell(text)
    text = strtrim(text)
    local info = C_Spell.GetSpellInfo(tonumber(text) or text)
    return info and info.spellID
end

---Chooses a sound, and plays it.
---@param key string crit, wallop, kill or buff
---@param name string LibSharedMedia's
function Addon:SetSound(key, name)
    self.db.profile.sounds[key] = name
    local file = FileOf(key)
    if file then PlaySoundFile(file, CHANNEL) end
    AskForBuffs()
end

---@param spell number
---@param on boolean
function Addon:SetBuff(spell, on)
    self.db.profile.buffs[spell] = on
    AskForBuffs()
end

function Addon:SetupSounds()
    local ears = CreateFrame("Frame")
    ears:SetScript("OnEvent", AskForBuffs)
    ears:RegisterEvent("PLAYER_REGEN_ENABLED")
end
