
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local UI_NAME = "NexusHubV4_UI"
local CONFIG_DIR = "NexusHubV4"
local CONFIG_PATH = CONFIG_DIR .. "/config.json"

local function getUiParent()
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and hui then
            return hui
        end
    end
    local ok = pcall(function()
        return CoreGui.Name
    end)
    if ok then
        return CoreGui
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local uiParent = getUiParent()
local existing = uiParent:FindFirstChild(UI_NAME)
if existing then
    existing:Destroy()
end

local connections = {}
local activeFeatures = {}
local unloadCallbacks = {}
local function track(conn)
    table.insert(connections, conn)
    return conn
end

local Theme = {
    Bg = Color3.fromRGB(11, 14, 20),
    Topbar = Color3.fromRGB(15, 19, 27),
    Sidebar = Color3.fromRGB(13, 17, 24),
    Card = Color3.fromRGB(20, 26, 36),
    SubCard = Color3.fromRGB(16, 21, 30),
    Border = Color3.fromRGB(36, 52, 72),
    Accent = Color3.fromRGB(14, 165, 233),
    AccentGlow = Color3.fromRGB(56, 232, 255),
    AccentHover = Color3.fromRGB(56, 189, 248),
    Text = Color3.fromRGB(240, 244, 250),
    TextMuted = Color3.fromRGB(142, 158, 180),
    Danger = Color3.fromRGB(239, 68, 68),
}

local MIN_SIZE = Vector2.new(360, 240)
local MAX_SIZE = Vector2.new(900, 650)
local DEFAULT_SIZE = Vector2.new(540, 360)

local canReadFS = type(isfile) == "function" and type(readfile) == "function"
local canWriteFS = type(writefile) == "function"

local Config = {
    mainSize = { DEFAULT_SIZE.X, DEFAULT_SIZE.Y },
    mainPos = nil,
    floatPos = nil,
    activeTab = "aimbot",
    toggles = {},
    expanded = {},
    sliders = {},
    dropdowns = {},
}

local function loadConfig()
    local raw = nil
    if canReadFS then
        local ok, exists = pcall(isfile, CONFIG_PATH)
        if ok and exists then
            local okRead, content = pcall(readfile, CONFIG_PATH)
            if okRead and type(content) == "string" and #content > 0 then
                raw = content
            end
        end
    end
    if not raw and type(getgenv) == "function" then
        local saved = getgenv().NexusHubV4_SavedConfig
        if type(saved) == "table" then
            return saved
        end
    end
    if raw then
        local okDec, decoded = pcall(function()
            return HttpService:JSONDecode(raw)
        end)
        if okDec and type(decoded) == "table" then
            return decoded
        end
    end
    return nil
end

local savedData = loadConfig()
if savedData then
    if type(savedData.mainSize) == "table" and #savedData.mainSize == 2 then
        Config.mainSize = {
            math.clamp(tonumber(savedData.mainSize[1]) or DEFAULT_SIZE.X, MIN_SIZE.X, MAX_SIZE.X),
            math.clamp(tonumber(savedData.mainSize[2]) or DEFAULT_SIZE.Y, MIN_SIZE.Y, MAX_SIZE.Y),
        }
    end
    if type(savedData.mainPos) == "table" and #savedData.mainPos == 4 then
        Config.mainPos = savedData.mainPos
    end
    if type(savedData.floatPos) == "table" and #savedData.floatPos == 4 then
        Config.floatPos = savedData.floatPos
    end
    if type(savedData.activeTab) == "string" then
        Config.activeTab = savedData.activeTab
    end
    if type(savedData.toggles) == "table" then
        Config.toggles = savedData.toggles
    end
    if type(savedData.expanded) == "table" then
        Config.expanded = savedData.expanded
    end
    if type(savedData.sliders) == "table" then
        Config.sliders = savedData.sliders
    end
    if type(savedData.dropdowns) == "table" then
        Config.dropdowns = savedData.dropdowns
    end
end

local function saveConfig()
    if type(getgenv) == "function" then
        getgenv().NexusHubV4_SavedConfig = Config
    end
    if canWriteFS then
        pcall(function()
            if type(isfolder) == "function" and type(makefolder) == "function" then
                if not isfolder(CONFIG_DIR) then
                    makefolder(CONFIG_DIR)
                end
            end
            writefile(CONFIG_PATH, HttpService:JSONEncode(Config))
        end)
    end
end

local function udimToTable(u)
    return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset }
end

local function tableToUdim(t, fallback)
    if type(t) == "table" and #t == 4 then
        return UDim2.new(
            tonumber(t[1]) or 0,
            tonumber(t[2]) or 0,
            tonumber(t[3]) or 0,
            tonumber(t[4]) or 0
        )
    end
    return fallback
end

local function getViewport()
    return workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
end

