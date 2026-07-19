--[[
    ██╗     ██╗   ██╗███╗   ███╗██╗███╗   ██╗ ██████╗ ██████╗     ██╗   ██╗██╗
    ██║     ██║   ██║████╗ ████║██║████╗  ██║██╔═══██╗██╔══██╗    ██║   ██║██║
    ██║     ██║   ██║██╔████╔██║██║██╔██╗ ██║██║   ██║██████╔╝    ██║   ██║██║
    ██║     ██║   ██║██║╚██╔╝██║██║██║╚██╗██║██║   ██║██╔══██╗    ██║   ██║██║
    ███████╗╚██████╔╝██║ ╚═╝ ██║██║██║ ╚████║╚██████╔╝██║  ██║    ╚██████╔╝██║
    ╚══════╝ ╚═════╝ ╚═╝     ╚═╝╚═╝╚═╝  ╚═══╝ ╚═════╝ ╚═╝  ╚═╝     ╚═════╝ ╚═╝
    
    A gorgeous Roblox Executor UI Library — pure Lua, no external assets.
    Features: windows, tabs, sections, buttons, toggles, sliders, dropdowns, color pickers
    All components come with smooth animations, shadows, gradients, and hover effects.
]]--

local Library = {}  -- the main module table
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

-- ── Color Palette & Constants ──────────────────────────────────
local Colors = {
    Background = Color3.fromRGB(20, 20, 25),
    Secondary = Color3.fromRGB(30, 30, 35),
    Accent = Color3.fromRGB(130, 80, 255),      -- vibrant purple
    AccentHover = Color3.fromRGB(150, 105, 255),
    Text = Color3.fromRGB(240, 240, 240),
    SubText = Color3.fromRGB(170, 170, 180),
    Shadow = Color3.fromRGB(0, 0, 0),
    ToggleOn = Color3.fromRGB(100, 200, 100),
    ToggleOff = Color3.fromRGB(80, 80, 90),
    SliderTrack = Color3.fromRGB(50, 50, 55),
    SliderFill = Color3.fromRGB(130, 80, 255),
    Danger = Color3.fromRGB(255, 70, 70)
}

local Fonts = {
    Title = Enum.Font.GothamBold,
    Body = Enum.Font.Gotham,
    Mono = Enum.Font.Code
}

-- ── Utility Functions ──────────────────────────────────────────
local function createTween(instance, properties, duration, easingStyle, easingDirection)
    local tweenInfo = TweenInfo.new(duration or 0.3, easingStyle or Enum.EasingStyle.Quad, easingDirection or Enum.EasingDirection.Out)
    local tween = TweenService:Create(instance, tweenInfo, properties)
    tween:Play()
    return tween
end

local function addShadow(frame, transparency)
    local shadow = Instance.new("ImageLabel")
    shadow.Name = "Shadow"
    shadow.AnchorPoint = Vector2.new(0.5, 0.5)
    shadow.BackgroundTransparency = 1
    shadow.Position = UDim2.new(0.5, 0, 0.5, 2)
    shadow.Size = UDim2.new(1, 12, 1, 12)
    shadow.Image = "rbxassetid://6014261993"  -- pre‑existing Roblox soft shadow asset
    shadow.ImageColor3 = Colors.Shadow
    shadow.ImageTransparency = transparency or 0.6
    shadow.ZIndex = 0
    shadow.Parent = frame
    return shadow
end

local function addGradient(frame, color1, color2, rotation)
    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, color1 or Colors.Accent),
        ColorSequenceKeypoint.new(1, color2 or Color3.fromRGB(200, 100, 255))
    })
    gradient.Rotation = rotation or 45
    gradient.Parent = frame
    return gradient
end

local function applyRoundedCorners(instance, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius or 8)
    corner.Parent = instance
    return corner
end

local function applyStroke(instance, color, thickness, transparency)
    local stroke = Instance.new("UIStroke")
    stroke.Color = color or Colors.Accent
    stroke.Thickness = thickness or 1
    stroke.Transparency = transparency or 0.5
    stroke.Parent = instance
    return stroke
end

-- ── Window & Tab Management ────────────────────────────────────
local ActiveWindow = nil
local ActiveTab = nil

