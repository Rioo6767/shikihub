--[[
    ShikiUI v4.0 - Modern UI Library for ShikiHub
    Inspired by WindUI, custom branding for ShikiHub
    
    Features:
    - Modern glassmorphism design
    - Sidebar tab navigation with icons
    - Smooth animations (tween)
    - Mobile-friendly
    - Search functionality
    - OpenButton (floating toggle with logo)
    
    API:
        local UI = ShikiUI.new({
            Title = "ShikiHub",
            Subtitle = "Game Name",
            Folder = "ShikiHub",
            Logo = "rbxassetid://..." or nil,
            Size = UDim2.fromOffset(580, 420),
        })
        
        UI:Tab({ Title = "Main", Icon = "home", IconColor = Color3... })
        UI:Section({ Title = "Section Name" })
        UI:Toggle({ Title = "Auto Play", Default = false, Callback = function(v) end })
        UI:Button({ Title = "Execute", Color = Color3..., Callback = function() end })
        UI:Input({ Title = "Value", Default = "", Placeholder = "...", Callback = function(v) end })
        UI:Dropdown({ Title = "Select", Options = {"A","B"}, Default = "A", Callback = function(v) end })
        UI:Info({ Title = "Status", Value = "Lobby" })
        UI:Log({ Height = 150 })
        
        UI:Notify({ Title = "Hello", Content = "Test", Duration = 5 })
        UI:Toggle() -- show/hide
        UI:Destroy()
]]
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local ShikiUI = {}
ShikiUI.__index = ShikiUI
ShikiUI.Version = "4.0.0"

-- ============================================================
-- THEME
-- ============================================================
ShikiUI.Theme = {
    Background = Color3.fromRGB(15, 15, 18),
    BackgroundTransparency = 0.05,
    
    Sidebar = Color3.fromRGB(20, 20, 24),
    SidebarTransparency = 0.02,
    
    Card = Color3.fromRGB(25, 25, 30),
    CardTransparency = 0.08,
    
    Element = Color3.fromRGB(35, 35, 42),
    ElementHover = Color3.fromRGB(45, 45, 52),
    
    Border = Color3.fromRGB(55, 55, 65),
    BorderTransparency = 0.5,
    
    Text = Color3.fromRGB(240, 240, 245),
    TextTransparency = 0,
    
    Subtext = Color3.fromRGB(160, 160, 170),
    SubtextTransparency = 0.1,
    
    Accent = Color3.fromRGB(139, 92, 246), -- Violet
    AccentHover = Color3.fromRGB(167, 139, 250),
    AccentText = Color3.fromRGB(255, 255, 255),
    
    Success = Color3.fromRGB(34, 197, 94),
    Warning = Color3.fromRGB(234, 179, 8),
    Danger = Color3.fromRGB(239, 68, 68),
    
    ToggleOn = Color3.fromRGB(139, 92, 246),
    ToggleOff = Color3.fromRGB(55, 55, 65),
}

