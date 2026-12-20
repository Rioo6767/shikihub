--[[
    ShikiUI v3.1 - Modern UI Library for ShikiHub
    Redesigned: left tab rail, rounded corners, smooth drag, resizable window
    
    API:
        local Win = ShikiUI.new({ Gui, Title, Subtitle, Logo, OnClose })
        local Tab = Win:AddTab(name, order, iconEmoji)
        Tab:AddSection(title)
        Tab:AddToggle({ Name, Description, Default, Callback })
        Tab:AddInput({ Name, Numeric, Min, Max, Integer, Default, Callback })
        Tab:AddDropdown({ Name, Options, Default, Format, Callback })
        Tab:AddButton({ Text, Style, Callback })
        Tab:AddButtons({ {Text, Style, Callback}, ... })
        Tab:AddInfo({ Name, Value })
        Tab:AddLog({ Height, Max })
        Tab:AddParagraph({ Title, Content })
        Win:Select(name)
        Win:Toggle()
        Win:Show()
        Win:Hide()
        Win:Notify({ Title, Content, Duration })
        Win:Destroy()
]]
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Lib = {}
Lib.__index = Lib
local TabClass = {}
TabClass.__index = TabClass

-- ============================================================
-- THEME
-- ============================================================
Lib.Theme = {
    Window     = Color3.fromRGB(13, 13, 15),
    Panel      = Color3.fromRGB(20, 20, 23),
    Card       = Color3.fromRGB(28, 28, 33),
    Card2      = Color3.fromRGB(34, 34, 40),
    Field      = Color3.fromRGB(23, 23, 27),
    Line       = Color3.fromRGB(42, 42, 49),
    Text       = Color3.fromRGB(236, 236, 241),
    Sub        = Color3.fromRGB(139, 139, 153),
    Accent     = Color3.fromRGB(124, 108, 255),
    Danger     = Color3.fromRGB(255, 92, 92),
    Success    = Color3.fromRGB(61, 220, 132),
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
    if props.FontFace == nil and Lib.Font and Lib.Font.M and (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) then
        pcall(function() o.FontFace = Lib.Font.M end)
    end
    if parent then o.Parent = parent end
    return o
end

local function corner(o, r)
    return new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o)
end

local function stroke(o, color, thick, trans)
    return new("UIStroke", { Color = color or Lib.Theme.Line, Thickness = thick or 1, Transparency = trans or 0.5 }, o)
end

-- Initialize fonts
pcall(function()
    Lib.Font = {
        R = Font.fromEnum(Enum.Font.Gotham),
        M = Font.fromEnum(Enum.Font.GothamMedium),
        B = Font.fromEnum(Enum.Font.GothamBold),
    }
end)

-- ============================================================
-- SMOOTH DRAG HELPER
-- ============================================================
local function smoothDrag(frame, handle)
    local cx, cy = 0, 0
    local tx, ty = nil, nil
    local raf = nil
    
    local function tick()
        if tx and ty then
            cx = cx + (tx - cx) * 0.25
            cy = cy + (ty - cy) * 0.25
            frame.Position = UDim2.fromOffset(cx, cy)
            if math.abs(tx - cx) > 0.5 or math.abs(ty - cy) > 0.5 then
                raf = task.defer(tick)
            else
                raf = nil
            end
        end
    end
    
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            local mp = frame.Position
            cx, cy = mp.X.Offset, mp.Y.Offset
            tx, ty = cx, cy
            local dragStart = input.Position
            
            local moveConn = UserInputService.InputChanged:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.MouseMovement then
                    local dx = i.Position.X - dragStart.X
                    local dy = i.Position.Y - dragStart.Y
                    tx = cx + dx
                    ty = cy + dy
                    if not raf then raf = task.defer(tick) end
                end
            end)
            
            local upConn
            upConn = UserInputService.InputEnded:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.MouseButton1 then
                    tx, ty = nil, nil
                    moveConn:Disconnect()
                    upConn:Disconnect()
                end
            end)
        end
    end)
end