-- Creates the main draggable window with a title bar and tab container
function Library:CreateWindow(config)
    config = config or {}
    local name = config.Name or "Luminor"
    local size = config.Size or UDim2.new(0, 500, 0, 380)

    -- Main ScreenGui (only one needed; if multiple windows, reuse or create new)
    local gui = Instance.new("ScreenGui")
    gui.Name = "LuminorUI"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = game:GetService("CoreGui")  -- works on most executors, otherwise use game.Players.LocalPlayer.PlayerGui

    -- Window frame
    local window = Instance.new("Frame")
    window.Name = name
    window.Size = size
    window.Position = UDim2.new(0.5, -size.X.Offset/2, 0.5, -size.Y.Offset/2)
    window.BackgroundColor3 = Colors.Background
    window.BorderSizePixel = 0
    window.Active = true
    window.Draggable = false  -- we'll implement custom dragging
    window.Parent = gui
    applyRoundedCorners(window, 10)
    addShadow(window, 0.7)
    applyStroke(window, Colors.Accent, 1, 0.7)

    -- Dragging logic
    local dragging = false
    local dragInput, dragStart, startPos

    local titleBar = Instance.new("TextButton")
    titleBar.Name = "TitleBar"
    titleBar.Size = UDim2.new(1, 0, 0, 36)
    titleBar.BackgroundColor3 = Colors.Secondary
    titleBar.BorderSizePixel = 0
    titleBar.Text = ""
    titleBar.AutoButtonColor = false
    titleBar.Parent = window
    applyRoundedCorners(titleBar, 10)
    -- Remove bottom corners so they don't clip
    local titleCorner = titleBar:FindFirstChild("UICorner")
    if titleCorner then titleCorner:Destroy() end
    applyRoundedCorners(titleBar, 10)
    -- Cover only top corners
    local topCover = Instance.new("Frame")
    topCover.Size = UDim2.new(1, 0, 1, 0)
    topCover.BackgroundColor3 = Colors.Secondary
    topCover.BorderSizePixel = 0
    topCover.Parent = titleBar
    applyRoundedCorners(topCover, 10)

    local titleText = Instance.new("TextLabel")
    titleText.Name = "Title"
    titleText.Size = UDim2.new(1, -50, 1, 0)
    titleText.Position = UDim2.new(0, 12, 0, 0)
    titleText.BackgroundTransparency = 1
    titleText.Font = Fonts.Title
        titleText.Text = name
    titleText.TextColor3 = Colors.Text
    titleText.TextSize = 18
    titleText.TextXAlignment = Enum.TextXAlignment.Left
    titleText.Parent = titleBar

    -- Close button
    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "Close"
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -40, 0.5, -15)
    closeBtn.BackgroundColor3 = Colors.Danger
    closeBtn.Text = "✕"
    closeBtn.Font = Fonts.Title
    closeBtn.TextColor3 = Colors.Text
    closeBtn.TextSize = 16
    closeBtn.Parent = titleBar
    applyRoundedCorners(closeBtn, 6)
    closeBtn.MouseButton1Click:Connect(function()
        gui:Destroy()
    end)

    titleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = window.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    titleBar.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement and dragging then
            local delta = input.Position - dragStart
            window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)

    -- Tab container (will hold tab buttons)
    local tabBar = Instance.new("Frame")
    tabBar.Name = "TabBar"
    tabBar.Size = UDim2.new(1, 0, 0, 38)
    tabBar.Position = UDim2.new(0, 0, 0, 36)
    tabBar.BackgroundColor3 = Colors.Secondary
    tabBar.BorderSizePixel = 0
    tabBar.Parent = window
    applyRoundedCorners(tabBar, 10)

    -- Container for tab content
    local contentContainer = Instance.new("Frame")
    contentContainer.Name = "Content"
    contentContainer.Size = UDim2.new(1, -12, 1, -86)
    contentContainer.Position = UDim2.new(0, 6, 0, 80)
    contentContainer.BackgroundTransparency = 1
    contentContainer.BorderSizePixel = 0
    contentContainer.Parent = window

    -- Library internal data for this window
    local windowData = {
        Window = window,
        Gui = gui,
        TabBar = tabBar,
        Content = contentContainer,
        Tabs = {},
        ActiveTabButton = nil,
        ActiveTabContent = nil,
    }

    -- Method to add a tab
    function windowData:CreateTab(tabName)
        local tabButton = Instance.new("TextButton")
        tabButton.Name = tabName
        tabButton.Size = UDim2.new(0, 100, 1, -4)
        tabButton.Position = UDim2.new(0, 8 + (#self.Tabs * 108), 0.5, -15)
        tabButton.BackgroundColor3 = Colors.Background
        tabButton.Text = tabName
        tabButton.Font = Fonts.Body
        tabButton.TextColor3 = Colors.SubText
        tabButton.TextSize = 14
        tabButton.AutoButtonColor = false
        tabButton.Parent = self.TabBar
        applyRoundedCorners(tabButton, 8)
        local tabStroke = applyStroke(tabButton, Colors.Accent, 1, 0.8)
        tabStroke.Enabled = false

        local tabContent = Instance.new("ScrollingFrame")
        tabContent.Name = tabName .. "_Content"
        tabContent.Size = UDim2.new(1, 0, 1, 0)
        tabContent.BackgroundTransparency = 1
        tabContent.BorderSizePixel = 0
        tabContent.ScrollBarThickness = 4
        tabContent.ScrollBarImageColor3 = Colors.Accent
        tabContent.CanvasSize = UDim2.new(0, 0, 0, 0)
        tabContent.Visible = false
        tabContent.Parent = self.Content

        local tabUIListLayout = Instance.new("UIListLayout")
        tabUIListLayout.Padding = UDim.new(0, 8)
        tabUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
        tabUIListLayout.Parent = tabContent

        local tabPadding = Instance.new("UIPadding")
        tabPadding.PaddingTop = UDim.new(0, 4)
        tabPadding.PaddingBottom = UDim.new(0, 4)
        tabPadding.Parent = tabContent

        -- Update canvas size automatically
        tabUIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            tabContent.CanvasSize = UDim2.new(0, 0, 0, tabUIListLayout.AbsoluteContentSize.Y + 8)
        end)

        local tabData = {
            Button = tabButton,
            Content = tabContent,
            Sections = {}
        }

        -- Tab switching logic
        tabButton.MouseButton1Click:Connect(function()
            if self.ActiveTabButton then
                self.ActiveTabButton.BackgroundColor3 = Colors.Background
                self.ActiveTabButton.TextColor3 = Colors.SubText
                if self.ActiveTabButton:FindFirstChild("UIStroke") then
                    self.ActiveTabButton.UIStroke.Enabled = false
                end
                if self.ActiveTabContent then
                    self.ActiveTabContent.Visible = false
                end
            end
            tabButton.BackgroundColor3 = Colors.Accent
            tabButton.TextColor3 = Colors.Text
            if tabButton:FindFirstChild("UIStroke") then
                tabButton.UIStroke.Enabled = true
            end
            tabContent.Visible = true
            self.ActiveTabButton = tabButton
            self.ActiveTabContent = tabContent
        end)

        -- Activate first tab automatically
        if #self.Tabs == 0 then
            tabButton.BackgroundColor3 = Colors.Accent
            tabButton.TextColor3 = Colors.Text
            if tabButton:FindFirstChild("UIStroke") then
                tabButton.UIStroke.Enabled = true
            end
            tabContent.Visible = true
            self.ActiveTabButton = tabButton
            self.ActiveTabContent = tabContent
        end

        table.insert(self.Tabs, tabData)
        return tabData
    end

    -- Make the window the active one (for global references if needed)
    ActiveWindow = windowData
    return windowData
end

-- ── Component Builders ─────────────────────────────────────────
-- These functions take a parent frame (usually a tab content) and create elements.

function Library:CreateSection(parent, sectionName)
    local sectionFrame = Instance.new("Frame")
    sectionFrame.Name = sectionName or "Section"
    sectionFrame.Size = UDim2.new(1, -12, 0, 36)
    sectionFrame.BackgroundColor3 = Colors.Secondary
    sectionFrame.BorderSizePixel = 0
    sectionFrame.Parent = parent
    applyRoundedCorners(sectionFrame, 8)
    addShadow(sectionFrame, 0.5)
    applyStroke(sectionFrame, Colors.Accent, 1, 0.4)

    local sectionLabel = Instance.new("TextLabel")
    sectionLabel.Size = UDim2.new(1, -16, 1, 0)
    sectionLabel.Position = UDim2.new(0, 8, 0, 0)
    sectionLabel.BackgroundTransparency = 1
    sectionLabel.Font = Fonts.Title
    sectionLabel.Text = sectionName
    sectionLabel.TextColor3 = Colors.Text
    sectionLabel.TextSize = 15
    sectionLabel.TextXAlignment = Enum.TextXAlignment.Left
    sectionLabel.Parent = sectionFrame

    -- Create a container for elements under this section
    local elementsContainer = Instance.new("Frame")
    elementsContainer.Name = "Elements"
    elementsContainer.Size = UDim2.new(1, 0, 0, 0)
    elementsContainer.BackgroundTransparency = 1
    elementsContainer.Parent = parent

    local elementList = Instance.new("UIListLayout")
    elementList.Padding = UDim.new(0, 6)
    elementList.SortOrder = Enum.SortOrder.LayoutOrder
    elementList.Parent = elementsContainer

    local elementPadding = Instance.new("UIPadding")
    elementPadding.PaddingLeft = UDim.new(0, 6)
    elementPadding.PaddingRight = UDim.new(0, 6)
    elementPadding.Parent = elementsContainer

    -- Auto-resize the container based on children
    elementList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        elementsContainer.Size = UDim2.new(1, 0, 0, elementList.AbsoluteContentSize.Y + 12)
    end)

    return elementsContainer  -- return this so you can add elements to the section