ShikiUI.Animations = {
    Fast = TweenInfo.new(0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
    Medium = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
    Slow = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
}

-- ============================================================
-- UTILITIES
-- ============================================================
local function tween(object, props, info)
    pcall(function()
        TweenService:Create(object, info or ShikiUI.Animations.Fast, props):Play()
    end)
end

local function create(class, props, parent)
    props = props or {}
    local instance = Instance.new(class)
    for key, value in pairs(props) do
        instance[key] = value
    end
    if instance:IsA("GuiObject") then
        instance.BorderSizePixel = 0
    end
    if instance:IsA("TextButton") then
        instance.AutoButtonColor = false
    end
    if props.FontFace == nil and (instance:IsA("TextLabel") or instance:IsA("TextButton") or instance:IsA("TextBox")) then
        pcall(function() instance.FontFace = Font.fromEnum(Enum.Font.GothamMedium) end)
    end
    if parent then
        instance.Parent = parent
    end
    return instance
end

local function round(instance, radius)
    return create("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, instance)
end

local function stroke(instance, color, thickness, transparency)
    return create("UIStroke", { 
        Color = color or ShikiUI.Theme.Border, 
        Thickness = thickness or 1,
        Transparency = transparency or ShikiUI.Theme.BorderTransparency
    }, instance)
end

local function padding(instance, left, top, right, bottom)
    return create("UIPadding", {
        PaddingLeft = UDim.new(0, left or 8),
        PaddingTop = UDim.new(0, top or 8),
        PaddingRight = UDim.new(0, right or left or 8),
        PaddingBottom = UDim.new(0, bottom or top or 8),
    }, instance)
end

-- ============================================================
-- CONSTRUCTOR
-- ============================================================
function ShikiUI.new(options)
    options = options or {}
    
    local self = setmetatable({}, ShikiUI)
    
    self.Title = options.Title or "ShikiHub"
    self.Subtitle = options.Subtitle or ""
    self.Folder = options.Folder or "ShikiHub"
    self.Logo = options.Logo
    self.Size = options.Size or UDim2.fromOffset(580, 420)
    
    self.Tabs = {}
    self.CurrentTab = nil
    self.Visible = true
    
    self:_createGui()
    
    return self
end

function ShikiUI:_createGui()
    -- ScreenGui
    self.Gui = create("ScreenGui", {
        Name = "ShikiHub_UI",
        ResetOnSpawn = false,
        DisplayOrder = 999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    
    -- Parent to CoreGui or gethui
    local function parentTo(g)
        local done = false
        if gethui then
            local ok, h = pcall(gethui)
            if ok and h then g.Parent = h done = true end
        end
        if not done then
            pcall(function() g.Parent = CoreGui end)
        end
    end
    parentTo(self.Gui)
    
    -- Main Container (Window)
    self.Window = create("Frame", {
        Name = "Window",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = self.Size,
        BackgroundColor3 = ShikiUI.Theme.Background,
        BackgroundTransparency = ShikiUI.Theme.BackgroundTransparency,
        ClipsDescendants = true,
    }, self.Gui)
    round(self.Window, 12)
    stroke(self.Window, ShikiUI.Theme.Border, 1, 0.6)
    
    -- Drop shadow
    local shadow = create("ImageLabel", {
        Name = "Shadow",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(self.Size.X.Offset + 40, self.Size.Y.Offset + 40),
        BackgroundTransparency = 1,
        Image = "rbxassetid://6014261993",
        ImageColor3 = Color3.fromRGB(0, 0, 0),
        ImageTransparency = 0.5,
        ZIndex = -1,
    }, self.Window)
    
    -- Topbar
    self.Topbar = create("Frame", {
        Name = "Topbar",
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundColor3 = ShikiUI.Theme.Sidebar,
        BackgroundTransparency = ShikiUI.Theme.SidebarTransparency,
    }, self.Window)
    
    -- Title
    local title = create("TextLabel", {
        Name = "Title",
        Position = UDim2.fromOffset(16, 0),
        Size = UDim2.new(0, 200, 1, 0),
        BackgroundTransparency = 1,
        Text = self.Title,
        TextColor3 = ShikiUI.Theme.Text,
        TextSize = 16,
        FontFace = Font.fromEnum(Enum.Font.GothamBold),
        TextXAlignment = Enum.TextXAlignment.Left,
    }, self.Topbar)
    
    -- Subtitle (game name)
    self.SubtitleLabel = create("TextLabel", {
        Name = "Subtitle",
        Position = UDim2.fromOffset(16, 22),
        Size = UDim2.new(0, 200, 0, 18),
        BackgroundTransparency = 1,
        Text = self.Subtitle,
        TextColor3 = ShikiUI.Theme.Subtext,
        TextSize = 11,
        FontFace = Font.fromEnum(Enum.Font.Gotham),
        TextXAlignment = Enum.TextXAlignment.Left,
    }, self.Topbar)
    
    -- Topbar buttons (close, minimize)
    local btnSize = 14
    local btnY = 22
    
    -- Close button
    local closeBtn = create("TextButton", {
        Name = "Close",
        Position = UDim2.new(1, -16 - btnSize, 0, btnY - btnSize/2),
        Size = UDim2.fromOffset(btnSize, btnSize),
        BackgroundTransparency = 1,
        Text = "",
    }, self.Topbar)
    
    local closeIcon = create("ImageLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Image = "rbxassetid://3926305904", -- close X
        ImageRectOffset = Vector2.new(284, 4),
        ImageRectSize = Vector2.new(24, 24),
        ImageColor3 = ShikiUI.Theme.Danger,
    }, closeBtn)
    
    closeBtn.MouseButton1Click:Connect(function()
        self:Destroy()
    end)
    
    -- Minimize button
    local minBtn = create("TextButton", {
        Name = "Minimize",
        Position = UDim2.new(1, -16 - btnSize - 20, 0, btnY - btnSize/2),
        Size = UDim2.fromOffset(btnSize, btnSize),
        BackgroundTransparency = 1,
        Text = "",
    }, self.Topbar)
    
    local minIcon = create("ImageLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Image = "rbxassetid://3926305904", -- minimize line
        ImageRectOffset = Vector2.new(316, 184),
        ImageRectSize = Vector2.new(24, 24),
        ImageColor3 = ShikiUI.Theme.Subtext,
    }, minBtn)
    
    minBtn.MouseButton1Click:Connect(function()
        self:Toggle()
    end)
    
    -- Make window draggable
    local dragging, dragStart, startPos = false, nil, nil
    self.Topbar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = self.Window.Position
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - dragStart
            self.Window.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    
    -- Sidebar (tabs)
    self.Sidebar = create("Frame", {
        Name = "Sidebar",
        Position = UDim2.fromOffset(0, 44),
        Size = UDim2.new(0, 140, 1, -44),
        BackgroundColor3 = ShikiUI.Theme.Sidebar,
        BackgroundTransparency = ShikiUI.Theme.SidebarTransparency,
    }, self.Window)
    
    self.SidebarLayout = create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 2),
    }, self.Sidebar)
    padding(self.Sidebar, 8, 8, 8, 8)
    
    -- Content area
    self.Content = create("Frame", {
        Name = "Content",
        Position = UDim2.fromOffset(140, 44),
        Size = UDim2.new(1, -140, 1, -44),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
    }, self.Window)
    
    self.ContentLayout = create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
    }, self.Content)
    padding(self.Content, 12, 12, 12, 12)
    
    -- Tab frames container
    self.TabFrames = create("Frame", {
        Name = "TabFrames",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
    }, self.Content)
    
    -- OpenButton (floating toggle with logo)
    self.OpenButton = create("TextButton", {
        Name = "OpenButton",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.9),
        Size = UDim2.fromOffset(52, 52),
        BackgroundColor3 = ShikiUI.Theme.Accent,
        BackgroundTransparency = 0,
        Text = "",
        Visible = false,
    }, self.Gui)
    round(self.OpenButton, 26)
    
    -- Logo or text on OpenButton
    if self.Logo then
        self.OpenButtonLogo = create("ImageLabel", {
            Size = UDim2.fromOffset(32, 32),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Image = self.Logo,
        }, self.OpenButton)
    else
        self.OpenButtonText = create("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Text = "S",
            TextColor3 = ShikiUI.Theme.AccentText,
            TextSize = 24,
            FontFace = Font.fromEnum(Enum.Font.GothamBold),
        }, self.OpenButton)
    end
    
    self.OpenButton.MouseButton1Click:Connect(function()
        self:Toggle()
    end)
    
    -- Make OpenButton draggable
    local obDragging, obDragStart, obStartPos = false, nil, nil
    self.OpenButton.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            obDragging = true
            obDragStart = input.Position
            obStartPos = self.OpenButton.Position
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if obDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - obDragStart
            self.OpenButton.Position = UDim2.new(
                math.clamp(obStartPos.X.Scale + delta.X / self.Gui.AbsoluteSize.X, 0.1, 0.9),
                0,
                math.clamp(obStartPos.Y.Scale + delta.Y / self.Gui.AbsoluteSize.Y, 0.1, 0.9),
                0
            )
        end
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            obDragging = false
        end
    end)