local function isPointerBegin(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
end

local function isPointerMove(input)
    return input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = UI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = uiParent

local FloatBtn = Instance.new("ImageButton")
FloatBtn.Name = "FloatingToggle"
FloatBtn.Size = UDim2.fromOffset(54, 54)
FloatBtn.Position = tableToUdim(Config.floatPos, UDim2.new(0, 20, 0.5, -27))
FloatBtn.BackgroundColor3 = Theme.Topbar
FloatBtn.Image = "rbxthumb://type=Asset&id=74933954734258&w=150&h=150"
FloatBtn.ImageTransparency = 0
FloatBtn.ScaleType = Enum.ScaleType.Crop
FloatBtn.AutoButtonColor = false
FloatBtn.ZIndex = 50
FloatBtn.Parent = ScreenGui

local FloatCorner = Instance.new("UICorner")
FloatCorner.CornerRadius = UDim.new(1, 0)
FloatCorner.Parent = FloatBtn

local FloatStroke = Instance.new("UIStroke")
FloatStroke.Color = Theme.AccentGlow
FloatStroke.Thickness = 2
FloatStroke.Parent = FloatBtn

local initW, initH = Config.mainSize[1], Config.mainSize[2]
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.fromOffset(initW, initH)
MainFrame.Position = tableToUdim(Config.mainPos, UDim2.new(0.5, -initW / 2, 0.5, -initH / 2))
MainFrame.BackgroundColor3 = Theme.Bg
MainFrame.ClipsDescendants = true
MainFrame.ZIndex = 10
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Theme.Border
MainStroke.Thickness = 1.5
MainStroke.Parent = MainFrame

local Topbar = Instance.new("Frame")
Topbar.Name = "Topbar"
Topbar.Size = UDim2.new(1, 0, 0, 42)
Topbar.BackgroundColor3 = Theme.Topbar
Topbar.BorderSizePixel = 0
Topbar.ZIndex = 12
Topbar.Parent = MainFrame

local TopbarCorner = Instance.new("UICorner")
TopbarCorner.CornerRadius = UDim.new(0, 10)
TopbarCorner.Parent = Topbar

local TopbarBottomFix = Instance.new("Frame")
TopbarBottomFix.Size = UDim2.new(1, 0, 0, 10)
TopbarBottomFix.Position = UDim2.new(0, 0, 1, -10)
TopbarBottomFix.BackgroundColor3 = Theme.Topbar
TopbarBottomFix.BorderSizePixel = 0
TopbarBottomFix.ZIndex = 11
TopbarBottomFix.Parent = Topbar

local TopbarDivider = Instance.new("Frame")
TopbarDivider.Size = UDim2.new(1, 0, 0, 1)
TopbarDivider.Position = UDim2.new(0, 0, 1, -1)
TopbarDivider.BackgroundColor3 = Theme.Border
TopbarDivider.BorderSizePixel = 0
TopbarDivider.ZIndex = 13
TopbarDivider.Parent = Topbar

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Name = "Title"
TitleLabel.Size = UDim2.new(1, -110, 1, 0)
TitleLabel.Position = UDim2.fromOffset(14, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "NEXUS HUB V4"
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 15
TitleLabel.TextColor3 = Theme.Text
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.ZIndex = 13
TitleLabel.Parent = Topbar

local TitleAccent = Instance.new("UIStroke")
TitleAccent.Color = Theme.AccentGlow
TitleAccent.Thickness = 0.5
TitleAccent.Transparency = 0.65
TitleAccent.Parent = TitleLabel

local ControlsHolder = Instance.new("Frame")
ControlsHolder.Size = UDim2.new(0, 84, 1, 0)
ControlsHolder.Position = UDim2.new(1, -88, 0, 0)
ControlsHolder.BackgroundTransparency = 1
ControlsHolder.ZIndex = 13
ControlsHolder.Parent = Topbar

local function createHeaderBtn(name, text, posX, hoverColor)
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.Size = UDim2.fromOffset(32, 26)
    btn.Position = UDim2.new(0, posX, 0.5, -13)
    btn.BackgroundColor3 = Theme.Card
    btn.Text = text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 15
    btn.TextColor3 = Theme.Text
    btn.AutoButtonColor = false
    btn.ZIndex = 14
    btn.Parent = ControlsHolder

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = btn

    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundColor3 = hoverColor }):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundColor3 = Theme.Card }):Play()
    end)
    return btn
end

local MinimizeBtn = createHeaderBtn("MinimizeBtn", "", 6, Theme.Accent)
local MinBar = Instance.new("Frame")
MinBar.Size = UDim2.fromOffset(12, 2)
MinBar.AnchorPoint = Vector2.new(0.5, 0.5)
MinBar.Position = UDim2.fromScale(0.5, 0.5)
MinBar.BackgroundColor3 = Theme.Text
MinBar.BorderSizePixel = 0
MinBar.ZIndex = 15
MinBar.Parent = MinimizeBtn

local MinBarCorner = Instance.new("UICorner")
MinBarCorner.CornerRadius = UDim.new(1, 0)
MinBarCorner.Parent = MinBar

local CloseBtn = createHeaderBtn("CloseBtn", "X", 44, Theme.Danger)

local Body = Instance.new("Frame")
Body.Name = "Body"
Body.Size = UDim2.new(1, 0, 1, -42)
Body.Position = UDim2.fromOffset(0, 42)
Body.BackgroundTransparency = 1
Body.ZIndex = 11
Body.Parent = MainFrame

local Sidebar = Instance.new("Frame")
Sidebar.Name = "Sidebar"
Sidebar.Size = UDim2.new(0, 138, 1, 0)
Sidebar.BackgroundColor3 = Theme.Sidebar
Sidebar.BorderSizePixel = 0
Sidebar.ZIndex = 12
Sidebar.Parent = Body

local SidebarDivider = Instance.new("Frame")
SidebarDivider.Size = UDim2.new(0, 1, 1, 0)
SidebarDivider.Position = UDim2.new(1, -1, 0, 0)
SidebarDivider.BackgroundColor3 = Theme.Border
SidebarDivider.BorderSizePixel = 0
SidebarDivider.ZIndex = 13
SidebarDivider.Parent = Sidebar

local TabList = Instance.new("ScrollingFrame")
TabList.Name = "TabList"
TabList.Size = UDim2.new(1, -12, 1, -16)
TabList.Position = UDim2.fromOffset(6, 8)
TabList.BackgroundTransparency = 1
TabList.ScrollBarThickness = 2
TabList.ScrollBarImageColor3 = Theme.Accent
TabList.CanvasSize = UDim2.new(0, 0, 0, 0)
TabList.AutomaticCanvasSize = Enum.AutomaticSize.Y
TabList.ZIndex = 13
TabList.Parent = Sidebar