end

function Library:CreateButton(parent, config)
    config = config or {}
    local name = config.Name or "Button"
    local callback = config.Callback or function() end

    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.new(1, 0, 0, 38)
    button.BackgroundColor3 = Colors.Accent
    button.Text = name
    button.Font = Fonts.Body
    button.TextColor3 = Colors.Text
    button.TextSize = 14
    button.AutoButtonColor = false
    button.Parent = parent
    applyRoundedCorners(button, 8)
    addShadow(button, 0.5)
    addGradient(button, Colors.Accent, Color3.fromRGB(180, 100, 255), 45)

    -- Hover animation
    button.MouseEnter:Connect(function()
        createTween(button, {BackgroundColor3 = Colors.AccentHover}, 0.2)
    end)
    button.MouseLeave:Connect(function()
        createTween(button, {BackgroundColor3 = Colors.Accent}, 0.2)
    end)
    button.MouseButton1Click:Connect(callback)
    return button
end

function Library:CreateToggle(parent, config)
    config = config or {}
    local name = config.Name or "Toggle"
    local default = config.Default or false
    local callback = config.Callback or function(val) end

    local toggleFrame = Instance.new("Frame")
    toggleFrame.Name = name .. "_Toggle"
    toggleFrame.Size = UDim2.new(1, 0, 0, 36)
    toggleFrame.BackgroundColor3 = Colors.Secondary
    toggleFrame.BorderSizePixel = 0
    toggleFrame.Parent = parent
    applyRoundedCorners(toggleFrame, 8)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.7, 0, 1, 0)
    label.Position = UDim2.new(0, 8, 0, 0)
    label.BackgroundTransparency = 1
    label.Font = Fonts.Body
    label.Text = name
    label.TextColor3 = Colors.Text
    label.TextSize = 14
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = toggleFrame

    local toggleButton = Instance.new("Frame")
    toggleButton.Name = "Switch"
    toggleButton.Size = UDim2.new(0, 46, 0, 24)
    toggleButton.Position = UDim2.new(1, -56, 0.5, -12)
    toggleButton.BackgroundColor3 = default and Colors.ToggleOn or Colors.ToggleOff
    toggleButton.BorderSizePixel = 0
    toggleButton.Parent = toggleFrame
    applyRoundedCorners(toggleButton, 12)

    local knob = Instance.new("Frame")
    knob.Name = "Knob"
    knob.Size = UDim2.new(0, 18, 0, 18)
    knob.Position = UDim2.new(0, default and 24 or 4, 0.5, -9)
    knob.BackgroundColor3 = Colors.Text
    knob.BorderSizePixel = 0
    knob.Parent = toggleButton
    applyRoundedCorners(knob, 9)

    local state = default

    local function updateVisual()
        if state then
            createTween(toggleButton, {BackgroundColor3 = Colors.ToggleOn}, 0.2)
            createTween(knob, {Position = UDim2.new(0, 24, 0.5, -9)}, 0.2)
        else
            createTween(toggleButton, {BackgroundColor3 = Colors.ToggleOff}, 0.2)
            createTween(knob, {Position = UDim2.new(0, 4, 0.5, -9)}, 0.2)
        end
    end

    toggleButton.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            state = not state
            updateVisual()
            callback(state)
        end
    end)

    return toggleFrame
