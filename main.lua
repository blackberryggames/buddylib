-- ============================================================================
-- Click GUI Library
-- Version: 1.1.4
-- Features: Draggable Panels, Toggles, Sliders, Dropdowns, Active List
-- ============================================================================

local UserInputService = game:GetService("UserInputService")
local CoreGui          = game:GetService("CoreGui")
local TweenService     = game:GetService("TweenService")
local Lighting         = game:GetService("Lighting")

local Library = {}

-- ============================================================================
-- THEME
-- ============================================================================
local Theme = {
    Bg        = Color3.fromRGB(11, 11, 13),
    Panel     = Color3.fromRGB(17, 17, 20),
    PanelHead = Color3.fromRGB(24, 24, 28),
    Border    = Color3.fromRGB(48, 48, 55),
    Text      = Color3.fromRGB(230, 230, 236),
    TextDim   = Color3.fromRGB(100, 100, 108),
    Enabled   = Color3.fromRGB(90, 240, 120),
    Accent    = Color3.fromRGB(160, 75, 255),
    Hover     = Color3.fromRGB(30, 30, 36),
    TrackBg   = Color3.fromRGB(33, 33, 38),
}

local Font     = Enum.Font.GothamMedium
local FontBold = Enum.Font.GothamBold

local HeadSize = 30         -- panel header height
local RowSize  = 28         -- base row height for toggle / dropdown header
local SliderH  = 44         -- total height of a slider row
local PanelW   = 224
local PadX     = 10
local PadY     = 8          -- top + bottom padding inside body
local RowGap   = 2          -- gap between rows in UIListLayout

-- ============================================================================
-- HELPERS
-- ============================================================================
local function corner(parent, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 5)
    c.Parent = parent
end

local function stroke(parent, col, thick)
    local s = Instance.new("UIStroke")
    s.Color     = col   or Theme.Border
    s.Thickness = thick or 1
    s.Parent    = parent
end

local function makeDraggable(frame, handle)
    local dragging, dragInput, dragStart, startPos
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging  = true
            dragInput = input
            dragStart = input.Position
            startPos  = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local d = input.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y
            )
        end
    end)
end

-- ============================================================================
-- ACTIVE LIST  (top-right overlay)
-- ============================================================================
local ActiveGui = Instance.new("ScreenGui")
ActiveGui.Name           = "ClickGUI_Active"
ActiveGui.ResetOnSpawn   = false
ActiveGui.IgnoreGuiInset = true
ActiveGui.DisplayOrder   = 1000
ActiveGui.Parent         = CoreGui

local ActiveFrame = Instance.new("Frame")
ActiveFrame.Size                 = UDim2.new(0, 178, 0, 30)
ActiveFrame.Position             = UDim2.new(1, -190, 0, 14)
ActiveFrame.BackgroundColor3     = Theme.Bg
ActiveFrame.BackgroundTransparency = 0.15
ActiveFrame.BorderSizePixel      = 0
ActiveFrame.Visible              = false
ActiveFrame.Parent               = ActiveGui
corner(ActiveFrame, 6)
stroke(ActiveFrame, Theme.Border)

local ActiveHeader = Instance.new("TextLabel")
ActiveHeader.Size               = UDim2.new(1, -16, 0, 30)
ActiveHeader.Position           = UDim2.new(0, 10, 0, 0)
ActiveHeader.BackgroundTransparency = 1
ActiveHeader.Text               = "ACTIVE"
ActiveHeader.TextColor3         = Theme.Accent
ActiveHeader.Font               = FontBold
ActiveHeader.TextSize           = 11
ActiveHeader.TextXAlignment     = Enum.TextXAlignment.Left
ActiveHeader.Parent             = ActiveFrame

-- thin separator under "ACTIVE" label
local ActiveDiv = Instance.new("Frame")
ActiveDiv.Size             = UDim2.new(1, -20, 0, 1)
ActiveDiv.Position         = UDim2.new(0, 10, 0, 29)
ActiveDiv.BackgroundColor3 = Theme.Border
ActiveDiv.BorderSizePixel  = 0
ActiveDiv.Parent           = ActiveFrame