end

-- ============================================================
-- TAB SYSTEM
-- ============================================================
function ShikiUI:Tab(options)
    options = options or {}
    
    local tab = {
        Title = options.Title or "Tab",
        Icon = options.Icon,
        IconColor = options.IconColor or ShikiUI.Theme.Subtext,
        Border = options.Border or false,
    }
    
    -- Tab button in sidebar
    local tabBtn = create("TextButton", {
        Name = tab.Title,
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundTransparency = 1,
        Text = "",
        LayoutOrder = #self.Tabs + 1,
    }, self.Sidebar)
    round(tabBtn, 6)
    
    -- Icon
    local iconLabel
    if tab.Icon then
        iconLabel = create("ImageLabel", {
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.fromOffset(18, 18),
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromOffset(10, 0.5),
            BackgroundTransparency = 1,
            Image = tab.Icon,
            ImageColor3 = tab.IconColor,
        }, tabBtn)
    end
    
    -- Title text
    local titleLbl = create("TextLabel", {
        Position = UDim2.fromOffset(tab.Icon and 32 or 10, 0),
        Size = UDim2.new(1, -(tab.Icon and 40 or 16), 1, 0),
        BackgroundTransparency = 1,
        Text = tab.Title,
        TextColor3 = ShikiUI.Theme.Subtext,
        TextSize = 13,
        FontFace = Font.fromEnum(Enum.Font.GothamMedium),
        TextXAlignment = Enum.TextXAlignment.Left,
    }, tabBtn)
    
    -- Tab content frame
    local tabFrame = create("ScrollingFrame", {
        Name = tab.Title,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = ShikiUI.Theme.Accent,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Visible = false,
    }, self.TabFrames)
    
    local tabLayout = create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
    }, tabFrame)
    padding(tabFrame, 0, 0, 4, 0)
    
    tabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        tabFrame.CanvasSize = UDim2.new(0, 0, 0, tabLayout.AbsoluteContentSize.Y + 16)
    end)
    
    -- Selection logic
    tab.Button = tabBtn
    tab.Frame = tabFrame
    tab.IconLabel = iconLabel
    tab.TitleLabel = titleLbl
    
    tabBtn.MouseButton1Click:Connect(function()
        self:SelectTab(tab.Title)
    end)
    
    table.insert(self.Tabs, tab)
    
    -- Auto-select first tab
    if #self.Tabs == 1 then
        self:SelectTab(tab.Title)
    end
    
    -- Return section methods bound to this tab
    local sectionMethods = {}
    
    function sectionMethods:Section(opts)
        opts = opts or {}
        return self:_createSection(tab, opts)
    end
    
    function sectionMethods:Toggle(opts)
        opts = opts or {}
        return self:_createToggle(tab, opts)
    end
    
    function sectionMethods:Button(opts)
        opts = opts or {}
        return self:_createButton(tab, opts)
    end
    
    function sectionMethods:Input(opts)
        opts = opts or {}
        return self:_createInput(tab, opts)
    end
    
    function sectionMethods:Dropdown(opts)
        opts = opts or {}
        return self:_createDropdown(tab, opts)
    end
    
    function sectionMethods:Info(opts)
        opts = opts or {}
        return self:_createInfo(tab, opts)
    end
    
    function sectionMethods:Log(opts)
        opts = opts or {}
        return self:_createLog(tab, opts)
    end
    
    function sectionMethods:Space(cols)
        cols = cols or 1
        for i = 1, cols do
            create("Frame", {
                Size = UDim2.new(1, 0, 0, 8),
                BackgroundTransparency = 1,
            }, tabFrame)
        end
    end
    
    setmetatable(sectionMethods, { __index = self })
    return sectionMethods
