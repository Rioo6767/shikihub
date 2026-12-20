--[[
    ShikiHub Module: Noob Tower Defense 2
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
    
    -- ============================================================
    -- CONFIG
    -- ============================================================
    local CONFIG = {
        Folder = ctx.GameConfig and ctx.GameConfig.Folder or "ShikiHubMacros_NBTD2",
        RemoteFolder = "Remotes",
        Remotes = {
            Place = "PlaceTower",
            Action = "TowerAction",
            Skip = "SkipVote",
            Speed = "SpeedVote",
            Match = "DefeatAction",
            Crate = "Crate",
        },
        IdMode = "stable",
        MaxTries = 80,
        SummonAmount = 10,
        SummonDelay = 1.5,
        SkipInterval = 3,
        MatchArg = "PlayAgain",
        AbilityInterval = 0.3,
        VoteDelay = 7,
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
    }
    
    local cfg = {
        autoPlay = false,
        autoReplay = false,
        autoStart = false,
        autoSpeed = false,
        autoVote = false,
        autoSkip = false,
        autoSell = false,
        autoAbility = false,
        antiAfk = true,
        sellWave = 50,
        selected = nil,
    }
    
    local connections = {}
    local macroSteps = {}
    local ALIVE = true
    
    -- ============================================================
    -- UTILITIES
    -- ============================================================
    local function Log(msg, silent)
        print("[NBTD2]", msg)
        if not silent and state.logAdd then
            state.logAdd(msg)
        end
    end
    
    local function saveSettings()
        if not writefile then return end
        local data = {
            autoPlay = cfg.autoPlay,
            autoReplay = cfg.autoReplay,
            autoStart = cfg.autoStart,
            autoSpeed = cfg.autoSpeed,
            autoVote = cfg.autoVote,
            autoSkip = cfg.autoSkip,
            autoSell = cfg.autoSell,
            autoAbility = cfg.autoAbility,
            antiAfk = cfg.antiAfk,
            sellWave = cfg.sellWave,
            selected = cfg.selected,
        }
        pcall(function()
            makefolder(CONFIG.Folder)
            writefile(CONFIG.Folder .. "/settings.json", HttpService:JSONEncode(data))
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
        local data = {
            name = name,
            steps = macroSteps,
            created = os.date(),
        }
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
        Log("[!] Gagal memuat makro: " .. name)
        return false
    end
    
    local function deleteMacro(name)
        if not delfile or not name then return false end
        name = sanitize(name)
        pcall(function()
            delfile(CONFIG.Folder .. "/" .. name .. ".json")
        end)
        Log("[OK] Makro dihapus: " .. name)
        return true
    end
    
    -- ============================================================
    -- REMOTE HELPERS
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
        R.Place = getRemote("PlaceTower") or getRemote("Place")
        R.Action = getRemote("TowerAction") or getRemote("Action")
        R.Skip = getRemote("SkipVote") or getRemote("Skip")
        R.Speed = getRemote("SpeedVote") or getRemote("Speed")
        R.Match = getRemote("DefeatAction") or getRemote("Match")
        R.Crate = getRemote("Crate")
    end
    
    -- ============================================================
    -- CASH/WAVE DETECTION
    -- ============================================================
    local function detectCash()
        -- Try leaderstats
        local leaderstats = LP:FindFirstChild("leaderstats")
        if leaderstats then
            for _, name in ipairs({"Cash", "Money", "Coins", "Gold"}) do
                local stat = leaderstats:FindFirstChild(name)
                if stat and stat:IsA("ValueBase") then
                    return function() return stat.Value end, stat
                end
            end
        end
        return nil, nil
    end
    
    local function detectWave()
        -- Try to find wave in workspace or GUI
        local workspaceWave = workspace:FindFirstChild("Wave", true)
        if workspaceWave and workspaceWave:IsA("ValueBase") then
            return function() return workspaceWave.Value end
        end
        return nil
    end
    
    local getCash, cashInst = detectCash()
    local getWave = detectWave()
    
    -- ============================================================
    -- RECORDING
    -- ============================================================
    local function startRecord()
        if state.recording then return end
        if state.playing then
            Log("[!] Hentikan Play dulu")
            return
        end
        macroSteps = {}
        state.recording = true
        Log("[REC] Rekam makro dimulai...")
        if state.uiRefresh then state.uiRefresh() end
    end
    
    local function stopRecord()
        if not state.recording then return end
        state.recording = false
        Log("[REC] Rekam selesai. " .. #macroSteps .. " step.")
        if state.uiRefresh then state.uiRefresh() end
    end
    
    -- Hook remote calls for recording
    local function hookRemotes()
        if not hookmetamethod then return end
        
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            local method = getnamecallmethod()
            local args = {...}
            
            if state.recording and (method == "InvokeServer" or method == "FireServer") then
                local remoteName = self.Name
                local remoteType = nil
                
                if self == R.Place then remoteType = "place"
                elseif self == R.Action then remoteType = "action"
                elseif self == R.Skip then remoteType = "skip"
                elseif self == R.Speed then remoteType = "speed"
                end
                
                if remoteType then
                    table.insert(macroSteps, {
                        t = remoteType,
                        args = args,
                        time = tick() - (state.recStart or tick()),
                    })
                end
            end
            
            return oldNamecall(self, ...)
        end)
    end
    
    -- ============================================================
    -- PLAYBACK
    -- ============================================================
    local function playStep(step)
        if not ALIVE or not state.playing then return end
        
        local remote = nil
        if step.t == "place" then remote = R.Place
        elseif step.t == "action" then remote = R.Action
        elseif step.t == "skip" then remote = R.Skip
        elseif step.t == "speed" then remote = R.Speed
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
        
        local steps = state.loaded.steps
        local startTime = tick()
        
        for i, step in ipairs(steps) do
            if not ALIVE or not state.playing then break end
            
            -- Wait for time offset
            local elapsed = tick() - startTime
            local waitTime = (step.time or 0) - elapsed
            if waitTime > 0 then
                task.wait(waitTime)
            end
            
            playStep(step)
            state.progress = i .. "/" .. #steps
            if state.uiRefresh then state.uiRefresh() end
        end
        
        Log("[OK] Makro selesai")
    end
    
    local function startPlay()
        if state.playing then return end
        if state.recording then
            Log("[!] Hentikan Record dulu")
            return
        end
        if not state.loaded then
            Log("[!] Belum ada makro")
            return
        end
        
        state.playing = true
        Log("[PLAY] Memutar makro...")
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
                    local ok, val = pcall(getCash)
                    if ok and type(val) == "number" then
                        state.cash = val
                    end
                end
                if getWave then
                    local ok, val = pcall(getWave)
                    if ok and type(val) == "number" then
                        state.wave = val
                    end
                end
                
                -- Auto Speed Vote
                if cfg.autoSpeed and state.wave <= 1 and R.Speed then
                    pcall(function() R.Speed:InvokeServer(2) end)
                end
                
                -- Auto Skip
                if cfg.autoSkip and R.Skip then
                    pcall(function() R.Skip:InvokeServer() end)
                end
                
                -- Auto Sell at wave
                if cfg.autoSell and state.wave >= cfg.sellWave and R.Action then
                    -- Sell all towers logic would go here
                end
                
                -- Auto Replay
                if cfg.autoReplay and R.Match then
                    pcall(function() R.Match:InvokeServer(CONFIG.MatchArg) end)
                end
            end)
        end
    end
    
    -- ============================================================
    -- ANTI AFK
    -- ============================================================
    local function setupAntiAfk()
        if not cfg.antiAfk then return end
        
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
        warn("[NBTD2] ShikiUI tidak ditemukan")
        return { win = nil, gui = nil }
    end
    
    local window = ShikiUI.new({
        Title = "ShikiHub",
        Subtitle = (ctx.GameConfig and ctx.GameConfig.Name) or "Noob Tower Defense 2",
        Folder = CONFIG.Folder,
        Logo = ctx.Logo,
    })
    
    -- Tab: Main
    local mainTab = window:Tab({ Title = "Main", Icon = "rbxassetid://3926305904", IconColor = ShikiUI.Theme.Accent })
    
    mainTab:Section({ Title = "Macro" })
    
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
    
    mainTab:Info({ Title = "Status", Value = function() return state.playing and "Playing" or (state.recording and "Recording" or "Idle") end })
    mainTab:Info({ Title = "Macro", Value = function() return state.loaded and state.loaded.name or "-" end })
    mainTab:Info({ Title = "Progress", Value = function() return state.progress or "-" end })
    mainTab:Info({ Title = "Cash", Value = function() return tostring(math.floor(state.cash)) end })
    mainTab:Info({ Title = "Wave", Value = function() return tostring(state.wave) end })
    
    mainTab:Section({ Title = "Auto Features" })
    
    mainTab:Toggle({ Title = "Auto Play", Default = cfg.autoPlay, Callback = function(v) cfg.autoPlay = v saveSettings() end })
    mainTab:Toggle({ Title = "Auto Replay", Default = cfg.autoReplay, Callback = function(v) cfg.autoReplay = v saveSettings() end })
    mainTab:Toggle({ Title = "Auto Speed Vote", Default = cfg.autoSpeed, Callback = function(v) cfg.autoSpeed = v saveSettings() end })
    mainTab:Toggle({ Title = "Auto Skip", Default = cfg.autoSkip, Callback = function(v) cfg.autoSkip = v saveSettings() end })
    mainTab:Toggle({ Title = "Auto Sell @Wave", Default = cfg.autoSell, Callback = function(v) cfg.autoSell = v saveSettings() end })
    mainTab:Toggle({ Title = "Anti AFK", Default = cfg.antiAfk, Callback = function(v) cfg.antiAfk = v saveSettings() end })
    
    -- Tab: Macro Manager
    local macroTab = window:Tab({ Title = "Macro", Icon = "rbxassetid://3926305904" })
    
    macroTab:Section({ Title = "Save/Load" })
    
    local macroName = macroTab:Input({ Title = "Macro Name", Placeholder = "Enter name..." })
    
    macroTab:Button({ Title = "💾 Save Macro", Callback = function()
        if macroName:Get() and macroName:Get() ~= "" then
            saveMacro(macroName:Get())
        else
            Log("[!] Isi nama makro dulu")
        end
    end })
    
    macroTab:Button({ Title = "📂 Load Macro", Callback = function()
        if macroName:Get() and macroName:Get() ~= "" then
            loadMacro(macroName:Get())
        else
            Log("[!] Isi nama makro dulu")
        end
    end })
    
    macroTab:Button({ Title = "🗑 Delete Macro", Color = ShikiUI.Theme.Danger, Callback = function()
        if macroName:Get() and macroName:Get() ~= "" then
            deleteMacro(macroName:Get())
        end
    end })
    
    macroTab:Section({ Title = "Saved Macros" })
    
    local macroList = macroTab:Log({ Height = 150 })
    for _, name in ipairs(listMacros()) do
        macroList:Add(name)
    end
    
    -- Tab: Settings
    local settingsTab = window:Tab({ Title = "Settings", Icon = "rbxassetid://3926305904" })
    
    settingsTab:Section({ Title = "Configuration" })
    settingsTab:Info({ Title = "Macro Folder", Value = CONFIG.Folder })
    settingsTab:Info({ Title = "Version", Value = "2.0" })
    
    settingsTab:Button({ Title = "Reset Settings", Color = ShikiUI.Theme.Warning, Callback = function()
        cfg = {
            autoPlay = false, autoReplay = false, autoStart = false, autoSpeed = false,
            autoVote = false, autoSkip = false, autoSell = false, autoAbility = false,
            antiAfk = true, sellWave = 50, selected = nil,
        }
        saveSettings()
        window:Notify({ Title = "Settings", Content = "Settings reset to default" })
    end })
    
    -- ============================================================
    -- INIT
    -- ============================================================
    loadSettings()
    initRemotes()
    hookRemotes()
    setupAntiAfk()
    
    task.spawn(autoLoop)
    
    -- Cleanup function
    genv.__ShikiHubCleanup = function()
        ALIVE = false
        if ctx.Global then ctx.Global.Alive = false end
        for _, c in ipairs(connections) do
            pcall(function() c:Disconnect() end)
        end
    end
    
    Log("[OK] ShikiHub NBTD2 loaded")
    
    return { win = window, gui = window.Gui }
end
