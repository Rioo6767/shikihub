--[[
    ShikiUI v4.0 - Rayfield-Style UI Library for ShikiHub
    API compatible with Rayfield Interface Suite
    
    API:
        local Window = ShikiUI.CreateWindow({
            Name = "Title",
            LoadingTitle = "Loading...",
            LoadingSubtitle = "by ShikiTeam",
            ConfigurationSaving = { Enabled = true, FolderName = "ShikiHub", FileName = "config" },
            Discord = { Enabled = false },
            KeySystem = false,
        })
        
        local Tab = Window:CreateTab("TabName", "lucideIcon")
        local Section = Tab:CreateSection("SectionName")
        
        Tab:CreateToggle({ Name, CurrentValue, Flag, Callback })
        Tab:CreateSlider({ Name, Range, Increment, Suffix, CurrentValue, Flag, Callback })
        Tab:CreateDropdown({ Name, Options, CurrentOption, Flag, Callback })
        Tab:CreateInput({ Name, PlaceholderText, RemoveTextAfterFocusLost, CurrentValue, Flag, Callback })
        Tab:CreateButton({ Name, Callback })
        Tab:CreateLabel({ Name })
        Tab:CreateParagraph({ Title, Content })
        
        Window:Notify({ Title, Content, Duration })
        Window:Destroy()
]]
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Lib = {}
Lib.__index = Lib
Lib.Flags = {}

-- ============================================================
-- THEME (Rayfield Default)
-- ============================================================
Lib.Theme = {
    TextColor = Color3.fromRGB(240, 240, 240),
    Background = Color3.fromRGB(25, 25, 25),
    Topbar = Color3.fromRGB(34, 34, 34),
    Shadow = Color3.fromRGB(20, 20, 20),
    TabBackground = Color3.fromRGB(80, 80, 80),
    TabStroke = Color3.fromRGB(85, 85, 85),
    TabBackgroundSelected = Color3.fromRGB(210, 210, 210),
    TabTextColor = Color3.fromRGB(240, 240, 240),
    SelectedTabTextColor = Color3.fromRGB(50, 50, 50),
    ElementBackground = Color3.fromRGB(35, 35, 35),
    ElementBackgroundHover = Color3.fromRGB(40, 40, 40),
    ElementStroke = Color3.fromRGB(50, 50, 50),
    SliderBackground = Color3.fromRGB(50, 138, 220),
    SliderProgress = Color3.fromRGB(50, 138, 220),
    SliderStroke = Color3.fromRGB(58, 163, 255),
    ToggleEnabled = Color3.fromRGB(0, 146, 214),
    ToggleDisabled = Color3.fromRGB(100, 100, 100),
    Accent = Color3.fromRGB(0, 146, 214),
    Danger = Color3.fromRGB(255, 92, 92),
    Success = Color3.fromRGB(61, 220, 132),
}

Lib.Fast = TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
Lib.Slow = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

-- ============================================================
-- UTILITIES
-- ============================================================
local function tw(o, props, info)
    pcall(function() TweenService:Create(o, info or Lib.Fast, props):Play() end)
end

local function new(class, props, parent)
    props = props or {}
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
    if o:IsA("GuiButton") then o.AutoButtonColor = false end
    if parent then o.Parent = parent end
    return o
end

local function corner(o, r)
    return new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o)
end

local function stroke(o, color, thick, trans)
    return new("UIStroke", { Color = color or Lib.Theme.ElementStroke, Thickness = thick or 1, Transparency = trans or 0.5 }, o)
end