end

function ShikiUI:SelectTab(title)
    for _, tab in ipairs(self.Tabs) do
        if tab.Title == title then
            -- Show this tab
            tab.Frame.Visible = true
            
            -- Highlight button
            tab.Button.BackgroundColor3 = ShikiUI.Theme.Element
            tab.Button.BackgroundTransparency = 0.8
            tab.TitleLabel.TextColor3 = ShikiUI.Theme.Text
            if tab.IconLabel then
                tab.IconLabel.ImageColor3 = ShikiUI.Theme.Accent
            end
            
            self.CurrentTab = tab
        else
            -- Hide other tabs
            tab.Frame.Visible = false
            
            -- Reset button
            tab.Button.BackgroundTransparency = 1
            tab.TitleLabel.TextColor3 = ShikiUI.Theme.Subtext
            if tab.IconLabel then
                tab.IconLabel.ImageColor3 = tab.IconColor
            end
        end
    end
end

-- ============================================================
-- ELEMENTS
-- ============================================================
function ShikiUI:_createSection(tab, options)
    local section = create("Frame", {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundTransparency = 1,
    }, tab.Frame)
    
    local title = create("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = options.Title or "Section",
        TextColor3 = ShikiUI.Theme.Text,
        TextSize = 15,
        FontFace = Font.fromEnum(Enum.Font.GothamSemibold),
        TextXAlignment = Enum.TextXAlignment.Left,
    }, section)
    
    return section