local TabListLayout = Instance.new("UIListLayout")
TabListLayout.SortOrder = Enum.SortOrder.LayoutOrder
TabListLayout.Padding = UDim.new(0, 6)
TabListLayout.Parent = TabList

local ContentArea = Instance.new("Frame")
ContentArea.Name = "ContentArea"
ContentArea.Size = UDim2.new(1, -138, 1, 0)
ContentArea.Position = UDim2.fromOffset(138, 0)
ContentArea.BackgroundTransparency = 1
ContentArea.ZIndex = 12
ContentArea.Parent = Body

local ResizeHandle = Instance.new("TextButton")
ResizeHandle.Name = "ResizeHandle"
ResizeHandle.Size = UDim2.fromOffset(24, 24)
ResizeHandle.Position = UDim2.new(1, -26, 1, -26)
ResizeHandle.BackgroundTransparency = 1
ResizeHandle.Text = ""
ResizeHandle.AutoButtonColor = false
ResizeHandle.ZIndex = 30
ResizeHandle.Parent = MainFrame

local gripBars = {}
local gripSpecs = {
    { len = 14, pos = UDim2.fromOffset(10, 10) },
    { len = 9,  pos = UDim2.fromOffset(14, 14) },
    { len = 4,  pos = UDim2.fromOffset(18, 18) },
}

for _, spec in ipairs(gripSpecs) do
    local bar = Instance.new("Frame")
    bar.Size = UDim2.fromOffset(spec.len, 2)
    bar.AnchorPoint = Vector2.new(0.5, 0.5)
    bar.Position = spec.pos
    bar.Rotation = -45
    bar.BackgroundColor3 = Theme.TextMuted
    bar.BorderSizePixel = 0
    bar.ZIndex = 31
    bar.Parent = ResizeHandle

    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(1, 0)
    bc.Parent = bar

    table.insert(gripBars, bar)
end

local function setGripColor(color)
    for _, bar in ipairs(gripBars) do
        TweenService:Create(bar, TweenInfo.new(0.15), { BackgroundColor3 = color }):Play()
    end
end

ResizeHandle.MouseEnter:Connect(function()
    setGripColor(Theme.AccentGlow)
end)
ResizeHandle.MouseLeave:Connect(function()
    setGripColor(Theme.TextMuted)
end)