-- ============================================================
-- RESIZE HANDLES
-- ============================================================
local function addResizeHandles(frame, minW, minH)
    minW = minW or 400
    minH = minH or 320
    
    local edges = {"n", "s", "e", "w", "ne", "nw", "se", "sw"}
    
    for _, dir in ipairs(edges) do
        local h = new("Frame", {
            Size = UDim2.new(),
            BackgroundTransparency = 1,
        }, frame)
        
        -- Position and size
        if dir == "n" then
            h.Size = UDim2.new(1, -16, 0, 6)
            h.Position = UDim2.new(0, 8, 0, 0)
        elseif dir == "s" then
            h.Size = UDim2.new(1, -16, 0, 6)
            h.Position = UDim2.new(0, 8, 1, -6)
        elseif dir == "e" then
            h.Size = UDim2.new(0, 6, 1, -16)
            h.Position = UDim2.new(1, -6, 0, 8)
        elseif dir == "w" then
            h.Size = UDim2.new(0, 6, 1, -16)
            h.Position = UDim2.new(0, 0, 0, 8)
        elseif dir == "ne" then
            h.Size = UDim2.new(0, 12, 0, 12)
            h.Position = UDim2.new(1, -12, 0, 0)
        elseif dir == "nw" then
            h.Size = UDim2.new(0, 12, 0, 12)
            h.Position = UDim2.new(0, 0, 0, 0)
        elseif dir == "se" then
            h.Size = UDim2.new(0, 12, 0, 12)
            h.Position = UDim2.new(1, -12, 1, -12)
        elseif dir == "sw" then
            h.Size = UDim2.new(0, 12, 0, 12)
            h.Position = UDim2.new(0, 0, 1, -12)
        end
        
        -- Cursor
        local cursors = {
            n = Enum.Cursor.SizeNS, s = Enum.Cursor.SizeNS,
            e = Enum.Cursor.SizeWE, w = Enum.Cursor.SizeWE,
            ne = Enum.Cursor.SizeNESW, sw = Enum.Cursor.SizeNESW,
            nw = Enum.Cursor.SizeNWSE, se = Enum.Cursor.SizeNWSE,
        }
        h.CursorIcon = cursors[dir]
        
        -- Resize logic
        h.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                local startSize = frame.Size
                local startPos = frame.Position
                local startInput = input.Position
                
                local moveConn = UserInputService.InputChanged:Connect(function(i)
                    if i.UserInputType == Enum.UserInputType.MouseMovement then
                        local dx = i.Position.X - startInput.X
                        local dy = i.Position.Y - startInput.Y
                        
                        local newW = startSize.X.Offset
                        local newH = startSize.Y.Offset
                        local newX = startPos.X.Offset
                        local newY = startPos.Y.Offset
                        
                        if dir:find("e") then
                            newW = math.max(minW, startSize.X.Offset + dx)
                        end
                        if dir:find("w") then
                            newW = math.max(minW, startSize.X.Offset - dx)
                            newX = startPos.X.Offset + startSize.X.Offset - newW
                        end
                        if dir:find("s") then
                            newH = math.max(minH, startSize.Y.Offset + dy)
                        end
                        if dir:find("n") then
                            newH = math.max(minH, startSize.Y.Offset - dy)
                            newY = startPos.Y.Offset + startSize.Y.Offset - newH
                        end
                        
                        frame.Size = UDim2.fromOffset(newW, newH)
                        frame.Position = UDim2.fromOffset(newX, newY)
                    end
                end)
                
                local upConn
                upConn = UserInputService.InputEnded:Connect(function(i)
                    if i.UserInputType == Enum.UserInputType.MouseButton1 then
                        moveConn:Disconnect()
                        upConn:Disconnect()
                    end
                end)
            end
        end)
    end
end