end

function ShikiUI:_createToggle(tab, options)
    local toggle = {
        Value = options.Default or false,
        Callback = options.Callback or function() end,
    }
    
    local container = create("Frame", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
    }, tab.Frame)
    
    local btn = create("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = ShikiUI.Theme.Element,
        BackgroundTransparency = 0.3,
        Text = "",
    }, container)
    round(btn, 6)
    
    local title = create("TextLabel", {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -60, 1, 0),
        BackgroundTransparency = 1,
        Text = options.Title or "Toggle",
        TextColor3 = ShikiUI.Theme.Text,
        TextSize = 13,
        FontFace = Font.fromEnum(Enum.Font.GothamMedium),
        TextXAlignment = Enum.TextXAlignment.Left,
    }, btn)
    
    -- Toggle switch
    local switchBg = create("Frame", {
        Position = UDim2.new(1, -12 - 36, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.fromOffset(36, 18),
        BackgroundColor3 = ShikiUI.Theme.ToggleOff,
    }, btn)
    round(switchBg, 9)
    
    local switchDot = create("Frame", {
        Position = UDim2.fromOffset(2, 2),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = ShikiUI.Theme.Text,
    }, switchBg)
    round(switchDot, 7)
    
    local function updateVisual()
        if toggle.Value then
            tween(switchBg, { BackgroundColor3 = ShikiUI.Theme.ToggleOn }, ShikiUI.Animations.Fast)
            tween(switchDot, { Position = UDim2.fromOffset(20, 2) }, ShikiUI.Animations.Fast)
        else
            tween(switchBg, { BackgroundColor3 = ShikiUI.Theme.ToggleOff }, ShikiUI.Animations.Fast)
            tween(switchDot, { Position = UDim2.fromOffset(2, 2) }, ShikiUI.Animations.Fast)
        end
    end
    
    function toggle:Set(value, silent)
        toggle.Value = value
        updateVisual()
        if not silent and toggle.Callback then
            toggle.Callback(value)
        end
    end
    
    function toggle:Get()
        return toggle.Value
    end
    
    btn.MouseButton1Click:Connect(function()
        toggle:Set(not toggle.Value)
    end)
    
    btn.MouseEnter:Connect(function()
        tween(btn, { BackgroundTransparency = 0.15 }, ShikiUI.Animations.Fast)
    end)
    
    btn.MouseLeave:Connect(function()
        tween(btn, { BackgroundTransparency = 0.3 }, ShikiUI.Animations.Fast)
    end)
    
    updateVisual()
    
    return toggle
end

function ShikiUI:_createButton(tab, options)
    local btn = create("TextButton", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = options.Color or ShikiUI.Theme.Accent,
        BackgroundTransparency = 0,
        Text = options.Title or "Button",
        TextColor3 = ShikiUI.Theme.AccentText,
        TextSize = 13,
        FontFace = Font.fromEnum(Enum.Font.GothamSemibold),
    }, tab.Frame)
    round(btn, 6)
    
    btn.MouseButton1Click:Connect(function()
        if options.Callback then
            options.Callback()
        end
    end)
    
    btn.MouseEnter:Connect(function()
        tween(btn, { BackgroundColor3 = options.Color and Color3.fromRGB(
            math.min(255, options.Color.R * 255 + 20),
            math.min(255, options.Color.G * 255 + 20),
            math.min(255, options.Color.B * 255 + 20)
        ) or ShikiUI.Theme.AccentHover }, ShikiUI.Animations.Fast)
    end)
    
    btn.MouseLeave:Connect(function()
        tween(btn, { BackgroundColor3 = options.Color or ShikiUI.Theme.Accent }, ShikiUI.Animations.Fast)
    end)
    
    return btn
