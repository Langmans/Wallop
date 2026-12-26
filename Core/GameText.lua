local _, ns = ...

-- The game's own numbers, which would show everything twice: off while you want that, and after it as they were.
-- They are settings of the game, for all your characters, so what they were is kept for all of them too.

---@type Addon
local Addon = ns

---@type table<string, string[]>
local SETTINGS = {
    -- Over whom you hit or heal.
    enemies = {
        "floatingCombatTextCombatDamage_v2",
        "floatingCombatTextCombatHealing_v2",
        "floatingCombatTextPetMeleeDamage_v2",
        "floatingCombatTextPetSpellDamage_v2",
    },
    -- Over your own head.
    you = { "enableFloatingCombatText" },
}

---@param which "enemies"|"you"
---@return boolean
function Addon:IsGameTextOff(which)
    return self.db.global.game[which] ~= nil
end

---@param which "enemies"|"you"
---@param off boolean
function Addon:SetGameTextOff(which, off)
    if off == self:IsGameTextOff(which) then return end
    local kept = self.db.global.game
    if off then
        kept[which] = {}
        for _, name in ipairs(SETTINGS[which]) do
            local value = C_CVar.GetCVar(name)
            if value then
                kept[which][name] = value
                C_CVar.SetCVar(name, "0")
            end
        end
    else
        for name, value in pairs(kept[which]) do
            C_CVar.SetCVar(name, value)
        end
        kept[which] = nil
    end
end