local ActiveBody = Instance.new("Frame")
ActiveBody.Size                 = UDim2.new(1, 0, 0, 0)
ActiveBody.Position             = UDim2.new(0, 0, 0, 30)
ActiveBody.BackgroundTransparency = 1
ActiveBody.Parent               = ActiveFrame

local ActiveLayout = Instance.new("UIListLayout")
ActiveLayout.SortOrder = Enum.SortOrder.LayoutOrder
ActiveLayout.Padding   = UDim.new(0, 1)
ActiveLayout.Parent    = ActiveBody

local ActivePad = Instance.new("UIPadding")
ActivePad.PaddingTop    = UDim.new(0, 4)
ActivePad.PaddingBottom = UDim.new(0, 6)
ActivePad.PaddingLeft   = UDim.new(0, 10)
ActivePad.Parent        = ActiveBody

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
        lbl.Size            = UDim2.new(1, 0, 0, 20)
        lbl.BackgroundTransparency = 1
        lbl.Text            = "+ " .. txt
        lbl.TextColor3      = Theme.Enabled
        lbl.Font            = Font
        lbl.TextSize        = 11
        lbl.TextXAlignment  = Enum.TextXAlignment.Left
        lbl.LayoutOrder     = i
        lbl.Parent          = ActiveBody
    end

    -- header (30) + separator (1) + top pad (4) + items + bottom pad (6)
    local itemH = #sorted * 21  -- 20px label + 1px gap
    local total = 30 + 1 + 4 + itemH + 6
    ActiveFrame.Size    = UDim2.new(0, 178, 0, total)
    ActiveFrame.Visible = (#sorted > 0)
end

-- ============================================================================
-- PANEL
-- ============================================================================
local function CreatePanel(categoryName, startX, startY, parentGui)

    local panel = Instance.new("Frame")
    panel.Size            = UDim2.new(0, PanelW, 0, HeadSize)
    panel.Position        = UDim2.new(0, startX, 0, startY)
    panel.BackgroundColor3 = Theme.Panel
    panel.BorderSizePixel = 0
    panel.ClipsDescendants = true
    panel.Visible         = false
    panel.Parent          = parentGui
    corner(panel, 6)
    stroke(panel)

    -- Header
    local header = Instance.new("Frame")
    header.Size            = UDim2.new(1, 0, 0, HeadSize)
    header.BackgroundColor3 = Theme.PanelHead
    header.BorderSizePixel = 0
    header.ClipsDescendants = true
    header.Parent          = panel
    corner(header, 6)

    -- bottom divider on header
    local div = Instance.new("Frame")
    div.Size             = UDim2.new(1, 0, 0, 1)
    div.Position         = UDim2.new(0, 0, 1, -1)
    div.BackgroundColor3 = Theme.Border
    div.BorderSizePixel  = 0
    div.Parent           = header

    -- accent bar (left edge, no corner so it doesn't clip the right side)
    local accentBar = Instance.new("Frame")
    accentBar.Size             = UDim2.new(0, 3, 1, 0)
    accentBar.Position         = UDim2.new(0, 0, 0, 0)
    accentBar.BackgroundColor3 = Theme.Accent
    accentBar.BorderSizePixel  = 0
    accentBar.Parent           = header
    -- only round the left two corners
    local abCorner = Instance.new("UICorner")
    abCorner.CornerRadius = UDim.new(0, 6)
    abCorner.Parent = accentBar

    local title = Instance.new("TextLabel")
    title.Size            = UDim2.new(1, -44, 1, 0)
    title.Position        = UDim2.new(0, 14, 0, 0)
    title.BackgroundTransparency = 1
    title.Text            = categoryName
    title.TextColor3      = Theme.Text
    title.Font            = FontBold
    title.TextSize        = 13
    title.TextXAlignment  = Enum.TextXAlignment.Left
    title.Parent          = header

    local arrow = Instance.new("TextLabel")
    arrow.Size            = UDim2.new(0, 20, 1, 0)
    arrow.Position        = UDim2.new(1, -26, 0, 0)
    arrow.BackgroundTransparency = 1
    arrow.Text            = "▼"
    arrow.TextColor3      = Theme.TextDim
    arrow.Font            = FontBold
    arrow.TextSize        = 10
    arrow.Parent          = header

    -- Body
    local body = Instance.new("Frame")
    body.Size                 = UDim2.new(1, 0, 0, 0)
    body.Position             = UDim2.new(0, 0, 0, HeadSize + 6)
    body.BackgroundTransparency = 1
    body.Parent               = panel

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding   = UDim.new(0, RowGap)
    layout.Parent    = body

    local pad = Instance.new("UIPadding")
    pad.PaddingTop    = UDim.new(0, PadY)
    pad.PaddingBottom = UDim.new(0, PadY)
    pad.PaddingLeft   = UDim.new(0, PadX)
    pad.PaddingRight  = UDim.new(0, PadX)
    pad.Parent        = body

    makeDraggable(panel, header)

    -- Each row registers its own height so the panel resizes correctly
    local data = {
        frame    = panel,
        body     = body,
        layout   = layout,
        rows     = {},      -- list of row heights
        expanded = true,
    }

    local function totalBodyH()
        local h = 0
        for i, rh in ipairs(data.rows) do
            h = h + rh
            if i < #data.rows then h = h + RowGap end
        end
        return h
    end

    local function refreshPanel()
        if not data.expanded then return end
        local h = HeadSize + 6 + PadY + totalBodyH() + PadY
        TweenService:Create(panel,
            TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { Size = UDim2.new(0, PanelW, 0, h) }
        ):Play()
    end

    data.refresh = refreshPanel

    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            data.expanded = not data.expanded
            arrow.Text    = data.expanded and "▼" or "▶"
            if data.expanded then
                body.Visible = true
                refreshPanel()
            else
                body.Visible = false
                TweenService:Create(panel,
                    TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                    { Size = UDim2.new(0, PanelW, 0, HeadSize) }
                ):Play()
            end
        end
    end)

    -- -------------------------------------------------------------------------
    -- AddToggle
    -- -------------------------------------------------------------------------
    function data:AddToggle(label, default, callback)
        local state  = default or false
        local idx    = #self.rows + 1
        self.rows[idx] = RowSize

        local row = Instance.new("Frame")
        row.Name              = "Toggle_" .. label
        row.Size              = UDim2.new(1, 0, 0, RowSize)
        row.BackgroundColor3  = Theme.Hover
        row.BackgroundTransparency = 1
        row.BorderSizePixel   = 0
        row.LayoutOrder       = idx
        row.Parent            = self.body
        corner(row, 4)

        local nameLbl = Instance.new("TextLabel")
        nameLbl.Size            = UDim2.new(1, -50, 1, 0)
        nameLbl.Position        = UDim2.new(0, 4, 0, 0)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text            = label
        nameLbl.TextColor3      = state and Theme.Enabled or Theme.Text
        nameLbl.Font            = Font
        nameLbl.TextSize        = 12
        nameLbl.TextXAlignment  = Enum.TextXAlignment.Left
        nameLbl.Parent          = row

        -- toggle switch track
        local switch = Instance.new("Frame")
        switch.Size             = UDim2.new(0, 34, 0, 18)
        switch.Position         = UDim2.new(1, -38, 0.5, -9)
        switch.BackgroundColor3 = state and Theme.Accent or Theme.TrackBg
        switch.BorderSizePixel  = 0
        switch.Parent           = row
        corner(switch, 9)
        local swStroke = Instance.new("UIStroke")
        swStroke.Color     = state and Theme.Accent or Theme.Border
        swStroke.Thickness = 1
        swStroke.Parent    = switch

        local knob = Instance.new("Frame")
        knob.Size             = UDim2.new(0, 14, 0, 14)
        knob.Position         = state
            and UDim2.new(1, -16, 0.5, -7)
            or  UDim2.new(0,  2, 0.5, -7)
        knob.BackgroundColor3 = state and Color3.new(1,1,1) or Theme.TextDim
        knob.BorderSizePixel  = 0
        knob.Parent           = switch
        corner(knob, 7)

        -- transparent click overlay — ZIndex above everything in the row
        local btn = Instance.new("TextButton")
        btn.Size                 = UDim2.new(1, 0, 1, 0)
        btn.BackgroundTransparency = 1
        btn.Text                 = ""
        btn.ZIndex               = 10
        btn.Parent               = row

        local function updateVisuals()
            TweenService:Create(switch,  TweenInfo.new(0.13), {
                BackgroundColor3 = state and Theme.Accent or Theme.TrackBg
            }):Play()
            TweenService:Create(swStroke, TweenInfo.new(0.13), {
                Color = state and Theme.Accent or Theme.Border
            }):Play()
            TweenService:Create(knob, TweenInfo.new(0.13), {
                Position         = state and UDim2.new(1,-16,0.5,-7) or UDim2.new(0,2,0.5,-7),
                BackgroundColor3 = state and Color3.new(1,1,1) or Theme.TextDim,
            }):Play()
            nameLbl.TextColor3 = state and Theme.Enabled or Theme.Text
        end

        btn.MouseEnter:Connect(function()
            row.BackgroundTransparency = 0
        end)
        btn.MouseLeave:Connect(function()
            row.BackgroundTransparency = 1
        end)
        btn.MouseButton1Click:Connect(function()
            state = not state
            updateVisuals()
            ActiveItems[label] = state
            RefreshActive()
            if callback then callback(state) end
        end)

        updateVisuals()
        self.refresh()
    end

    -- -------------------------------------------------------------------------
    -- AddSlider
    -- -------------------------------------------------------------------------
    function data:AddSlider(label, min, max, default, callback, fmt)
        fmt        = fmt or function(v) return tostring(v) end
        local val  = default
        local idx  = #self.rows + 1
        self.rows[idx] = SliderH

        local row = Instance.new("Frame")
        row.Name              = "Slider_" .. label
        row.Size              = UDim2.new(1, 0, 0, SliderH)
        row.BackgroundTransparency = 1
        row.LayoutOrder       = idx
        row.Parent            = self.body

        -- label row (top part)
        local nameLbl = Instance.new("TextLabel")
        nameLbl.Size            = UDim2.new(1, -66, 0, 20)
        nameLbl.Position        = UDim2.new(0, 4, 0, 4)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text            = label
        nameLbl.TextColor3      = Theme.Text
        nameLbl.Font            = Font
        nameLbl.TextSize        = 12
        nameLbl.TextXAlignment  = Enum.TextXAlignment.Left
        nameLbl.Parent          = row

        local valLbl = Instance.new("TextLabel")
        valLbl.Size             = UDim2.new(0, 60, 0, 20)
        valLbl.Position         = UDim2.new(1, -62, 0, 4)
        valLbl.BackgroundTransparency = 1
        valLbl.Text             = fmt(val)
        valLbl.TextColor3       = Theme.Accent
        valLbl.Font             = FontBold
        valLbl.TextSize         = 12
        valLbl.TextXAlignment   = Enum.TextXAlignment.Right
        valLbl.Parent           = row

        -- track sits 24px from the top (below label), 8px from bottom
        local track = Instance.new("Frame")
        track.Size             = UDim2.new(1, -8, 0, 4)
        track.Position         = UDim2.new(0, 4, 0, 30)
        track.BackgroundColor3 = Theme.TrackBg
        track.BorderSizePixel  = 0
        track.Parent           = row
        corner(track, 2)

        local fill = Instance.new("Frame")
        fill.Size             = UDim2.new((val - min) / (max - min), 0, 1, 0)
        fill.BackgroundColor3 = Theme.Accent
        fill.BorderSizePixel  = 0
        fill.Parent           = track
        corner(fill, 2)

        -- subtle glow behind knob
        local knobGlow = Instance.new("Frame")
        knobGlow.Size             = UDim2.new(0, 18, 0, 18)
        knobGlow.Position         = UDim2.new((val - min)/(max-min), -9, 0.5, -9)
        knobGlow.BackgroundColor3 = Theme.Accent
        knobGlow.BackgroundTransparency = 0.7
        knobGlow.BorderSizePixel  = 0
        knobGlow.Parent           = track
        corner(knobGlow, 9)

        local knob = Instance.new("Frame")
        knob.Size             = UDim2.new(0, 12, 0, 12)
        knob.Position         = UDim2.new((val - min)/(max-min), -6, 0.5, -6)
        knob.BackgroundColor3 = Color3.new(1, 1, 1)
        knob.BorderSizePixel  = 0
        knob.Parent           = track
        corner(knob, 6)

        -- invisible hit area over the whole row
        local btn = Instance.new("TextButton")
        btn.Size                 = UDim2.new(1, 0, 1, 0)
        btn.BackgroundTransparency = 1
        btn.Text                 = ""
        btn.ZIndex               = 10
        btn.Parent               = row

        local dragging = false
        local function applyDrag(input)
            local rel = math.clamp(
                (input.Position.X - track.AbsolutePosition.X) / track.AbsoluteSize.X,
                0, 1
            )
            val = math.floor((min + (max - min) * rel) * 100 + 0.5) / 100
            fill.Size         = UDim2.new(rel, 0, 1, 0)
            knob.Position     = UDim2.new(rel, -6,  0.5, -6)
            knobGlow.Position = UDim2.new(rel, -9,  0.5, -9)
            valLbl.Text       = fmt(val)
            if callback then callback(val) end
        end

        btn.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                applyDrag(input)
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                applyDrag(input)
            end
        end)

        self.refresh()
    end

    -- -------------------------------------------------------------------------
    -- AddDropdown
    -- -------------------------------------------------------------------------
    function data:AddDropdown(label, options, default, callback)
        local selected = default
        local isOpen   = false
        local itemH    = 22
        local listH    = #options * itemH
        local idx      = #self.rows + 1
        self.rows[idx] = RowSize   -- starts collapsed

        local container = Instance.new("Frame")
        container.Name              = "Dropdown_" .. label
        container.Size              = UDim2.new(1, 0, 0, RowSize)
        container.BackgroundTransparency = 1
        container.LayoutOrder       = idx
        container.ClipsDescendants  = true
        container.Parent            = self.body

        local hdr = Instance.new("TextButton")
        hdr.Size                 = UDim2.new(1, 0, 0, RowSize)
        hdr.BackgroundColor3     = Theme.Hover
        hdr.BackgroundTransparency = 1
        hdr.BorderSizePixel      = 0
        hdr.Text                 = ""
        hdr.AutoButtonColor      = false
        hdr.Parent               = container
        corner(hdr, 4)

        local nameLbl = Instance.new("TextLabel")
        nameLbl.Size            = UDim2.new(1, -88, 1, 0)
        nameLbl.Position        = UDim2.new(0, 4, 0, 0)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Text            = label
        nameLbl.TextColor3      = Theme.Text
        nameLbl.Font            = Font
        nameLbl.TextSize        = 12
        nameLbl.TextXAlignment  = Enum.TextXAlignment.Left
        nameLbl.Parent          = hdr

        local valLbl = Instance.new("TextLabel")
        valLbl.Size             = UDim2.new(0, 68, 1, 0)
        valLbl.Position         = UDim2.new(1, -86, 0, 0)
        valLbl.BackgroundTransparency = 1
        valLbl.Text             = selected
        valLbl.TextColor3       = Theme.Accent
        valLbl.Font             = FontBold
        valLbl.TextSize         = 12
        valLbl.TextXAlignment   = Enum.TextXAlignment.Right
        valLbl.Parent           = hdr

        local arrow = Instance.new("TextLabel")
        arrow.Size            = UDim2.new(0, 18, 1, 0)
        arrow.Position        = UDim2.new(1, -18, 0, 0)
        arrow.BackgroundTransparency = 1
        arrow.Text            = "▼"
        arrow.TextColor3      = Theme.TextDim
        arrow.Font            = FontBold
        arrow.TextSize        = 10
        arrow.Parent          = hdr

        -- dropdown list (below header)
        local list = Instance.new("Frame")
        list.Size                 = UDim2.new(1, 0, 0, 0)
        list.Position             = UDim2.new(0, 0, 0, RowSize + 2)
        list.BackgroundColor3     = Theme.PanelHead
        list.BackgroundTransparency = 0.3
        list.BorderSizePixel      = 0
        list.ClipsDescendants     = true
        list.Parent               = container
        corner(list, 4)

        local listLayout = Instance.new("UIListLayout")
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Padding   = UDim.new(0, 0)
        listLayout.Parent    = list

        local optionLbls = {}
        for i, opt in ipairs(options) do
            local b = Instance.new("TextButton")
            b.Size                 = UDim2.new(1, 0, 0, itemH)
            b.BackgroundColor3     = Theme.Hover
            b.BackgroundTransparency = 1
            b.BorderSizePixel      = 0
            b.Text                 = ""
            b.AutoButtonColor      = false
            b.LayoutOrder          = i
            b.Parent               = list

            local ol = Instance.new("TextLabel")
            ol.Size            = UDim2.new(1, -12, 1, 0)
            ol.Position        = UDim2.new(0, 8, 0, 0)
            ol.BackgroundTransparency = 1
            ol.Text            = opt
            ol.TextColor3      = (opt == selected) and Theme.Accent or Theme.TextDim
            ol.Font            = Font
            ol.TextSize        = 11
            ol.TextXAlignment  = Enum.TextXAlignment.Left
            ol.Parent          = b

            b.MouseEnter:Connect(function()
                b.BackgroundTransparency = 0
            end)
            b.MouseLeave:Connect(function()
                b.BackgroundTransparency = 1
            end)
            b.MouseButton1Click:Connect(function()
                selected  = opt
                valLbl.Text = selected
                for _, other in ipairs(optionLbls) do
                    other.TextColor3 = (other.Text == selected) and Theme.Accent or Theme.TextDim
                end
                if callback then callback(opt) end
                isOpen = false
                arrow.Text = "▼"
                container.Size = UDim2.new(1, 0, 0, RowSize)
                list.Size      = UDim2.new(1, 0, 0, 0)
                self.rows[idx] = RowSize
                self.refresh()
            end)
            table.insert(optionLbls, ol)
        end

        hdr.MouseEnter:Connect(function()
            hdr.BackgroundTransparency = 0
        end)
        hdr.MouseLeave:Connect(function()
            hdr.BackgroundTransparency = 1
        end)
        hdr.MouseButton1Click:Connect(function()
            isOpen = not isOpen
            arrow.Text = isOpen and "▲" or "▼"
            if isOpen then
                local openH = RowSize + 2 + listH
                container.Size = UDim2.new(1, 0, 0, openH)
                list.Size      = UDim2.new(1, 0, 0, listH)
                self.rows[idx] = openH
            else
                container.Size = UDim2.new(1, 0, 0, RowSize)
                list.Size      = UDim2.new(1, 0, 0, 0)
                self.rows[idx] = RowSize
            end
            self.refresh()
        end)

        self.refresh()
    end

    return data