end

function ShikiUI:_createInput(tab, options)
    local input = {
        Value = options.Default or "",
        Callback = options.Callback or function() end,
    }
    
    local container = create("Frame", {
        Size = UDim2.new(1, 0, 0, 52),
        BackgroundTransparency = 1,
    }, tab.Frame)
    
    local title = create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Text = options.Title or "Input",
        TextColor3 = ShikiUI.Theme.Text,
        TextSize = 13,
        FontFace = Font.fromEnum(Enum.Font.GothamMedium),
        TextXAlignment = Enum.TextXAlignment.Left,
    }, container)
    
    local box = create("TextBox", {
        Position = UDim2.fromOffset(0, 22),
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundColor3 = ShikiUI.Theme.Element,
        BackgroundTransparency = 0.3,
        Text = options.Default or "",
        PlaceholderText = options.Placeholder or "",
        PlaceholderColor3 = ShikiUI.Theme.Subtext,
        TextColor3 = ShikiUI.Theme.Text,
        TextSize = 13,
        FontFace = Font.fromEnum(Enum.Font.Gotham),
    }, container)
    round(box, 6)
    padding(box, 8, 0, 8, 0)
    
    box.FocusLost:Connect(function(enterPressed)
        input.Value = box.Text
        if input.Callback then
            input.Callback(box.Text, enterPressed)
        end
    end)
    
    function input:Set(value, silent)
        input.Value = value
        box.Text = value
        if not silent and input.Callback then
            input.Callback(value)
        end
    end
    
    function input:Get()
        return input.Value
    end
    
    return input
end