end

function Library:CreateSlider(parent, config)
    config = config or {}
    local name = config.Name or "Slider"
    local min = config.Min or 0
    local max = config.Max or 100
    local default = math.clamp(config.Default or 50, min, max)
    local callback = config.Callback or function(val) end

    local sliderFrame = Instance.new("Frame")
    sliderFrame.Name = name .. "_Slider"
    sliderFrame.Size = UDim2.new(1, 0, 0, 60)
    sliderFrame.BackgroundColor3 = Colors.Secondary
    sliderFrame.BorderSizePixel = 0
    sliderFrame.Parent = parent
    applyRoundedCorners(sliderFrame, 8)

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -16, 0, 18)
    label.Position = UDim2.new(0, 8, 0, 4)
    label.BackgroundTransparency = 1
    label.Font = Fonts.Body
    label.Text = name .. ": " .. tostring(default)
    label.TextColor3 = Colors.Text
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = sliderFrame

    local track = Instance.new("Frame")
    track.Name = "Track"
    track.Size = UDim2.new(1, -16, 0, 8)
    track.Position = UDim2.new(0, 8, 0, 28)
    track.BackgroundColor3 = Colors.SliderTrack
    track.BorderSizePixel = 0
    track.Parent = sliderFrame
    applyRoundedCorners(track, 4)

    local fill = Instance.new("Frame")
    fill.Name = "Fill"
    fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = Colors.SliderFill
    fill.BorderSizePixel = 0
    fill.Parent = track
    applyRoundedCorners(fill, 4)

    local knob = Instance.new("Frame")
    knob.Name = "Knob"
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new((default - min) / (max - min), -8, 0.5, -8)
    knob.BackgroundColor3 = Colors.Text
    knob.BorderSizePixel = 0
    knob.Parent = track
    applyRoundedCorners(knob, 8)

    local draggingSlider = false

    local function updateValue(input)
        local mousePos = UserInputService:GetMouseLocation()
        local trackAbsPos = track.AbsolutePosition
        local trackSize = track.AbsoluteSize
        local relativeX = math.clamp(mousePos.X - trackAbsPos.X, 0, trackSize.X)
        local fraction = relativeX / trackSize.X
        local value = math.floor(min + (max - min) * fraction + 0.5)
        value = math.clamp(value, min, max)
        fill.Size = UDim2.new(fraction, 0, 1, 0)
        knob.Position = UDim2.new(fraction, -8, 0.5, -8)
        label.Text = name .. ": " .. tostring(value)
        callback(value)
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            draggingSlider = true
            updateValue(input)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if draggingSlider and input.UserInputType == Enum.UserInputType.MouseMovement then
            updateValue(input)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            draggingSlider = false
        end
    end)

    return sliderFrame