-- ============================================================
-- CONSTRUCTOR
-- ============================================================
function Lib.new(opts)
    opts = opts or {}
    
    local self = setmetatable({}, Lib)
    self.Tabs = {}
    self.Selected = nil
    self.Visible = true
    
    -- ScreenGui
    local gui = opts.Gui or new("ScreenGui", {
        Name = "ShikiHub",
        ResetOnSpawn = false,
        DisplayOrder = 999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    
    -- Parent gui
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
    parentTo(gui)
    
    self.Gui = gui
    
    -- Main Window
    local win = new("Frame", {
        Name = "Window",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(620, 460),
        BackgroundColor3 = Lib.Theme.Window,
    }, gui)
    corner(win, 16)
    stroke(win, Lib.Theme.Line, 1, 0.5)
    
    self.Window = win
    
    -- Header
    local header = new("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 52),
        BackgroundColor3 = Lib.Theme.Panel,
    }, win)
    corner(header, 16)
    
    -- Logo in header (rounded square)
    if opts.Logo then
        local logoImg = new("ImageLabel", {
            Size = UDim2.fromOffset(30, 30),
            Position = UDim2.fromOffset(14, 11),
            BackgroundTransparency = 1,
            Image = opts.Logo,
        }, header)
        corner(logoImg, 8)
    else
        local logoText = new("TextLabel", {
            Size = UDim2.fromOffset(30, 30),
            Position = UDim2.fromOffset(14, 11),
            BackgroundColor3 = Lib.Theme.Accent,
            Text = "S",
            TextColor3 = Color3.new(1,1,1),
            FontFace = Lib.Font and Lib.Font.B or Enum.Font.GothamBold,
            TextSize = 16,
        }, header)
        corner(logoText, 8)
    end
    
    -- Title
    local title = new("TextLabel", {
        Position = UDim2.fromOffset(52, 6),
        Size = UDim2.new(0, 200, 0, 20),
        BackgroundTransparency = 1,
        Text = opts.Title or "ShikiHub",
        TextColor3 = Lib.Theme.Text,
        FontFace = Lib.Font and Lib.Font.B or Enum.Font.GothamBold,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, header)
    
    -- Subtitle
    self.Subtitle = new("TextLabel", {
        Position = UDim2.fromOffset(52, 26),
        Size = UDim2.new(0, 200, 0, 16),
        BackgroundTransparency = 1,
        Text = opts.Subtitle or "",
        TextColor3 = Lib.Theme.Sub,
        FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
        TextSize = 10.5,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, header)
    
    -- Close button
    local closeBtn = new("TextButton", {
        Position = UDim2.new(1, -44, 0, 11),
        Size = UDim2.fromOffset(30, 30),
        BackgroundColor3 = Lib.Theme.Card,
        Text = "",
    }, header)
    corner(closeBtn, 15)
    stroke(closeBtn, Lib.Theme.Line, 1, 0.5)
    
    local closeIcon = new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "✕",
        TextColor3 = Lib.Theme.Sub,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 12,
    }, closeBtn)
    
    closeBtn.MouseEnter:Connect(function()
        tw(closeBtn, {BackgroundColor3 = Lib.Theme.Danger})
        tw(closeIcon, {TextColor3 = Color3.new(1,1,1)})
    end)
    closeBtn.MouseLeave:Connect(function()
        tw(closeBtn, {BackgroundColor3 = Lib.Theme.Card})
        tw(closeIcon, {TextColor3 = Lib.Theme.Sub})
    end)
    closeBtn.MouseButton1Click:Connect(function()
        if opts.OnClose then opts.OnClose() else self:Destroy() end
    end)
    
    -- Minimize button
    local minBtn = new("TextButton", {
        Position = UDim2.new(1, -80, 0, 11),
        Size = UDim2.fromOffset(30, 30),
        BackgroundColor3 = Lib.Theme.Card,
        Text = "",
    }, header)
    corner(minBtn, 15)
    stroke(minBtn, Lib.Theme.Line, 1, 0.5)
    
    local minIcon = new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "—",
        TextColor3 = Lib.Theme.Sub,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 14,
    }, minBtn)
    
    minBtn.MouseEnter:Connect(function()
        tw(minBtn, {BackgroundColor3 = Lib.Theme.Card2})
        tw(minIcon, {TextColor3 = Lib.Theme.Text})
    end)
    minBtn.MouseLeave:Connect(function()
        tw(minBtn, {BackgroundColor3 = Lib.Theme.Card})
        tw(minIcon, {TextColor3 = Lib.Theme.Sub})
    end)
    minBtn.MouseButton1Click:Connect(function()
        self:Toggle()
    end)
    
    -- Body (holds rail + content)
    local body = new("Frame", {
        Position = UDim2.fromOffset(0, 52),
        Size = UDim2.new(1, 0, 1, -52),
        BackgroundTransparency = 1,
    }, win)
    
    -- Tab Rail (left side)
    local rail = new("Frame", {
        Name = "Rail",
        Size = UDim2.fromOffset(170, 1),
        BackgroundColor3 = Lib.Theme.Panel,
    }, body)
    corner(rail, 0)
    
    self.Rail = rail
    self.RailLayout = new("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 3),
    }, rail)
    
    new("UIPadding", {
        PaddingTop = UDim.new(0, 10),
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
    }, rail)
    
    -- Content Container
    self.Content = new("Frame", {
        Name = "Content",
        Position = UDim2.fromOffset(170, 0),
        Size = UDim2.new(1, -170, 1, 0),
        BackgroundTransparency = 1,
    }, body)
    
    -- Version label at bottom of rail
    local verLbl = new("TextLabel", {
        Size = UDim2.new(1, -16, 0, 20),
        Position = UDim2.new(0, 8, 1, -28),
        BackgroundTransparency = 1,
        Text = "ShikiHub v3.1",
        TextColor3 = Lib.Theme.Sub,
        FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
        TextSize = 9.5,
        TextTransparency = 0.3,
    }, rail)
    
    -- Smooth drag on header
    smoothDrag(win, header)
    
    -- Resize handles
    addResizeHandles(win, 400, 320)
    
    -- Mini Button (appears when minimized)
    local mini = new("TextButton", {
        Name = "Mini",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.9),
        Size = UDim2.fromOffset(58, 58),
        BackgroundColor3 = Lib.Theme.Card,
        Visible = false,
        Text = "",
    }, gui)
    corner(mini, 19)
    stroke(mini, Lib.Theme.Line, 1, 0.4)
    
    -- Logo on mini button (rounded square)
    if opts.Logo then
        local miniLogo = new("ImageLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = opts.Logo,
        }, mini)
        corner(miniLogo, 19)
    else
        local miniText = new("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Text = "S",
            TextColor3 = Lib.Theme.Text,
            FontFace = Lib.Font and Lib.Font.B or Enum.Font.GothamBold,
            TextSize = 24,
        }, mini)
        corner(miniText, 19)
    end
    
    mini.MouseButton1Click:Connect(function()
        self:Toggle()
    end)
    
    -- Smooth drag on mini
    smoothDrag(mini, mini)
    
    self.Mini = mini
    self.Logo = opts.Logo
    
    return self
