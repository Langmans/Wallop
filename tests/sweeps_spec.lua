-- One blow that lands on several enemies (Core\Sweeps.lua).

local PHYSICAL, FIRE = 1, 4
local WHIRLWIND, STRIKE, CHAIN_LIGHTNING = 1680, 78, 421

describe("one blow on several", function()
    local client, Addon

    before_each(function()
        client = NewClient():login()
        Addon = client.Addon
        for index = 2, 4 do
            client.units["nameplate" .. index] = { threat = 1, guid = "Creature-" .. index }
        end
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    ---@param flag string?
    local function hitAll(amount, flag, school)
        for _, unit in ipairs({ "target", "nameplate2", "nameplate3" }) do
            client:hit(unit, "WOUND", flag or "", amount, school or PHYSICAL)
        end
    end
    local function sweeps()
        return client:advance(0.25):texts("sweeps")
    end

    it("is one number too, with its name and on how many", function()
        for _, unit in ipairs({ "target", "nameplate2", "nameplate3" }) do
            client:addPlate(unit)
        end
        client:cast(WHIRLWIND)
        hitAll(100)
        assert.are.same({ "spell 1680 300 x3" }, sweeps())
        local line = client:lines("sweeps")[1]
        assert.are.equal("icon 1680", line.icon.texture)
        assert.is_true(line.entered.playing)
        assert.are.equal(3, #client:lines("dealt"), "each shows over its own nameplate as well")
    end)

    it("counts what comes just before the cast, and one hit for each enemy", function()
        hitAll(100)
        client:advance(0.02):cast(WHIRLWIND)
        client:advance(0.05):hit("target", "WOUND", "", 40, PHYSICAL)
        assert.are.same({ "spell 1680 300 x3" }, sweeps())
    end)

    it("counts who died of it", function()
        client.units.nameplate2.dead = true
        client:cast(WHIRLWIND)
        hitAll(100)
        client:kill("Creature-2")
        assert.are.same({ "spell 1680 300 x3" }, sweeps())
    end)

    it("is critical when all of it is", function()
        client:cast(WHIRLWIND)
        hitAll(200, "CRITICAL")
        assert.are.same({ "Critical spell 1680 600 x3" }, sweeps())
        client:advance(3):cast(WHIRLWIND):hit("nameplate4", "WOUND", "", 100, PHYSICAL)
        hitAll(200, "CRITICAL")
        assert.are.same({ "spell 1680 700 x4" }, sweeps())
    end)

    it("is not a hit on one, a miss, another spell, another school or somebody else's", function()
        client:cast(WHIRLWIND):hit("target", "WOUND", "", 100, PHYSICAL)
        client:hit("nameplate2", "DODGE", "", 0, PHYSICAL):hit("nameplate3", "WOUND", "", 50, FIRE)
        assert.are.same({}, sweeps())
        client:advance(3):cast(STRIKE)
        hitAll(100)
        assert.are.same({}, sweeps())
        client:advance(3):cast(SECRET)
        hitAll(100)
        assert.are.same({}, sweeps())
        client.group = true
        client:advance(3):cast(WHIRLWIND):advance(0.16)
        hitAll(100)
        assert.are.same({}, sweeps())
    end)

    it("is each number when the game hides one, for that cannot be added", function()
        client:cast(WHIRLWIND)
        hitAll(SECRET)
        assert.are.same({ "spell 1680 <secret> + <secret> + <secret>" }, sweeps())
        client.units.nameplate5 = { threat = 1, guid = "Creature-5" }
        client:advance(3):cast(WHIRLWIND):hit("nameplate4", "WOUND", "", 80, PHYSICAL)
        hitAll(SECRET)
        client:hit("nameplate5", "WOUND", "", 80, PHYSICAL)
        assert.are.same({ "spell 1680 x5" }, sweeps(), "too many to read")
    end)

    it("knows enemies whose names the game hides, and a hidden school", function()
        for _, who in pairs(client.units) do
            who.guid = SECRET
        end
        client:cast(WHIRLWIND)
        hitAll(100, nil, SECRET)
        assert.are.same({ "spell 1680 300 x3" }, sweeps())
    end)

    it("has the colour of its school, unless you do not want those", function()
        client:cast(CHAIN_LIGHTNING)
        hitAll(100, nil, 8)
        sweeps()
        assert.are.same(Addon.SchoolColor(8), client:lines("sweeps")[1].text.color)
        Addon:Set("schools", false)
        client:advance(3):cast(CHAIN_LIGHTNING)
        hitAll(100, nil, 8)
        sweeps()
        assert.are.same(Addon.db.profile.colors.dealt, client:lines("sweeps")[1].text.color)
    end)

    it("sounds as a wallop, and can be off", function()
        client:cast(WHIRLWIND)
        hitAll(100)
        sweeps()
        assert.is_truthy(client.played[#client.played]:find("Wallop.ogg", 1, true))
        Addon:SetArea("sweeps", "on", false)
        client:advance(3):cast(WHIRLWIND)
        hitAll(100)
        assert.are.same({}, sweeps())
    end)

    it("is in the example too", function()
        Addon:ToggleTest()
        client:advance(4.6)
        assert.are.same({ "spell 1680 1,830 x4" }, client:texts("sweeps"))
    end)
end)
