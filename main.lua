local Players = game:GetService('Players')
local UIS = game:GetService('UserInputService')
local ContentProvider = game:GetService('ContentProvider')
local LocalPlayer = Players.LocalPlayer
assert(LocalPlayer, '[1xyoz UI] Run this on the client')

local ENV = (getgenv and getgenv()) or _G
local PREVIOUS = ENV.OneXyozUILibrary
if PREVIOUS and type(PREVIOUS.Unload) == 'function' then
    pcall(function() PREVIOUS:Unload() end)
end

local C = {
    Main = Color3.fromRGB(16, 16, 20),
    Panel = Color3.fromRGB(20, 19, 23),
    Group = Color3.fromRGB(15, 15, 19),
    Stroke = Color3.fromRGB(58, 66, 140),
    Line = Color3.fromRGB(67, 177, 215),
    Accent = Color3.fromRGB(74, 112, 184),
    Text = Color3.fromRGB(235, 235, 239),
    Muted = Color3.fromRGB(177, 180, 193),
    Off = Color3.fromRGB(18, 20, 25),
}
local WIDTH, HEIGHT = 600, 660
local IMAGE_ID = 8660789922
local BUTTON_Y = 61

local Library = {
    Toggles = {}, Options = {}, ScreenGui = nil, Window = nil,
    _connections = {}, _dead = false, _popup = nil,
    MainColor = C.Main, BackgroundColor = C.Group,
    AccentColor = C.Accent, OutlineColor = C.Stroke, FontColor = C.Text,
}
ENV.OneXyozUILibrary = Library

local function make(class, parent, properties)
    local obj = Instance.new(class)
    for key, value in pairs(properties or {}) do
        obj[key] = value
    end
    obj.Parent = parent
    return obj
end