end

function Library:CreateDropdown(parent, config)
    config = config or {}
    local name = config.Name or "Dropdown"
    local options = config.Options or {"Option 1", "Option 2", "Option 3"}
    local default = config.Default or options[1]
    local callback = config.Callback or function(opt) end

    local dropdownFrame = Instance.new("Frame")
    dropdownFrame.Name = name .. "_Dropdown"
    dropdownFrame.Size = UDim2.new(1, 0, 0, 36)
    dropdownFrame.BackgroundColor3 = Colors.Secondary
    dropdownFrame.BorderSizePixel = 0
    dropdownFrame.Parent = parent
    applyRoundedCorners(dropdownFrame, 8)

    local mainButton = Instance.new("TextButton")
    mainButton.Size = UDim2.new(1, 0, 1, 0)
    mainButton.BackgroundColor3 = Colors.Secondary
    mainButton.Text = name .. ": " .. default
    mainButton.Font = Fonts.Body
    mainButton.TextColor3 = Colors.Text
    mainButton.TextSize = 13
    mainButton.AutoButtonColor = false
    mainButton.Parent = dropdownFrame
    applyRoundedCorners(mainButton, 8)

    local optionsFrame = Instance.new("Frame")
    optionsFrame.Name = "Options"
    optionsFrame.Size = UDim2.new(1, 0, 0, #options * 30)
    optionsFrame.Position = UDim2.new(0, 0, 1, 4)
    optionsFrame.BackgroundColor3 = Colors.Secondary
    optionsFrame.BorderSizePixel = 0
    optionsFrame.Visible = false
    optionsFrame.Parent = dropdownFrame
    applyRoundedCorners(optionsFrame, 6)
    applyStroke(optionsFrame, Colors.Accent, 1, 0.5)
    optionsFrame.ZIndex = 10

    local optionList = Instance.new("UIListLayout")
    optionList.Parent = optionsFrame

    for i, opt in ipairs(options) do
        local optButton = Instance.new("TextButton")
        optButton.Name = opt
        optButton.Size = UDim2.new(1, 0, 0, 30)
        optButton.BackgroundColor3 = Colors.Secondary
        optButton.Text = opt
        optButton.Font = Fonts.Body
        optButton.TextColor3 = Colors.Text
        optButton.TextSize = 13
        optButton.AutoButtonColor = false
        optButton.Parent = optionsFrame
        applyRoundedCorners(optButton, 6)

        optButton.MouseButton1Click:Connect(function()
            mainButton.Text = name .. ": " .. opt
            optionsFrame.Visible = false
            callback(opt)
        end)
    end

    mainButton.MouseButton1Click:Connect(function()
        optionsFrame.Visible = not optionsFrame.Visible
    end)

    -- Close when clicking outside
    UserInputService.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            local mousePos = UserInputService:GetMouseLocation()
            local absPos = dropdownFrame.AbsolutePosition
            local absSize = dropdownFrame.AbsoluteSize
            if mousePos.X < absPos.X or mousePos.X > absPos.X + absSize.X or mousePos.Y < absPos.Y or mousePos.Y > absPos.Y + absSize.Y + optionsFrame.AbsoluteSize.Y then
                optionsFrame.Visible = false
            end
        end
    end)

    return dropdownFrame