local function attachControls(parentFrame, keyPrefix)
    local Controls = {}

    function Controls:AddSection(title)
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 0, 20)
        lbl.BackgroundTransparency = 1
        lbl.Text = string.upper(title)
        lbl.Font = Enum.Font.GothamBold
        lbl.TextSize = 11
        lbl.TextColor3 = Theme.TextMuted
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.ZIndex = 14
        lbl.Parent = parentFrame
        return lbl
    end

    function Controls:AddToggle(text, default, callback)
        local toggleKey = keyPrefix .. "::" .. text
        local savedVal = Config.toggles[toggleKey]
        local state = if type(savedVal) == "boolean" then savedVal else (default == true)

        local row = Instance.new("TextButton")
        row.Size = UDim2.new(1, 0, 0, 36)
        row.BackgroundColor3 = Theme.Card
        row.Text = ""
        row.AutoButtonColor = false
        row.ZIndex = 14
        row.Parent = parentFrame

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 7)
        c.Parent = row

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -60, 1, 0)
        lbl.Position = UDim2.fromOffset(12, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = text
        lbl.Font = Enum.Font.GothamMedium
        lbl.TextSize = 13
        lbl.TextColor3 = Theme.Text
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.ZIndex = 15
        lbl.Parent = row

        local pill = Instance.new("Frame")
        pill.Size = UDim2.fromOffset(38, 20)
        pill.Position = UDim2.new(1, -48, 0.5, -10)
        pill.BackgroundColor3 = state and Theme.Accent or Theme.Border
        pill.ZIndex = 15
        pill.Parent = row

        local pc = Instance.new("UICorner")
        pc.CornerRadius = UDim.new(1, 0)
        pc.Parent = pill

        local knob = Instance.new("Frame")
        knob.Size = UDim2.fromOffset(14, 14)
        knob.Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
        knob.BackgroundColor3 = Theme.Text
        knob.ZIndex = 16
        knob.Parent = pill

        local kc = Instance.new("UICorner")
        kc.CornerRadius = UDim.new(1, 0)
        kc.Parent = knob

        local function setState(newState, skipSave)
            state = newState
            Config.toggles[toggleKey] = state
            TweenService:Create(pill, TweenInfo.new(0.15), {
                BackgroundColor3 = state and Theme.Accent or Theme.Border,
            }):Play()
            TweenService:Create(knob, TweenInfo.new(0.15), {
                Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
            }):Play()
            if not skipSave then
                saveConfig()
            end
            if callback then
                task.spawn(callback, state)
            end
        end

        if state and callback then
            task.spawn(callback, state)
        end

        row.Activated:Connect(function()
            setState(not state, false)
        end)

        table.insert(activeFeatures, function()
            if state then
                state = false
                if callback then
                    pcall(callback, false)
                end
            end
        end)

        return { Set = function(v) setState(v, false) end, Get = function() return state end }
    end

    function Controls:AddSlider(text, minVal, maxVal, defaultVal, callback)
        local sliderKey = keyPrefix .. "::slider::" .. text
        local savedVal = tonumber(Config.sliders[sliderKey])
        local value = math.clamp(savedVal or defaultVal or minVal, minVal, maxVal)

        local box = Instance.new("Frame")
        box.Size = UDim2.new(1, 0, 0, 48)
        box.BackgroundColor3 = Theme.Card
        box.ZIndex = 14
        box.Parent = parentFrame

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 7)
        c.Parent = box

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -70, 0, 22)
        lbl.Position = UDim2.fromOffset(12, 4)
        lbl.BackgroundTransparency = 1
        lbl.Text = text
        lbl.Font = Enum.Font.GothamMedium
        lbl.TextSize = 12
        lbl.TextColor3 = Theme.Text
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.ZIndex = 15
        lbl.Parent = box

        local valLbl = Instance.new("TextLabel")
        valLbl.Size = UDim2.new(0, 52, 0, 22)
        valLbl.Position = UDim2.new(1, -62, 0, 4)
        valLbl.BackgroundTransparency = 1
        valLbl.Text = tostring(math.floor(value + 0.5))
        valLbl.Font = Enum.Font.GothamBold
        valLbl.TextSize = 12
        valLbl.TextColor3 = Theme.AccentGlow
        valLbl.TextXAlignment = Enum.TextXAlignment.Right
        valLbl.ZIndex = 15
        valLbl.Parent = box

        local trackBar = Instance.new("TextButton")
        trackBar.Size = UDim2.new(1, -24, 0, 8)
        trackBar.Position = UDim2.fromOffset(12, 31)
        trackBar.BackgroundColor3 = Theme.Border
        trackBar.Text = ""
        trackBar.AutoButtonColor = false
        trackBar.ZIndex = 15
        trackBar.Parent = box

        local tc = Instance.new("UICorner")
        tc.CornerRadius = UDim.new(1, 0)
        tc.Parent = trackBar

        local pct = (maxVal > minVal) and ((value - minVal) / (maxVal - minVal)) or 0
        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(pct, 0, 1, 0)
        fill.BackgroundColor3 = Theme.Accent
        fill.BorderSizePixel = 0
        fill.ZIndex = 16
        fill.Parent = trackBar

        local fc = Instance.new("UICorner")
        fc.CornerRadius = UDim.new(1, 0)
        fc.Parent = fill

        local function setValue(newVal, skipSave)
            value = math.clamp(math.floor(newVal + 0.5), minVal, maxVal)
            Config.sliders[sliderKey] = value
            local p = (maxVal > minVal) and ((value - minVal) / (maxVal - minVal)) or 0
            fill.Size = UDim2.new(p, 0, 1, 0)
            valLbl.Text = tostring(value)
            if not skipSave then
                saveConfig()
            end
            if callback then
                task.spawn(callback, value)
            end
        end

        if callback then
            task.spawn(callback, value)
        end

        local sliding = false
        local slideInput = nil

        local function updateFromX(posX)
            local absX = trackBar.AbsolutePosition.X
            local absW = math.max(trackBar.AbsoluteSize.X, 1)
            local rel = math.clamp((posX - absX) / absW, 0, 1)
            setValue(minVal + (maxVal - minVal) * rel, true)
        end

        trackBar.InputBegan:Connect(function(input)
            if isPointerBegin(input) then
                sliding = true
                slideInput = input
                updateFromX(input.Position.X)
            end
        end)

        track(UserInputService.InputChanged:Connect(function(input)
            if sliding and isPointerMove(input) then
                if slideInput.UserInputType == Enum.UserInputType.Touch and input ~= slideInput then
                    return
                end
                updateFromX(input.Position.X)
            end
        end))

        track(UserInputService.InputEnded:Connect(function(input)
            if sliding and (input == slideInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
                sliding = false
                slideInput = nil
                saveConfig()
            end
        end))

        return { Set = function(v) setValue(v, false) end, Get = function() return value end }
    end

    function Controls:AddButton(text, callback)
        local btnItem = Instance.new("TextButton")
        btnItem.Size = UDim2.new(1, 0, 0, 36)
        btnItem.BackgroundColor3 = Theme.Card
        btnItem.Text = text
        btnItem.Font = Enum.Font.GothamMedium
        btnItem.TextSize = 13
        btnItem.TextColor3 = Theme.Text
        btnItem.AutoButtonColor = false
        btnItem.ZIndex = 14
        btnItem.Parent = parentFrame

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 7)
        c.Parent = btnItem

        local s = Instance.new("UIStroke")
        s.Color = Theme.Border
        s.Thickness = 1
        s.Parent = btnItem

        btnItem.Activated:Connect(function()
            TweenService:Create(btnItem, TweenInfo.new(0.08), { BackgroundColor3 = Theme.Accent }):Play()
            task.delay(0.12, function()
                if btnItem.Parent then
                    TweenService:Create(btnItem, TweenInfo.new(0.15), { BackgroundColor3 = Theme.Card }):Play()
                end
            end)
            if callback then
                task.spawn(callback)
            end
        end)

        return btnItem
    end

    function Controls:AddDropdown(text, options, defaultVal, callback)
        local dropKey = keyPrefix .. "::drop::" .. text
        local list = (type(options) == "table" and #options > 0) and options or { "None" }
        local savedChoice = Config.dropdowns[dropKey]
        local selected = list[1]

        for _, opt in ipairs(list) do
            if opt == savedChoice then
                selected = opt
                break
            elseif savedChoice == nil and opt == defaultVal then
                selected = opt
            end
        end

        local isDropOpen = false

        local wrapper = Instance.new("Frame")
        wrapper.Name = text .. "_Dropdown"
        wrapper.Size = UDim2.new(1, 0, 0, 0)
        wrapper.AutomaticSize = Enum.AutomaticSize.Y
        wrapper.BackgroundColor3 = Theme.SubCard
        wrapper.ClipsDescendants = true
        wrapper.ZIndex = 14
        wrapper.Parent = parentFrame

        local wc = Instance.new("UICorner")
        wc.CornerRadius = UDim.new(0, 7)
        wc.Parent = wrapper

        local ws = Instance.new("UIStroke")
        ws.Color = Theme.Border
        ws.Thickness = 1
        ws.Parent = wrapper

        local wLayout = Instance.new("UIListLayout")
        wLayout.SortOrder = Enum.SortOrder.LayoutOrder
        wLayout.Padding = UDim.new(0, 0)
        wLayout.Parent = wrapper

        local headerBtn = Instance.new("TextButton")
        headerBtn.Size = UDim2.new(1, 0, 0, 38)
        headerBtn.BackgroundColor3 = Theme.Card
        headerBtn.Text = ""
        headerBtn.AutoButtonColor = false
        headerBtn.LayoutOrder = 1
        headerBtn.ZIndex = 15
        headerBtn.Parent = wrapper

        local hc = Instance.new("UICorner")
        hc.CornerRadius = UDim.new(0, 7)
        hc.Parent = headerBtn

        local titleLbl = Instance.new("TextLabel")
        titleLbl.Size = UDim2.new(0.55, -12, 1, 0)
        titleLbl.Position = UDim2.fromOffset(12, 0)
        titleLbl.BackgroundTransparency = 1
        titleLbl.Text = text
        titleLbl.Font = Enum.Font.GothamMedium
        titleLbl.TextSize = 13
        titleLbl.TextColor3 = Theme.Text
        titleLbl.TextXAlignment = Enum.TextXAlignment.Left
        titleLbl.ZIndex = 16
        titleLbl.Parent = headerBtn

        local selectedLbl = Instance.new("TextLabel")
        selectedLbl.Size = UDim2.new(0.45, -34, 1, 0)
        selectedLbl.Position = UDim2.new(0.55, 0, 0, 0)
        selectedLbl.BackgroundTransparency = 1
        selectedLbl.Text = tostring(selected)
        selectedLbl.Font = Enum.Font.GothamSemibold
        selectedLbl.TextSize = 12
        selectedLbl.TextColor3 = Theme.AccentGlow
        selectedLbl.TextXAlignment = Enum.TextXAlignment.Right
        selectedLbl.TextTruncate = Enum.TextTruncate.AtEnd
        selectedLbl.ZIndex = 16
        selectedLbl.Parent = headerBtn

        local chevron = Instance.new("TextLabel")
        chevron.Size = UDim2.fromOffset(20, 20)
        chevron.Position = UDim2.new(1, -28, 0.5, -10)
        chevron.BackgroundTransparency = 1
        chevron.Text = "v"
        chevron.Font = Enum.Font.GothamBold
        chevron.TextSize = 12
        chevron.TextColor3 = Theme.TextMuted
        chevron.ZIndex = 16
        chevron.Parent = headerBtn

        local optClip = Instance.new("Frame")
        optClip.Size = UDim2.new(1, 0, 0, 0)
        optClip.BackgroundTransparency = 1
        optClip.ClipsDescendants = true
        optClip.LayoutOrder = 2
        optClip.ZIndex = 14
        optClip.Parent = wrapper

        local optInner = Instance.new("Frame")
        optInner.Size = UDim2.new(1, -12, 0, 0)
        optInner.Position = UDim2.fromOffset(6, 6)
        optInner.AutomaticSize = Enum.AutomaticSize.Y
        optInner.BackgroundTransparency = 1
        optInner.ZIndex = 14
        optInner.Parent = optClip

        local optLayout = Instance.new("UIListLayout")
        optLayout.SortOrder = Enum.SortOrder.LayoutOrder
        optLayout.Padding = UDim.new(0, 4)
        optLayout.Parent = optInner

        local optionBtns = {}

        local function setDropOpen(openState)
            isDropOpen = openState
            local targetH = isDropOpen and (optLayout.AbsoluteContentSize.Y + 12) or 0
            TweenService:Create(chevron, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Rotation = isDropOpen and 180 or 0,
                TextColor3 = isDropOpen and Theme.AccentGlow or Theme.TextMuted,
            }):Play()
            TweenService:Create(optClip, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Size = UDim2.new(1, 0, 0, targetH),
            }):Play()
        end

        local function setSelected(optValue, skipSave)
            selected = optValue
            Config.dropdowns[dropKey] = selected
            selectedLbl.Text = tostring(selected)
            for val, b in pairs(optionBtns) do
                local active = (val == selected)
                TweenService:Create(b, TweenInfo.new(0.12), {
                    BackgroundColor3 = active and Theme.Accent or Theme.Card,
                    TextColor3 = active and Theme.Text or Theme.TextMuted,
                }):Play()
            end
            if not skipSave then
                saveConfig()
            end
            if callback then
                task.spawn(callback, selected)
            end
        end

        for _, opt in ipairs(list) do
            local optBtn = Instance.new("TextButton")
            optBtn.Size = UDim2.new(1, 0, 0, 28)
            optBtn.BackgroundColor3 = (opt == selected) and Theme.Accent or Theme.Card
            optBtn.Text = tostring(opt)
            optBtn.Font = Enum.Font.GothamMedium
            optBtn.TextSize = 12
            optBtn.TextColor3 = (opt == selected) and Theme.Text or Theme.TextMuted
            optBtn.AutoButtonColor = false
            optBtn.ZIndex = 15
            optBtn.Parent = optInner

            local oc = Instance.new("UICorner")
            oc.CornerRadius = UDim.new(0, 6)
            oc.Parent = optBtn

            optionBtns[opt] = optBtn

            optBtn.Activated:Connect(function()
                setSelected(opt, false)
                setDropOpen(false)
            end)
        end

        if callback then
            task.spawn(callback, selected)
        end

        headerBtn.Activated:Connect(function()
            setDropOpen(not isDropOpen)
        end)

        return {
            Set = function(v) setSelected(v, false) end,
            Get = function() return selected end,
        }
    end

    function Controls:AddCollapsibleToggle(text, defaultEnabled, defaultExpanded, callback)
        local toggleKey = keyPrefix .. "::" .. text
        local expandKey = keyPrefix .. "::expand::" .. text
        local savedToggle = Config.toggles[toggleKey]
        local savedExpand = Config.expanded[expandKey]

        local enabled = if type(savedToggle) == "boolean" then savedToggle else (defaultEnabled == true)
        local expanded = if type(savedExpand) == "boolean" then savedExpand else (defaultExpanded ~= false)

        local wrapper = Instance.new("Frame")
        wrapper.Name = text .. "_Collapsible"
        wrapper.Size = UDim2.new(1, 0, 0, 0)
        wrapper.AutomaticSize = Enum.AutomaticSize.Y
        wrapper.BackgroundColor3 = Theme.SubCard
        wrapper.ClipsDescendants = true
        wrapper.ZIndex = 14
        wrapper.Parent = parentFrame

        local wc = Instance.new("UICorner")
        wc.CornerRadius = UDim.new(0, 8)
        wc.Parent = wrapper

        local ws = Instance.new("UIStroke")
        ws.Color = Theme.Border
        ws.Thickness = 1
        ws.Parent = wrapper

        local wrapperLayout = Instance.new("UIListLayout")
        wrapperLayout.SortOrder = Enum.SortOrder.LayoutOrder
        wrapperLayout.Padding = UDim.new(0, 0)
        wrapperLayout.Parent = wrapper

        local header = Instance.new("Frame")
        header.Name = "Header"
        header.Size = UDim2.new(1, 0, 0, 40)
        header.BackgroundColor3 = Theme.Card
        header.BorderSizePixel = 0
        header.LayoutOrder = 1
        header.ZIndex = 15
        header.Parent = wrapper

        local hc = Instance.new("UICorner")
        hc.CornerRadius = UDim.new(0, 8)
        hc.Parent = header

        local titleBtn = Instance.new("TextButton")
        titleBtn.Size = UDim2.new(1, -86, 1, 0)
        titleBtn.Position = UDim2.fromOffset(12, 0)
        titleBtn.BackgroundTransparency = 1
        titleBtn.Text = text
        titleBtn.Font = Enum.Font.GothamSemibold
        titleBtn.TextSize = 13
        titleBtn.TextColor3 = Theme.Text
        titleBtn.TextXAlignment = Enum.TextXAlignment.Left
        titleBtn.ZIndex = 16
        titleBtn.Parent = header

        local toggleBtn = Instance.new("TextButton")
        toggleBtn.Size = UDim2.fromOffset(38, 20)
        toggleBtn.Position = UDim2.new(1, -76, 0.5, -10)
        toggleBtn.BackgroundColor3 = enabled and Theme.Accent or Theme.Border
        toggleBtn.Text = ""
        toggleBtn.AutoButtonColor = false
        toggleBtn.ZIndex = 16
        toggleBtn.Parent = header

        local pc = Instance.new("UICorner")
        pc.CornerRadius = UDim.new(1, 0)
        pc.Parent = toggleBtn

        local knob = Instance.new("Frame")
        knob.Size = UDim2.fromOffset(14, 14)
        knob.Position = enabled and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
        knob.BackgroundColor3 = Theme.Text
        knob.ZIndex = 17
        knob.Parent = toggleBtn

        local kc = Instance.new("UICorner")
        kc.CornerRadius = UDim.new(1, 0)
        kc.Parent = knob

        local arrowBtn = Instance.new("TextButton")
        arrowBtn.Name = "ExpandArrow"
        arrowBtn.Size = UDim2.fromOffset(28, 28)
        arrowBtn.Position = UDim2.new(1, -34, 0.5, -14)
        arrowBtn.BackgroundColor3 = Theme.SubCard
        arrowBtn.Text = "v"
        arrowBtn.Font = Enum.Font.GothamBold
        arrowBtn.TextSize = 13
        arrowBtn.TextColor3 = expanded and Theme.AccentGlow or Theme.TextMuted
        arrowBtn.Rotation = expanded and 180 or 0
        arrowBtn.AutoButtonColor = false
        arrowBtn.ZIndex = 16
        arrowBtn.Parent = header

        local ac = Instance.new("UICorner")
        ac.CornerRadius = UDim.new(0, 6)
        ac.Parent = arrowBtn

        local bodyClip = Instance.new("Frame")
        bodyClip.Name = "BodyClip"
        bodyClip.Size = UDim2.new(1, 0, 0, 0)
        bodyClip.BackgroundTransparency = 1
        bodyClip.ClipsDescendants = true
        bodyClip.LayoutOrder = 2
        bodyClip.ZIndex = 14
        bodyClip.Parent = wrapper

        local inner = Instance.new("Frame")
        inner.Name = "Inner"
        inner.Size = UDim2.new(1, -16, 0, 0)
        inner.Position = UDim2.fromOffset(8, 8)
        inner.AutomaticSize = Enum.AutomaticSize.Y
        inner.BackgroundTransparency = 1
        inner.ZIndex = 14
        inner.Parent = bodyClip

        local innerLayout = Instance.new("UIListLayout")
        innerLayout.SortOrder = Enum.SortOrder.LayoutOrder
        innerLayout.Padding = UDim.new(0, 6)
        innerLayout.Parent = inner

        local function refreshHeight(animate)
            local targetH = expanded and (innerLayout.AbsoluteContentSize.Y + 16) or 0
            if animate then
                TweenService:Create(bodyClip, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Size = UDim2.new(1, 0, 0, targetH),
                }):Play()
            else
                bodyClip.Size = UDim2.new(1, 0, 0, targetH)
            end
        end

        innerLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            if expanded then
                bodyClip.Size = UDim2.new(1, 0, 0, innerLayout.AbsoluteContentSize.Y + 16)
            end
        end)

        local function setExpanded(newExp, skipSave)
            expanded = newExp
            Config.expanded[expandKey] = expanded
            TweenService:Create(arrowBtn, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Rotation = expanded and 180 or 0,
                TextColor3 = expanded and Theme.AccentGlow or Theme.TextMuted,
            }):Play()
            refreshHeight(true)
            if not skipSave then
                saveConfig()
            end
        end

        local function setEnabled(newState, skipSave)
            enabled = newState
            Config.toggles[toggleKey] = enabled
            TweenService:Create(toggleBtn, TweenInfo.new(0.15), {
                BackgroundColor3 = enabled and Theme.Accent or Theme.Border,
            }):Play()
            TweenService:Create(knob, TweenInfo.new(0.15), {
                Position = enabled and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
            }):Play()
            if not skipSave then
                saveConfig()
            end
            if callback then
                task.spawn(callback, enabled)
            end
        end

        if enabled and callback then
            task.spawn(callback, enabled)
        end

        toggleBtn.Activated:Connect(function()
            setEnabled(not enabled, false)
        end)

        titleBtn.Activated:Connect(function()
            setEnabled(not enabled, false)
        end)

        arrowBtn.Activated:Connect(function()
            setExpanded(not expanded, false)
        end)

        table.insert(activeFeatures, function()
            if enabled then
                enabled = false
                if callback then
                    pcall(callback, false)
                end
            end
        end)

        task.defer(function()
            refreshHeight(false)
        end)

        local groupAPI = attachControls(inner, keyPrefix .. "::" .. text)
        groupAPI.SetEnabled = function(v) setEnabled(v, false) end
        groupAPI.GetEnabled = function() return enabled end
        groupAPI.SetExpanded = function(v) setExpanded(v, false) end
        groupAPI.IsExpanded = function() return expanded end
        return groupAPI
    end

    return Controls