-- Safe parent
local function parentTo(g)
    local done = false
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then g.Parent = h done = true end
    end
    if not done then
        pcall(function() g.Parent = game:GetService("CoreGui") end)
    end
    if not g.Parent then
        pcall(function() g.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui") end)
    end
end

-- Font
pcall(function()
    Lib.Font = {
        R = Font.fromEnum(Enum.Font.Gotham),
        M = Font.fromEnum(Enum.Font.GothamMedium),
        B = Font.fromEnum(Enum.Font.GothamBold),
    }
end)

-- ============================================================
-- SMOOTH DRAG
-- ============================================================
local function makeDraggable(frame, handle)
    local dragging = false
    local start, startPos
    
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            start = input.Position
            startPos = frame.Position
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - start
            frame.Position = UDim2.fromOffset(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y)
        end
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
end

-- ============================================================
-- CREATE WINDOW (Rayfield-style)
-- ============================================================
function Lib.CreateWindow(opts)
    opts = opts or {}
    
    local self = setmetatable({}, Lib)
    self.Tabs = {}
    self.SelectedTab = nil
    self.Visible = true
    
    -- ScreenGui
    local gui = new("ScreenGui", {
        Name = opts.Name or "ShikiHub",
        ResetOnSpawn = false,
        DisplayOrder = 999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    parentTo(gui)
    self.Gui = gui
    
    -- Main Window
    local win = new("Frame", {
        Name = "MainWindow",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(580, 480),
        BackgroundColor3 = Lib.Theme.Background,
    }, gui)
    corner(win, 12)
    
    self.Window = win
    
    -- Topbar
    local topbar = new("Frame", {
        Name = "Topbar",
        Size = UDim2.new(1, 0, 0, 48),
        BackgroundColor3 = Lib.Theme.Topbar,
    }, win)
    corner(topbar, 12)
    
    -- Title
    local title = new("TextLabel", {
        Position = UDim2.fromOffset(16, 0),
        Size = UDim2.new(0, 200, 1, 0),
        BackgroundTransparency = 1,
        Text = opts.Name or "ShikiHub",
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.B or Enum.Font.GothamBold,
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, topbar)
    
    -- Close button
    local closeBtn = new("TextButton", {
        Position = UDim2.new(1, -40, 0, 10),
        Size = UDim2.fromOffset(28, 28),
        BackgroundColor3 = Lib.Theme.ElementBackground,
        Text = "",
    }, topbar)
    corner(closeBtn, 8)
    
    local closeIcon = new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "✕",
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 12,
    }, closeBtn)
    
    closeBtn.MouseEnter:Connect(function()
        tw(closeBtn, {BackgroundColor3 = Lib.Theme.Danger})
    end)
    closeBtn.MouseLeave:Connect(function()
        tw(closeBtn, {BackgroundColor3 = Lib.Theme.ElementBackground})
    end)
    closeBtn.MouseButton1Click:Connect(function()
        self:Destroy()
    end)
    
    -- Minimize button
    local minBtn = new("TextButton", {
        Position = UDim2.new(1, -72, 0, 10),
        Size = UDim2.fromOffset(28, 28),
        BackgroundColor3 = Lib.Theme.ElementBackground,
        Text = "",
    }, topbar)
    corner(minBtn, 8)
    
    local minIcon = new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "—",
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 14,
    }, minBtn)
    
    minBtn.MouseButton1Click:Connect(function()
        self:Toggle()
    end)
    
    -- Body (Tab bar + Content)
    local body = new("Frame", {
        Position = UDim2.fromOffset(0, 48),
        Size = UDim2.new(1, 0, 1, -48),
        BackgroundTransparency = 1,
    }, win)
    
    -- Tab Bar (left side, vertical)
    local tabBar = new("Frame", {
        Name = "TabBar",
        Size = UDim2.fromOffset(140, 1),
        BackgroundColor3 = Lib.Theme.Topbar,
    }, body)
    
    self.TabBar = tabBar
    self.TabLayout = new("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 2),
    }, tabBar)
    
    new("UIPadding", {
        PaddingTop = UDim.new(0, 8),
        PaddingLeft = UDim.new(0, 6),
        PaddingRight = UDim.new(0, 6),
    }, tabBar)
    
    -- Content Container
    self.Content = new("Frame", {
        Name = "Content",
        Position = UDim2.fromOffset(140, 0),
        Size = UDim2.new(1, -140, 1, 0),
        BackgroundTransparency = 1,
    }, body)
    
    -- Mini button (when minimized)
    local mini = new("TextButton", {
        Name = "Mini",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.9),
        Size = UDim2.fromOffset(54, 54),
        BackgroundColor3 = Lib.Theme.ElementBackground,
        Visible = false,
        Text = "",
    }, gui)
    corner(mini, 12)
    stroke(mini)
    
    local miniText = new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "S",
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.B or Enum.Font.GothamBold,
        TextSize = 22,
    }, mini)
    corner(miniText, 12)
    
    mini.MouseButton1Click:Connect(function()
        self:Toggle()
    end)
    
    makeDraggable(win, topbar)
    makeDraggable(mini, mini)
    
    self.Mini = mini
    
    return self