end

-- ============================================================
-- TAB SYSTEM
-- ============================================================
function Lib:AddTab(name, order, icon)
    -- Support both: AddTab(name, order, icon) and AddTab(name, {Icon=..., Order=...})
    if type(order) == "table" then
        local t = order
        order = t.Order or 1
        icon = t.Icon
    end
    
    local tab = {
        Name = name,
        Order = order or 1,
        Icon = icon,
    }
    
    -- Tab button in rail
    local btn = new("TextButton", {
        Name = name,
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        Text = "",
        LayoutOrder = order or 1,
    }, self.Rail)
    corner(btn, 12)
    
    -- Icon circle
    local iconBg = new("Frame", {
        Size = UDim2.fromOffset(28, 28),
        Position = UDim2.fromOffset(0, 4),
        BackgroundColor3 = Lib.Theme.Field,
    }, btn)
    corner(iconBg, 14)
    stroke(iconBg, Lib.Theme.Line, 1, 0.5)
    
    local iconLbl = new("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = icon or "◈",
        TextColor3 = Lib.Theme.Sub,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 12,
    }, iconBg)
    
    -- Tab name
    local textLbl = new("TextLabel", {
        Position = UDim2.fromOffset(36, 0),
        Size = UDim2.new(1, -40, 1, 0),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = Lib.Theme.Sub,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 12.5,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, btn)
    
    tab.Button = btn
    tab.IconBg = iconBg
    tab.TextLabel = textLbl
    
    -- Content frame
    tab.Frame = new("ScrollingFrame", {
        Name = name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ScrollBarThickness = 5,
        ScrollBarImageColor3 = Lib.Theme.Line,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Visible = false,
    }, self.Content)
    
    tab.Layout = new("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
    }, tab.Frame)
    
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 14),
        PaddingTop = UDim.new(0, 14),
        PaddingRight = UDim.new(0, 14),
    }, tab.Frame)
    
    tab.Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        tab.Frame.CanvasSize = UDim2.new(0, 0, 0, tab.Layout.AbsoluteContentSize.Y + 28)
    end)
    
    -- Hover effect
    btn.MouseEnter:Connect(function()
        if self.Selected ~= tab then
            tw(btn, {BackgroundTransparency = 0.92, BackgroundColor3 = Lib.Theme.Card})
            tw(textLbl, {TextColor3 = Lib.Theme.Text})
        end
    end)
    btn.MouseLeave:Connect(function()
        if self.Selected ~= tab then
            tw(btn, {BackgroundTransparency = 1})
            tw(textLbl, {TextColor3 = Lib.Theme.Sub})
        end
    end)
    
    -- Click handler
    btn.MouseButton1Click:Connect(function()
        self:Select(name)
    end)
    
    table.insert(self.Tabs, tab)
    
    if #self.Tabs == 1 then
        self:Select(name)
    end
    
    return setmetatable(tab, TabClass)