function ShikiUI:_createDropdown(tab, options)
    local dropdown = {
        Value = options.Default or (options.Options and options.Options[1]),
        Options = options.Options or {},
        Callback = options.Callback or function() end,
        Open = false,
    }
    
    local container = create("Frame", {
        Size = UDim2.new(1, 0, 0, 52),
        BackgroundTransparency = 1,
        ZIndex = 10,
    }, tab.Frame)
    
    local title = create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Text = options.Title or "Dropdown",
        TextColor3 = ShikiUI.Theme.Text,
        TextSize = 13,
        FontFace = Font.fromEnum(Enum.Font.GothamMedium),
        TextXAlignment = Enum.TextXAlignment.Left,
    }, container)
    
    local btn = create("TextButton", {
        Position = UDim2.fromOffset(0, 22),
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundColor3 = ShikiUI.Theme.Element,
        BackgroundTransparency = 0.3,
        Text = tostring(dropdown.Value),
        TextColor3 = ShikiUI.Theme.Text,
        TextSize = 13,
        FontFace = Font.fromEnum(Enum.Font.Gotham),
    }, container)
    round(btn, 6)
    padding(btn, 8, 0, 24, 0)
    
    local arrow = create("ImageLabel", {
        Position = UDim2.new(1, -20, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.fromOffset(12, 12),
        BackgroundTransparency = 1,
        Image = "rbxassetid://3926305904",
        ImageRectOffset = Vector2.new(316, 284),
        ImageRectSize = Vector2.new(24, 24),
        ImageColor3 = ShikiUI.Theme.Subtext,
    }, btn)
    
    local listFrame = create("Frame", {
        Position = UDim2.fromOffset(0, 54),
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundColor3 = ShikiUI.Theme.Card,
        Visible = false,
        ZIndex = 20,
    }, container)
    round(listFrame, 6)
    stroke(listFrame)
    
    local listLayout = create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, listFrame)
    padding(listFrame, 4, 4, 4, 4)
    
    listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        listFrame.Size = UDim2.new(1, 0, 0, listLayout.AbsoluteContentSize.Y + 8)
    end)
    
    local function refreshList()
        for _, child in ipairs(listFrame:GetChildren()) do
            if child:IsA("TextButton") then
                child:Destroy()
            end
        end
        
        for i, opt in ipairs(dropdown.Options) do
            local optBtn = create("TextButton", {
                Size = UDim2.new(1, 0, 0, 26),
                BackgroundTransparency = 1,
                Text = tostring(opt),
                TextColor3 = dropdown.Value == opt and ShikiUI.Theme.Accent or ShikiUI.Theme.Text,
                TextSize = 13,
                FontFace = Font.fromEnum(Enum.Font.Gotham),
                LayoutOrder = i,
            }, listFrame)
            round(optBtn, 4)
            
            optBtn.MouseButton1Click:Connect(function()
                dropdown.Value = opt
                btn.Text = tostring(opt)
                dropdown:Set(opt)
                dropdown.Open = false
                listFrame.Visible = false
            end)
            
            optBtn.MouseEnter:Connect(function()
                tween(optBtn, { BackgroundTransparency = 0.8 }, ShikiUI.Animations.Fast)
            end)
            
            optBtn.MouseLeave:Connect(function()
                tween(optBtn, { BackgroundTransparency = 1 }, ShikiUI.Animations.Fast)
            end)
        end
    end
    
    btn.MouseButton1Click:Connect(function()
        dropdown.Open = not dropdown.Open
        listFrame.Visible = dropdown.Open
        if dropdown.Open then
            refreshList()
        end
    end)
    
    function dropdown:Set(value, silent)
        dropdown.Value = value
        btn.Text = tostring(value)
        if not silent and dropdown.Callback then
            dropdown.Callback(value)
        end
    end
    
    function dropdown:Get()
        return dropdown.Value
    end
    
    refreshList()
    
    return dropdown
end

function ShikiUI:_createInfo(tab, options)
    local container = create("Frame", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
    }, tab.Frame)
    
    local title = create("TextLabel", {
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(0.5, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = options.Title or "Info",
        TextColor3 = ShikiUI.Theme.Subtext,
        TextSize = 13,
        FontFace = Font.fromEnum(Enum.Font.Gotham),
        TextXAlignment = Enum.TextXAlignment.Left,
    }, container)
    
    local valueFunc = options.Value
    local valueText
    if type(valueFunc) == "function" then
        valueText = create("TextLabel", {
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text = tostring(valueFunc()),
            TextColor3 = ShikiUI.Theme.Text,
            TextSize = 13,
            FontFace = Font.fromEnum(Enum.Font.GothamSemibold),
            TextXAlignment = Enum.TextXAlignment.Right,
        }, container)
        
        -- Update periodically
        task.spawn(function()
            while container and container.Parent do
                task.wait(0.5)
                local ok, val = pcall(valueFunc)
                if ok then
                    valueText.Text = tostring(val)
                end
            end
        end)
    else
        valueText = create("TextLabel", {
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Text = tostring(options.Value or "-"),
            TextColor3 = ShikiUI.Theme.Text,
            TextSize = 13,
            FontFace = Font.fromEnum(Enum.Font.GothamSemibold),
            TextXAlignment = Enum.TextXAlignment.Right,
        }, container)
    end
    
    return container
end

function ShikiUI:_createLog(tab, options)
    local log = {
        Lines = {},
        Max = options.Max or 100,
    }
    
    local container = create("Frame", {
        Size = UDim2.new(1, 0, 0, options.Height or 150),
        BackgroundColor3 = ShikiUI.Theme.Element,
        BackgroundTransparency = 0.3,
    }, tab.Frame)
    round(container, 6)
    
    local scroll = create("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = ShikiUI.Theme.Accent,
        CanvasSize = UDim2.new(0, 0, 0, 0),
    }, container)
    padding(scroll, 8, 8, 8, 8)
    
    local layout = create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 2),
    }, scroll)
    
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 16)
    end)
    
    function log:Add(text, color)
        color = color or ShikiUI.Theme.Text
        
        local line = create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 18),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = color,
            TextSize = 12,
            FontFace = Font.fromEnum(Enum.Font.Gotham),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
        }, scroll)
        
        table.insert(log.Lines, { Text = text, Color = color, Label = line })
        
        -- Remove old lines
        while #log.Lines > log.Max do
            local old = table.remove(log.Lines, 1)
            if old.Label then
                old.Label:Destroy()
            end
        end
    end
    
    function log:Clear()
        for _, line in ipairs(log.Lines) do
            if line.Label then
                line.Label:Destroy()
            end
        end
        log.Lines = {}
    end
    
    return log
