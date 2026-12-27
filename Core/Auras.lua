local _, ns = ...

-- The buffs and debuffs you gain in combat, by name. The game tells which kind of thing happened, but hides the name in
-- combat: it can be shown, not read. So all of them show, and only one that follows your own cast has an icon.

---@type Addon
local Addon = ns
local L = Addon.L

-- What the game calls them. switch: the setting that lets it in, when there is one.
---@type table<string, { color: string, format: string, switch?: string, icon?: boolean }>
local KINDS = {
    SPELL_AURA_START = { color = "buff", format = "%s", icon = true },
    SPELL_AURA_START_HARMFUL = { color = "debuff", format = "%s", switch = "debuffs" },
    SPELL_AURA_END = { color = "buff", format = L.FADES, switch = "fades" },
    SPELL_AURA_END_HARMFUL = { color = "debuff", format = L.FADES, switch = "fades" },
}

---The icon of what you just cast, if that helps somebody.
---@return (string|number)?
local function OwnIcon()
    local spell = Addon.db.profile.icons and Addon.CastAround(GetTime())
    if spell and C_Spell.IsSpellHelpful(spell) then return C_Spell.GetSpellTexture(spell) end
end

---@param _ Frame
---@param _event string
---@param what string
local function OnCombatText(_, _event, what)
    local kind = Addon.Readable(what) and KINDS[what]
    if not kind or not InCombatLockdown() then return end
    local db = Addon.db.profile
    if kind.switch and not db[kind.switch] then return end
    local name = C_CombatText.GetCurrentEventInfo() --[[@as string?]]
    if name then Addon.Say("auras", what, kind.format, name, db.colors[kind.color], kind.icon and OwnIcon() or nil) end
end

---Asks the game to tell what happens to you. Its own combat text asks too, but not when that is switched off.
local function AskAboutYou()
    C_CombatText.SetActiveUnit("player")
end

function Addon:SetupAuras()
    local ears = CreateFrame("Frame")
    ears:SetScript("OnEvent", OnCombatText)
    ears:RegisterEvent("COMBAT_TEXT_UPDATE")
    local entering = CreateFrame("Frame")
    entering:SetScript("OnEvent", AskAboutYou)
    entering:RegisterEvent("PLAYER_ENTERING_WORLD")
    AskAboutYou()
end