end

function Library:CreateLabel(parent, config)
    config = config or {}
    local text = config.Text or "Label"
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0, 28)
    label.BackgroundTransparency = 1
    label.Font = Fonts.Body
    label.Text = text
    label.TextColor3 = Colors.SubText
    label.TextSize = 14
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = parent
    return label
end

function Library:CreateTextbox(parent, config)
    config = config or {}
    local placeholder = config.Placeholder or "Enter text..."
    local callback = config.Callback or function(text) end

    local textboxFrame = Instance.new("Frame")
    textboxFrame.Size = UDim2.new(1, 0, 0, 36)
    textboxFrame.BackgroundColor3 = Colors.Secondary
    textboxFrame.BorderSizePixel = 0
    textboxFrame.Parent = parent
    applyRoundedCorners(textboxFrame, 8)

    local textbox = Instance.new("TextBox")
    textbox.Size = UDim2.new(1, -16, 1, -8)
    textbox.Position = UDim2.new(0, 8, 0, 4)
    textbox.BackgroundTransparency = 1
    textbox.Font = Fonts.Body
    textbox.PlaceholderText = placeholder
    textbox.Text = ""
    textbox.TextColor3 = Colors.Text
    textbox.PlaceholderColor3 = Colors.SubText
    textbox.TextSize = 14
    textbox.TextXAlignment = Enum.TextXAlignment.Left
    textbox.Parent = textboxFrame
    applyRoundedCorners(textbox, 6)

    textbox.FocusLost:Connect(function(enterPressed)
        callback(textbox.Text)
    end)

    return textboxFrame
end