end

-- ============================================================
-- NOTIFICATION
-- ============================================================
function ShikiUI:Notify(options)
    options = options or {}
    
    local notify = create("Frame", {
        Position = UDim2.new(1, -20, 1, -20),
        AnchorPoint = Vector2.new(1, 1),
        Size = UDim2.fromOffset(280, 70),
        BackgroundColor3 = ShikiUI.Theme.Card,
        BackgroundTransparency = 0.1,
        Parent = self.Gui,
    })
    round(notify, 8)
    stroke(notify)
    
    local title = create("TextLabel", {
        Position = UDim2.fromOffset(12, 10),
        Size = UDim2.new(1, -24, 0, 20),
        BackgroundTransparency = 1,
        Text = options.Title or "Notification",
        TextColor3 = ShikiUI.Theme.Text,
        TextSize = 14,
        FontFace = Font.fromEnum(Enum.Font.GothamSemibold),
        TextXAlignment = Enum.TextXAlignment.Left,
    }, notify)
    
    local content = create("TextLabel", {
        Position = UDim2.fromOffset(12, 32),
        Size = UDim2.new(1, -24, 0, 30),
        BackgroundTransparency = 1,
        Text = options.Content or "",
        TextColor3 = ShikiUI.Theme.Subtext,
        TextSize = 12,
        FontFace = Font.fromEnum(Enum.Font.Gotham),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
    }, notify)
    
    -- Animate in
    notify.Position = UDim2.new(1, 20, 1, -20)
    tween(notify, { Position = UDim2.new(1, -20, 1, -20) }, ShikiUI.Animations.Medium)
    
    -- Auto destroy
    local duration = options.Duration or 5
    task.delay(duration, function()
        tween(notify, { Position = UDim2.new(1, 20, 1, -20), BackgroundTransparency = 1 }, ShikiUI.Animations.Medium)
        task.wait(0.3)
        notify:Destroy()
    end)
end

-- ============================================================
-- TOGGLE VISIBILITY
-- ============================================================
function ShikiUI:Toggle()
    self.Visible = not self.Visible
    
    if self.Visible then
        self.Window.Visible = true
        self.OpenButton.Visible = false
        tween(self.Window, { BackgroundTransparency = ShikiUI.Theme.BackgroundTransparency }, ShikiUI.Animations.Medium)
    else
        tween(self.Window, { BackgroundTransparency = 1 }, ShikiUI.Animations.Medium)
        task.wait(0.15)
        self.Window.Visible = false
        self.OpenButton.Visible = true
    end
end

function ShikiUI:Show()
    if not self.Visible then
        self:Toggle()
    end
end

function ShikiUI:Hide()
    if self.Visible then
        self:Toggle()
    end
end

-- ============================================================
-- DESTROY
-- ============================================================
function ShikiUI:Destroy()
    self.Gui:Destroy()
end

-- ============================================================
-- RETURN
-- ============================================================
return ShikiUI