end

local tabs = {}
local activeTab = nil

local function selectTab(tabObj, skipSave)
    for _, t in ipairs(tabs) do
        local isSelected = (t == tabObj)
        t.Page.Visible = isSelected
        TweenService:Create(t.Button, TweenInfo.new(0.15), {
            BackgroundColor3 = isSelected and Theme.Accent or Theme.Card,
            TextColor3 = isSelected and Theme.Text or Theme.TextMuted,
        }):Play()
    end
    activeTab = tabObj
    if not skipSave then
        Config.activeTab = tabObj.Name
        saveConfig()
    end
end

local NexusHub = {}

function NexusHub:AddTab(name)
    local btn = Instance.new("TextButton")
    btn.Name = name .. "TabBtn"
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.BackgroundColor3 = Theme.Card
    btn.Text = name
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 13
    btn.TextColor3 = Theme.TextMuted
    btn.AutoButtonColor = false
    btn.ZIndex = 14
    btn.Parent = TabList

    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 7)
    btnCorner.Parent = btn

    local page = Instance.new("ScrollingFrame")
    page.Name = name .. "Page"
    page.Size = UDim2.new(1, -20, 1, -26)
    page.Position = UDim2.fromOffset(10, 10)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = Theme.Accent
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.ZIndex = 13
    page.Parent = ContentArea

    local pageLayout = Instance.new("UIListLayout")
    pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
    pageLayout.Padding = UDim.new(0, 8)
    pageLayout.Parent = page

    local tabObj = { Name = name, Button = btn, Page = page }
    table.insert(tabs, tabObj)

    btn.Activated:Connect(function()
        selectTab(tabObj, false)
    end)

    if Config.activeTab == name or (#tabs == 1 and activeTab == nil) then
        selectTab(tabObj, true)
    end

    return attachControls(page, name)
end

function NexusHub:OnUnload(fn)
    if type(fn) == "function" then
        table.insert(unloadCallbacks, fn)
    end
end

local isOpen = true

local function setMenuVisible(visible)
    isOpen = visible
    MainFrame.Visible = visible
end

local function destroyUI()
    Config.mainPos = udimToTable(MainFrame.Position)
    Config.mainSize = { MainFrame.AbsoluteSize.X, MainFrame.AbsoluteSize.Y }
    Config.floatPos = udimToTable(FloatBtn.Position)
    saveConfig()
    for _, disableFn in ipairs(activeFeatures) do
        pcall(disableFn)
    end
    for _, unloadFn in ipairs(unloadCallbacks) do
        pcall(unloadFn)
    end
    table.clear(activeFeatures)
    table.clear(unloadCallbacks)
    for _, conn in ipairs(connections) do
        if conn.Connected then
            conn:Disconnect()
        end
    end
    table.clear(connections)
    if ScreenGui and ScreenGui.Parent then
        ScreenGui:Destroy()
    end
end

MinimizeBtn.Activated:Connect(function()
    setMenuVisible(false)
end)

CloseBtn.Activated:Connect(function()
    destroyUI()
end)

do
    local dragging = false
    local dragInput = nil
    local dragStart = nil
    local startPos = nil

    Topbar.InputBegan:Connect(function(input)
        if isPointerBegin(input) then
            dragging = true
            dragInput = input
            dragStart = input.Position
            startPos = MainFrame.Position
        end
    end)

    track(UserInputService.InputChanged:Connect(function(input)
        if dragging and isPointerMove(input) then
            if dragInput.UserInputType == Enum.UserInputType.Touch and input ~= dragInput then
                return
            end
            local delta = input.Position - dragStart
            MainFrame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
            dragging = false
            dragInput = nil
            Config.mainPos = udimToTable(MainFrame.Position)
            saveConfig()
        end
    end))
end

do
    local dragging = false
    local dragInput = nil
    local dragStart = nil
    local startPos = nil
    local movedDistance = 0

    FloatBtn.InputBegan:Connect(function(input)
        if isPointerBegin(input) then
            dragging = true
            dragInput = input
            dragStart = input.Position
            startPos = FloatBtn.Position
            movedDistance = 0
        end
    end)

    track(UserInputService.InputChanged:Connect(function(input)
        if dragging and isPointerMove(input) then
            if dragInput.UserInputType == Enum.UserInputType.Touch and input ~= dragInput then
                return
            end
            local delta = input.Position - dragStart
            movedDistance = math.max(movedDistance, delta.Magnitude)

            local viewport = getViewport()
            local absX = math.clamp(
                (startPos.X.Scale * viewport.X) + startPos.X.Offset + delta.X,
                4,
                viewport.X - FloatBtn.AbsoluteSize.X - 4
            )
            local absY = math.clamp(
                (startPos.Y.Scale * viewport.Y) + startPos.Y.Offset + delta.Y,
                4,
                viewport.Y - FloatBtn.AbsoluteSize.Y - 4
            )
            FloatBtn.Position = UDim2.fromOffset(absX, absY)
        end
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
            dragging = false
            dragInput = nil
            if movedDistance < 8 then
                setMenuVisible(not isOpen)
            else
                Config.floatPos = udimToTable(FloatBtn.Position)
                saveConfig()
            end
        end
    end))
end

do
    local resizing = false
    local resizeInput = nil
    local resizeStart = nil
    local startSize = nil

    ResizeHandle.InputBegan:Connect(function(input)
        if isPointerBegin(input) then
            resizing = true
            resizeInput = input
            resizeStart = input.Position
            startSize = Vector2.new(MainFrame.AbsoluteSize.X, MainFrame.AbsoluteSize.Y)
            setGripColor(Theme.AccentGlow)
        end
    end)

    track(UserInputService.InputChanged:Connect(function(input)
        if resizing and isPointerMove(input) then
            if resizeInput.UserInputType == Enum.UserInputType.Touch and input ~= resizeInput then
                return
            end
            local delta = input.Position - resizeStart
            local newW = math.clamp(startSize.X + delta.X, MIN_SIZE.X, MAX_SIZE.X)
            local newH = math.clamp(startSize.Y + delta.Y, MIN_SIZE.Y, MAX_SIZE.Y)
            MainFrame.Size = UDim2.fromOffset(newW, newH)
        end
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if resizing and (input == resizeInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
            resizing = false
            resizeInput = nil
            setGripColor(Theme.TextMuted)
            Config.mainSize = { MainFrame.AbsoluteSize.X, MainFrame.AbsoluteSize.Y }
            saveConfig()
        end
    end))
end

track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if not gameProcessed and input.KeyCode == Enum.KeyCode.RightShift then
        setMenuVisible(not isOpen)
    end
end))