local function stroke(obj, color, transparency, thickness)
    return make('UIStroke', obj, {
        Color = color or C.Stroke,
        Transparency = transparency or 0,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

local function text(parent, value, size, z, extra)
    local props = {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Text = tostring(value or ''), TextColor3 = C.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextSize = size or 14, Font = Enum.Font.Code, ZIndex = z or 10,
        Size = UDim2.fromScale(1, 1),
    }
    for k, v in pairs(extra or {}) do props[k] = v end
    return make('TextLabel', parent, props)
end

local function track(signal, fn)
    local connection = signal:Connect(fn)
    table.insert(Library._connections, connection)
    return connection
end

local function safeCallback(fn, ...)
    if type(fn) ~= 'function' then return end
    local ok, err = pcall(fn, ...)
    if not ok then warn('[1xyoz UI callback] ' .. tostring(err)) end
end

local function eventValue(widget, newValue)
    widget.Value = newValue
    safeCallback(widget.Callback, newValue)
    if widget._listeners then
        for _, fn in ipairs(widget._listeners) do safeCallback(fn, newValue) end
    end
end

local function attachChanges(widget)
    widget._listeners = {}
    function widget:OnChanged(fn)
        if type(fn) == 'function' then table.insert(self._listeners, fn) end
        return self
    end
    return widget
end

local function clearPopup()
    local popup = Library._popup
    Library._popup = nil
    if popup and popup.Parent then popup:Destroy() end
end

local function rootParent()
    local pg = LocalPlayer:FindFirstChildOfClass('PlayerGui')
        or LocalPlayer:WaitForChild('PlayerGui', 10)
    if pg then return pg end
    local parent
    if type(gethui) == 'function' then
        pcall(function() parent = gethui() end)
    end
    if not parent then
        pcall(function() parent = game:GetService('CoreGui') end)
    end
    assert(parent, '[1xyoz UI] No usable ScreenGui parent')
    return parent
end

local function fitScreen(window)
    local size = Library.ScreenGui and Library.ScreenGui.AbsoluteSize
    if not size or size.X < 50 or size.Y < 50 then
        local cam = workspace.CurrentCamera
        size = cam and cam.ViewportSize or Vector2.new(1280, 720)
    end
    local s = math.min((size.X * .92) / WIDTH, (size.Y * .88) / HEIGHT)
    window.Scale.Scale = math.clamp(s, .24, 2.0)
    window.Holder.Position = UDim2.fromScale(.5, .5)
end

local function loadWallpaper(image)
    local id = tostring(IMAGE_ID)
    local uri = 'rbxassetid://' .. id
    image.Image = uri
    task.spawn(function()
        pcall(function() ContentProvider:PreloadAsync({image}) end)
        if Library._dead or not image.Parent or image.IsLoaded then return end
        local ok, objects = pcall(function() return game:GetObjects(uri) end)
        if ok and type(objects) == 'table' then
            local resolved
            for _, object in ipairs(objects) do
                if not resolved then
                    if object:IsA('Decal') or object:IsA('Texture') then
                        resolved = object.Texture
                    else
                        for _, child in ipairs(object:GetDescendants()) do
                            if child:IsA('Decal') or child:IsA('Texture') then
                                resolved = child.Texture
                                break
                            end
                        end
                    end
                end
                object:Destroy()
            end
            if Library._dead or not image.Parent then return end
            if resolved and resolved ~= '' and resolved ~= uri then
                image.Image = resolved
                pcall(function() ContentProvider:PreloadAsync({image}) end)
            end
        end
        if not Library._dead and image.Parent and not image.IsLoaded then
            image.Image = 'rbxthumb://type=Asset&id=' .. id .. '&w=420&h=420'
        end
    end)
end

local GroupMethods = {}

function GroupMethods:_row(height)
    return make('Frame', self.Body, {
        Name = 'Widget', BackgroundTransparency = 1,
        BorderSizePixel = 0, Size = UDim2.new(1, -2, 0, height or 25),
        ZIndex = 11,
    })
end

function GroupMethods:AddLabel(contents)
    local value = type(contents) == 'table' and (contents.Text or '') or contents
    local row = self:_row(23)
    local display = text(row, value, 14, 12, {TextColor3 = C.Muted})
    local item = {Instance = row, TextLabel = display}
    function item:SetText(value2) display.Text = tostring(value2) end
    return item
end

function GroupMethods:AddDivider()
    local row = self:_row(13)
    make('Frame', row, {
        Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, 6),
        BackgroundColor3 = C.Stroke, BackgroundTransparency = .45,
        BorderSizePixel = 0, ZIndex = 12,
    })
    return row
end

function GroupMethods:AddToggle(id, options)
    options = options or {}
    id = tostring(id)
    local row = self:_row(24)
    local click = make('TextButton', row, {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Text = '', AutoButtonColor = false,
        Size = UDim2.fromScale(1, 1), ZIndex = 12,
    })
    local color = options.Color or C.Accent
    local box = make('Frame', click, {
        BackgroundColor3 = C.Off, BackgroundTransparency = .08,
        Size = UDim2.fromOffset(15, 15), Position = UDim2.fromOffset(2, 4),
        BorderSizePixel = 0, ZIndex = 13,
    })
    local border = stroke(box, Color3.fromRGB(98, 102, 124), 0, 1)
    local check = text(box, '✓', 13, 14, {
        TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.Text,
        Visible = false,
    })
    local lbl = text(click, options.Text or id, 14, 13, {
        Position = UDim2.fromOffset(24, 0),
        Size = UDim2.new(1, -24, 1, 0),
    })
    local widget = attachChanges({
        Type = 'Toggle', Value = false, Callback = options.Callback,
        TextLabel = lbl, Instance = row,
    })
    function widget:Display()
        box.BackgroundColor3 = self.Value and color or C.Off
        border.Color = self.Value and color or Color3.fromRGB(98, 102, 124)
        check.Visible = self.Value
    end
    function widget:SetValue(v)
        v = not not v
        if self.Value == v then self:Display(); return end
        self.Value = v
        self:Display()
        eventValue(self, v)
    end
    track(click.Activated, function() widget:SetValue(not widget.Value) end)
    widget.Value = options.Default == true
    widget:Display()
    Library.Toggles[id] = widget
    return widget
end

function GroupMethods:AddSlider(id, options)
    options = options or {}
    id = tostring(id)
    local lo = tonumber(options.Min) or 0
    local hi = tonumber(options.Max) or 100
    if hi <= lo then hi = lo + 1 end
    local rounding = math.clamp(tonumber(options.Rounding) or 0, 0, 6)
    local factor = 10 ^ rounding
    local row = self:_row(45)
    text(row, options.Text or id, 14, 12, {
        Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 19),
    })
    local bar = make('Frame', row, {
        BackgroundColor3 = Color3.fromRGB(13, 13, 17),
        BackgroundTransparency = .08, BorderSizePixel = 0,
        Position = UDim2.fromOffset(1, 23),
        Size = UDim2.new(1, -2, 0, 17), ZIndex = 12,
        Active = true,
    })
    stroke(bar, C.Stroke, .13, 1)
    local fill = make('Frame', bar, {
        BackgroundColor3 = options.Color or C.Line,
        BackgroundTransparency = .02, BorderSizePixel = 0,
        Size = UDim2.fromScale(0, 1), ZIndex = 13,
    })
    local readout = text(bar, '', 13, 14, {
        TextXAlignment = Enum.TextXAlignment.Center,
        TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = .35,
    })
    local widget = attachChanges({
        Type = 'Slider', Value = lo, Callback = options.Callback,
        Instance = row,
    })
    local function formatted(n)
        local fmt = '%.' .. tostring(rounding) .. 'f'
        return string.format(fmt, n) .. tostring(options.Suffix or '')
    end
    function widget:SetValue(v)
        v = tonumber(v) or lo
        v = math.floor(math.clamp(v, lo, hi) * factor + .5) / factor
        fill.Size = UDim2.fromScale((v - lo) / (hi - lo), 1)
        readout.Text = formatted(v) .. '/' .. formatted(hi)
        if self.Value == v then return end
        eventValue(self, v)
    end
    widget.Value = math.huge
    widget:SetValue(options.Default or lo)

    local dragging = nil
    local function updateAt(x)
        if not bar.Parent or bar.AbsoluteSize.X < 1 then return end
        local fraction = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        widget:SetValue(lo + fraction * (hi - lo))
    end
    track(bar.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = input
            updateAt(input.Position.X)
        end
    end)
    track(UIS.InputChanged, function(input)
        if not dragging then return end
        if input == dragging or (dragging.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement) then
            updateAt(input.Position.X)
        end
    end)
    track(UIS.InputEnded, function(input)
        if input == dragging then dragging = nil end
    end)
    Library.Options[id] = widget
    return widget