end

function Lib:Select(name)
    for _, tab in ipairs(self.Tabs) do
        if tab.Name == name then
            tab.Frame.Visible = true
            tw(tab.Button, {BackgroundTransparency = 0.85, BackgroundColor3 = Lib.Theme.Card})
            tw(tab.IconBg, {BackgroundColor3 = Lib.Theme.Accent})
            tw(tab.IconBg, {BackgroundColor3 = Lib.Theme.Accent})
            tab.TextLabel.TextColor3 = Lib.Theme.Text
            tab.IconBg.UIStroke.Transparency = 1
            tab.IconBg.BoxShadow = true
            self.Selected = tab
        else
            tab.Frame.Visible = false
            tw(tab.Button, {BackgroundTransparency = 1})
            tw(tab.IconBg, {BackgroundColor3 = Lib.Theme.Field})
            tab.TextLabel.TextColor3 = Lib.Theme.Sub
            tab.IconBg.UIStroke.Transparency = 0.5
        end
    end
end

-- ============================================================
-- TAB ELEMENTS
-- ============================================================
function TabClass:AddSection(title)
    local lbl = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = Lib.Theme.Sub,
        FontFace = Lib.Font and Lib.Font.B or Enum.Font.GothamBold,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTransparency = 0.2,
    }, self.Frame)
    return lbl
end

