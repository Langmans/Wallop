-- The hit you kill something with, in a place of its own (Core\Kills.lua).

local PHYSICAL, FIRE = 1, 4

describe("a killing blow", function()
    local client, Addon

    before_each(function()
        client = NewClient():login()
        Addon = client.Addon
        Addon:Set("merge", 0)
        client.units.nameplate2 = { threat = 1, guid = "Creature-2" }
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    it("shows in the middle, golden, and where it was too", function()
        client:cast(133):hit("target", "WOUND", "", 80, FIRE)
        client:kill("Creature-1"):advance(0.1)
        assert.are.same({ "80" }, client:texts("kills"))
        assert.are.same({ "80" }, client:texts("dealt"))
        local line = client:lines("kills")[1]
        assert.are.same(Addon.db.profile.colors.kills, line.text.color)
        assert.are.equal("icon 133", line.icon.texture)
        assert.is_true(line.entered.playing)
    end)

    it("of two at once are above each other, both as large as you set", function()
        for guid, unit in pairs({ ["Creature-1"] = "target", ["Creature-2"] = "nameplate2" }) do
            client:hit(unit, "WOUND", "CRITICAL", 80, FIRE):kill(guid)
        end
        client:advance(0.1)
        local first, second = unpack(client:lines("kills"))
        assert.are.equal(Addon.db.profile.areas.kills.size, first.text.font[2])
        local apart = second.frame.points[1][5] - first.frame.points[1][5]
        assert.is_true(apart >= first.text.font[2])
    end)

    it("is the last hit on who died, whichever the game tells first", function()
        client:hit("target", "WOUND", "", 10, PHYSICAL)
        client:hit("nameplate2", "WOUND", "", 20, PHYSICAL)
        client:kill("Creature-1")
        client:hit("target", "WOUND", "", 30, PHYSICAL)
        client:advance(0.1)
        assert.are.same({ "30" }, client:texts("kills"))
        client:kill("Creature-2"):advance(0.1)
        assert.are.same({ "30", "20" }, client:texts("kills"))
    end)

    it("shows a hidden amount as well", function()
        client:hit("target", "WOUND", "", SECRET, PHYSICAL):kill("Creature-1"):advance(0.1)
        assert.are.same({ "<secret>" }, client:texts("kills"))
    end)

    it("is not a miss, a heal, or a hit of long ago", function()
        client:hit("target", "WOUND", "", 10, PHYSICAL)
        client:hit("target", "DODGE", "", 0, PHYSICAL)
        client:kill("Creature-1"):advance(0.1)
        assert.are.same({ "10" }, client:texts("kills"))
        client:advance(5):kill("Creature-1"):advance(0.1)
        assert.are.same({}, client:texts("kills"))
    end)

    it("is yours in a group, even when nobody could tell before", function()
        client.group = true
        client:advance(5)
        client:hit("target", "WOUND", "", 70, FIRE):kill("Creature-1"):advance(0.2)
        assert.are.same({ "70" }, client:texts("kills"))
    end)

    it("is nobody else's, nor one the game hides", function()
        client:hit("target", "WOUND", "", 10, PHYSICAL)
        client:kill("Creature-1", "Player-2"):kill("Creature-1", SECRET):kill(SECRET):kill("Creature-9"):advance(0.1)
        assert.are.same({}, client:texts("kills"))
        client.units.target.guid = SECRET
        client:hit("target", "WOUND", "", 10, PHYSICAL):kill("Creature-1"):advance(0.1)
        assert.are.same({ "10" }, client:texts("kills"), "the one of before")
    end)

    it("does not count in your average, nor show when that place is off", function()
        Addon:SetArea("kills", "on", false)
        client:hit("target", "WOUND", "", 10, PHYSICAL):kill("Creature-1"):advance(0.1)
        assert.are.same({}, client:texts("kills"))
    end)

    it("is in the example too", function()
        Addon:ToggleTest()
        client:advance(4.6)
        assert.is_true(#client:lines("kills") > 0)
    end)
end)