end

function GroupMethods:AddButton(info, callback)
    if type(info) == 'table' then
        callback = info.Func or info.Callback
        info = info.Text or 'Button'
    end
    local row = self:_row(29)
    local button = make('TextButton', row, {
        BackgroundColor3 = C.Panel, BackgroundTransparency = .28,
        BorderSizePixel = 0, Text = tostring(info or 'Button'),
        TextColor3 = C.Text, Font = Enum.Font.Code, TextSize = 14,
        Size = UDim2.new(1, -2, 1, -3), ZIndex = 12,
        AutoButtonColor = true,
    })
    stroke(button, C.Stroke, .12, 1)
    local widget = {Instance = button}
    function widget:SetText(v) button.Text = tostring(v) end
    function widget:Press() safeCallback(callback) end
    track(button.Activated, function() widget:Press() end)
    return widget
end

local function popupAt(anchor, width, height)
    clearPopup()
    local sg = Library.ScreenGui
    local view = sg.AbsoluteSize
    local pos = anchor.AbsolutePosition
    local baseX = pos.X
    local baseY = pos.Y + anchor.AbsoluteSize.Y + 3
    if baseX + width > view.X - 8 then baseX = view.X - width - 8 end
    if baseY + height > view.Y - 8 then baseY = pos.Y - height - 4 end
    local popup = make('Frame', sg, {
        Name = 'OneXyozPopup', Position = UDim2.fromOffset(math.max(8, baseX), math.max(8, baseY)),
        Size = UDim2.fromOffset(width, height),
        BackgroundColor3 = C.Main, BackgroundTransparency = .02,
        BorderSizePixel = 0, ZIndex = 150,
    })
    stroke(popup, C.Stroke, 0, 1)
    Library._popup = popup
    return popup
end

