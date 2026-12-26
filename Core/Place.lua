local _, ns = ...

-- Where the areas stand, and what you move them with: ElvUI, EllesmereUI, BlizzMove or the game's Edit Mode.

---@type Addon
local Addon = ns
local L = Addon.L

-- On either side of your character, the kills in the middle, and the heals over them.
---@type table<string, LibPutItThereSpot>
local DEFAULTS = {
    dealt = { point = "CENTER", x = 260, y = 40 },
    taken = { point = "CENTER", x = -260, y = 40 },
    heals = { point = "CENTER", x = 0, y = 190 },
    kills = { point = "CENTER", x = 0, y = 70 },
    auras = { point = "CENTER", x = 0, y = 290 },
}

-- The areas' names, for the movers and the options.
---@type table<string, string>
Addon.AREA_NAMES = { dealt = L.DEALT, taken = L.TAKEN, heals = L.HEALS, kills = L.KILLS, auras = L.AURAS }

function Addon:SetupPlaces()
    self.places = {}
    for _, key in ipairs(self.AREAS) do
        self.places[key] = LibStub("LibPutItThere-1.0"):New({
            frame = self.areas[key].frame,
            key = self.Global("Mover" .. key),
            addon = self.NAME,
            title = self.NAME .. ": " .. self.AREA_NAMES[key],
            default = DEFAULTS[key],
            way = self.db.profile.mover,
            ---@param spot string
            ---@return LibPutItThereSpot?
            get = function(spot)
                return self.db.profile.places[key][spot]
            end,
            ---@param spot string
            ---@param where LibPutItThereSpot?
            set = function(spot, where)
                self.db.profile.places[key][spot] = where
            end,
            ---@param on boolean
            onEdit = function(on)
                self:SetEditing(on)
                self.areas[key]:ShowWay(on)
            end,
        })
    end
end
