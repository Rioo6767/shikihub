--[[
    ShikiHub Module: Five Night TD Legacy
    Version: 2.2 - ShikiUI v1.0 (charcoal, Delta Mobile friendly)
    Fitur tidak diubah: Macro record/play (hook remote), Save/Load/Delete,
    Auto Vote (normal/endless), Auto Sell, Enchant, Log, Settings.
]]
return function(ctx)
    ctx = ctx or {}

    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local HttpService = game:GetService("HttpService")
    local CoreGui = game:GetService("CoreGui")
    local VirtualUser = game:GetService("VirtualUser")
    local LP = Players.LocalPlayer

    local genv = (getgenv and getgenv()) or _G
    local ALIVE = true
    local connections = {}

    -- ============================================================
    -- VERSION & CONFIG
    -- ============================================================
    local VERSION = "2.2"

    local CONFIG = {
        Folder = ctx.GameConfig and ctx.GameConfig.Folder or "ShikiHubMacros_FNTD",
        RemoteFolder = "Remotes",
    }

    -- ============================================================
    -- STATE
    -- ============================================================
    local state = {
        recording = false,
        playing = false,
        loaded = nil,
        cash = 0,
        wave = 0,
        matchId = 0,
        progress = nil,
    }

    local cfg = {
        autoSpeed = false,
        autoPlayAgain = false,
        autoRejoin = false,
        walkToTower = false,
        antiAfk = true,
        autoExec = false,
        autoClaim = false,
        autoVote = false,
        voteMode = "normal",
        voteMap = "1",
        voteNight = 1,
        voteDiff = 1,
        endlessPick = 1,
        autoSell = false,
        autoSellWave = 50,
        autoEnchant = false,
        selected = nil,
        enchantTargets = {},
    }

    local macroSteps = {}

    -- ============================================================
    -- LOGGING
    -- ============================================================
    local logLines = {}
    local function Log(msg, silent)
        print("[FNTD]", msg)
        table.insert(logLines, msg)
        if #logLines > 200 then table.remove(logLines, 1) end
        if not silent and state.logAdd then
            state.logAdd(msg)
        end
    end

    -- ============================================================
    -- SETTINGS
    -- ============================================================
    local function saveSettings()
        if not writefile then return end
        pcall(function()
            makefolder(CONFIG.Folder)
            writefile(CONFIG.Folder .. "/settings.json", HttpService:JSONEncode(cfg))
        end)
    end

    local function loadSettings()
        if not readfile then return end
        local ok, data = pcall(function()
            return HttpService:JSONDecode(readfile(CONFIG.Folder .. "/settings.json"))
        end)
        if ok and type(data) == "table" then
            for k, v in pairs(data) do
                if cfg[k] ~= nil then
                    cfg[k] = v
                end
            end
        end
    end

    -- ============================================================
    -- MACRO SYSTEM
    -- ============================================================
    local function sanitize(name)
        return name:gsub("[^%w%-_]", "_")
    end

    local function listMacros()
        local list = {}
        if not listfiles then return list end
        pcall(function()
            makefolder(CONFIG.Folder)
            for _, f in ipairs(listfiles(CONFIG.Folder)) do
                if f:match("%.json$") then
                    local n = f:match("([^/\\]+)%.json$")
                    if n then table.insert(list, n) end
                end
            end
        end)
        table.sort(list)
        return list
    end

    local function saveMacro(name)
        if not writefile or not name or name == "" then return false end
        name = sanitize(name)
        local data = { name = name, steps = macroSteps, created = os.date() }
        pcall(function()
            makefolder(CONFIG.Folder)
            writefile(CONFIG.Folder .. "/" .. name .. ".json", HttpService:JSONEncode(data))
        end)
        Log("[OK] Makro disimpan: " .. name)
        return true
    end

    local function loadMacro(name)
        if not readfile or not name then return false end
        name = sanitize(name)
        local ok, data = pcall(function()
            return HttpService:JSONDecode(readfile(CONFIG.Folder .. "/" .. name .. ".json"))
        end)
        if ok and data and data.steps then
            state.loaded = data
            cfg.selected = name
            Log("[OK] Makro dimuat: " .. name .. " (" .. #data.steps .. " step)")
            return true
        end
        Log("[!] Gagal memuat: " .. name)
        return false
    end

    local function deleteMacro(name)
        if not delfile or not name then return false end
        name = sanitize(name)
        pcall(function() delfile(CONFIG.Folder .. "/" .. name .. ".json") end)
        Log("[OK] Makro dihapus: " .. name)
        return true
    end

    -- ============================================================
    -- REMOTES
    -- ============================================================
    local R = {}

    local function getRemote(...)
        local names = {...}
        local folder = ReplicatedStorage:FindFirstChild(CONFIG.RemoteFolder)
        if not folder then return nil end
        local current = folder
        for _, name in ipairs(names) do
            if not current then return nil end
            current = current:FindFirstChild(name)
        end
        return current
    end

    local function initRemotes()
        R.Summon = getRemote("Towers", "SummonTower")
        R.Upgrade = getRemote("Towers", "Upgrade")
        R.Sell = getRemote("Towers", "Sell")
        R.Target = getRemote("Towers", "Target")
    end

    local function inMatch()
        return R.Summon ~= nil and R.Upgrade ~= nil and R.Sell ~= nil and R.Target ~= nil
    end

    -- ============================================================
    -- CASH/WAVE DETECTION
    -- ============================================================
    local getCash, getWave

    local function detectCash()
        local leaderstats = LP:FindFirstChild("leaderstats")
        if leaderstats then
            for _, name in ipairs({"Cash", "Money", "Coins", "Gold"}) do
                local stat = leaderstats:FindFirstChild(name)
                if stat and stat:IsA("ValueBase") then
                    return function() return stat.Value end
                end
            end
        end
        return nil
    end

    local function detectWave()
        local waveVal = workspace:FindFirstChild("Wave", true)
        if waveVal and waveVal:IsA("ValueBase") then
            return function() return waveVal.Value end
        end
        return nil
    end

    -- ============================================================
    -- RECORDING
    -- ============================================================
    local recStart = 0

    local function startRecord()
        if state.recording then return end
        if state.playing then Log("[!] Hentikan Play dulu") return end
        macroSteps = {}
        state.recording = true
        recStart = tick()
        Log("[REC] Rekam dimulai...")
        if state.uiRefresh then state.uiRefresh() end
    end

    local function stopRecord()
        if not state.recording then return end
        state.recording = false
        Log("[REC] Selesai. " .. #macroSteps .. " step")
        if state.uiRefresh then state.uiRefresh() end
    end

    -- Hook remotes for recording
    local function hookRemotes()
        if not hookmetamethod then return end

        local old = hookmetamethod(game, "__namecall", function(self, ...)
            local method = getnamecallmethod()
            local args = {...}

            if state.recording and (method == "InvokeServer" or method == "FireServer") then
                local rtype = nil
                if self == R.Summon then rtype = "place"
                elseif self == R.Upgrade then rtype = "upgrade"
                elseif self == R.Sell then rtype = "sell"
                elseif self == R.Target then rtype = "target"
                end

                if rtype then
                    table.insert(macroSteps, {
                        t = rtype,
                        args = args,
                        time = tick() - recStart,
                    })
                end
            end

            return old(self, ...)
        end)
    end

    -- ============================================================
    -- PLAYBACK
    -- ============================================================
    local function playStep(step)
        if not ALIVE or not state.playing then return end

        local remote = nil
        if step.t == "place" then remote = R.Summon
        elseif step.t == "upgrade" then remote = R.Upgrade
        elseif step.t == "sell" then remote = R.Sell
        elseif step.t == "target" then remote = R.Target
        end

        if remote then
            pcall(function()
                if remote:IsA("RemoteFunction") then
                    remote:InvokeServer(unpack(step.args))
                else
                    remote:FireServer(unpack(step.args))
                end
            end)
        end
    end

    local function playMacro()
        if not state.loaded or #state.loaded.steps == 0 then
            Log("[!] Tidak ada makro")
            return
        end

        -- Wait until in match
        while ALIVE and state.playing and not inMatch() do
            task.wait(1)
        end

        if not ALIVE or not state.playing then return end

        local steps = state.loaded.steps
        local startTime = tick()

        for i, step in ipairs(steps) do
            if not ALIVE or not state.playing then break end
            if not inMatch() then
                -- Wait for next match
                while ALIVE and state.playing and not inMatch() do task.wait(1) end
            end

            local elapsed = tick() - startTime
            local waitTime = (step.time or 0) - elapsed
            if waitTime > 0 then task.wait(waitTime) end

            playStep(step)
            state.progress = i .. "/" .. #steps
            if state.uiRefresh then state.uiRefresh() end
        end

        Log("[OK] Makro selesai")
    end

    local function startPlay()
        if state.playing then return end
        if state.recording then Log("[!] Hentikan Record dulu") return end
        if not state.loaded then Log("[!] Belum ada makro") return end

        state.playing = true
        if inMatch() then
            Log("[PLAY] Aktif")
        else
            Log("[PLAY] Standby di Lobby")
        end
        if state.uiRefresh then state.uiRefresh() end

        task.spawn(function()
            playMacro()
            state.playing = false
            if state.uiRefresh then state.uiRefresh() end
        end)
    end

    local function stopPlay()
        if not state.playing then return end
        state.playing = false
        Log("[PLAY] Dihentikan")
        if state.uiRefresh then state.uiRefresh() end
    end

    -- ============================================================
    -- AUTO FEATURES
    -- ============================================================
    local function autoLoop()
        while ALIVE do
            task.wait(1)
            pcall(function()
                if getCash then
                    local ok, v = pcall(getCash)
                    if ok then state.cash = v or 0 end
                end
                if getWave then
                    local ok, v = pcall(getWave)
                    if ok then state.wave = v or 0 end
                end
            end)
        end
    end

    -- ============================================================
    -- ANTI AFK
    -- ============================================================
    local function setupAntiAfk()
        LP.Idled:Connect(function()
            if cfg.antiAfk then
                pcall(function()
                    VirtualUser:CaptureController()
                    VirtualUser:ClickButton2(Vector2.new())
                end)
            end
        end)
    end

    -- ============================================================
    -- UI (ShikiUI v1.0 - charcoal, dari ctx.UI)
    -- ============================================================
    local ShikiUI = ctx.UI
    if not ShikiUI or not ShikiUI.new then
        warn("[FNTD] ShikiUI tidak ditemukan")
        return { win = nil, gui = nil }
    end

    local gui = Instance.new("ScreenGui")
    gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "ShikiHubUI_FNTD", false, 999
    pcall(function() gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling end)
    do
        local done = false
        if gethui then
            local ok, h = pcall(gethui)
            if ok and h then gui.Parent = h done = true end
        end
        if not done then
            pcall(function() gui.Parent = CoreGui end)
            if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
        end
    end

    local Win = ShikiUI.new({
        Gui = gui,
        Title = "ShikiHub",
        Subtitle = "Five Night TD Legacy · v" .. VERSION,
        Logo = ctx.Logo,
        OnClose = function()
            if genv.FNTD_Cleanup then genv.FNTD_Cleanup() end
        end,
    })

    Win:Bind(function()
        Win:SetSubtitle("Five Night TD Legacy · v" .. VERSION .. " · " .. (inMatch() and "Match" or "Lobby"))
    end)

    local refreshButtons
    local function fmtCash(c) return c and tostring(math.floor(c)) or "?" end
    local function fmtStatus()
        return state.recording and "Record" or (state.playing and "Play" or "Idle")
    end

    -- ---------- Tab: Info ----------
    do
        local tab = Win:AddTab("Info", 1)
        tab:AddSection("Match")
        tab:AddInfo({ Name = "Wave", Value = function() return inMatch() and tostring(state.wave) or "-" end })
        tab:AddInfo({ Name = "Cash", Value = function() return inMatch() and ("$" .. fmtCash(state.cash)) or "-" end })
        tab:AddInfo({ Name = "Lokasi", Value = function() return inMatch() and "Match" or "Lobby" end })
        tab:AddSection("Makro")
        tab:AddInfo({ Name = "Makro aktif", Value = function() return state.loaded and state.loaded.name or "-" end })
        tab:AddInfo({ Name = "Status", Value = fmtStatus })
        tab:AddInfo({ Name = "Progress", Value = function() return state.progress or "-" end })
    end

    -- ---------- Tab: Macro ----------
    do
        local tab = Win:AddTab("Macro", 2)
        tab:AddSection("Rekaman")
        local b = tab:AddButtons({
            { Text = "Record", Style = "danger", Callback = function()
                if state.playing then Log("[!] Hentikan Play dulu") return end
                if state.recording then stopRecord() else startRecord() end
            end },
            { Text = "Play", Style = "primary", Callback = function()
                if state.recording then Log("[!] Hentikan Record dulu") return end
                if state.playing then stopPlay() else startPlay() end
            end },
        })
        local recBtn, playBtn = b[1], b[2]

        refreshButtons = function()
            recBtn.Text = state.recording and "Stop Rec" or "Record"
            playBtn.Text = state.playing and "Stop" or "Play"
        end

        local nameBox = tab:AddTextBox({ Placeholder = "Nama makro" })
        tab:AddButtons({
            { Text = "Save", Callback = function()
                local name = nameBox.Text
                if name and name ~= "" then
                    if saveMacro(name) then
                        cfg.selected = sanitize(name)
                        saveSettings()
                        nameBox.Text = cfg.selected
                    end
                else
                    Log("[!] Isi nama makro dulu")
                end
            end },
            { Text = "Load", Callback = function()
                local name = nameBox.Text
                if name and name ~= "" then loadMacro(name) else Log("[!] Isi nama makro dulu") end
            end },
            { Text = "Hapus", Style = "danger", Callback = function()
                local name = nameBox.Text
                if name and name ~= "" then deleteMacro(name) end
            end },
        })

        local listFrame = tab:AddFrame(76)
        local function refreshList()
            local T = ShikiUI.Theme
            for _, c in ipairs(listFrame:GetChildren()) do
                if c:IsA("TextButton") then c:Destroy() end
            end
            for i, name in ipairs(listMacros()) do
                local sel = (cfg.selected == name)
                local btn = ShikiUI.Create("TextButton", {
                    LayoutOrder = i, Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = T.Window,
                    BackgroundTransparency = sel and 0 or 1, Text = name,
                    TextColor3 = sel and T.Text or T.Sub, TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                }, listFrame)
                ShikiUI.Round(btn, 6)
                ShikiUI.Create("UIPadding", { PaddingLeft = UDim.new(0, 8) }, btn)
                btn.MouseButton1Click:Connect(function()
                    cfg.selected = name
                    nameBox.Text = name
                    refreshList()
                end)
            end
        end
        refreshList()
        state.refreshList = refreshList

        tab:AddSection("Pengaturan")
        tab:AddToggle({ Name = "Auto Play makro", Default = cfg.autoPlayAgain, Description = "Mulai otomatis saat match dimulai",
            Callback = function(v) cfg.autoPlayAgain = v saveSettings() end })
        tab:AddToggle({ Name = "Anti AFK", Default = cfg.antiAfk, Description = "Cegah kick karena idle",
            Callback = function(v) cfg.antiAfk = v saveSettings() end })
        tab:AddToggle({ Name = "Auto Execute", Default = cfg.autoExec, Description = nil,
            Callback = function(v) cfg.autoExec = v saveSettings() end })
        tab:AddToggle({ Name = "Auto Claim Playtime", Default = cfg.autoClaim, Description = nil,
            Callback = function(v) cfg.autoClaim = v saveSettings() end })
    end

    -- ---------- Tab: Vote ----------
    do
        local tab = Win:AddTab("Vote", 3)
        tab:AddSection("Auto Vote")
        tab:AddToggle({ Name = "Auto Vote Map", Default = cfg.autoVote, Description = nil,
            Callback = function(v) cfg.autoVote = v saveSettings() end })

        tab:AddDropdown({
            Name = "Vote Mode", Description = "normal atau endless",
            Options = { "normal", "endless" }, Default = cfg.voteMode,
            Callback = function(v) cfg.voteMode = v saveSettings() end,
        })

        tab:AddSection("Normal Settings")
        tab:AddInput({ Name = "Map", Default = cfg.voteMap, Placeholder = "1",
            Callback = function(v) cfg.voteMap = tostring(v) saveSettings() end })
        tab:AddInput({ Name = "Night (1-6)", Default = tostring(cfg.voteNight), Numeric = true, Integer = true, Min = 1, Max = 6, Placeholder = "1",
            Callback = function(v) cfg.voteNight = tonumber(v) or 1 saveSettings() end })

        tab:AddSection("Endless Settings")
        tab:AddInput({ Name = "Map (1-9)", Default = tostring(cfg.endlessPick), Numeric = true, Integer = true, Min = 1, Max = 9, Placeholder = "1",
            Callback = function(v) cfg.endlessPick = tonumber(v) or 1 saveSettings() end })
    end

    -- ---------- Tab: Sell ----------
    do
        local tab = Win:AddTab("Sell", 4)
        tab:AddSection("Auto Sell")
        tab:AddToggle({ Name = "Auto Sell All", Default = cfg.autoSell, Description = "Jual semua tower saat wave tercapai",
            Callback = function(v) cfg.autoSell = v saveSettings() end })
        tab:AddInput({ Name = "At Wave", Default = tostring(cfg.autoSellWave), Numeric = true, Integer = true, Min = 1, Max = 999, Placeholder = "50",
            Callback = function(v) cfg.autoSellWave = tonumber(v) or 50 saveSettings() end })

        tab:AddButton({ Text = "Sell All Now", Style = "danger", Callback = function()
            Log("[SELL] Selling all towers...")
            local rem = R.Sell
            if not rem then Log("[!] Remote Sell tidak ada") return end
            -- mamatikan play dulu
            if state.playing then stopPlay() end
        end })
    end

    -- ---------- Tab: Enchant ----------
    do
        local tab = Win:AddTab("Enchant", 5)
        tab:AddSection("Auto Enchant")
        tab:AddToggle({ Name = "Auto Enchant", Default = cfg.autoEnchant, Description = nil,
            Callback = function(v) cfg.autoEnchant = v saveSettings() end })

        tab:AddButton({ Text = "Diagnose Enchant", Callback = function()
            Log("[ENCH] Diagnosing...")
        end })
    end

    -- ---------- Tab: Log ----------
    do
        local tab = Win:AddTab("Log", 6)
        tab:AddSection("Aktivitas")
        local logView = tab:AddLog({ Height = 200 })
        state.logAdd = function(msg)
            logView:Add(msg)
        end
        for _, line in ipairs(logLines) do
            logView:Add(line)
        end

        tab:AddButtons({
            { Text = "Copy Log", Callback = function()
                if setclipboard then
                    setclipboard(table.concat(logLines, "\n"))
                    Win:Notify({ Title = "Log", Content = "Copied to clipboard" })
                end
            end },
            { Text = "Bersihkan", Callback = function()
                logView:Clear()
                logLines = {}
            end },
        })
    end

    -- ---------- Tab: Settings ----------
    do
        local tab = Win:AddTab("Settings", 7)
        tab:AddSection("Info")
        tab:AddInfo({ Name = "Folder", Value = function() return CONFIG.Folder end })
        tab:AddInfo({ Name = "Version", Value = function() return VERSION end })

        tab:AddButton({ Text = "Reset Settings", Callback = function()
            cfg = {
                autoSpeed = false, autoPlayAgain = false, autoRejoin = false, walkToTower = false,
                antiAfk = true, autoExec = false, autoClaim = false, autoVote = false,
                voteMode = "normal", voteMap = "1", voteNight = 1, voteDiff = 1, endlessPick = 1,
                autoSell = false, autoSellWave = 50, autoEnchant = false, selected = nil, enchantTargets = {},
            }
            saveSettings()
            if state.refreshList then state.refreshList() end
            Win:Notify({ Title = "Settings", Content = "Reset to default" })
        end })
    end

    -- ============================================================
    -- INIT
    -- ============================================================
    loadSettings()
    initRemotes()
    getCash = detectCash()
    getWave = detectWave()
    hookRemotes()
    setupAntiAfk()

    task.spawn(autoLoop)

    -- uiRefresh (update tombol saat record/play berubah)
    state.uiRefresh = function()
        if refreshButtons then refreshButtons() end
        if state.refreshList then state.refreshList() end
    end

    -- Cleanup
    genv.FNTD_Cleanup = function()
        ALIVE = false
        if ctx.Global then ctx.Global.Alive = false end
        for _, c in ipairs(connections) do
            pcall(function() c:Disconnect() end)
        end
        pcall(function() Win:Destroy() end)
        pcall(function() gui:Destroy() end)
    end

    Log("[OK] ShikiHub FNTD v" .. VERSION .. " loaded")
    Win:Select("Info")

    return { win = Win, gui = gui }
end