function GroupMethods:AddDropdown(id, options)
    options = options or {}
    id = tostring(id)
    local values = options.Values or {}
    local multi = options.Multi == true
    local row = self:_row(48)
    text(row, options.Text or id, 14, 12, {
        Size = UDim2.new(1, 0, 0, 19),
    })
    local button = make('TextButton', row, {
        BackgroundColor3 = C.Main, BackgroundTransparency = .16,
        BorderSizePixel = 0, Position = UDim2.fromOffset(1, 22),
        Size = UDim2.new(1, -2, 0, 23), ZIndex = 12,
        Text = '', AutoButtonColor = true,
    })
    stroke(button, C.Stroke, .16, 1)
    local current = text(button, '', 13, 13, {
        Position = UDim2.fromOffset(7, 0), Size = UDim2.new(1, -24, 1, 0),
    })
    text(button, '⌄', 17, 13, {
        Position = UDim2.new(1, -21, 0, 0), Size = UDim2.fromOffset(20, 23),
        TextXAlignment = Enum.TextXAlignment.Center,
    })
    local widget = attachChanges({
        Type = 'Dropdown', Value = multi and {} or nil,
        Callback = options.Callback, Instance = row,
    })
    local function valid(v)
        for _, option in ipairs(values) do
            if option == v then return true end
        end
        return false
    end
    function widget:SetValues(newValues)
        values = type(newValues) == 'table' and newValues or {}
        self:SetValue(multi and {} or values[1])
    end
    function widget:SetValue(v)
        if multi then
            local chosen = {}
            if type(v) == 'table' then
                for key, chosenValue in pairs(v) do
                    if type(key) == 'number' then
                        if valid(chosenValue) then chosen[chosenValue] = true end
                    elseif chosenValue == true and valid(key) then
                        chosen[key] = true
                    end
                end
            end
            local names = {}
            for _, choice in ipairs(values) do
                if chosen[choice] then table.insert(names, tostring(choice)) end
            end
            current.Text = #names > 0 and table.concat(names, ', ') or 'None'
            eventValue(self, chosen)
        else
            if not valid(v) then
                v = values[tonumber(v) or 1] or values[1]
            end
            current.Text = v and tostring(v) or 'None'
            if self.Value ~= v then eventValue(self, v) end
        end
    end
    widget:SetValue(options.Default or (multi and {} or values[1]))
    track(button.Activated, function()
        if Library._popup then clearPopup(); return end
        local n = #values
        local height = math.min(n * 26 + 8, 215)
        local popup = popupAt(button, math.max(130, button.AbsoluteSize.X), height)
        local scrolling = make('ScrollingFrame', popup, {
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.fromScale(1, 1), ScrollBarThickness = 3,
            ScrollBarImageColor3 = C.Accent,
            CanvasSize = UDim2.fromOffset(0, n * 26 + 8),
            ZIndex = 151,
        })
        make('UIListLayout', scrolling, {
            FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2),
            SortOrder = Enum.SortOrder.LayoutOrder,
        })
        make('UIPadding', scrolling, {
            PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4),
            PaddingRight = UDim.new(0, 6),
        })
        for i, choice in ipairs(values) do
            local opt = make('TextButton', scrolling, {
                LayoutOrder = i, BackgroundColor3 = C.Panel,
                BackgroundTransparency = .3, BorderSizePixel = 0,
                Size = UDim2.new(1, -1, 0, 24),
                Text = tostring(choice), TextColor3 = C.Text,
                Font = Enum.Font.Code, TextSize = 13,
                ZIndex = 152, AutoButtonColor = true,
            })
            opt.Activated:Connect(function()
                if multi then
                    local nextValues = {}
                    for key, selected in pairs(widget.Value) do
                        if selected then nextValues[key] = true end
                    end
                    nextValues[choice] = not nextValues[choice]
                    widget:SetValue(nextValues)
                else
                    widget:SetValue(choice)
                    clearPopup()
                end
            end)
        end
    end)
    Library.Options[id] = widget
    return widget
end

function GroupMethods:AddInput(id, options)
    options = options or {}
    id = tostring(id)
    local row = self:_row(48)
    text(row, options.Text or id, 14, 12, {
        Size = UDim2.new(1, 0, 0, 19),
    })
    local box = make('TextBox', row, {
        Position = UDim2.fromOffset(1, 22), Size = UDim2.new(1, -2, 0, 23),
        BackgroundColor3 = C.Main, BackgroundTransparency = .13,
        BorderSizePixel = 0, TextColor3 = C.Text,
        PlaceholderText = options.Placeholder or '',
        PlaceholderColor3 = C.Muted,
        ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
        Text = tostring(options.Default or ''), Font = Enum.Font.Code,
        TextSize = 13, ZIndex = 12,
    })
    stroke(box, C.Stroke, .16, 1)
    local widget = attachChanges({
        Type = 'Input', Value = box.Text, Callback = options.Callback,
        Instance = row,
    })
    function widget:SetValue(v)
        v = tostring(v or '')
        box.Text = v
        if self.Value ~= v then eventValue(self, v) end
    end
    track(box.FocusLost, function(enterPressed)
        if options.Finished and not enterPressed then return end
        widget:SetValue(box.Text)
    end)
    Library.Options[id] = widget
    return widget
