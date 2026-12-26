-- The development screenshots (Core\Dev.lua), only in a copy straight from the repository.

---The development box of the options, as AceConfig gets it.
---@return table
local function devOptions()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.general.args.dev
end

---A logged-in repository copy with the dev screenshots switched on.
---@return table
local function devClient()
    local client = NewClient({ dev = true }):login()
    devOptions().args.on.set({}, true)
    return client
end

---Opens the options window, or closes it, through the slash command.
---@param client table
local function toggle(client)
    client:slash("options")
end

describe("the dev screenshots", function()
    it("are switched off at first", function()
        local client = NewClient({ dev = true }):login()
        assert.is_false(devOptions().args.on.get())
        toggle(client)
        client:advance(1)
        assert.are.equal(0, client.screenshots)
    end)

    it("say the kind in grey, then take one screenshot a moment later", function()
        local client = devClient()
        client.Addon:OpenOptions()
        assert.is_true(client:printedContains("|cff888888[" .. TOC_NAME .. " dev] options window|r"))
        assert.are.equal(0, client.screenshots)
        client:advance(0.5)
        assert.are.equal(1, client.screenshots)
    end)

    it("take each kind once, until forgotten", function()
        local client = devClient()
        toggle(client)
        toggle(client)
        client:advance(3)
        toggle(client)
        toggle(client)
        assert.are.equal(1, client.screenshots)
        devOptions().args.forget.func()
        toggle(client)
        client:advance(1)
        assert.are.equal(2, client.screenshots)
    end)

    it("wait two seconds between screenshots: a kind too soon is taken the next time", function()
        local client = devClient()
        toggle(client)
        toggle(client)
        devOptions().args.forget.func()
        toggle(client)
        toggle(client)
        assert.are.equal(1, client.screenshots)
        client:advance(2)
        toggle(client)
        client:advance(0.5)
        assert.are.equal(2, client.screenshots)
    end)

    it("show each kind of hit, but not from the example", function()
        local client = devClient()
        client.Addon:ToggleTest()
        client:advance(6)
        client.Addon:ToggleTest()
        assert.are.equal(0, client.screenshots)
        local function kinds(...)
            client:advance(3)
            client.Addon.Present(...)
            client:advance(1)
        end
        kinds("dealt", "WOUND", "", 5, 1, nil, false, false)
        kinds("dealt", "WOUND", "CRITICAL", 5, 1, nil, false, false)
        kinds("dealt", "WOUND", "CRITICAL", 50, 1, nil, false, true)
        kinds("dealt", "WOUND", "", 5, 1, nil, true, false)
        kinds("taken", "WOUND", "", SECRET, 1)
        kinds("taken", "WOUND", "", 5, 1)
        kinds("heals", "HEAL", "", 5, 2)
        kinds("dealt", "WOUND", "", 5, 1, nil, false, false, client:addPlate("target"))
        kinds("kills", "WOUND", "", 5, 1, nil, false, true)
        client:advance(3)
        client.inCombat = true
        client:aura("SPELL_AURA_START", SECRET):advance(1)
        assert.are.equal(10, client.screenshots)
        for _, kind in ipairs({
            "dealt",
            "taken",
            "heals",
            "crit",
            "wallop",
            "unsure",
            "hidden amount",
            "dealt over a nameplate",
            "kills",
            "auras",
        }) do
            assert.is_true(client:printedContains("dev] " .. kind), kind)
        end
    end)

    it("are not in a release", function()
        local client = NewClient():login()
        assert.is_nil(client.Addon.DevOptions)
    end)
end)
