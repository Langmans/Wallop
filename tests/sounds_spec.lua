-- What you hear (Core\Sounds.lua).

local PHYSICAL = 1

describe("a sound", function()
    local client, Addon
    local CRIT, WALLOP = "Interface\\crit.ogg Master", "Interface\\wallop.ogg Master"
    local KILL, BUFF = "Interface\\kill.ogg Master", "Interface\\buff.ogg"

    local function start(opts)
        client = NewClient(opts):login()
        Addon = client.Addon
        Addon:Set("merge", 0)
        for _, key in ipairs({ "crit", "wallop", "kill", "buff" }) do
            LibStub("LibSharedMedia-3.0"):Register("sound", key, "Interface\\" .. key .. ".ogg")
            Addon:SetSound(key, key)
        end
        client.played, client.stopped = {}, {}
    end
    before_each(function()
        start()
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    local function deal(amount, flag)
        client:hit("target", "WOUND", flag or "", amount, PHYSICAL)
    end

    it("comes with a crit, not with a normal hit or one you take", function()
        deal(10)
        client:hit("player", "WOUND", "CRITICAL", 10, PHYSICAL)
        assert.are.same({}, client.played)
        deal(20, "CRITICAL")
        assert.are.same({ CRIT }, client.played)
    end)

    it("is one for several crits at once", function()
        deal(20, "CRITICAL")
        deal(20, "CRITICAL")
        assert.are.equal(1, #client.played)
        client:advance(0.5)
        deal(20, "CRITICAL")
        assert.are.equal(2, #client.played)
    end)

    it("of more weight takes the place of a lesser one", function()
        for _ = 1, 10 do
            deal(10)
        end
        deal(15, "CRITICAL")
        deal(500, "CRITICAL")
        client:kill("Creature-1"):advance(0.1)
        assert.are.same({ CRIT, WALLOP, KILL }, client.played)
        assert.are.same({ 1, 2 }, client.stopped)
        deal(30, "CRITICAL")
        assert.are.equal(3, #client.played, "the kill goes on")
    end)

    it("comes with a killing blow the game does not tell the hit of", function()
        client:kill("Creature-1"):advance(0.1)
        assert.are.same({ KILL }, client.played)
    end)

    it("does not come with what may be somebody else's, nor from a place that is off", function()
        client.group = true
        client:advance(5)
        deal(20, "CRITICAL")
        client:advance(0.2)
        assert.are.equal(1, #client:lines("dealt"))
        client.group = false
        Addon:SetArea("dealt", "on", false)
        deal(20, "CRITICAL")
        assert.are.same({}, client.played)
    end)

    it("is none when you want none, or when its addon is gone", function()
        Addon:SetSound("crit", "None")
        deal(20, "CRITICAL")
        Addon:SetSound("crit", "not there")
        client.played = {}
        deal(20, "CRITICAL")
        assert.are.same({}, client.played)
    end)

    it("plays as you choose it, in the example, and not while you move things", function()
        Addon:SetSound("wallop", "crit")
        assert.are.same({ CRIT }, client.played)
        client:advance(1)
        client.played = {}
        Addon:ToggleTest()
        client:advance(5)
        assert.is_true(#client.played > 0)
        Addon:ToggleTest()
        client.played = {}
        client:enterEditMode():advance(6)
        assert.are.same({}, client.played)
    end)

    describe("for a buff", function()
        ---What the game has been asked to play, by spell.
        local function asked()
            local files = {}
            for _, sound in pairs(client.auraSounds) do
                files[sound.spellID] = sound.soundFileName or sound.soundFileID
            end
            return files
        end

        it("is left to the game, for the ones you chose", function()
            assert.are.equal(BUFF, asked()[1044])
            for _, sound in pairs(client.auraSounds) do
                assert.are.equal("player", sound.unitToken)
                assert.are.equal("Master", sound.outputChannel)
            end
            Addon:SetBuff(1044, false)
            assert.is_nil(asked()[1044])
            Addon:SetBuff(77, true)
            assert.are.equal(BUFF, asked()[77])
        end)

        it("can be a file of the game's own", function()
            LibStub("LibSharedMedia-3.0"):Register("sound", "own", 567)
            Addon:SetSound("buff", "own")
            assert.are.equal(567, asked()[1044])
        end)

        it("is asked for once, and not without a sound", function()
            local before = client.asks
            Addon:Set("merge", 0.2)
            assert.are.equal(before, client.asks)
            Addon:SetSound("buff", "None")
            assert.are.same({}, asked())
        end)

        it("waits for the end of a fight, as the game may refuse it", function()
            client.inCombat = true
            Addon:SetBuff(1044, false)
            assert.is_string(asked()[1044])
            client.inCombat = false
            client:fire("PLAYER_REGEN_ENABLED")
            assert.is_nil(asked()[1044])
        end)

        it("is for a spell by its number, or by name when you know it", function()
            assert.are.equal(1044, Addon.FindSpell(" 1044 "))
            assert.are.equal(1044, Addon.FindSpell("Blessing of Freedom"))
            assert.is_nil(Addon.FindSpell("nothing"))
            assert.is_nil(Addon.FindSpell("99999999"))
        end)
    end)
end)