end

function GroupMethods:AddColorPicker(id, options)
    options = options or {}
    id = tostring(id)
    local row = self:_row(25)
    local color = options.Default or C.Accent
    text(row, options.Text or id, 14, 12, {
        Size = UDim2.new(1, -42, 1, 0),
    })
    local swatch = make('TextButton', row, {
        Position = UDim2.new(1, -37, 0, 3),
        Size = UDim2.fromOffset(33, 18), BackgroundColor3 = color,
        BorderSizePixel = 0, Text = '', ZIndex = 12,
    })
    stroke(swatch, C.Stroke, 0, 1)
    local widget = attachChanges({
        Type = 'ColorPicker', Value = color, Callback = options.Callback,
        Instance = row,
    })
    function widget:SetValue(v)
        if typeof(v) ~= 'Color3' then return end
        swatch.BackgroundColor3 = v
        if self.Value ~= v then eventValue(self, v) end
    end
    track(swatch.Activated, function()
        if Library._popup then clearPopup(); return end
        local popup = popupAt(swatch, 190, 127)
        text(popup, 'RGB color', 13, 153, {
            Position = UDim2.fromOffset(9, 4), Size = UDim2.new(1, -18, 0, 20),
        })
        local channels = {'R', 'G', 'B'}
        local nums = {
            math.floor(widget.Value.R * 255 + .5),
            math.floor(widget.Value.G * 255 + .5),
            math.floor(widget.Value.B * 255 + .5),
        }
        for i, channel in ipairs(channels) do
            local y = 29 + (i - 1) * 30
            text(popup, channel, 13, 153, {
                Position = UDim2.fromOffset(9, y), Size = UDim2.fromOffset(18, 22),
            })
            local input = make('TextBox', popup, {
                Position = UDim2.fromOffset(29, y), Size = UDim2.fromOffset(145, 22),
                BackgroundColor3 = C.Panel, BackgroundTransparency = .08,
                BorderSizePixel = 0, Text = tostring(nums[i]),
                TextColor3 = C.Text, Font = Enum.Font.Code,
                TextSize = 13, ZIndex = 153, ClearTextOnFocus = false,
            })
            stroke(input, C.Stroke, .25, 1)
            input.FocusLost:Connect(function()
                nums[i] = math.clamp(math.floor(tonumber(input.Text) or nums[i]), 0, 255)
                input.Text = tostring(nums[i])
                widget:SetValue(Color3.fromRGB(nums[1], nums[2], nums[3]))
            end)
        end
    end)
    Library.Options[id] = widget
    return widget
end

local function createGroup(tab, side, name)
    local col = side == 'Right' and tab.Right or tab.Left
    local group = make('Frame', col, {
        Name = tostring(name), Size = UDim2.new(1, -4, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = C.Group, BackgroundTransparency = .58,
        BorderSizePixel = 0, ZIndex = 9,
    })
    stroke(group, C.Stroke, .14, 1)
    make('UIListLayout', group, {
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
    })
    text(group, name, 14, 10, {
        LayoutOrder = 1, Size = UDim2.new(1, -14, 0, 24),
        TextColor3 = C.Muted,
    })
    make('Frame', group, {
        LayoutOrder = 2, Size = UDim2.new(1, -14, 0, 1),
        BackgroundColor3 = C.Line, BackgroundTransparency = .15,
        BorderSizePixel = 0, ZIndex = 10,
    })
    local body = make('Frame', group, {
        Name = 'Controls', LayoutOrder = 3,
        Size = UDim2.new(1, -14, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 10,
    })
    make('UIListLayout', body, {
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 2),
    })
    make('UIPadding', body, {
        PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 9),
    })
    return setmetatable({Body = body, Instance = group}, {__index = GroupMethods})
end