end

-- ============================================================================
-- WINDOW
-- ============================================================================
function Library:CreateWindow(config)
    config = config or {}

    local Screen = Instance.new("ScreenGui")
    Screen.Name           = "ClickGUI_Main"
    Screen.ResetOnSpawn   = false
    Screen.IgnoreGuiInset = true
    Screen.DisplayOrder   = 999
    Screen.Parent         = CoreGui

    local Blur = Instance.new("BlurEffect")
    Blur.Size   = 0
    Blur.Parent = Lighting

    local window = {
        ToggleKey   = config.ToggleKey or Enum.KeyCode.Backquote,
        Visible     = false,
        Panels      = {},
        Screen      = Screen,
        Blur        = Blur,
        PanelOffset = 60,
    }

    local function setVisible(v)
        window.Visible = v
        for _, pd in pairs(window.Panels) do
            pd.frame.Visible = v
        end
        TweenService:Create(Blur, TweenInfo.new(0.2), { Size = v and 16 or 0 }):Play()
    end

    window.Toggle = function() setVisible(not window.Visible) end

    UserInputService.InputBegan:Connect(function(input, gp)
        if gp then return end
        if input.KeyCode == window.ToggleKey then window.Toggle() end
    end)

    function window:CreatePanel(categoryName)
        local x  = 44 + (#self.Panels * (PanelW + 18))
        local pd = CreatePanel(categoryName, x, self.PanelOffset, self.Screen)
        table.insert(self.Panels, pd)
        return pd
    end

    return window
end

return Library