end

-- Compatibility alias
Lib.new = Lib.CreateWindow

-- ============================================================
-- TAB SYSTEM
-- ============================================================
local TabClass = {}
TabClass.__index = TabClass

function Lib:CreateTab(name, icon)
    local tab = {
        Name = name,
        Icon = icon,
    }
    
    -- Tab button
    local btn = new("TextButton", {
        Name = name,
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = Lib.Theme.TabBackground,
        Text = "",
        LayoutOrder = #self.Tabs + 1,
    }, self.TabBar)
    corner(btn, 8)
    stroke(btn, Lib.Theme.TabStroke, 1, 0.5)
    
    -- Icon + Text
    local iconLbl = new("TextLabel", {
        Position = UDim2.fromOffset(8, 0),
        Size = UDim2.fromOffset(20, 32),
        BackgroundTransparency = 1,
        Text = icon or "◈",
        TextColor3 = Lib.Theme.TabTextColor,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 12,
    }, btn)
    
    local textLbl = new("TextLabel", {
        Position = UDim2.fromOffset(30, 0),
        Size = UDim2.new(1, -36, 1, 0),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = Lib.Theme.TabTextColor,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, btn)
    
    tab.Button = btn
    tab.TextLabel = textLbl
    
    -- Content frame (scrolling)
    tab.Frame = new("ScrollingFrame", {
        Name = name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ScrollBarThickness = 5,
        ScrollBarImageColor3 = Lib.Theme.ElementStroke,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Visible = false,
    }, self.Content)
    
    tab.Layout = new("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 6),
    }, tab.Frame)
    
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 12),
        PaddingTop = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
    }, tab.Frame)
    
    tab.Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        tab.Frame.CanvasSize = UDim2.new(0, 0, 0, tab.Layout.AbsoluteContentSize.Y + 24)
    end)
    
    -- Hover
    btn.MouseEnter:Connect(function()
        if self.SelectedTab ~= tab then
            tw(btn, {BackgroundColor3 = Lib.Theme.ElementBackgroundHover})
        end
    end)
    btn.MouseLeave:Connect(function()
        if self.SelectedTab ~= tab then
            tw(btn, {BackgroundColor3 = Lib.Theme.TabBackground})
        end
    end)
    
    -- Click
    btn.MouseButton1Click:Connect(function()
        self:SetTab(name)
    end)
    
    table.insert(self.Tabs, setmetatable(tab, TabClass))
    
    if #self.Tabs == 1 then
        self:SetTab(name)
    end
    
    return tab
end

-- Alias
function Lib:AddTab(name, icon)
    return self:CreateTab(name, type(icon) == "table" and icon.Icon or icon)
end

function Lib:SetTab(name)
    for _, tab in ipairs(self.Tabs) do
        if tab.Name == name then
            tab.Frame.Visible = true
            tw(tab.Button, {BackgroundColor3 = Lib.Theme.TabBackgroundSelected})
            tab.TextLabel.TextColor3 = Lib.Theme.SelectedTabTextColor
            self.SelectedTab = tab
        else
            tab.Frame.Visible = false
            tw(tab.Button, {BackgroundColor3 = Lib.Theme.TabBackground})
            tab.TextLabel.TextColor3 = Lib.Theme.TabTextColor
        end
    end