local function makeColumn(page)
    local column = make('ScrollingFrame', page, {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(.5, -6, 1, 0),
        CanvasSize = UDim2.fromOffset(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.Line,
        ZIndex = 8,
    })
    make('UIListLayout', column, {
        SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 9),
    })
    make('UIPadding', column, {
        PaddingTop = UDim.new(0, 2),
        PaddingBottom = UDim.new(0, 8),
    })
    return column
end

local WindowMethods = {}

function WindowMethods:AddTab(info)
    local name = type(info) == 'table' and (info.Title or info.Name or 'tab') or info
    name = tostring(name or 'tab')
    for _, existing in ipairs(self.Tabs) do
        if existing.Name == name then return existing end
    end
    local button = make('TextButton', self.TabsBar, {
        Name = name .. '_Tab', LayoutOrder = #self.Tabs + 1,
        Size = UDim2.fromOffset(math.max(65, #name * 9 + 18), 30),
        BackgroundColor3 = C.Main, BackgroundTransparency = .57,
        BorderSizePixel = 0, Text = name,
        TextColor3 = C.Text, TextSize = 14,
        Font = Enum.Font.Code, AutoButtonColor = false,
        ZIndex = 10,
    })
    local tabLine = make('Frame', button, {
        Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2),
        BackgroundColor3 = C.Line, BorderSizePixel = 0,
        Visible = false, ZIndex = 11,
    })
    local page = make('Frame', self.Pages, {
        Name = name .. '_Page', BackgroundTransparency = 1,
        BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
        Visible = false, ZIndex = 7,
    })
    make('UIListLayout', page, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Top,
        Padding = UDim.new(0, 8),
    })
    local tab = {Name = name, Button = button, Underline = tabLine,
        Page = page, ParentWindow = self,
        Left = makeColumn(page), Right = makeColumn(page)}
    function tab:AddLeftGroupbox(title)
        return createGroup(self, 'Left', title)
    end
    function tab:AddRightGroupbox(title)
        return createGroup(self, 'Right', title)
    end
    function tab:ShowTab()
        self.ParentWindow:ShowTab(self)
    end
    table.insert(self.Tabs, tab)
    track(button.Activated, function() self:ShowTab(tab) end)
    if #self.Tabs == 1 then self:ShowTab(tab) end
    return tab
end

function WindowMethods:ShowTab(selected)
    if type(selected) == 'string' then
        for _, tab in ipairs(self.Tabs) do
            if tab.Name == selected then selected = tab; break end
        end
    end
    if type(selected) ~= 'table' then return end
    clearPopup()
    for _, tab in ipairs(self.Tabs) do
        local active = tab == selected
        tab.Page.Visible = active
        tab.Underline.Visible = active
        tab.Button.TextColor3 = active and C.Line or C.Text
        tab.Button.BackgroundTransparency = active and .3 or .57
    end
    self.ActiveTab = selected
end

function WindowMethods:SetVisible(visible)
    clearPopup()
    self.Holder.Visible = not not visible
end
function WindowMethods:Toggle()
    self:SetVisible(not self.Holder.Visible)
end
function WindowMethods:SetTitle(_)
    self.Title.Text = '1xyoz HUB'
end

