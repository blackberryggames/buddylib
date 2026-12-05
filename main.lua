-- ============================================================================
-- Minecraft-Style Click GUI Library
-- Version: 1.0.0
-- Features: Custom Draggable Windows, Toggles, Sliders, Dropdowns, Active List
-- ============================================================================

local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local Library = {}

-- ============================================================================
-- THEME CONFIGURATION
-- ============================================================================
local Theme = {
    Bg        = Color3.fromRGB(12, 12, 14),
    Panel     = Color3.fromRGB(18, 18, 21),
    PanelHead = Color3.fromRGB(26, 26, 30),
    Border    = Color3.fromRGB(50, 50, 56),
    Text      = Color3.fromRGB(235, 235, 240),
    TextDim   = Color3.fromRGB(110, 110, 118),
    Enabled   = Color3.fromRGB(100, 255, 130),
    Accent    = Color3.fromRGB(170, 85, 255),
    Hover     = Color3.fromRGB(32, 32, 38),
    TrackBg   = Color3.fromRGB(35, 35, 40),
}

local Font = Enum.Font.GothamMedium
local FontBold = Enum.Font.GothamBold
local HeadSize = 28
local RowSize = 26
local PanelW = 220
local PadX = 10
local PadY = 6

-- ============================================================================
-- CORE UI HELPER FUNCTIONS
-- ============================================================================
local function applyCorner(parent, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 4)
    c.Parent = parent
end

local function applyStroke(parent, col, trans)
    local s = Instance.new("UIStroke")
    s.Color = col or Theme.Border
    s.Thickness = 1
    s.Transparency = trans or 0
    s.Parent = parent
end

local function makeDraggable(frame, handle)
    local dragging, dragInput, dragStart, startPos
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragInput = input
            dragStart = input.Position
            startPos = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
end

-- ============================================================================
-- GLOBAL ACTIVE LIST (Top Right)
-- ============================================================================
local ActiveGui = Instance.new("ScreenGui")
ActiveGui.Name = "ClickGUI_Active"
ActiveGui.ResetOnSpawn = false
ActiveGui.IgnoreGuiInset = true
ActiveGui.DisplayOrder = 1000
ActiveGui.Parent = CoreGui

local ActiveFrame = Instance.new("Frame")
ActiveFrame.Size = UDim2.new(0, 180, 0, 26)
ActiveFrame.Position = UDim2.new(1, -192, 0, 12)
ActiveFrame.BackgroundColor3 = Theme.Bg
ActiveFrame.BackgroundTransparency = 0.2
ActiveFrame.BorderSizePixel = 0
ActiveFrame.Visible = false
ActiveFrame.Parent = ActiveGui
applyCorner(ActiveFrame, 4)
applyStroke(ActiveFrame, Theme.Border)

local ActiveHeader = Instance.new("TextLabel")
ActiveHeader.Size = UDim2.new(1, -16, 0, 26)
ActiveHeader.Position = UDim2.new(0, 10, 0, 0)
ActiveHeader.BackgroundTransparency = 1
ActiveHeader.Text = "ACTIVE"
ActiveHeader.TextColor3 = Theme.Accent
ActiveHeader.Font = FontBold
ActiveHeader.TextSize = 11
ActiveHeader.TextXAlignment = Enum.TextXAlignment.Left
ActiveHeader.Parent = ActiveFrame

local ActiveBody = Instance.new("Frame")
ActiveBody.Size = UDim2.new(1, 0, 0, 0)
ActiveBody.Position = UDim2.new(0, 0, 0, 26)
ActiveBody.BackgroundTransparency = 1
ActiveBody.Parent = ActiveFrame

local ActiveLayout = Instance.new("UIListLayout")
ActiveLayout.SortOrder = Enum.SortOrder.LayoutOrder
ActiveLayout.Padding = UDim.new(0, 0)
ActiveLayout.Parent = ActiveBody

