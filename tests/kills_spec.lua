-- The hit you kill something with, in a place of its own (Core\Kills.lua).

local PHYSICAL, FIRE = 1, 4

describe("a killing blow", function()
    local client, Addon

    before_each(function()
        client = NewClient():login()
        Addon = client.Addon
        Addon:Set("merge", 0)
        Addon:Set("ko", false)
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

    it("has a skull and K.O., when you want that", function()
        local function format()
            client:advance(3):hit("target", "WOUND", "", 80, FIRE):kill("Creature-1"):advance(0.1)
            return client:lines("kills")[1].format
        end
        Addon:Set("ko", true)
        local with = format()
        assert.is_truthy(with:find("Skull", 1, true) and with:find("K.O.", 1, true))
        Addon:Set("ko", false)
        assert.are.equal("%s", format())
    end)

    it("the game does not tell the hit of has them alone, never a number of before", function()
        Addon:Set("ko", true)
        client:hit("target", "WOUND", "", 80, FIRE):advance(0.3)
        client:kill("Creature-1"):advance(0.1)
        local lines = client:lines("kills")
        assert.are.equal(1, #lines)
        assert.is_truthy(lines[1].text.text:find("K.O.", 1, true))
        assert.is_nil(lines[1].text.text:find("80", 1, true))
        assert.is_true(lines[1].entered.playing)
        client:advance(3):kill(SECRET):advance(0.1)
        assert.are.same({}, client:lines("kills"))
        Addon:Set("ko", false)
        client:advance(3):kill("Creature-1"):advance(0.1)
        assert.are.same({}, client:lines("kills"))
    end)

    describe("told only once it is dead", function()
        -- The game lets go of your target first, and the dead threaten nobody.
        local function die(guid)
            client.units.target = nil
            client.units.nameplate1 = { dead = true, guid = guid }
        end

        it("shows after all, also among what you deal", function()
            die("Creature-1")
            client:hit("nameplate1", "WOUND", "", 70, FIRE)
            assert.are.same({}, client:texts("dealt"))
            client:kill("Creature-1"):advance(0.1)
            assert.are.same({ "70" }, client:texts("kills"))
            assert.are.same({ "70" }, client:texts("dealt"))
        end)

        it("only among the kills when you want hits on your target alone", function()
            Addon:Set("others", false)
            die("Creature-1")
            client:hit("nameplate1", "WOUND", "", 70, FIRE):kill("Creature-1"):advance(0.1)
            assert.are.same({ "70" }, client:texts("kills"))
            assert.are.same({}, client:texts("dealt"))
        end)

        it("is not shown twice, nor when somebody else killed it", function()
            client:hit("target", "WOUND", "", 60, FIRE):kill("Creature-1"):advance(0.1)
            assert.are.same({ "60" }, client:texts("dealt"))
            die("Creature-3")
            client:hit("nameplate1", "WOUND", "", 70, FIRE):kill("Creature-3", "Player-2"):advance(0.1)
            assert.are.same({ "60" }, client:texts("dealt"))
        end)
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
        client:hit("target", "WOUND", "", 70, PHYSICAL):kill("Creature-1"):advance(0.2)
        assert.are.same({ "70" }, client:texts("kills"))
    end)

    it("is not a hit that cannot be yours, unless that is because it was dead already", function()
        Addon:Set("ko", true)
        client.group = true
        client:advance(5)
        client:hit("target", "WOUND", "", 70, FIRE):kill("Creature-1"):advance(0.1)
        assert.is_nil(client:texts("kills")[1]:find("70", 1, true))
        assert.are.same({}, client:texts("dealt"))
        client:advance(5)
        client.units.target.dead = true
        client:hit("target", "WOUND", "", 80, FIRE):kill("Creature-1"):advance(0.1)
        assert.is_truthy(client:texts("kills")[1]:find("80", 1, true))
        assert.are.same({ "80" }, client:texts("dealt"))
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
