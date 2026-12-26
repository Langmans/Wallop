-- Two schools that meet on one enemy (Core\React.lua).

local PHYSICAL, HOLY, FIRE, FROST = 1, 2, 4, 16

describe("a reaction", function()
    local client, Addon

    before_each(function()
        client = NewClient():login()
        Addon = client.Addon
        Addon:Set("merge", 0)
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    local function deal(school, unit, amount)
        client:hit(unit or "target", "WOUND", "", amount or 10, school)
        local lines = client:lines("dealt")
        return lines[#lines]
    end
    ---What a line says, without its colours.
    local function says(line)
        return (line.text.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    end

    it("names both schools, from the colour of the first to that of the second", function()
        assert.are.equal("10", says(deal(FIRE)))
        client:advance(1)
        local line = deal(FROST)
        assert.are.equal("10 Frostfire", says(line))
        assert.is_truthy(line.text.text:find("|cffff7f00F", 1, true), line.text.text)
        assert.is_truthy(line.text.text:find("|cff66ccffe", 1, true), line.text.text)
        assert.is_true(line.entered.playing)
    end)

    it("and all magic have the colours you choose, here or in another addon", function()
        local options = LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1")
        options.args.look.args.schoolColors.args.fire.set({ "fire" }, 0, 0, 1)
        assert.are.same({ 0, 0, 1 }, deal(FIRE).text.color)
        assert.is_truthy(deal(FROST).text.text:find("|cff0000ffF", 1, true))
        local saved = {}
        local other = LibStub("LibOldSchool-1.0"):New({
            saved = function()
                return saved
            end,
        })
        other:Set("holy", 1, 0, 0)
        client:advance(3)
        assert.are.same({ 1, 0, 0 }, deal(HOLY).text.color)
        assert.are.same({ 1, 0, 0 }, Addon.db.global.schools.shared.colors.holy)
    end)

    it("uses both up", function()
        deal(FIRE)
        deal(FROST)
        assert.are.equal("10", says(deal(FIRE)))
        assert.are.equal("10 Frostfire", says(deal(FROST)))
    end)

    it("takes two that are magic and not the same, on one enemy, soon", function()
        client.units.nameplate2 = { threat = 1, guid = "Creature-2" }
        deal(PHYSICAL)
        deal(FIRE)
        assert.are.equal("10", says(deal(FIRE)))
        assert.are.equal("10", says(deal(PHYSICAL)))
        assert.are.equal("10", says(deal(FROST, "nameplate2")))
        client:advance(5)
        assert.are.equal("10", says(deal(FROST)))
    end)

    it("is also with what somebody else did, and only at a hit of yours", function()
        client.group = true
        client:advance(5)
        client:hit("target", "WOUND", "", 70, FIRE)
        assert.are.same({}, client:texts("dealt"))
        client:cast(1):hit("target", "WOUND", "", 10, HOLY)
        assert.are.equal("10 both 6", says(client:lines("dealt")[1]))
        client:advance(1):hit("target", "WOUND", "", 70, FIRE)
        assert.are.equal(1, #client:lines("dealt"))
    end)

    it("is not there when a school is hidden, has no name together, or when you want none", function()
        deal(SECRET)
        assert.are.equal("10", says(deal(FIRE)))
        client.units.target.guid = SECRET
        assert.are.equal("10", says(deal(FROST)))
        client.units.target.guid = "Creature-1"
        client.schoolNames = {}
        assert.are.equal("10", says(deal(FROST)))
        Addon:Set("reactions", false)
        assert.are.equal("10", says(deal(HOLY)))
    end)

    it("does not add up with a plain hit", function()
        Addon:Set("merge", 0.4)
        deal(FIRE)
        deal(FROST)
        deal(FROST)
        assert.are.equal(3, #client:lines("dealt"))
    end)

    it("is in the example too", function()
        Addon:ToggleTest()
        local seen = false
        for _ = 1, 20 do
            client:advance(0.3)
            for _, line in ipairs(client:lines("dealt")) do
                seen = seen or says(line):find("Shadowflame", 1, true) ~= nil
            end
        end
        assert.is_true(seen)
    end)
end)