local ActivePad = Instance.new("UIPadding")
ActivePad.PaddingBottom = UDim.new(0, 6)
ActivePad.Parent = ActiveBody

local ActiveItems = {}

local function RefreshActive()
    for _, child in ipairs(ActiveBody:GetChildren()) do
        if child:IsA("TextLabel") then child:Destroy() end
    end
    
    local sorted = {}
    for name, active in pairs(ActiveItems) do
        if active then table.insert(sorted, name) end
    end
    table.sort(sorted)

    for i, txt in ipairs(sorted) do
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -20, 0, 20)
        lbl.Position = UDim2.new(0, 10, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = "+ " .. txt
        lbl.TextColor3 = Theme.Enabled
        lbl.Font = Font
        lbl.TextSize = 11
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.LayoutOrder = i
        lbl.Parent = ActiveBody
    end
    
    local total = 26 + (#sorted * 20) + 6
    ActiveFrame.Size = UDim2.new(0, 180, 0, total)
    ActiveFrame.Visible = (#sorted > 0)
end

-- ============================================================================
-- PANEL CLASS
-- ============================================================================
local function CreatePanel(categoryName, startX, startY, parentGui)
    local panel = Instance.new("Frame")
    panel.Size = UDim2.new(0, PanelW, 0, HeadSize)
    panel.Position = UDim2.new(0, startX, 0, startY)
    panel.BackgroundColor3 = Theme.Panel
    panel.BorderSizePixel = 0
    panel.ClipsDescendants = true
    panel.Visible = false
    panel.Parent = parentGui
    applyCorner(panel, 4)
    applyStroke(panel)

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, HeadSize)
    header.BackgroundColor3 = Theme.PanelHead
    header.BorderSizePixel = 0
    header.ClipsDescendants = true
    header.Parent = panel
    applyCorner(header, 4)

    local div = Instance.new("Frame")
    div.Size = UDim2.new(1, 0, 0, 1)
    div.Position = UDim2.new(0, 0, 1, -1)
    div.BackgroundColor3 = Theme.Border
    div.BorderSizePixel = 0
    div.Parent = header

    local accentBar = Instance.new("Frame")
    accentBar.Size = UDim2.new(0, 3, 0, HeadSize)
    accentBar.Position = UDim2.new(0, 0, 0, 0)
    accentBar.BackgroundColor3 = Theme.Accent
    accentBar.BorderSizePixel = 0
    accentBar.Parent = header
    applyCorner(accentBar, 4)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -40, 1, 0)
    title.Position = UDim2.new(0, 12, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = categoryName
    title.TextColor3 = Theme.Text
    title.Font = FontBold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    local arrow = Instance.new("TextLabel")
    arrow.Size = UDim2.new(0, 20, 1, 0)
    arrow.Position = UDim2.new(1, -24, 0, 0)
    arrow.BackgroundTransparency = 1
    arrow.Text = "▼"
    arrow.TextColor3 = Theme.TextDim
    arrow.Font = FontBold
    arrow.TextSize = 10
    arrow.Parent = header

    local body = Instance.new("Frame")
    body.Size = UDim2.new(1, 0, 0, 0)
    body.Position = UDim2.new(0, 0, 0, HeadSize)
    body.BackgroundTransparency = 1
    body.Parent = panel

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 2)
    layout.Parent = body

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, PadY)
    pad.PaddingBottom = UDim.new(0, PadY)
    pad.PaddingLeft = UDim.new(0, PadX)
    pad.PaddingRight = UDim.new(0, PadX)
    pad.Parent = body

    makeDraggable(panel, header)

    local data = {
        frame = panel,
        body = body,
        layout = layout,
        rowCount = 0,
        expanded = true,
    }

    local function refreshPanel()
        if not data.expanded then return end
        local h = HeadSize + (data.rowCount * (RowSize + 2)) + (PadY * 2)
        TweenService:Create(panel, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.new(0, PanelW, 0, h)
        }):Play()
    end

    data.refresh = refreshPanel

    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            data.expanded = not data.expanded
            arrow.Text = data.expanded and "▼" or "▶"
            if data.expanded then
                refreshPanel()
            else
                TweenService:Create(panel, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(0, PanelW, 0, HeadSize)}):Play()
            end
        end
    end)

    -- Component Methods
    function data:AddToggle(label, default, callback)
        local state = default or false

        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, RowSize)
        row.BackgroundColor3 = Theme.Panel
        row.BackgroundTransparency = 1
        row.BorderSizePixel = 0
        row.LayoutOrder = self.rowCount
        row.Parent = self.body

        local nameLbl = Instance.new("TextLabel")
        nameLbl.Size = UDim2.new(1, -50, 1, 0)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text = label
        nameLbl.TextColor3 = state and Theme.Enabled or Theme.Text
        nameLbl.Font = Font
        nameLbl.TextSize = 12
        nameLbl.TextXAlignment = Enum.TextXAlignment.Left
        nameLbl.Parent = row

        local switch = Instance.new("Frame")
        switch.Size = UDim2.new(0, 34, 0, 18)
        switch.Position = UDim2.new(1, -34, 0.5, -9)
        switch.BackgroundColor3 = state and Theme.Accent or Theme.TrackBg
        switch.BorderSizePixel = 0
        switch.Parent = row
        applyCorner(switch, 9)
        local swStroke = Instance.new("UIStroke")
        swStroke.Color = state and Theme.Accent or Theme.Border
        swStroke.Thickness = 1
        swStroke.Parent = switch

        local knob = Instance.new("Frame")
        knob.Size = UDim2.new(0, 14, 0, 14)
        knob.Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        knob.BackgroundColor3 = state and Color3.fromRGB(255, 255, 255) or Theme.TextDim
        knob.BorderSizePixel = 0
        knob.Parent = switch
        applyCorner(knob, 7)

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 1, 0)
        btn.BackgroundTransparency = 1
        btn.Text = ""
        btn.Parent = row

        local function update()
            TweenService:Create(switch, TweenInfo.new(0.12), {BackgroundColor3 = state and Theme.Accent or Theme.TrackBg}):Play()
            TweenService:Create(swStroke, TweenInfo.new(0.12), {Color = state and Theme.Accent or Theme.Border}):Play()
            TweenService:Create(knob, TweenInfo.new(0.12), {
                Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
                BackgroundColor3 = state and Color3.fromRGB(255, 255, 255) or Theme.TextDim
            }):Play()
            nameLbl.TextColor3 = state and Theme.Enabled or Theme.Text
        end

        btn.MouseEnter:Connect(function()
            row.BackgroundTransparency = 0
            row.BackgroundColor3 = Theme.Hover
        end)
        btn.MouseLeave:Connect(function() row.BackgroundTransparency = 1 end)
        btn.MouseButton1Click:Connect(function()
            state = not state
            update()
            ActiveItems[label] = state
            RefreshActive()
            if callback then callback(state) end
        end)

        update()
        self.rowCount += 1
        self.refresh()
    end

    function data:AddSlider(label, min, max, default, callback, fmt)
        fmt = fmt or function(v) return tostring(v) end
        local val = default
        local rowH = RowSize + 10

        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, rowH)
        row.BackgroundTransparency = 1
        row.LayoutOrder = self.rowCount
        row.Parent = self.body

        local nameLbl = Instance.new("TextLabel")
        nameLbl.Size = UDim2.new(1, -60, 0, 16)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text = label
        nameLbl.TextColor3 = Theme.Text
        nameLbl.Font = Font
        nameLbl.TextSize = 12
        nameLbl.TextXAlignment = Enum.TextXAlignment.Left
        nameLbl.Parent = row

        local valLbl = Instance.new("TextLabel")
        valLbl.Size = UDim2.new(0, 60, 0, 16)
        valLbl.Position = UDim2.new(1, -60, 0, 0)
        valLbl.BackgroundTransparency = 1
        valLbl.Text = fmt(val)
        valLbl.TextColor3 = Theme.Accent
        valLbl.Font = FontBold
        valLbl.TextSize = 12
        valLbl.TextXAlignment = Enum.TextXAlignment.Right
        valLbl.Parent = row

        local track = Instance.new("Frame")
        track.Size = UDim2.new(1, 0, 0, 4)
        track.Position = UDim2.new(0, 0, 0, RowSize - 2)
        track.BackgroundColor3 = Theme.TrackBg
        track.BorderSizePixel = 0
        track.Parent = row
        applyCorner(track, 2)

        local fill = Instance.new("Frame")
        fill.Size = UDim2.new((val - min) / (max - min), 0, 1, 0)
        fill.BackgroundColor3 = Theme.Accent
        fill.BorderSizePixel = 0
        fill.Parent = track
        applyCorner(fill, 2)

        local knob = Instance.new("Frame")
        knob.Size = UDim2.new(0, 12, 0, 12)
        knob.Position = UDim2.new((val - min) / (max - min), -6, 0.5, -6)
        knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        knob.BorderSizePixel = 0
        knob.Parent = track
        applyCorner(knob, 6)

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 1, 0)
        btn.BackgroundTransparency = 1
        btn.Text = ""
        btn.Parent = row

        local dragging = false
        local function update(input)
            local rel = math.clamp((input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
            val = min + (max - min) * rel
            val = math.floor(val * 100 + 0.5) / 100
            fill.Size = UDim2.new(rel, 0, 1, 0)
            knob.Position = UDim2.new(rel, -6, 0.5, -6)
            valLbl.Text = fmt(val)
            if callback then callback(val) end
        end

        btn.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                update(input)
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                update(input)
            end
        end)

        self.rowCount += 1
        self.refresh()
    end

    function data:AddDropdown(label, options, default, callback)
        local selected = default
        local isOpen = false
        local rowH = RowSize
        local listH = #options * 20

        local container = Instance.new("Frame")
        container.Size = UDim2.new(1, 0, 0, rowH)
        container.BackgroundTransparency = 1
        container.LayoutOrder = self.rowCount
        container.ClipsDescendants = true
        container.Parent = self.body

        local header = Instance.new("TextButton")
        header.Size = UDim2.new(1, 0, 0, RowSize)
        header.BackgroundColor3 = Theme.Panel
        header.BackgroundTransparency = 1
        header.BorderSizePixel = 0
        header.Text = ""
        header.AutoButtonColor = false
        header.Parent = container

        local nameLbl = Instance.new("TextLabel")
        nameLbl.Size = UDim2.new(1, -80, 1, 0)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text = label
        nameLbl.TextColor3 = Theme.Text
        nameLbl.Font = Font
        nameLbl.TextSize = 12
        nameLbl.TextXAlignment = Enum.TextXAlignment.Left
        nameLbl.Parent = header

        local valLbl = Instance.new("TextLabel")
        valLbl.Size = UDim2.new(0, 70, 1, 0)
        valLbl.Position = UDim2.new(1, -80, 0, 0)
        valLbl.BackgroundTransparency = 1
        valLbl.Text = selected
        valLbl.TextColor3 = Theme.Accent
        valLbl.Font = FontBold
        valLbl.TextSize = 12
        valLbl.TextXAlignment = Enum.TextXAlignment.Right
        valLbl.Parent = header

        local arrow = Instance.new("TextLabel")
        arrow.Size = UDim2.new(0, 16, 1, 0)
        arrow.Position = UDim2.new(1, -16, 0, 0)
        arrow.BackgroundTransparency = 1
        arrow.Text = "▼"
        arrow.TextColor3 = Theme.TextDim
        arrow.Font = FontBold
        arrow.TextSize = 10
        arrow.Parent = header

        local list = Instance.new("Frame")
        list.Size = UDim2.new(1, 0, 0, 0)
        list.Position = UDim2.new(0, 0, 0, RowSize)
        list.BackgroundTransparency = 1
        list.ClipsDescendants = true
        list.Parent = container

        local listLayout = Instance.new("UIListLayout")
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Parent = list

        local optionLbls = {}
        for i, opt in ipairs(options) do
            local b = Instance.new("TextButton")
            b.Size = UDim2.new(1, 0, 0, 20)
            b.BackgroundColor3 = Theme.Panel
            b.BackgroundTransparency = 1
            b.BorderSizePixel = 0
            b.Text = ""
            b.AutoButtonColor = false
            b.LayoutOrder = i
            b.Parent = list

            local ol = Instance.new("TextLabel")
            ol.Size = UDim2.new(1, 0, 1, 0)
            ol.Position = UDim2.new(0, 6, 0, 0)
            ol.BackgroundTransparency = 1
            ol.Text = opt
            ol.TextColor3 = (opt == selected) and Theme.Accent or Theme.TextDim
            ol.Font = Font
            ol.TextSize = 11
            ol.TextXAlignment = Enum.TextXAlignment.Left
            ol.Parent = b

            b.MouseEnter:Connect(function()
                b.BackgroundTransparency = 0
                b.BackgroundColor3 = Theme.Hover
            end)
            b.MouseLeave:Connect(function() b.BackgroundTransparency = 1 end)
            b.MouseButton1Click:Connect(function()
                selected = opt
                valLbl.Text = selected
                for _, other in ipairs(optionLbls) do
                    other.TextColor3 = (other.Text == selected) and Theme.Accent or Theme.TextDim
                end
                if callback then callback(opt) end
                isOpen = false
                container.Size = UDim2.new(1, 0, 0, rowH)
                arrow.Text = "▼"
                self.refresh()
            end)
            table.insert(optionLbls, ol)
        end

        header.MouseButton1Click:Connect(function()
            isOpen = not isOpen
            arrow.Text = isOpen and "▲" or "▼"
            if isOpen then
                container.Size = UDim2.new(1, 0, 0, rowH + listH + 4)
                list.Size = UDim2.new(1, 0, 0, listH + 4)
            else
                container.Size = UDim2.new(1, 0, 0, rowH)
                list.Size = UDim2.new(1, 0, 0, 0)
            end
            self.refresh()
        end)

        self.rowCount += 1
        self.refresh()
    end

    return data
end

-- ============================================================================
-- WINDOW CLASS (Main Container)
-- ============================================================================
function Library:CreateWindow(config)
    config = config or {}
    local title = config.Title or "Click GUI"
    
    local Screen = Instance.new("ScreenGui")
    Screen.Name = "ClickGUI_Main"
    Screen.ResetOnSpawn = false
    Screen.IgnoreGuiInset = true
    Screen.DisplayOrder = 999
    Screen.Parent = CoreGui

    local Blur = Instance.new("BlurEffect")
    Blur.Size = 0
    Blur.Parent = Lighting

    local window = {
        ToggleKey = config.ToggleKey or Enum.KeyCode.Backquote,
        Visible = false,
        Panels = {},
        Screen = Screen,
        Blur = Blur,
        PanelOffset = 40
    }

    local function setMenuVisible(v)
        window.Visible = v
        for _, pd in pairs(window.Panels) do
            pd.frame.Visible = v
        end
        TweenService:Create(Blur, TweenInfo.new(0.2), {Size = v and 16 or 0}):Play()
    end

    window.Toggle = function()
        setMenuVisible(not window.Visible)
    end

    -- Base internal toggle key
    UserInputService.InputBegan:Connect(function(input, gp)
        if gp then return end
        if input.KeyCode == window.ToggleKey then
            window.Toggle()
        end
    end)

    function window:CreatePanel(categoryName)
        local startX = 40 + (#self.Panels * (PanelW + 20))
        local startY = self.PanelOffset
        local pd = CreatePanel(categoryName, startX, startY, self.Screen)
        table.insert(self.Panels, pd)
        return pd
    end

    return window
end

return Library