local AimbotTab = NexusHub:AddTab("aimbot")
AimbotTab:AddSection("Aimbot")
local AimbotGroup = AimbotTab:AddCollapsibleToggle("Enable Aimbot", false, true, function(v)
end)
AimbotGroup:AddToggle("Team Check", true, function(v) end)
AimbotGroup:AddToggle("Visible Check", false, function(v) end)
AimbotGroup:AddDropdown("Target Part", { "Head", "Torso", "HumanoidRootPart" }, "Head", function(v) end)
AimbotGroup:AddDropdown("Aim Mode", { "Camera", "Mouse" }, "Camera", function(v) end)
AimbotGroup:AddSlider("FOV Radius", 20, 400, 120, function(v) end)
AimbotGroup:AddSlider("Smoothness", 1, 20, 5, function(v) end)

local ESPTab = NexusHub:AddTab("esp")
ESPTab:AddSection("ESP")
local ESPGroup = ESPTab:AddCollapsibleToggle("Enable ESP", false, true, function(v)
end)
ESPGroup:AddToggle("Box ESP", true, function(v) end)
ESPGroup:AddToggle("Name ESP", true, function(v) end)
ESPGroup:AddDropdown("Tracer Origin", { "Bottom", "Center", "Mouse" }, "Bottom", function(v) end)
ESPGroup:AddSlider("Max Distance", 50, 2000, 500, function(v) end)

local MiscTab = NexusHub:AddTab("misc")
MiscTab:AddSection("Misc")
MiscTab:AddButton("Reset Window Size & Position", function()
    MainFrame.Size = UDim2.fromOffset(DEFAULT_SIZE.X, DEFAULT_SIZE.Y)
    MainFrame.Position = UDim2.new(0.5, -DEFAULT_SIZE.X / 2, 0.5, -DEFAULT_SIZE.Y / 2)
    FloatBtn.Position = UDim2.new(0, 20, 0.5, -27)
    Config.mainSize = { DEFAULT_SIZE.X, DEFAULT_SIZE.Y }
    Config.mainPos = udimToTable(MainFrame.Position)
    Config.floatPos = udimToTable(FloatBtn.Position)
    saveConfig()
end)

local SettingsTab = NexusHub:AddTab("settings")
SettingsTab:AddSection("UI Settings")
SettingsTab:AddButton("Minimize UI (-)", function()
    setMenuVisible(false)
end)
SettingsTab:AddButton("Unload / Close UI (X)", function()
    destroyUI()
end)

saveConfig()
print("[NEXUS HUB V4] Dropdowns + clean minimize loaded")
return NexusHub
