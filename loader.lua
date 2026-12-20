--[[
    ShikiHub Multi-Game Loader (GitHub Version)
    
    Usage:
        loadstring(game:HttpGet("https://raw.githubusercontent.com/USERNAME/ShikiHub/main/loader.lua"))()
    
    Structure:
        /ShikiHub/
        ├── loader.lua
        ├── ShikiUI.lua
        └── games/
            ├── NBTD2.lua
            └── FNTD.lua
]]
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local CoreGui = game:GetService("CoreGui")
local LocalPlayer = Players.LocalPlayer

-- ============================================================
-- CONFIG - GANTI DENGAN URL REPO ANDA
-- ============================================================
local REPO_URL = "https://raw.githubusercontent.com/USERNAME/ShikiHub/main"

-- Logo SHIKI TEAM (embedded base64, 96x96 PNG, putih dengan transparan)
local LOGO_B64 = [==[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]==]
local function resolveLogo()
    local gca = getcustomasset or getsynasset
    if gca then
        local ok, res = pcall(function()
            local bin
            pcall(function()
                local http = game:GetService("HttpService")
                bin = http:JSONDecode('{"v":"'..LOGO_B64..'"}')
            end)
            if not bin then
                local n = #LOGO_B64
                local t = table.create(n)
                local b = {A=0,B=1,C=2,D=3,E=4,F=5,G=6,H=7,I=8,J=9,K=10,L=11,M=12,N=13,O=14,P=15,Q=16,R=17,S=18,T=19,U=20,V=21,W=22,X=23,Y=24,Z=25,a=26,b=27,c=28,d=29,e=30,f=31,g=32,h=33,i=34,j=35,k=36,l=37,m=38,n=39,o=40,p=41,q=42,r=43,s=44,t=45,u=46,v=47,w=48,x=49,y=50,z=51,["0"]=52,["1"]=53,["2"]=54,["3"]=55,["4"]=56,["5"]=57,["6"]=58,["7"]=59,["8"]=60,["9"]=61,["+"]=62,["/"]=63}
                local v = 0
                local bb = 0
                local out = table.create(math.ceil(n*3/4))
                for i = 1, n do
                    local c = LOGO_B64:sub(i,i)
                    local d = b[c]
                    if d then
                        v = v * 64 + d
                        bb = bb + 6
                        while bb >= 8 do
                            bb = bb - 8
                            out[#out+1] = string.char(math.floor(v / 2^bb) % 256)
                        end
                    end
                end
                bin = table.concat(out)
            end
            return gca({Name = "ShikiLogo.png", Data = bin})
        end)
        if ok and type(res) == "string" and res ~= "" then return res end
    end
    return nil
end

-- ============================================================
-- GLOBAL STATE
-- ============================================================
local genv = (getgenv and getgenv()) or _G
if genv.__ShikiHubGlobal and genv.__ShikiHubGlobal.Alive then
    local glob = genv.__ShikiHubGlobal
    if glob.UI and glob.UI.win then glob.UI.win:Toggle() end
    return
end

-- ============================================================
-- GAME DETECTION
-- ============================================================
local GAMES = {
    NBTD2 = {
        Name   = "Noob Tower Defense 2",
        Short  = "NBTD2",
        Module = "games/NBTD2.lua",
        Folder = "ShikiHubMacros_NBTD2",
        Ids    = { 107692872394679 },
        Keys   = { "noob tower defense", "nbtd" },
    },
    FNTD = {
        Name   = "Five Night TD Legacy",
        Short  = "FNTD",
        Module = "games/FNTD.lua",
        Folder = "ShikiHubMacros_FNTD",
        Ids    = { 101431280897474 },
        Keys   = { "five night td", "fntd" },
    },
}

local function matchGame()
    local gid, pid = game.GameId, game.PlaceId
    
    -- Match by GameId / PlaceId
    for _, g in pairs(GAMES) do
        for _, id in ipairs(g.Ids) do
            if gid == id or pid == id then return g end
        end
    end
    
    -- Fallback: match by name
    local name = string.lower(game.Name or "")
    pcall(function()
        local info = MarketplaceService:GetProductInfo(pid)
        if info and info.Name then 
            name = name .. " " .. string.lower(info.Name) 
        end
    end)
    
    for _, g in pairs(GAMES) do
        for _, kw in ipairs(g.Keys) do
            if string.find(name, kw, 1, true) then return g end
        end
    end
    
    return nil
end

-- ============================================================
-- HTTP LOADER
-- ============================================================
local function httpGet(url)
    local success, result = pcall(function()
        return game:HttpGet(url, true)
    end)
    if success and type(result) == "string" and #result > 0 then
        return result
    end
    return nil
end

local function loadFromGitHub(path)
    local url = REPO_URL .. "/" .. path
    local src = httpGet(url)
    if not src then return nil, "Gagal fetch: " .. url end
    
    local fn, err = loadstring(src)
    if not fn then return nil, "Syntax error: " .. tostring(err) end
    
    return fn
end

-- ============================================================
-- LOADING SCREEN
-- ============================================================
local loadingGui = Instance.new("ScreenGui")
loadingGui.Name = "ShikiHub_Loading"
loadingGui.ResetOnSpawn = false
loadingGui.DisplayOrder = 99999
pcall(function() loadingGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling end)

do
    local done = false
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then loadingGui.Parent = h done = true end
    end
    if not done then
        pcall(function() loadingGui.Parent = CoreGui end)
        if not loadingGui.Parent then 
            loadingGui.Parent = LocalPlayer:WaitForChild("PlayerGui") 
        end
    end
end

local function new(cls, props, parent)
    local o = Instance.new(cls)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

-- Root (gradient background)
local root = new("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(13, 13, 17),
    BackgroundTransparency = 1,
}, loadingGui)