end

function Lib:Select(name)
    self:SetTab(name)
end

-- ============================================================
-- SECTION
-- ============================================================
function TabClass:CreateSection(title)
    local container = new("Frame", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
    }, self.Frame)
    
    local lbl = new("TextLabel", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.B or Enum.Font.GothamBold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTransparency = 0.2,
    }, container)
    
    return container
end

-- Alias
TabClass.AddSection = TabClass.CreateSection

-- ============================================================
-- TOGGLE
-- ============================================================
function TabClass:CreateToggle(opts)
    opts = opts or {}
    local flag = opts.Flag or opts.Name
    local toggle = { 
        Type = "Toggle",
        CurrentValue = opts.CurrentValue or false, 
        Flag = flag,
        Callback = opts.Callback 
    }
    
    local container = new("Frame", {
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundColor3 = Lib.Theme.ElementBackground,
    }, self.Frame)
    corner(container, 8)
    stroke(container)
    
    local title = new("TextLabel", {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -60, 1, 0),
        BackgroundTransparency = 1,
        Text = opts.Name or "Toggle",
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, container)
    
    -- Switch
    local switchBg = new("Frame", {
        Position = UDim2.new(1, -12, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        Size = UDim2.fromOffset(40, 22),
        BackgroundColor3 = Lib.Theme.ToggleDisabled,
    }, container)
    corner(switchBg, 11)
    
    local switchDot = new("Frame", {
        Position = UDim2.fromOffset(3, 3),
        Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = Color3.new(1,1,1),
    }, switchBg)
    corner(switchDot, 8)
    
    local function update()
        if toggle.CurrentValue then
            tw(switchBg, {BackgroundColor3 = Lib.Theme.ToggleEnabled})
            tw(switchDot, {Position = UDim2.fromOffset(21, 3)})
        else
            tw(switchBg, {BackgroundColor3 = Lib.Theme.ToggleDisabled})
            tw(switchDot, {Position = UDim2.fromOffset(3, 3)})
        end
    end
    
    function toggle:Set(v, silent)
        toggle.CurrentValue = v
        update()
        if not silent and toggle.Callback then toggle.Callback(v) end
    end
    
    function toggle:Get()
        return toggle.CurrentValue
    end
    
    container.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            toggle:Set(not toggle.CurrentValue)
        end
    end)
    
    update()
    Lib.Flags[flag] = toggle
    return toggle
end

-- Alias
TabClass.AddToggle = TabClass.CreateToggle

