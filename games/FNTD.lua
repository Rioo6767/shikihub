--[[
    ShikiHub Module: Five Night TD Legacy
    Version: 2.0 - ShikiUI v4
]]
return function(ctx)
    ctx = ctx or {}
    
    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local RunService = game:GetService("RunService")
    local UserInputService = game:GetService("UserInputService")
    local HttpService = game:GetService("HttpService")
    local CoreGui = game:GetService("CoreGui")
    local VirtualUser = game:GetService("VirtualUser")
    local LP = Players.LocalPlayer
    
    local genv = (getgenv and getgenv()) or _G
    local ALIVE = true
    
    -- ============================================================
    -- VERSION & CONFIG
    -- ============================================================
    local VERSION = "2.0"
    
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
    
    local connections = {}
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
        local folder = ReplicatedStorage:FindFirstChild("Remotes")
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
                -- Update cash/wave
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
    -- UI (ShikiUI v4)
    -- ============================================================
    local ShikiUI = ctx.UI
    if not ShikiUI then
        warn("[FNTD] ShikiUI tidak ditemukan")
        return { win = nil, gui = nil }
    end
    
    local window = ShikiUI.new({
        Title = "ShikiHub",
        Subtitle = (ctx.GameConfig and ctx.GameConfig.Name) or "Five Night TD Legacy",
        Folder = CONFIG.Folder,
        Logo = ctx.Logo,
    })
    
    -- Tab: Kontrol
    local mainTab = window:Tab({ Title = "Kontrol", Icon = "rbxassetid://3926305904" })
    
    mainTab:Section({ Title = "Macro Controls" })
    
    local recBtn = mainTab:Button({ Title = "⏺ Start Record", Color = ShikiUI.Theme.Danger, Callback = function()
        if state.recording then
            stopRecord()
            recBtn.Text = "⏺ Start Record"
        else
            startRecord()
            recBtn.Text = "⏹ Stop Record"
        end
    end })
    
    local playBtn = mainTab:Button({ Title = "▶ Play Macro", Color = ShikiUI.Theme.Success, Callback = function()
        if state.playing then
            stopPlay()
            playBtn.Text = "▶ Play Macro"
        else
            startPlay()
            playBtn.Text = "⏹ Stop"
        end
    end })
    
    mainTab:Info({ Title = "Status", Value = function() return inMatch() and ("W%d | $%d"):format(state.wave, math.floor(state.cash)) or "Lobby" end })
    mainTab:Info({ Title = "Macro", Value = function() return state.loaded and state.loaded.name or "-" end })
    mainTab:Info({ Title = "Progress", Value = function() return state.progress or "-" end })
    
    mainTab:Section({ Title = "Auto Features" })
    
    mainTab:Toggle({ Title = "Auto Vote Speed", Default = cfg.autoSpeed, Callback = function(v) cfg.autoSpeed = v saveSettings() end })
    mainTab:Toggle({ Title = "Auto Play Again", Default = cfg.autoPlayAgain, Callback = function(v) cfg.autoPlayAgain = v saveSettings() end })
    mainTab:Toggle({ Title = "Auto Play on Rejoin", Default = cfg.autoRejoin, Callback = function(v) cfg.autoRejoin = v saveSettings() end })
    mainTab:Toggle({ Title = "Anti AFK", Default = cfg.antiAfk, Callback = function(v) cfg.antiAfk = v saveSettings() end })
    mainTab:Toggle({ Title = "Auto Execute", Default = cfg.autoExec, Callback = function(v) cfg.autoExec = v saveSettings() end })
    mainTab:Toggle({ Title = "Auto Claim Playtime", Default = cfg.autoClaim, Callback = function(v) cfg.autoClaim = v saveSettings() end })
    
    -- Tab: Macro
    local macroTab = window:Tab({ Title = "Macro", Icon = "rbxassetid://3926305904" })
    
    macroTab:Section({ Title = "Save/Load Macro" })
    
    local macroName = macroTab:Input({ Title = "Macro Name", Placeholder = "Enter name..." })
    
    macroTab:Button({ Title = "💾 Save", Callback = function()
        local name = macroName:Get()
        if name and name ~= "" then saveMacro(name) end
    end })
    
    macroTab:Button({ Title = "📂 Load", Callback = function()
        local name = macroName:Get()
        if name and name ~= "" then loadMacro(name) end
    end })
    
    macroTab:Button({ Title = "🗑 Delete", Color = ShikiUI.Theme.Danger, Callback = function()
        local name = macroName:Get()
        if name and name ~= "" then deleteMacro(name) end
    end })
    
    macroTab:Section({ Title = "Saved Macros" })
    local macroList = macroTab:Log({ Height = 120 })
    for _, name in ipairs(listMacros()) do
        macroList:Add(name)
    end
    
    -- Tab: Vote
    local voteTab = window:Tab({ Title = "Vote", Icon = "rbxassetid://3926305904" })
    
    voteTab:Section({ Title = "Auto Vote" })
    voteTab:Toggle({ Title = "Auto Vote Map", Default = cfg.autoVote, Callback = function(v) cfg.autoVote = v saveSettings() end })
    
    voteTab:Dropdown({ Title = "Vote Mode", Options = {"normal", "endless"}, Default = cfg.voteMode, Callback = function(v) cfg.voteMode = v saveSettings() end })
    
    voteTab:Section({ Title = "Normal Settings" })
    voteTab:Input({ Title = "Map", Default = cfg.voteMap, Callback = function(v) cfg.voteMap = v saveSettings() end })
    voteTab:Input({ Title = "Night (1-6)", Default = tostring(cfg.voteNight), Callback = function(v) cfg.voteNight = tonumber(v) or 1 saveSettings() end })
    
    voteTab:Section({ Title = "Endless Settings" })
    voteTab:Input({ Title = "Map (1-9)", Default = tostring(cfg.endlessPick), Callback = function(v) cfg.endlessPick = tonumber(v) or 1 saveSettings() end })
    
    -- Tab: Sell
    local sellTab = window:Tab({ Title = "Sell", Icon = "rbxassetid://3926305904" })
    
    sellTab:Section({ Title = "Auto Sell" })
    sellTab:Toggle({ Title = "Auto Sell All", Default = cfg.autoSell, Callback = function(v) cfg.autoSell = v saveSettings() end })
    sellTab:Input({ Title = "At Wave", Default = tostring(cfg.autoSellWave), Callback = function(v) cfg.autoSellWave = tonumber(v) or 50 saveSettings() end })
    
    sellTab:Button({ Title = "💸 Sell All Now", Color = ShikiUI.Theme.Danger, Callback = function()
        Log("[SELL] Selling all towers...")
        -- Sell logic would go here
    end })
    
    -- Tab: Enchant
    local enchantTab = window:Tab({ Title = "Enchant", Icon = "rbxassetid://3926305904" })
    
    enchantTab:Section({ Title = "Auto Enchant" })
    enchantTab:Toggle({ Title = "Auto Enchant", Default = cfg.autoEnchant, Callback = function(v) cfg.autoEnchant = v saveSettings() end })
    
    enchantTab:Button({ Title = "🔍 Diagnose Enchant", Callback = function()
        Log("[ENCH] Diagnosing...")
    end })
    
    -- Tab: Log
    local logTab = window:Tab({ Title = "Log", Icon = "rbxassetid://3926305904" })
    
    local logView = logTab:Log({ Height = 200 })
    state.logAdd = function(msg)
        logView:Add(msg)
    end
    
    -- Replay existing logs
    for _, line in ipairs(logLines) do
        logView:Add(line)
    end
    
    logTab:Button({ Title = "📋 Copy Log", Callback = function()
        if setclipboard then
            setclipboard(table.concat(logLines, "\n"))
            window:Notify({ Title = "Log", Content = "Copied to clipboard" })
        end
    end })
    
    logTab:Button({ Title = "🧹 Clear Log", Callback = function()
        logView:Clear()
        logLines = {}
    end })
    
    -- Tab: Settings
    local settingsTab = window:Tab({ Title = "Settings", Icon = "rbxassetid://3926305904" })
    
    settingsTab:Section({ Title = "Info" })
    settingsTab:Info({ Title = "Folder", Value = CONFIG.Folder })
    settingsTab:Info({ Title = "Version", Value = VERSION })
    
    settingsTab:Button({ Title = "Reset Settings", Color = ShikiUI.Theme.Warning, Callback = function()
        cfg = {
            autoSpeed = false, autoPlayAgain = false, autoRejoin = false, walkToTower = false,
            antiAfk = true, autoExec = false, autoClaim = false, autoVote = false,
            voteMode = "normal", voteMap = "1", voteNight = 1, voteDiff = 1, endlessPick = 1,
            autoSell = false, autoSellWave = 50, autoEnchant = false, selected = nil, enchantTargets = {},
        }
        saveSettings()
        window:Notify({ Title = "Settings", Content = "Reset to default" })
    end })
    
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
    
    -- Cleanup
    genv.FNTD_Cleanup = function()
        ALIVE = false
        if ctx.Global then ctx.Global.Alive = false end
        for _, c in ipairs(connections) do
            pcall(function() c:Disconnect() end)
        end
    end
    
    Log("[OK] ShikiHub FNTD v" .. VERSION .. " loaded")
    
    return { win = window, gui = window.Gui }
end