new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(22, 16, 40)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(13, 13, 17)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(28, 15, 34)),
    }),
    Rotation = 45,
}, root)

-- Card container
local card = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.54),
    Size = UDim2.fromOffset(320, 140),
    BackgroundColor3 = Color3.fromRGB(20, 21, 28),
    BackgroundTransparency = 0.08,
}, root)
new("UICorner", { CornerRadius = UDim.new(0, 14) }, card)
new("UIStroke", { 
    Color = Color3.fromRGB(124, 92, 255), 
    Transparency = 0.45, 
    Thickness = 1 
}, card)

-- Glow effect behind card
local glow = new("ImageLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(400, 200),
    BackgroundTransparency = 1,
    Image = "rbxassetid://6014261993",
    ImageColor3 = Color3.fromRGB(124, 92, 255),
    ImageTransparency = 0.7,
    ZIndex = -1,
}, card)

-- Logo / Title
local title = new("TextLabel", {
    Position = UDim2.fromOffset(0, 20),
    Size = UDim2.new(1, 0, 0, 36),
    BackgroundTransparency = 1,
    Text = "ShikiHub",
    TextColor3 = Color3.fromRGB(240, 240, 245),
    FontFace = Font.fromEnum(Enum.Font.GothamBold),
    TextSize = 28,
}, card)

-- Subtitle (status)
local subtitle = new("TextLabel", {
    Position = UDim2.fromOffset(20, 56),
    Size = UDim2.new(1, -40, 0, 20),
    BackgroundTransparency = 1,
    Text = "Initializing...",
    TextColor3 = Color3.fromRGB(148, 148, 157),
    FontFace = Font.fromEnum(Enum.Font.Gotham),
    TextSize = 12,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, card)

-- Progress bar background
local barBg = new("Frame", {
    Position = UDim2.fromOffset(24, 96),
    Size = UDim2.new(1, -48, 0, 6),
    BackgroundColor3 = Color3.fromRGB(42, 42, 50),
}, card)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, barBg)

-- Progress bar fill
local bar = new("Frame", {
    Size = UDim2.new(0, 0, 1, 0),
    BackgroundColor3 = Color3.fromRGB(124, 92, 255),
}, barBg)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(124, 92, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(199, 92, 255)),
    }),
}, bar)

-- Version text
local version = new("TextLabel", {
    Position = UDim2.fromOffset(0, 116),
    Size = UDim2.new(1, 0, 0, 16),
    BackgroundTransparency = 1,
    Text = "v2.0 | Multi-Game",
    TextColor3 = Color3.fromRGB(100, 100, 115),
    FontFace = Font.fromEnum(Enum.Font.Gotham),
    TextSize = 10,
}, card)

-- Progress update function
local function setProgress(p, text)
    TweenService:Create(bar, TweenInfo.new(0.25, Enum.EasingStyle.Quint), {
        Size = UDim2.new(math.clamp(p, 0, 1), 0, 1, 0),
    }):Play()
    if text then subtitle.Text = text end
end

-- Animate in
TweenService:Create(root, TweenInfo.new(0.35, Enum.EasingStyle.Quint), { 
    BackgroundTransparency = 0 
}):Play()
TweenService:Create(card, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { 
    Position = UDim2.fromScale(0.5, 0.5) 
}):Play()

-- Close loading screen
local function closeLoading()
    TweenService:Create(root, TweenInfo.new(0.25), { 
        BackgroundTransparency = 1 
    }):Play()
    TweenService:Create(card, TweenInfo.new(0.25), { 
        Position = UDim2.fromScale(0.5, 0.54) 
    }):Play()
    task.wait(0.3)
    pcall(function() loadingGui:Destroy() end)
end

-- ============================================================
-- RESOLVE LOGO
-- ============================================================


-- ============================================================
-- MAIN LOADER
-- ============================================================
local glob = { Alive = true, UI = nil, Game = nil }
genv.__ShikiHubGlobal = glob

task.spawn(function()
    setProgress(0.1, "Mendeteksi game...")
    task.wait(0.2)
    
    -- Detect game
    local gameCfg = matchGame()
    if not gameCfg then
        setProgress(0.25, "Game tidak didukung")
        subtitle.Text = "Game: " .. tostring(game.Name)
        task.wait(2)
        closeLoading()
        glob.Alive = false
        return
    end
    
    setProgress(0.25, "Memuat ShikiUI...")
    task.wait(0.1)
    
    -- Load ShikiUI library
    local uiFn, uiErr = loadFromGitHub("ShikiUI.lua")
    if not uiFn then
        setProgress(0.35, tostring(uiErr))
        task.wait(2)
        closeLoading()
        glob.Alive = false
        return
    end
    
    local ShikiUI = uiFn()
    
    setProgress(0.5, "Memuat " .. gameCfg.Name .. "...")
    task.wait(0.1)
    
    -- Load game module
    local modFn, modErr = loadFromGitHub(gameCfg.Module)
    if not modFn then
        setProgress(0.6, tostring(modErr))
        task.wait(2)
        closeLoading()
        glob.Alive = false
        return
    end
    
    setProgress(0.75, "Menginisialisasi...")
    task.wait(0.1)
    
    -- Initialize game module
    local ok, res = pcall(modFn(), {
        Global     = glob,
        GameConfig = gameCfg,
        UI         = ShikiUI,
        Logo       = resolveLogo(),
    })
    
    if not ok then
        setProgress(0.85, "Error: " .. tostring(res))
        task.wait(2)
        closeLoading()
        glob.Alive = false
        return
    end
    
    glob.UI = res
    glob.Game = gameCfg
    
    setProgress(1, gameCfg.Name .. " siap!")
    task.wait(0.3)
    closeLoading()
end)