-- ============================================================
-- SLIDER
-- ============================================================
function TabClass:CreateSlider(opts)
    opts = opts or {}
    local flag = opts.Flag or opts.Name
    local range = opts.Range or {0, 100}
    local increment = opts.Increment or 1
    local slider = {
        Type = "Slider",
        CurrentValue = opts.CurrentValue or range[1],
        Flag = flag,
        Callback = opts.Callback,
        Min = range[1],
        Max = range[2],
    }
    
    local container = new("Frame", {
        Size = UDim2.new(1, 0, 0, 56),
        BackgroundColor3 = Lib.Theme.ElementBackground,
    }, self.Frame)
    corner(container, 8)
    stroke(container)
    
    local title = new("TextLabel", {
        Position = UDim2.fromOffset(12, 8),
        Size = UDim2.new(1, -24, 0, 16),
        BackgroundTransparency = 1,
        Text = opts.Name or "Slider",
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, container)
    
    local valueLbl = new("TextLabel", {
        Position = UDim2.new(1, -12, 8),
        Size = UDim2.new(0, 60, 0, 16),
        BackgroundTransparency = 1,
        Text = tostring(slider.CurrentValue) .. (opts.Suffix or ""),
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, container)
    
    local trackBg = new("Frame", {
        Position = UDim2.fromOffset(12, 32),
        Size = UDim2.new(1, -24, 0, 16),
        BackgroundColor3 = Lib.Theme.Background,
    }, container)
    corner(trackBg, 8)
    
    local trackFill = new("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = Lib.Theme.SliderBackground,
    }, trackBg)
    corner(trackFill, 8)
    
    local knob = new("Frame", {
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = Lib.Theme.SliderStroke,
    }, trackBg)
    corner(knob, 8)
    
    local function update(val)
        val = math.clamp(val, slider.Min, slider.Max)
        val = math.floor(val / increment + 0.5) * increment
        slider.CurrentValue = val
        
        local pct = (val - slider.Min) / (slider.Max - slider.Min)
        trackFill.Size = UDim2.new(pct, 0, 1, 0)
        knob.Position = UDim2.fromOffset(trackBg.AbsoluteSize.X * pct - 8, 0)
        valueLbl.Text = tostring(val) .. (opts.Suffix or "")
    end
    
    local dragging = false
    
    trackBg.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            local relX = input.Position.X - trackBg.AbsolutePosition.X
            local pct = math.clamp(relX / trackBg.AbsoluteSize.X, 0, 1)
            update(slider.Min + pct * (slider.Max - slider.Min))
            if slider.Callback then slider.Callback(slider.CurrentValue) end
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local relX = input.Position.X - trackBg.AbsolutePosition.X
            local pct = math.clamp(relX / trackBg.AbsoluteSize.X, 0, 1)
            update(slider.Min + pct * (slider.Max - slider.Min))
            if slider.Callback then slider.Callback(slider.CurrentValue) end
        end
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    
    function slider:Set(v, silent)
        update(v)
        if not silent and slider.Callback then slider.Callback(v) end
    end
    
    function slider:Get()
        return slider.CurrentValue
    end
    
    update(slider.CurrentValue)
    Lib.Flags[flag] = slider
    return slider
end

TabClass.AddSlider = TabClass.CreateSlider

-- ============================================================
-- DROPDOWN
-- ============================================================
function TabClass:CreateDropdown(opts)
    opts = opts or {}
    local flag = opts.Flag or opts.Name
    local dd = {
        Type = "Dropdown",
        CurrentOption = opts.CurrentOption or (opts.Options and opts.Options[1]),
        Options = opts.Options or {},
        Flag = flag,
        Callback = opts.Callback,
    }
    
    local container = new("Frame", {
        Size = UDim2.new(1, 0, 0, 56),
        BackgroundColor3 = Lib.Theme.ElementBackground,
    }, self.Frame)
    corner(container, 8)
    stroke(container)
    
    local title = new("TextLabel", {
        Position = UDim2.fromOffset(12, 8),
        Size = UDim2.new(1, -24, 0, 16),
        BackgroundTransparency = 1,
        Text = opts.Name or "Dropdown",
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, container)
    
    local btn = new("TextButton", {
        Position = UDim2.fromOffset(12, 28),
        Size = UDim2.new(1, -24, 0, 22),
        BackgroundColor3 = Lib.Theme.Background,
        Text = tostring(dd.CurrentOption),
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
        TextSize = 12,
    }, container)
    corner(btn, 8)
    
    local arrow = new("TextLabel", {
        Position = UDim2.new(1, -18, 0, 0),
        Size = UDim2.fromOffset(12, 22),
        BackgroundTransparency = 1,
        Text = "▼",
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
        TextSize = 9,
    }, btn)
    
    -- Dropdown popup
    local popup = new("Frame", {
        Position = UDim2.fromOffset(0, 24),
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundColor3 = Lib.Theme.ElementBackground,
        Visible = false,
        ZIndex = 100,
    }, btn)
    corner(popup, 8)
    stroke(popup)
    
    local popupLayout = new("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, popup)
    
    local function buildOptions()
        for _, child in ipairs(popup:GetChildren()) do
            if child:IsA("TextButton") then child:Destroy() end
        end
        
        for _, opt in ipairs(dd.Options) do
            local optBtn = new("TextButton", {
                Size = UDim2.new(1, 0, 0, 26),
                BackgroundTransparency = 1,
                Text = tostring(opt),
                TextColor3 = opt == dd.CurrentOption and Lib.Theme.Accent or Lib.Theme.TextColor,
                FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
                TextSize = 11,
                ZIndex = 101,
            }, popup)
            
            optBtn.MouseEnter:Connect(function()
                tw(optBtn, {BackgroundColor3 = Lib.Theme.ElementBackgroundHover})
            end)
            optBtn.MouseLeave:Connect(function()
                tw(optBtn, {BackgroundTransparency = 1})
            end)
            
            optBtn.MouseButton1Click:Connect(function()
                dd:Set(opt)
                popup.Visible = false
            end)
        end
        
        popup.Size = UDim2.new(1, 0, 0, #dd.Options * 26)
    end
    
    buildOptions()
    
    btn.MouseButton1Click:Connect(function()
        popup.Visible = not popup.Visible
    end)
    
    function dd:Set(v, silent)
        dd.CurrentOption = v
        btn.Text = tostring(v)
        buildOptions()
        if not silent and dd.Callback then dd.Callback(v) end
    end
    
    function dd:Get()
        return dd.CurrentOption
    end
    
    Lib.Flags[flag] = dd
    return dd
end

TabClass.AddDropdown = TabClass.CreateDropdown

-- ============================================================
-- INPUT
-- ============================================================
function TabClass:CreateInput(opts)
    opts = opts or {}
    local flag = opts.Flag or opts.Name
    local input = {
        Type = "Input",
        CurrentValue = opts.CurrentValue or "",
        Flag = flag,
        Callback = opts.Callback,
    }
    
    local container = new("Frame", {
        Size = UDim2.new(1, 0, 0, 56),
        BackgroundColor3 = Lib.Theme.ElementBackground,
    }, self.Frame)
    corner(container, 8)
    stroke(container)
    
    local title = new("TextLabel", {
        Position = UDim2.fromOffset(12, 8),
        Size = UDim2.new(1, -24, 0, 16),
        BackgroundTransparency = 1,
        Text = opts.Name or "Input",
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, container)
    
    local box = new("TextBox", {
        Position = UDim2.fromOffset(12, 28),
        Size = UDim2.new(1, -24, 0, 22),
        BackgroundColor3 = Lib.Theme.Background,
        Text = tostring(opts.CurrentValue or ""),
        PlaceholderText = opts.PlaceholderText or "",
        PlaceholderColor3 = Color3.fromRGB(140, 140, 140),
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
        TextSize = 12,
    }, container)
    corner(box, 8)
    
    box.FocusLost:Connect(function()
        input.CurrentValue = box.Text
        if input.Callback then input.Callback(box.Text) end
    end)
    
    function input:Set(v, silent)
        input.CurrentValue = v
        box.Text = tostring(v)
        if not silent and input.Callback then input.Callback(v) end
    end
    
    function input:Get()
        return input.CurrentValue
    end
    
    Lib.Flags[flag] = input
    return input
end

TabClass.AddInput = TabClass.CreateInput

-- ============================================================
-- BUTTON
-- ============================================================
function TabClass:CreateButton(opts)
    opts = opts or {}
    
    local container = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = Lib.Theme.Accent,
        Text = opts.Name or "Button",
        TextColor3 = Color3.new(1,1,1),
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 12,
    }, self.Frame)
    corner(container, 8)
    
    container.MouseButton1Click:Connect(function()
        if opts.Callback then opts.Callback() end
    end)
    
    return container
end

TabClass.AddButton = TabClass.CreateButton

-- ============================================================
-- LABEL
-- ============================================================
function TabClass:CreateLabel(opts)
    opts = opts or {}
    
    local container = new("Frame", {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = Lib.Theme.ElementBackground,
    }, self.Frame)
    corner(container, 8)
    stroke(container)
    
    local lbl = new("TextLabel", {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -24, 1, 0),
        BackgroundTransparency = 1,
        Text = opts.Name or "Label",
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, container)
    
    return container
end

TabClass.AddLabel = TabClass.CreateLabel
TabClass.AddInfo = TabClass.CreateLabel

-- ============================================================
-- PARAGRAPH
-- ============================================================
function TabClass:CreateParagraph(opts)
    opts = opts or {}
    
    local container = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.Y,
    }, self.Frame)
    
    local title = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Text = opts.Title or "",
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.B or Enum.Font.GothamBold,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, container)
    
    local content = new("TextLabel", {
        Position = UDim2.fromOffset(0, 20),
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        Text = opts.Content or "",
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        AutomaticSize = Enum.AutomaticSize.Y,
    }, container)
    
    return container