function TabClass:AddToggle(opts)
    opts = opts or {}
    local toggle = { Value = opts.Default or false, Callback = opts.Callback }
    
    local container = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 46),
        BackgroundColor3 = Lib.Theme.Card,
        BackgroundTransparency = 0.6,
        Text = "",
    }, self.Frame)
    corner(container, 14)
    stroke(container, Lib.Theme.Line, 1, 0.5)
    
    local title = new("TextLabel", {
        Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -60, 1, 0),
        BackgroundTransparency = 1,
        Text = opts.Name or "Toggle",
        TextColor3 = Lib.Theme.Text,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, container)
    
    -- Switch (pill)
    local switchBg = new("Frame", {
        Position = UDim2.new(1, -14, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        Size = UDim2.fromOffset(42, 23),
        BackgroundColor3 = Lib.Theme.Sub,
    }, container)
    corner(switchBg, 12)
    
    local switchDot = new("Frame", {
        Position = UDim2.fromOffset(3, 3),
        Size = UDim2.fromOffset(17, 17),
        BackgroundColor3 = Color3.new(1,1,1),
    }, switchBg)
    corner(switchDot, 9)
    
    local function update()
        if toggle.Value then
            tw(switchBg, {BackgroundColor3 = Lib.Theme.Accent})
            tw(switchDot, {Position = UDim2.fromOffset(22, 3)})
        else
            tw(switchBg, {BackgroundColor3 = Lib.Theme.Sub})
            tw(switchDot, {Position = UDim2.fromOffset(3, 3)})
        end
    end
    
    function toggle.Set(v, silent)
        toggle.Value = v
        update()
        if not silent and toggle.Callback then toggle.Callback(v) end
    end
    
    function toggle.Get()
        return toggle.Value
    end
    
    container.MouseButton1Click:Connect(function()
        toggle:Set(not toggle.Value)
    end)
    
    container.MouseEnter:Connect(function() tw(container, {BackgroundTransparency = 0.3}) end)
    container.MouseLeave:Connect(function() tw(container, {BackgroundTransparency = 0.6}) end)
    
    update()
    return toggle
end

function TabClass:AddInput(opts)
    opts = opts or {}
    local input = { Value = opts.Default or "", Callback = opts.Callback }
    
    local container = new("Frame", {
        Size = UDim2.new(1, 0, 0, 58),
        BackgroundColor3 = Lib.Theme.Card,
    }, self.Frame)
    corner(container, 14)
    stroke(container, Lib.Theme.Line, 1, 0.5)
    
    local title = new("TextLabel", {
        Position = UDim2.fromOffset(14, 10),
        Size = UDim2.new(1, -28, 0, 16),
        BackgroundTransparency = 1,
        Text = opts.Name or "Input",
        TextColor3 = Lib.Theme.Sub,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 11.5,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, container)
    
    local box = new("TextBox", {
        Position = UDim2.fromOffset(14, 28),
        Size = UDim2.new(1, -28, 0, 22),
        BackgroundColor3 = Lib.Theme.Field,
        Text = tostring(opts.Default or ""),
        PlaceholderText = opts.Placeholder or "",
        PlaceholderColor3 = Lib.Theme.Sub,
        TextColor3 = Lib.Theme.Text,
        FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
        TextSize = 12.5,
    }, container)
    corner(box, 10)
    
    box.FocusLost:Connect(function()
        input.Value = box.Text
        if input.Callback then input.Callback(box.Text) end
    end)
    
    function input.Set(v, silent)
        input.Value = v
        box.Text = tostring(v)
        if not silent and input.Callback then input.Callback(v) end
    end
    
    function input.Get()
        return input.Value
    end
    
    return input
end

function TabClass:AddDropdown(opts)
    opts = opts or {}
    local dd = { Value = opts.Default or (opts.Options and opts.Options[1]), Options = opts.Options or {}, Callback = opts.Callback }
    
    local container = new("Frame", {
        Size = UDim2.new(1, 0, 0, 58),
        BackgroundColor3 = Lib.Theme.Card,
    }, self.Frame)
    corner(container, 14)
    stroke(container, Lib.Theme.Line, 1, 0.5)
    
    local title = new("TextLabel", {
        Position = UDim2.fromOffset(14, 10),
        Size = UDim2.new(1, -28, 0, 16),
        BackgroundTransparency = 1,
        Text = opts.Name or "Dropdown",
        TextColor3 = Lib.Theme.Sub,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 11.5,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, container)
    
    local btn = new("TextButton", {
        Position = UDim2.fromOffset(14, 28),
        Size = UDim2.new(1, -28, 0, 22),
        BackgroundColor3 = Lib.Theme.Field,
        Text = tostring(dd.Value),
        TextColor3 = Lib.Theme.Text,
        FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
        TextSize = 12.5,
    }, container)
    corner(btn, 10)
    
    local arrow = new("TextLabel", {
        Position = UDim2.new(1, -20, 0, 0),
        Size = UDim2.fromOffset(10, 22),
        BackgroundTransparency = 1,
        Text = "▼",
        TextColor3 = Lib.Theme.Sub,
        FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
        TextSize = 9,
    }, btn)
    
    -- Dropdown popup
    local popup = new("Frame", {
        Position = UDim2.fromOffset(0, 26),
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundColor3 = Lib.Theme.Card2,
        Visible = false,
        ZIndex = 100,
    }, btn)
    corner(popup, 12)
    stroke(popup, Lib.Theme.Line, 1, 0.5)
    
    local popupLayout = new("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, popup)
    
    local function buildOptions()
        for _, child in ipairs(popup:GetChildren()) do
            if child:IsA("TextButton") then child:Destroy() end
        end
        
        for _, opt in ipairs(dd.Options) do
            local optBtn = new("TextButton", {
                Size = UDim2.new(1, 0, 0, 28),
                BackgroundTransparency = 1,
                Text = tostring(opt),
                TextColor3 = opt == dd.Value and Lib.Theme.Accent or Lib.Theme.Sub,
                FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
                TextSize = 12,
                ZIndex = 101,
            }, popup)
            
            optBtn.MouseEnter:Connect(function()
                tw(optBtn, {BackgroundColor3 = Lib.Theme.Card})
                tw(optBtn, {TextColor3 = Lib.Theme.Text})
            end)
            optBtn.MouseLeave:Connect(function()
                tw(optBtn, {BackgroundTransparency = 1})
                tw(optBtn, {TextColor3 = opt == dd.Value and Lib.Theme.Accent or Lib.Theme.Sub})
            end)
            
            optBtn.MouseButton1Click:Connect(function()
                dd:Set(opt)
                popup.Visible = false
                popup.Size = UDim2.new(1, 0, 0, 0)
            end)
        end
        
        popup.Size = UDim2.new(1, 0, 0, #dd.Options * 28)
    end
    
    buildOptions()
    
    btn.MouseButton1Click:Connect(function()
        popup.Visible = not popup.Visible
    end)
    
    function dd.Set(v, silent)
        dd.Value = v
        btn.Text = opts.Format and opts.Format(v) or tostring(v)
        buildOptions()
        if not silent and dd.Callback then dd.Callback(v) end
    end
    
    function dd.Get()
        return dd.Value
    end
    
    return dd
end

function TabClass:AddButton(opts)
    opts = opts or {}
    
    local bgColor = Lib.Theme.Accent
    local textColor = Color3.new(1,1,1)
    
    if opts.Style == "danger" then
        bgColor = Lib.Theme.Danger
    elseif opts.Style == "success" then
        bgColor = Lib.Theme.Success
    end
    
    local btn = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = bgColor,
        Text = opts.Text or "Button",
        TextColor3 = textColor,
        FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
        TextSize = 12.5,
    }, self.Frame)
    corner(btn, 12)
    
    btn.MouseButton1Click:Connect(function()
        if opts.Callback then opts.Callback() end
    end)
    
    return btn
end

function TabClass:AddButtons(btns)
    local container = new("Frame", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
    }, self.Frame)
    
    local layout = new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
    }, container)
    
    local buttons = {}
    
    for i, opts in ipairs(btns or {}) do
        local bgColor = Lib.Theme.Accent
        local textColor = Color3.new(1,1,1)
        
        if opts.Style == "danger" then
            bgColor = Lib.Theme.Danger
        elseif opts.Style == "success" then
            bgColor = Lib.Theme.Success
        end
        
        local btn = new("TextButton", {
            Size = UDim2.new(1/#btns, -8*(#btns-1), 1, 0),
            BackgroundColor3 = bgColor,
            Text = opts.Text or "Button",
            TextColor3 = textColor,
            FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
            TextSize = 12.5,
            LayoutOrder = i,
        }, container)
        corner(btn, 12)
        
        if opts.Callback then
            btn.MouseButton1Click:Connect(opts.Callback)
        end
        
        table.insert(buttons, btn)
    end
    
    return buttons
end

function TabClass:AddInfo(opts)
    opts = opts or {}
    
    local container = new("Frame", {
        Size = UDim2.new(1, 0, 0, 46),
        BackgroundColor3 = Lib.Theme.Card,
        BackgroundTransparency = 0.6,
    }, self.Frame)
    corner(container, 14)
    stroke(container, Lib.Theme.Line, 1, 0.5)
    
    local title = new("TextLabel", {
        Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(0.5, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = opts.Name or "Info",
        TextColor3 = Lib.Theme.Sub,
        FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, container)
    
    local valueLbl
    if type(opts.Value) == "function" then
        valueLbl = new("TextLabel", {
            Position = UDim2.new(1, -14, 0, 0),
            Size = UDim2.new(0.5, 0, 1, 0),
            BackgroundTransparency = 1,
            Text = tostring(opts.Value()),
            TextColor3 = Lib.Theme.Text,
            FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Right,
        }, container)
        
        task.spawn(function()
            while container and container.Parent do
                task.wait(0.5)
                local ok, v = pcall(opts.Value)
                if ok then valueLbl.Text = tostring(v) end
            end
        end)
    else
        valueLbl = new("TextLabel", {
            Position = UDim2.new(1, -14, 0, 0),
            Size = UDim2.new(0.5, 0, 1, 0),
            BackgroundTransparency = 1,
            Text = tostring(opts.Value or "-"),
            TextColor3 = Lib.Theme.Text,
            FontFace = Lib.Font and Lib.Font.M or Enum.Font.GothamMedium,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Right,
        }, container)
    end
    
    return container
end

function TabClass:AddLog(opts)
    opts = opts or {}
    local log = { Lines = {}, Max = opts.Max or 100 }
    
    local container = new("Frame", {
        Size = UDim2.new(1, 0, 0, opts.Height or 120),
        BackgroundColor3 = Lib.Theme.Field,
    }, self.Frame)
    corner(container, 14)
    stroke(container, Lib.Theme.Line, 1, 0.5)
    
    local scroll = new("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Lib.Theme.Line,
        CanvasSize = UDim2.new(0, 0, 0, 0),
    }, container)
    
    local layout = new("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 2),
    }, scroll)
    
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 10),
        PaddingTop = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 6),
    }, scroll)
    
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 16)
    end)
    
    function log.Add(text, color)
        color = color or Lib.Theme.Text
        local lbl = new("TextLabel", {
            Size = UDim2.new(1, 0, 0, 18),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = color,
            FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, scroll)
        
        table.insert(log.Lines, { Text = text, Color = color, Label = lbl })
        
        while #log.Lines > log.Max do
            local old = table.remove(log.Lines, 1)
            if old.Label then old.Label:Destroy() end
        end
    end
    
    function log.Clear()
        for _, line in ipairs(log.Lines) do
            if line.Label then line.Label:Destroy() end
        end
        log.Lines = {}
    end
    
    return log
end

function TabClass:AddParagraph(opts)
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
        TextColor3 = Lib.Theme.Text,
        FontFace = Lib.Font and Lib.Font.B or Enum.Font.GothamBold,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, container)
    
    local content = new("TextLabel", {
        Position = UDim2.fromOffset(0, 20),
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        Text = opts.Content or "",
        TextColor3 = Lib.Theme.Sub,
        FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        AutomaticSize = Enum.AutomaticSize.Y,
    }, container)
    
    return container