function Library:CreateColorPicker(parent, config)
    config = config or {}
    local default = config.Default or Colors.Accent
    local callback = config.Callback or function(color) end

    local pickerFrame = Instance.new("Frame")
    pickerFrame.Size = UDim2.new(1, 0, 0, 36)
    pickerFrame.BackgroundColor3 = Colors.Secondary
    pickerFrame.BorderSizePixel = 0
    pickerFrame.Parent = parent
    applyRoundedCorners(pickerFrame, 8)

    local preview = Instance.new("Frame")
    preview.Size = UDim2.new(0, 28, 0, 28)
    preview.Position = UDim2.new(0, 8, 0.5, -14)
    preview.BackgroundColor3 = default
    preview.BorderSizePixel = 0
    preview.Parent = pickerFrame
    applyRoundedCorners(preview, 6)

    local pickerLabel = Instance.new("TextButton")
    pickerLabel.Size = UDim2.new(1, -44, 1, 0)
    pickerLabel.Position = UDim2.new(0, 44, 0, 0)
    pickerLabel.BackgroundColor3 = Colors.Secondary
    pickerLabel.Text = "Click to pick color"
    pickerLabel.Font = Fonts.Body
    pickerLabel.TextColor3 = Colors.SubText
    pickerLabel.TextSize = 13
    pickerLabel.AutoButtonColor = false
    pickerLabel.Parent = pickerFrame
    applyRoundedCorners(pickerLabel, 8)

    -- Simple RGB sliders popup (in a real executor you might hook into Roblox's ColorPicker, but for compatibility we use a manual approach)
    local popup = nil

    pickerLabel.MouseButton1Click:Connect(function()
        if popup and popup.Parent then
            popup:Destroy()
        end
        popup = Instance.new("Frame")
        popup.Size = UDim2.new(0, 200, 0, 120)
        popup.Position = UDim2.new(0, pickerFrame.AbsolutePosition.X + pickerFrame.AbsoluteSize.X - 200, 0, pickerFrame.AbsolutePosition.Y + pickerFrame.AbsoluteSize.Y + 5)
        popup.BackgroundColor3 = Colors.Secondary
        popup.BorderSizePixel = 0
        popup.Parent = pickerFrame.Parent  -- attach to same parent
        applyRoundedCorners(popup, 8)
        applyStroke(popup, Colors.Accent, 1, 0.5)
        popup.ZIndex = 20

        local r, g, b = default.R * 255, default.G * 255, default.B * 255
        local function updateColor()
            local newColor = Color3.fromRGB(r, g, b)
            preview.BackgroundColor3 = newColor
            callback(newColor)
        end

        -- R slider
        local rSlider = Instance.new("Frame")
        rSlider.Size = UDim2.new(1, -16, 0, 8)
        rSlider.Position = UDim2.new(0, 8, 0, 20)
        rSlider.BackgroundColor3 = Color3.fromRGB(255,0,0)
        rSlider.Parent = popup
        applyRoundedCorners(rSlider, 4)
        -- G slider
        local gSlider = rSlider:Clone()
        gSlider.BackgroundColor3 = Color3.fromRGB(0,255,0)
        gSlider.Position = UDim2.new(0, 8, 0, 50)
        gSlider.Parent = popup
        -- B slider
        local bSlider = rSlider:Clone()
        bSlider.BackgroundColor3 = Color3.fromRGB(0,0,255)
        bSlider.Position = UDim2.new(0, 8, 0, 80)
        bSlider.Parent = popup

        -- Very basic interaction: clicking on slider sets value based on X position (simplified)
        -- (In a full library you'd implement dragging, but for demonstration we show the concept)
        local function hookSlider(slider, channel)
            slider.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 then
                    local mousePos = UserInputService:GetMouseLocation()
                    local absX = slider.AbsolutePosition.X
                    local width = slider.AbsoluteSize.X
                    local fraction = math.clamp((mousePos.X - absX) / width, 0, 1)
                    if channel == "r" then r = math.floor(fraction * 255) elseif channel == "g" then g = math.floor(fraction * 255) else b = math.floor(fraction * 255) end
                    updateColor()
                end
            end)
        end
        hookSlider(rSlider, "r")
        hookSlider(gSlider, "g")
        hookSlider(bSlider, "b")
    end)

    return pickerFrame
end

-- ── Return the Library ─────────────────────────────────────────
return Library