end

TabClass.AddParagraph = TabClass.CreateParagraph

-- ============================================================
-- LOG
-- ============================================================
function TabClass:CreateLog(opts)
    opts = opts or {}
    local log = { Lines = {}, Max = opts.Max or 100 }
    
    local container = new("Frame", {
        Size = UDim2.new(1, 0, 0, opts.Height or 120),
        BackgroundColor3 = Lib.Theme.Background,
    }, self.Frame)
    corner(container, 8)
    stroke(container)
    
    local scroll = new("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Lib.Theme.ElementStroke,
        CanvasSize = UDim2.new(0, 0, 0, 0),
    }, container)
    
    local layout = new("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 2),
    }, scroll)
    
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 6),
        PaddingRight = UDim.new(0, 4),
    }, scroll)
    
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 12)
    end)
    
    function log:Add(text, color)
        color = color or Lib.Theme.TextColor
        local lbl = new("TextLabel", {
            Size = UDim2.new(1, 0, 0, 16),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = color,
            FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, scroll)
        
        table.insert(log.Lines, { Text = text, Color = color, Label = lbl })
        
        while #log.Lines > log.Max do
            local old = table.remove(log.Lines, 1)
            if old.Label then old.Label:Destroy() end
        end
    end
    
    function log:Clear()
        for _, line in ipairs(log.Lines) do
            if line.Label then line.Label:Destroy() end
        end
        log.Lines = {}
    end
    
    return log
end

TabClass.AddLog = TabClass.CreateLog

-- ============================================================
-- WINDOW METHODS
-- ============================================================
function Lib:Toggle()
    self.Visible = not self.Visible
    if self.Visible then
        self.Window.Visible = true
        self.Mini.Visible = false
    else
        self.Window.Visible = false
        self.Mini.Visible = true
    end
end

function Lib:Show()
    if not self.Visible then self:Toggle() end
end

function Lib:Hide()
    if self.Visible then self:Toggle() end
end

function Lib:Notify(opts)
    opts = opts or {}
    
    local notify = new("Frame", {
        Position = UDim2.new(1, 20, 1, -20),
        AnchorPoint = Vector2.new(1, 1),
        Size = UDim2.fromOffset(260, 0),
        BackgroundColor3 = Lib.Theme.ElementBackground,
        AutomaticSize = Enum.AutomaticSize.Y,
    }, self.Gui)
    corner(notify, 10)
    stroke(notify)
    
    new("UIPadding", {
        PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
    }, notify)
    
    local title = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16),
        BackgroundTransparency = 1,
        Text = opts.Title or "Notification",
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.B or Enum.Font.GothamBold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, notify)
    
    local content = new("TextLabel", {
        Position = UDim2.fromOffset(0, 18),
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        Text = opts.Content or "",
        TextColor3 = Lib.Theme.TextColor,
        FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        AutomaticSize = Enum.AutomaticSize.Y,
    }, notify)
    
    tw(notify, {Position = UDim2.new(1, -16, 1, -16)}, Lib.Slow)
    
    task.delay(opts.Duration or 4, function()
        tw(notify, {Position = UDim2.new(1, 20, 1, -16)}, Lib.Slow)
        task.wait(0.3)
        notify:Destroy()
    end)
end

function Lib:Destroy()
    self.Gui:Destroy()
end

return Lib