end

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
        Size = UDim2.fromOffset(270, 0),
        BackgroundColor3 = Lib.Theme.Card,
        AutomaticSize = Enum.AutomaticSize.Y,
    }, self.Gui)
    corner(notify, 14)
    stroke(notify, Lib.Theme.Line, 1, 0.5)
    
    new("UIPadding", {
        PaddingTop = UDim.new(0, 12),
        PaddingBottom = UDim.new(0, 12),
        PaddingLeft = UDim.new(0, 14),
        PaddingRight = UDim.new(0, 14),
    }, notify)
    
    local title = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        Text = opts.Title or "Notification",
        TextColor3 = Lib.Theme.Text,
        FontFace = Lib.Font and Lib.Font.B or Enum.Font.GothamBold,
        TextSize = 12.5,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, notify)
    
    local content = new("TextLabel", {
        Position = UDim2.fromOffset(0, 20),
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        Text = opts.Content or "",
        TextColor3 = Lib.Theme.Sub,
        FontFace = Lib.Font and Lib.Font.R or Enum.Font.Gotham,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        AutomaticSize = Enum.AutomaticSize.Y,
    }, notify)
    
    -- Animate in
    tw(notify, {Position = UDim2.new(1, -20, 1, -20)}, Lib.Slow)
    
    task.delay(opts.Duration or 4, function()
        tw(notify, {Position = UDim2.new(1, 20, 1, -20)}, Lib.Slow)
        task.wait(0.3)
        notify:Destroy()
    end)
end

function Lib:Destroy()
    self.Gui:Destroy()
end

return Lib