function Library:CreateWindow(_)
    assert(not self._dead, '[1xyoz UI] Library was unloaded')
    if self.Window and self.Window.Holder and self.Window.Holder.Parent then
        self.Window:SetVisible(true)
        return self.Window
    end
    local screen = make('ScreenGui', nil, {
        Name = 'OneXyozStandaloneUI', ResetOnSpawn = false,
        IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Global,
        Enabled = true, DisplayOrder = 1000,
    })
    pcall(function() screen.ScreenInsets = Enum.ScreenInsets.None end)
    local parentOK, parentError = pcall(function() screen.Parent = rootParent() end)
    if not parentOK or not screen.Parent then
        local fallbackOK = pcall(function() screen.Parent = LocalPlayer:WaitForChild('PlayerGui', 10) end)
        assert(fallbackOK and screen.Parent, '[1xyoz UI] ScreenGui parenting failed: ' .. tostring(parentError))
    end
    self.ScreenGui = screen

    local holder = make('Frame', screen, {
        Name = 'OneXyozWindow', AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(WIDTH, HEIGHT),
        BackgroundColor3 = C.Main, BackgroundTransparency = .03,
        BorderSizePixel = 0, ClipsDescendants = true,
        Visible = true, ZIndex = 2,
    })
    stroke(holder, Color3.fromRGB(8, 8, 12), 0, 1)
    local fitScale = make('UIScale', holder, {Scale = 1})

    local wallpaper = make('ImageLabel', holder, {
        Name = 'OneXyozWallpaper', BackgroundTransparency = 1,
        BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
        Image = '', ImageTransparency = 0,
        ImageColor3 = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(70, 43, 50), .85),
        ScaleType = Enum.ScaleType.Crop, ZIndex = 3,
        Active = false,
    })
    local veil = make('Frame', holder, {
        Name = 'GothicVeil', BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = .65, BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1), ZIndex = 4, Active = false,
    })
    make('UIGradient', veil, {
        Rotation = 0,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(.22, .5),
            NumberSequenceKeypoint.new(.5, .78),
            NumberSequenceKeypoint.new(.78, .5),
            NumberSequenceKeypoint.new(1, 0),
        }),
    })

    make('Frame', holder, {
        Position = UDim2.fromOffset(10, 32),
        Size = UDim2.new(1, -20, 0, 2),
        BackgroundColor3 = C.Line, BackgroundTransparency = .1,
        BorderSizePixel = 0, ZIndex = 9,
    })
    local title = text(holder, '1xyoz HUB', 16, 10, {
        Position = UDim2.fromOffset(12, 4),
        Size = UDim2.new(1, -90, 0, 27),
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    local minimize = make('TextButton', holder, {
        Position = UDim2.new(1, -49, 0, 4), Size = UDim2.fromOffset(22, 25),
        BackgroundTransparency = 1, Text = '–', Font = Enum.Font.Code,
        TextSize = 16, TextColor3 = C.Muted, ZIndex = 12,
    })
    local close = make('TextButton', holder, {
        Position = UDim2.new(1, -26, 0, 4), Size = UDim2.fromOffset(22, 25),
        BackgroundTransparency = 1, Text = '×', Font = Enum.Font.Code,
        TextSize = 16, TextColor3 = C.Muted, ZIndex = 12,
    })

    local tabBar = make('ScrollingFrame', holder, {
        Name = 'TabBar', Position = UDim2.fromOffset(12, 40),
        Size = UDim2.new(1, -24, 0, 33), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollingDirection = Enum.ScrollingDirection.X,
        ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.X,
        CanvasSize = UDim2.fromOffset(0, 0), ZIndex = 8,
    })
    make('UIListLayout', tabBar, {
        FillDirection = Enum.FillDirection.Horizontal,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 5),
    })
    make('Frame', holder, {
        Position = UDim2.fromOffset(12, 77),
        Size = UDim2.new(1, -24, 0, 1),
        BackgroundColor3 = C.Line, BackgroundTransparency = .35,
        BorderSizePixel = 0, ZIndex = 8,
    })
    local pages = make('Frame', holder, {
        Name = 'Pages', Position = UDim2.fromOffset(12, 86),
        Size = UDim2.new(1, -24, 1, -98),
        BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 7,
    })

    local toggle = make('TextButton', screen, {
        Name = 'ToggleUI', Position = UDim2.fromOffset(12, BUTTON_Y),
        Size = UDim2.fromOffset(92, 32), BackgroundColor3 = Color3.fromRGB(14, 14, 18),
        BackgroundTransparency = .05, BorderSizePixel = 0,
        Text = 'Toggle UI', TextColor3 = C.Text, Font = Enum.Font.Code,
        TextSize = 14, AutoButtonColor = true, ZIndex = 100,
    })
    stroke(toggle, C.Stroke, .1, 1)

    local window = setmetatable({
        Holder = holder, Scale = fitScale, Wallpaper = wallpaper,
        Title = title, TabsBar = tabBar, Pages = pages,
        ToggleButton = toggle, Tabs = {},
    }, {__index = WindowMethods})
    self.Window = window

    track(toggle.Activated, function() window:Toggle() end)
    track(minimize.Activated, function() window:SetVisible(false) end)
    track(close.Activated, function() window:SetVisible(false) end)
    local CENTER = UDim2.fromScale(.5, .5)
    track(holder:GetPropertyChangedSignal('Position'), function()
        if holder.Position ~= CENTER then holder.Position = CENTER end
    end)
    track(screen:GetPropertyChangedSignal('AbsoluteSize'), function() fitScreen(window) end)
    local cameraConnection
    local function bindViewport()
        if cameraConnection then cameraConnection:Disconnect() end
        local camera = workspace.CurrentCamera
        if camera then
            cameraConnection = camera:GetPropertyChangedSignal('ViewportSize'):Connect(function()
                if not Library._dead then fitScreen(window) end
            end)
        end
        if not Library._dead then fitScreen(window) end
    end
    track(workspace:GetPropertyChangedSignal('CurrentCamera'), bindViewport)
    table.insert(self._connections, {Disconnect = function()
        if cameraConnection then cameraConnection:Disconnect() end
    end})
    bindViewport()
    task.defer(function()
        if not Library._dead and window.Holder.Parent then fitScreen(window) end
    end)
    loadWallpaper(wallpaper)
    return window
end

function Library:Toggle()
    if self.Window then self.Window:Toggle() end
end

function Library:Unload()
    if self._dead then return end
    self._dead = true
    clearPopup()
    for _, connection in ipairs(self._connections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(self._connections)
    if self.ScreenGui then
        self.ScreenGui:Destroy()
        self.ScreenGui = nil
    end
    self.Window = nil
    table.clear(self.Options)
    table.clear(self.Toggles)
    if ENV.OneXyozUILibrary == self then ENV.OneXyozUILibrary = nil end
end

Library:CreateWindow():AddTab('main')
return Library
e, ZIndex = 100,
    })
    stroke(toggle, C.Stroke, .1, 1)

    local window = setmetatable({
        Holder = holder, Scale = fitScale, Wallpaper = wallpaper,
        Title = title, TabsBar = tabBar, Pages = pages,
        ToggleButton = toggle, Tabs = {},
    }, {__index = WindowMethods})
    self.Window = window

    track(toggle.Activated, function() window:Toggle() end)
    track(minimize.Activated, function() window:SetVisible(false) end)
    track(close.Activated, function() window:SetVisible(false) end)
    -- The holder has no dragging handlers; its position cannot shift with touch.
    local CENTER = UDim2.fromScale(.5, .5)
    track(holder:GetPropertyChangedSignal('Position'), function()
        if holder.Position ~= CENTER then holder.Position = CENTER end
    end)
    track(screen:GetPropertyChangedSignal('AbsoluteSize'), function() fitScreen(window) end)
    local cameraConnection
    local function bindViewport()
        if cameraConnection then cameraConnection:Disconnect() end
        local camera = workspace.CurrentCamera
        if camera then
            cameraConnection = camera:GetPropertyChangedSignal('ViewportSize'):Connect(function()
                if not Library._dead then fitScreen(window) end
            end)
        end
        if not Library._dead then fitScreen(window) end
    end
    track(workspace:GetPropertyChangedSignal('CurrentCamera'), bindViewport)
    table.insert(self._connections, {Disconnect = function()
        if cameraConnection then cameraConnection:Disconnect() end
    end})
    bindViewport()
    task.defer(function()
        if not Library._dead and window.Holder.Parent then fitScreen(window) end
    end)
    loadWallpaper(wallpaper)
    print('SUCCESS - 1xyoz HUB standalone UI created (no tabs)')
    return window
end

function Library:Toggle()
    if self.Window then self.Window:Toggle() end
end

function Library:Unload()
    if self._dead then return end
    self._dead = true
    clearPopup()
    for _, connection in ipairs(self._connections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(self._connections)
    if self.ScreenGui then
        self.ScreenGui:Destroy()
        self.ScreenGui = nil
    end
    self.Window = nil
    table.clear(self.Options)
    table.clear(self.Toggles)
    if ENV.OneXyozUILibrary == self then ENV.OneXyozUILibrary = nil end
    print('SUCCESS - 1xyoz HUB UI unloaded')
end

-- Auto-start is intentional: executing Library.lua alone must show a window.
-- The default tab is empty, so this remains a clean UI library with no feature scripts.
local okStart, startErr = pcall(function()
    local window = Library:CreateWindow()
    window:AddTab('main')
end)
if not okStart then
    warn('FAILURE - 1xyoz HUB UI startup: ' .. tostring(startErr))
    error('[1xyoz UI] Cannot show window: ' .. tostring(startErr))
end
print('SUCCESS - 1xyoz HUB UI VISIBLE, main tab ready, no external UI library')
return Library
