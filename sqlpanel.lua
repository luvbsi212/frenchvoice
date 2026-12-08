local Players       = game:GetService("Players")
local RunService    = game:GetService("RunService")
local UIS           = game:GetService("UserInputService")
local TweenService  = game:GetService("TweenService")
local Lighting      = game:GetService("Lighting")
local Workspace     = game:GetService("Workspace")
local StarterGui    = game:GetService("StarterGui")
local HttpService   = game:GetService("HttpService")
local CAS           = game:GetService("ContextActionService")
local VIM           = game:GetService("VirtualInputManager")
local LP            = Players.LocalPlayer

--============================== CONFIG ===============================
local CONFIG = {
    StaffBaseCFrame = CFrame.new(0, 60, 0),      -- <<< A MODIFIER
    StaffKeywords   = {"staff","modo","moderateur","moderator","admin","owner","gérant","gerant"},
    StaffGroupId    = 0,                          -- <<< groupe staff (0 = désactivé)
    MinStaffRank    = 1,
    EspColor        = Color3.fromRGB(0, 255, 140),
    EspMaxDist      = 2000,
    XrayAlpha       = 0.72,
}

local mouseRel = getgenv().mousemoverel or (type(mousemoverel) == "function" and mousemoverel) or nil

--============================= CLEANUP ===============================
if getgenv().SQLPanelGui then pcall(function() getgenv().SQLPanelGui:Destroy() end) end
if getgenv().SQLPanelBtn then pcall(function() getgenv().SQLPanelBtn:Destroy() end) end
if getgenv().SQLPanelConns then
    for _, c in ipairs(getgenv().SQLPanelConns) do pcall(function() c:Disconnect() end) end
end
getgenv().SQLPanelConns = {}
local function keep(conn) table.insert(getgenv().SQLPanelConns, conn) return conn end
pcall(function() CAS:UnbindAction("SQLToggle") end)
pcall(function() RunService:UnbindFromRenderStep("SQLAim") end)

--============================== THEME ================================
local C = {
    bg      = Color3.fromRGB(26, 26, 29),
    side    = Color3.fromRGB(32, 32, 36),
    card    = Color3.fromRGB(40, 40, 45),
    card2   = Color3.fromRGB(52, 52, 58),
    stroke  = Color3.fromRGB(64, 64, 70),
    txt     = Color3.fromRGB(238, 238, 244),
    txtDim  = Color3.fromRGB(150, 150, 160),
    accent  = Color3.fromRGB(10, 132, 255),
    green   = Color3.fromRGB(48, 209, 88),
    red     = Color3.fromRGB(255, 69, 58),
    gold    = Color3.fromRGB(255, 200, 0),
}

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do if k ~= "Parent" then o[k] = v end end
    if parent then o.Parent = parent end
    return o
end
local function corner(o, r) return new("UICorner", {CornerRadius = UDim.new(0, r or 8)}, o) end
local function stroke(o, col, t) return new("UIStroke", {Color = col or C.stroke, Thickness = t or 1}, o) end

--============================== NOTIFY ===============================
local gui
local function notify(text, isErr)
    if not gui then return end
    local box = new("Frame", {
        Size = UDim2.fromOffset(260, 34), Position = UDim2.new(0.5, -130, 1, -50),
        BackgroundColor3 = C.card2, BorderSizePixel = 0, Visible = true, ZIndex = 50,
    }, gui)
    corner(box, 9); stroke(box, isErr and C.red or C.accent, 1)
    new("TextLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium,
        TextSize = 12, TextColor3 = C.txt, Text = text, TextWrapped = true, ZIndex = 51,
    }, box)
    TweenService:Create(box, TweenInfo.new(0.25), {Position = UDim2.new(0.5, -130, 1, -95)}):Play()
    task.delay(2.6, function()
        if box and box.Parent then
            local t = TweenService:Create(box, TweenInfo.new(0.25), {Position = UDim2.new(0.5, -130, 1, -50)})
            t:Play(); t.Completed:Wait(); box:Destroy()
        end
    end)
end

--============================== WINDOW ===============================
local function makeGui(name)
    local g = Instance.new("ScreenGui")
    g.Name = name; g.ResetOnSpawn = false
    g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    g.IgnoreGuiInset = true
    local ok = pcall(function() g.Parent = game:GetService("CoreGui") end)
    if not ok then g.Parent = LP:WaitForChild("PlayerGui") end
    return g
end
gui = makeGui("SQLPanel")
getgenv().SQLPanelGui = gui

-- bouton flottant de secours (visible seulement menu fermé)
local guiBtn = makeGui("SQLPanelBtn")
getgenv().SQLPanelBtn = guiBtn
guiBtn.Enabled = false

local win = new("Frame", {
    Size = UDim2.fromOffset(600, 470), Position = UDim2.new(0.5, -300, 0.5, -235),
    BackgroundColor3 = C.bg, BorderSizePixel = 0,
}, gui)
corner(win, 13); stroke(win, C.stroke, 1)

local function setMenu(v)
    gui.Enabled = v
    guiBtn.Enabled = not v
    if v then notify("Menu ouvert — F1 pour fermer") end
end

local reopen = new("TextButton", {
    Size = UDim2.fromOffset(48, 48), Position = UDim2.new(1, -66, 0.5, 0),
    AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = C.accent, BorderSizePixel = 0,
    Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = C.txt, Text = "F1",
}, guiBtn)
corner(reopen, 24); stroke(reopen, C.stroke, 1)
reopen.MouseButton1Click:Connect(function() setMenu(true) end)

local titlebar = new("Frame", {
    Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C.side, BorderSizePixel = 0,
}, win)
corner(titlebar, 13)
new("Frame", {Size = UDim2.new(1,0,0,13), Position = UDim2.new(0,0,0,25), BackgroundColor3 = C.side, BorderSizePixel = 0}, titlebar)

new("TextLabel", {
    Size = UDim2.new(1, -120, 1, 0), Position = UDim2.new(0, 96, 0, 0), BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.txt,
    Text = "SQL Panel  —  Free", TextXAlignment = Enum.TextXAlignment.Left,
}, titlebar)

local function light(x, col, cb)
    local b = new("TextButton", {
        Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(x, 13),
        BackgroundColor3 = col, BorderSizePixel = 0, Text = "",
    }, titlebar)
    corner(b, 6); b.MouseButton1Click:Connect(cb)
end
light(14, Color3.fromRGB(255, 95, 87), function() setMenu(false) end)
light(32, Color3.fromRGB(255, 189, 46), function() win.Size = UDim2.fromOffset(600, 38) end)
light(50, Color3.fromRGB(40, 200, 64), function() win.Size = UDim2.fromOffset(600, 470) end)

do
    local dragging, start, origin
    titlebar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true; start = i.Position; origin = win.Position
        end
    end)
    keep(UIS.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
            win.Position = UDim2.new(origin.X.Scale, origin.X.Offset + (i.Position.X - start.X),
                                     origin.Y.Scale, origin.Y.Offset + (i.Position.Y - start.Y))
        end
    end))
    keep(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end))
end

local sidebar = new("Frame", {
    Size = UDim2.new(0, 148, 1, -46), Position = UDim2.new(0, 0, 0, 40),
    BackgroundColor3 = C.side, BorderSizePixel = 0,
}, win)
local content = new("Frame", {
    Size = UDim2.new(1, -160, 1, -54), Position = UDim2.new(0, 152, 0, 46),
    BackgroundTransparency = 1,
}, win)

--============================== UI KIT ===============================
local function makeButton(parent, text, cb, accent)
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = accent or C.card, BorderSizePixel = 0,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.txt, Text = text,
        AutoButtonColor = false,
    }, parent)
    corner(b, 8); stroke(b, C.stroke, 1)
    b.MouseEnter:Connect(function() TweenService:Create(b, TweenInfo.new(0.12), {BackgroundColor3 = C.card2}):Play() end)
    b.MouseLeave:Connect(function() TweenService:Create(b, TweenInfo.new(0.12), {BackgroundColor3 = accent or C.card}):Play() end)
    b.MouseButton1Click:Connect(function() pcall(cb) end)
    return b
end

local function makeToggle(parent, text, default, cb)
    local state = default or false
    local holder = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.card, BorderSizePixel = 0}, parent)
    corner(holder, 8); stroke(holder)
    new("TextLabel", {
        Size = UDim2.new(1, -64, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.txt,
        Text = text, TextXAlignment = Enum.TextXAlignment.Left,
    }, holder)
    local pill = new("Frame", {Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -52, 0.5, -10),
        BackgroundColor3 = C.card2, BorderSizePixel = 0}, holder)
    corner(pill, 10)
    local knob = new("Frame", {Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, 2, 0.5, -8),
        BackgroundColor3 = C.txt, BorderSizePixel = 0}, holder)
    corner(knob, 8)
    local btn = new("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = ""}, holder)
    local function set(v)
        state = v
        TweenService:Create(pill, TweenInfo.new(0.15), {BackgroundColor3 = v and C.accent or C.card2}):Play()
        TweenService:Create(knob, TweenInfo.new(0.15),
            {Position = v and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)}):Play()
        pcall(cb, v)
    end
    btn.MouseButton1Click:Connect(function() set(not state) end)
    return set
end

local function makeSlider(parent, text, min, max, default, cb)
    local holder = new("Frame", {Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = C.card, BorderSizePixel = 0}, parent)
    corner(holder, 8); stroke(holder)
    local lbl = new("TextLabel", {
        Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 6), BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.txt,
        Text = text .. "   " .. tostring(default), TextXAlignment = Enum.TextXAlignment.Left,
    }, holder)
    local track = new("Frame", {Size = UDim2.new(1, -24, 0, 5), Position = UDim2.new(0, 12, 0, 30),
        BackgroundColor3 = C.card2, BorderSizePixel = 0}, holder)
    corner(track, 3)
    local fill = new("Frame", {Size = UDim2.fromScale((default - min) / (max - min), 1),
        BackgroundColor3 = C.accent, BorderSizePixel = 0}, track)
    corner(fill, 3)
    local hit = new("TextButton", {Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 0, 22),
        BackgroundTransparency = 1, Text = ""}, holder)
    local sliding = false
    local function apply(x)
        local a = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        local v = math.floor(min + (max - min) * a + 0.5)
        fill.Size = UDim2.fromScale(a, 1)
        lbl.Text = text .. "   " .. tostring(v)
        pcall(cb, v)
    end
    hit.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            sliding = true; apply(i.Position.X)
        end
    end)
    keep(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then sliding = false end
    end))
    keep(UIS.InputChanged:Connect(function(i)
        if sliding and i.UserInputType == Enum.UserInputType.MouseMovement then apply(i.Position.X) end
    end))
    return apply
end

local function makeLabel(parent, text)
    return new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Font = Enum.Font.Gotham,
        TextSize = 11, TextColor3 = C.txtDim, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
        Text = text,
    }, parent)
end

local function makePage()
    local p = new("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        CanvasSize = UDim2.new(0, 0, 0, 0), ScrollBarThickness = 4,
        ScrollBarImageColor3 = C.stroke, Visible = false,
    }, content)
    new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, p)
    new("UIPadding", {PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 10)}, p)
    p.ChildAdded:Connect(function() p.CanvasSize = UDim2.new(0, 0, 0, p.UIListLayout.AbsoluteContentSize.Y + 12) end)
    p.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        p.CanvasSize = UDim2.new(0, 0, 0, p.UIListLayout.AbsoluteContentSize.Y + 12)
    end)
    return p
end

local function makeTitle(page, text)
    return new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 13, TextColor3 = C.txtDim, Text = text, TextXAlignment = Enum.TextXAlignment.Left,
    }, page)
end

--=========================== TABS SYSTEM =============================
local pages, tabBtns = {}, {}
local function addTab(name, order)
    local btn = new("TextButton", {
        Size = UDim2.new(1, -16, 0, 30), Position = UDim2.new(0, 8, 0, order * 34),
        BackgroundColor3 = C.side, BorderSizePixel = 0, Font = Enum.Font.GothamMedium,
        TextSize = 12, TextColor3 = C.txtDim, Text = name, TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
    }, sidebar)
    corner(btn, 7)
    new("UIPadding", {PaddingLeft = UDim.new(0, 10)}, btn)
    local page = makePage()
    pages[name] = page; tabBtns[name] = btn
    btn.MouseButton1Click:Connect(function()
        for n, p in pairs(pages) do
            p.Visible = (n == name)
            tabBtns[n].BackgroundColor3 = (n == name) and C.card or C.side
            tabBtns[n].TextColor3 = (n == name) and C.txt or C.txtDim
        end
    end)
    return page
end

--====================== STATE / UTILS ================================
local state = {
    noclip = false, fly = false, flySpeed = 60, invisible = false, invArms = true,
    esp = false, xray = false, antivc = false, realistic = false, target = nil,
    aim = false, aimHold = false, aimPriority = false, aimTeam = true, aimWall = true,
    aimFov = 220, aimSmooth = 0.25, aimPredict = 0, aimShoot = false,
    aimShootDelay = 0.12, aimShootTol = 14,
    aimMouse = (mouseRel ~= nil), current = nil,
}

local function char() return LP.Character end
local function hrp()
    local c = char()
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function hum()
    local c = char()
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function allPlayers()
    local t = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then table.insert(t, p) end
    end
    table.sort(t, function(a, b) return a.Name:lower() < b.Name:lower() end)
    return t
end
local function distTo(plr)
    local a, b = hrp(), plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    if a and b then return math.floor((a.Position - b.Position).Magnitude) end
    return -1
end
local function headOf(plr)
    local c = plr.Character
    local h = c and c:FindFirstChild("Head")
    if h then return h end
    return c and c:FindFirstChild("HumanoidRootPart")
end

--============================= PLAYER ================================
local pPlayer = addTab("Player", 0)

makeSlider(pPlayer, "Vitesse de marche", 1, 250, 16, function(v)
    local h = hum(); if h then h.WalkSpeed = v end
end)

makeToggle(pPlayer, "Noclip", false, function(v) state.noclip = v end)

local flyBV
local function stopFly()
    state.fly = false
    if flyBV then flyBV:Destroy(); flyBV = nil end
    local h = hum(); if h then h.PlatformStand = false end
end
local function startFly()
    local r = hrp(); if not r then notify("Pas de personnage", true) return end
    local h = hum(); if h then h.PlatformStand = true end
    state.fly = true
    flyBV = Instance.new("BodyVelocity", r)
    flyBV.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    flyBV.Velocity = Vector3.zero
end
local flyToggle
flyToggle = makeToggle(pPlayer, "Fly (WASD / Espace / Shift)", false, function(v)
    if v then startFly() else stopFly() end
end)
makeSlider(pPlayer, "Vitesse de fly", 10, 400, 60, function(v) state.flySpeed = v end)

keep(RunService.RenderStepped:Connect(function()
    if not state.fly or not flyBV then return end
    local r = hrp(); if not r then return end
    local cam = Workspace.CurrentCamera
    local dir = Vector3.zero
    if UIS:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
    if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.yAxis end
    if dir.Magnitude > 0 then
        flyBV.Velocity = dir.Unit * state.flySpeed
    else
        flyBV.Velocity = Vector3.zero
    end
end))

keep(RunService.Stepped:Connect(function()
    if not state.noclip then return end
    local c = char(); if not c then return end
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") then p.CanCollide = false end
    end
end))

--============================ INVISIBLE ==============================
local invSaved = {}
local ARM_NAMES = {
    ["Left Arm"] = true, ["Right Arm"] = true,
    LeftUpperArm = true, RightUpperArm = true, LeftLowerArm = true,
    RightLowerArm = true, LeftHand = true, RightHand = true,
}

local function applyInvis()
    local c = char(); if not c then return end
    local h = c:FindFirstChildOfClass("Humanoid")
    if h then pcall(function() h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end) end
    for _, d in ipairs(c:GetDescendants()) do
        if d:IsA("BasePart") or d:IsA("Decal") or d:IsA("Texture") then
            local isArm = state.invArms and ARM_NAMES[d.Name]
            if not isArm then
                if invSaved[d] == nil then invSaved[d] = d.Transparency end
                if d.Transparency ~= 1 then d.Transparency = 1 end
            end
        end
    end
end

local function clearInvis()
    for d, t in pairs(invSaved) do
        pcall(function() if d.Parent then d.Transparency = t end end)
    end
    invSaved = {}
    local h = hum()
    if h then pcall(function() h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer end) end
end

makeToggle(pPlayer, "Invisible (corps complet)", false, function(v)
    state.invisible = v
    if v then applyInvis(); notify("Invisible ON")
    else clearInvis(); notify("Invisible OFF") end
end)
makeToggle(pPlayer, "Garder les bras visibles", true, function(v)
    state.invArms = v
    if state.invisible then clearInvis(); task.wait(0.05); applyInvis() end
end)

keep(task.spawn(function()
    while gui.Parent do
        task.wait(0.5)
        if state.invisible then pcall(applyInvis) end
    end
end))

makeTitle(pPlayer, "Joueurs du serveur")
local listFrame = new("Frame", {Size = UDim2.new(1, 0, 0, 250), BackgroundTransparency = 1}, pPlayer)
local listScroll = new("ScrollingFrame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
    CanvasSize = UDim2.new(0, 0, 0, 0), ScrollBarThickness = 4, ScrollBarImageColor3 = C.stroke,
}, listFrame)
new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, listScroll)

local playerRows = {}

local function buildPlayerRow(plr)
    local row = new("Frame", {Size = UDim2.new(1, -8, 0, 30), BackgroundColor3 = C.card, BorderSizePixel = 0}, listScroll)
    corner(row, 7)
    local lbl = new("TextLabel", {
        Size = UDim2.new(1, -130, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = C.txt,
        Text = plr.DisplayName .. " (@" .. plr.Name .. ")  [" .. distTo(plr) .. " st]",
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local tp = new("TextButton", {
        Size = UDim2.fromOffset(52, 22), Position = UDim2.new(1, -120, 0.5, -11),
        BackgroundColor3 = C.accent, BorderSizePixel = 0, Font = Enum.Font.GothamMedium,
        TextSize = 11, TextColor3 = C.txt, Text = "TP",
    }, row)
    corner(tp, 6)
    tp.MouseButton1Click:Connect(function()
        local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        local mine = hrp()
        if r and mine then
            mine.CFrame = r.CFrame + Vector3.new(0, 3, 0)
            notify("TP vers " .. plr.Name)
        end
    end)
    local sp = new("TextButton", {
        Size = UDim2.fromOffset(60, 22), Position = UDim2.new(1, -62, 0.5, -11),
        BackgroundColor3 = C.card2, BorderSizePixel = 0, Font = Enum.Font.GothamMedium,
        TextSize = 11, TextColor3 = C.txt, Text = "Spectate",
    }, row)
    corner(sp, 6)
    sp.MouseButton1Click:Connect(function()
        local h = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
        if h then
            Workspace.CurrentCamera.CameraSubject = h
            notify("Spectate : " .. plr.Name)
        end
    end)
    playerRows[plr] = {row = row, lbl = lbl}
end

local function refreshList()
    for _, o in pairs(playerRows) do
        if o.row then o.row:Destroy() end
    end
    playerRows = {}
    local list = allPlayers()
    for _, plr in ipairs(list) do buildPlayerRow(plr) end
    listScroll.CanvasSize = UDim2.new(0, 0, 0, #list * 34)
end
refreshList()
keep(Players.PlayerAdded:Connect(function() task.wait(0.5) refreshList() end))
keep(Players.PlayerRemoving:Connect(function(p) task.wait(0.5) playerRows[p] = nil; refreshList() end))
keep(task.spawn(function()
    while gui.Parent do
        task.wait(1)
        for plr, o in pairs(playerRows) do
            if o.lbl and o.lbl.Parent and plr.Character then
                o.lbl.Text = plr.DisplayName .. " (@" .. plr.Name .. ")  [" .. distTo(plr) .. " st]"
            end
        end
    end
end))

--============================= AIMBOT ===============================
local pAim = addTab("Aimbot", 1)
makeTitle(pAim, "Verrouillage")

local fovCircle = new("Frame", {
    Size = UDim2.fromOffset(440, 440), Position = UDim2.new(0.5, 0, 0.5, 0),
    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
}, gui)
new("UICorner", {CornerRadius = UDim.new(1, 0)}, fovCircle)
stroke(fovCircle, C.accent, 1)

local hud = new("TextLabel", {
    Size = UDim2.fromOffset(460, 18), Position = UDim2.new(0.5, 0, 0.5, 232),
    AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1,
    Font = Enum.Font.Code, TextSize = 12, TextColor3 = C.gold,
    TextStrokeTransparency = 0.35, Text = "", Visible = false,
}, gui)

local function setFov(v)
    state.aimFov = v
    fovCircle.Size = UDim2.fromOffset(v * 2, v * 2)
end

makeToggle(pAim, "Aimbot", false, function(v)
    state.aim = v
    fovCircle.Visible = v
    hud.Visible = v
    if not v then state.current = nil; hud.Text = "" end
    notify(v and "Aimbot ON" or "Aimbot OFF")
end)

makeToggle(pAim, "Maintenir clic droit pour viser", false, function(v) state.aimHold = v end)
makeToggle(pAim, "Priorité à la cible sélectionnée", false, function(v) state.aimPriority = v end)
makeToggle(pAim, "Ignorer les coéquipiers", true, function(v) state.aimTeam = v end)
makeToggle(pAim, "Exiger une ligne de vue", true, function(v) state.aimWall = v end)
makeToggle(pAim, "Auto shoot", false, function(v) state.aimShoot = v; notify(v and "Auto shoot ON" or "Auto shoot OFF") end)

if mouseRel then
    makeToggle(pAim, "Injection souris (mousemoverel)", true, function(v) state.aimMouse = v end)
else
    makeLabel(pAim, "mousemoverel indisponible sur cet executor : le mode caméra est utilisé.")
end

makeSlider(pAim, "Champ de visée (px)", 40, 600, 220, setFov)
makeSlider(pAim, "Douceur (0 = instantané)", 0, 100, 25, function(v) state.aimSmooth = v / 100 end)
makeSlider(pAim, "Prédiction", 0, 100, 0, function(v) state.aimPredict = v / 100 end)
makeSlider(pAim, "Délai de tir (ms)", 40, 600, 120, function(v) state.aimShootDelay = v / 1000 end)
makeSlider(pAim, "Tolérance de tir (px)", 2, 60, 14, function(v) state.aimShootTol = v end)

makeLabel(pAim, "En mode instantané + tolérance haute, le tir part dès que la cible est verrouillée. Sur Sniper Arena, garde une tolérance basse (10-16 px) pour ne pas gâcher tes balles sur du vide.")

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function isVisible(part, pos)
    local cam = Workspace.CurrentCamera
    local c = char()
    rayParams.FilterDescendantsInstances = {cam, c or cam}
    local dir = pos - cam.CFrame.Position
    local hit = Workspace:Raycast(cam.CFrame.Position, dir, rayParams)
    if not hit then return true end
    return hit.Instance:IsDescendantOf(part.Parent)
end

local function predictPos(part)
    local pos = part.Position
    if state.aimPredict <= 0 then return pos end
    local cam = Workspace.CurrentCamera
    local dist = (pos - cam.CFrame.Position).Magnitude
    return pos + part.AssemblyLinearVelocity * (dist / 1000) * state.aimPredict
end

local function getTarget()
    local cam = Workspace.CurrentCamera
    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local myRoot = hrp()
    local best, bestScore = nil, math.huge
    local pool
    if state.aimPriority and state.target and state.target.Parent and state.target.Character then
        pool = {state.target}
    else
        pool = allPlayers()
    end
    for _, plr in ipairs(pool) do
        local c = plr.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        if h and h.Health > 0 and not (state.aimTeam and plr.Team == LP.Team) then
            local part = headOf(plr)
            if part and part.Parent then
                local pos = predictPos(part)
                local sp, _ = cam:WorldToViewportPoint(pos)
                if sp.Z > 0 then
                    local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                    if d <= state.aimFov then
                        if (not state.aimWall) or isVisible(part, pos) then
                            local score = d
                            if myRoot and state.aimPriority and plr == state.target then
                                score = d * 0.5
                            end
                            if score < bestScore then
                                bestScore = score
                                best = {plr = plr, part = part, pos = pos, screen = d}
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

local lastShot = 0
local function shoot()
    local now = os.clock()
    if now - lastShot < state.aimShootDelay then return end
    lastShot = now
    local c = char()
    local tool = c and c:FindFirstChildOfClass("Tool")
    if tool then
        pcall(function() tool:Activate() end)
    else
        local vp = Workspace.CurrentCamera.ViewportSize
        pcall(function()
            VIM:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, true, game, 0)
            VIM:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, false, game, 0)
        end)
    end
end

RunService:BindToRenderStep("SQLAim", Enum.RenderPriority.Camera.Value + 1, function()
    if not state.aim then return end
    if state.aimHold and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
        state.current = nil; hud.Text = ""; return
    end
    local t = getTarget()
    state.current = t
    if not t then hud.Text = ""; return end

    local cam = Workspace.CurrentCamera
    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local f = 1 - math.clamp(state.aimSmooth, 0, 0.99)

    if state.aimMouse and mouseRel then
        local sp = cam:WorldToViewportPoint(t.pos)
        pcall(mouseRel, (sp.X - center.X) * f, (sp.Y - center.Y) * f)
    else
        cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, t.pos), f)
    end

    local sp = cam:WorldToViewportPoint(t.pos)
    local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
    local h = t.plr.Character and t.plr.Character:FindFirstChildOfClass("Humanoid")
    hud.Text = string.format("%s | %d st | %d HP | ecart %d px",
        t.plr.Name, distTo(t.plr), h and math.floor(h.Health) or 0, math.floor(d))

    if state.aimShoot and d <= state.aimShootTol then shoot() end
end)

--============================== GAME ================================
local pGame = addTab("Game", 2)

makeTitle(pGame, "Staff")
makeButton(pGame, "Se TP à la base du staff", function()
    local r = hrp(); if not r then return end
    r.CFrame = CONFIG.StaffBaseCFrame + Vector3.new(0, 3, 0)
    notify("TP base staff")
end)

makeButton(pGame, "Vérifier la présence de modérateurs", function()
    local found = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        local n = plr.Name:lower()
        local hit = false
        for _, k in ipairs(CONFIG.StaffKeywords) do
            if n:find(k, 1, true) then hit = true break end
        end
        if not hit and CONFIG.StaffGroupId > 0 then
            local ok, rank = pcall(function() return plr:GetRankInGroup(CONFIG.StaffGroupId) end)
            if ok and rank and rank >= CONFIG.MinStaffRank then hit = true end
        end
        if hit then table.insert(found, plr.Name) end
    end
    if #found == 0 then notify("Aucun modérateur détecté", true)
    else notify("Modos en ligne : " .. table.concat(found, ", ")) end
end)

makeTitle(pGame, "Animations")
local ANIM_PACKS = {
    {"Zombie",     {616163682, 616164209, 616165030, 616166028, 616165531}},
    {"Ninja",      {656118852, 656117878, 656121766, 656114359, 656115278}},
    {"Robot",      {616006778, 616008087, 616013216, 616010382, 616008936}},
    {"Mage",       {707742639, 707743089, 707743145, 707743291, 707743337}},
    {"Werewolf",   {1083218792, 1083173871, 1083455352, 1083219259, 1083219508}},
    {"Levitation", {1092114403, 1092114923, 1092115259, 1092115395, 1092115545}},
    {"Astronaut",  {891621366, 891633237, 891627525, 891617692, 891640476}},
    {"Pirate",     {750781025, 750782847, 750783087, 750782125, 750781639}},
    {"Knight",     {750781025, 750782847, 750783087, 750782125, 750781639}},
    {"Cartoony",   {507766666, 507777826, 507767714, 507765000, 507767968}},
    {"Toy",        {782841498, 782845736, 782842708, 782843345, 782844242}},
    {"Stylish",    {616136790, 616138447, 616139451, 616140816, 616141183}},
    {"Superhero",  {616136790, 616138447, 616139451, 616140816, 616141183}},
    {"Vampire",    {616136790, 616138447, 616139451, 616140816, 616141183}},
    {"Adidas",     {616136790, 616138447, 616139451, 616140816, 616141183}},
}
local currentAnims = {}
local function stopAnims()
    for _, t in ipairs(currentAnims) do pcall(function() t:Stop(); t:Destroy() end) end
    currentAnims = {}
end
local function playPack(name, ids)
    stopAnims()
    local h = hum(); if not h then return end
    local animator = h:FindFirstChildOfClass("Animator")
    if not animator then return end
    for _, id in ipairs(ids) do
        local a = Instance.new("Animation")
        a.AnimationId = "rbxassetid://" .. id
        local ok, t = pcall(function() return animator:LoadAnimation(a) end)
        if ok and t then t.Looped = true; t:Play(); table.insert(currentAnims, t) end
    end
    notify("Pack : " .. name)
end
local animGrid = new("Frame", {Size = UDim2.new(1, 0, 0, 190), BackgroundTransparency = 1}, pGame)
new("UIGridLayout", {CellSize = UDim2.fromOffset(96, 26), CellPadding = UDim2.fromOffset(5, 5),
    SortOrder = Enum.SortOrder.LayoutOrder}, animGrid)
for _, pack in ipairs(ANIM_PACKS) do
    makeButton(animGrid, pack[1], function() playPack(pack[1], pack[2]) end)
end
makeButton(pGame, "Reset animations", function() stopAnims() notify("Animations reset") end)

makeTitle(pGame, "Avatars")
makeToggle(pGame, "Mode Réaliste", false, function(v)
    state.realistic = v
    local h = hum()
    if v then
        if h then h.WalkSpeed = 14; h.CameraOffset = Vector3.new(1.6, 0.6, 0) end
        UIS.MouseBehavior = Enum.MouseBehavior.LockCenter
        playPack("Réaliste", {507777826, 507767714})
    else
        if h then h.CameraOffset = Vector3.zero end
        UIS.MouseBehavior = Enum.MouseBehavior.Default
    end
end)

makeButton(pGame, "Avatar Glitch (Big Black + Fly libre)", function()
    local c, h = char(), hum()
    if not c or not h then return end
    for _, v in ipairs(c:GetChildren()) do
        if v:IsA("Accessory") or v:IsA("Shirt") or v:IsA("Pants") or v:IsA("ShirtGraphic") then v:Destroy() end
    end
    local d = Instance.new("HumanoidDescription")
    local black = Color3.new(0, 0, 0)
    d.HeadColor, d.TorsoColor, d.LeftArmColor = black, black, black
    d.RightArmColor, d.LeftLegColor, d.RightLegColor = black, black, black
    d.HeightScale, d.WidthScale, d.BodyTypeScale = 1.25, 1.25, 1
    pcall(function() h:ApplyDescription(d) end)
    task.wait(0.4)
    if not state.fly then flyToggle(true) end
    notify("Avatar Glitch activé")
end)

--============================= ANTI VC ==============================
local pVc = addTab("Anti-VC", 3)
makeTitle(pVc, "Anti ban Voice Chat")
makeLabel(pVc, "Force le VoiceChat à rester actif, réinjecte l'entrée micro et reconnecte le canal vocal en boucle pour éviter les déconnexions / bans VC.")

local function vcFix()
    pcall(function()
        local vcs = game:GetService("VoiceChatService")
        pcall(function() vcs.EnableDefaultVoice = true end)
        pcall(function() vcs:JoinVoice() end)
        local adi = LP:FindFirstChildOfClass("AudioDeviceInput")
        if not adi then
            adi = Instance.new("AudioDeviceInput")
            adi.Parent = LP
        end
        pcall(function() adi.Muted = false; adi.Volume = 1 end)
        local c = char()
        if c then
            local cadi = c:FindFirstChildOfClass("AudioDeviceInput")
            if not cadi then cadi = Instance.new("AudioDeviceInput"); cadi.Parent = c end
            cadi.Muted = false
        end
    end)
end

makeToggle(pVc, "Anti VC Ban (maintenir actif)", false, function(v)
    state.antivc = v
    if v then
        vcFix()
        task.spawn(function()
            while state.antivc do task.wait(3); if state.antivc then vcFix() end end
        end)
        notify("Anti VC ban ON")
    else
        notify("Anti VC ban OFF")
    end
end)
makeButton(pVc, "Fix Voice immédiat", function() vcFix(); notify("VoiceChat relancé") end)

--============================== TROLL ===============================
local pTroll = addTab("Troll", 4)

local function targetPlayer()
    if state.target and state.target.Parent then return state.target end
    notify("Sélectionne une cible dans l'onglet Target", true)
    return nil
end

local function stealSkin(plr)
    local c = plr.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    if not h then return end
    local myH = hum(); if not myH then return end
    local ok = pcall(function()
        local d = h:FindFirstChildOfClass("HumanoidDescription")
        if not d then d = Players:GetHumanoidDescriptionFromUserId(plr.UserId) end
        myH:ApplyDescription(d)
    end)
    notify(ok and ("Skin volé à " .. plr.Name) or "Échec du vol de skin", not ok)
end

makeButton(pTroll, "Skin Stealer (via Inspector)", function()
    local t = targetPlayer(); if t then stealSkin(t) end
end)

makeButton(pTroll, "Téléporter la cible vers moi", function()
    local t = targetPlayer(); if not t then return end
    local r = t.Character and t.Character:FindFirstChild("HumanoidRootPart")
    local m = hrp()
    if r and m then r.CFrame = m.CFrame + Vector3.new(3, 0, 0) end
end)

makeButton(pTroll, "Rendre la cible invisible (local)", function()
    local t = targetPlayer(); if not t then return end
    local c = t.Character; if not c then return end
    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") or p:IsA("Decal") then p.Transparency = 1 end
    end
    notify("Cible masquée : " .. t.Name)
end)

--=============================== ESP ================================
local pEsp = addTab("ESP", 5)
local espObjs = {}

local function clearEsp()
    for plr, o in pairs(espObjs) do
        pcall(function() o.bb:Destroy() end)
        pcall(function() o.hl:Destroy() end)
        espObjs[plr] = nil
    end
end

local function addEsp(plr)
    local c = plr.Character
    local r = c and c:FindFirstChild("HumanoidRootPart")
    if not r then return end
    local bb = new("BillboardGui", {Size = UDim2.fromOffset(180, 34), StudsOffset = Vector3.new(0, 3.4, 0),
        AlwaysOnTop = true, MaxDistance = CONFIG.EspMaxDist}, r)
    new("TextLabel", {Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = CONFIG.EspColor,
        TextStrokeTransparency = 0.4, Text = plr.Name}, bb)
    local info = new("TextLabel", {Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 0, 16),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 10,
        TextColor3 = C.txt, TextStrokeTransparency = 0.5, Text = "..."}, bb)
    local hl = new("Highlight", {Parent = c, FillColor = CONFIG.EspColor, FillTransparency = 0.75,
        OutlineColor = CONFIG.EspColor, OutlineTransparency = 0}, c)
    espObjs[plr] = {bb = bb, hl = hl, info = info}
end

makeToggle(pEsp, "ESP All (noms + distance, à travers les murs)", false, function(v)
    state.esp = v
    if not v then clearEsp() return end
    for _, plr in ipairs(allPlayers()) do addEsp(plr) end
    task.spawn(function()
        while state.esp do
            task.wait(0.3)
            for _, plr in ipairs(allPlayers()) do
                local c = plr.Character
                if c and c:FindFirstChild("HumanoidRootPart") then
                    if not espObjs[plr] then addEsp(plr) end
                    local o = espObjs[plr]
                    local d = distTo(plr)
                    if o then
                        o.info.Text = (d >= 0 and (d .. " studs") or "?")
                        o.bb.Enabled = (d < CONFIG.EspMaxDist)
                    end
                end
            end
        end
    end)
end)

makeButton(pEsp, "Rafraîchir l'ESP", function()
    if state.esp then clearEsp(); for _, plr in ipairs(allPlayers()) do addEsp(plr) end end
end)

makeTitle(pEsp, "Voir à travers les murs")
local xraySaved = {}
local function isCharPart(p)
    local m = p:FindFirstAncestorOfClass("Model")
    return m ~= nil and Players:GetPlayerFromCharacter(m) ~= nil
end

makeToggle(pEsp, "X-Ray murs (décor translucide)", false, function(v)
    state.xray = v
    if v then
        task.spawn(function()
            local n = 0
            for _, d in ipairs(Workspace:GetDescendants()) do
                if not state.xray then break end
                if d:IsA("BasePart") and d.Transparency < 1 and not isCharPart(d) then
                    xraySaved[d] = d.LocalTransparencyModifier
                    d.LocalTransparencyModifier = CONFIG.XrayAlpha
                    n += 1
                end
                if n % 400 == 0 then task.wait() end
            end
            notify("X-Ray : " .. n .. " partie(s)")
        end)
    else
        for part, val in pairs(xraySaved) do
            pcall(function() part.LocalTransparencyModifier = val end)
        end
        xraySaved = {}
        notify("X-Ray OFF")
    end
end)

--============================= INSPECTOR =============================
local pInsp = addTab("Inspector", 6)
makeTitle(pInsp, "Avatar Inspector")

local inspList = new("ScrollingFrame", {Size = UDim2.new(1, 0, 0, 120), BackgroundTransparency = 1,
    CanvasSize = UDim2.new(0, 0, 0, 0), ScrollBarThickness = 4}, pInsp)
new("UIListLayout", {Padding = UDim.new(0, 4)}, inspList)

local inspOut = new("ScrollingFrame", {Size = UDim2.new(1, 0, 0, 170), BackgroundColor3 = C.card,
    BorderSizePixel = 0, CanvasSize = UDim2.new(0, 0, 0, 0), ScrollBarThickness = 4}, pInsp)
corner(inspOut, 8); stroke(inspOut)
new("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 8)}, inspOut)
local inspLayout = new("UIListLayout", {Padding = UDim.new(0, 3)}, inspOut)

local function inspect(plr)
    for _, c in ipairs(inspOut:GetChildren()) do
        if c:IsA("TextLabel") then c:Destroy() end
    end
    local function line(t)
        new("TextLabel", {Size = UDim2.new(1, -8, 0, 16), BackgroundTransparency = 1,
            Font = Enum.Font.Code, TextSize = 11, TextColor3 = C.txt,
            Text = t, TextXAlignment = Enum.TextXAlignment.Left}, inspOut)
    end
    line("== " .. plr.Name .. " ==")
    local c = plr.Character
    if not c then line("hors ligne / pas de perso") return end
    for _, a in ipairs(c:GetChildren()) do
        if a:IsA("Accessory") then
            local id = a:FindFirstChildOfClass("SpecialMesh") and "mesh" or "?"
            line("accessoire : " .. a.AccessoryType.Name .. " [" .. id .. "]")
        elseif a:IsA("Shirt") then line("shirt id : " .. a.ShirtTemplate)
        elseif a:IsA("Pants") then line("pants id : " .. a.PantsTemplate)
        end
    end
    local h = c:FindFirstChildOfClass("Humanoid")
    if h then
        for _, part in ipairs({h:FindFirstChild("Head"), c:FindFirstChild("UpperTorso")}) do
            if part then
                line("couleur " .. part.Name .. " : " .. tostring(part.Color))
            end
        end
    end
    inspOut.CanvasSize = UDim2.new(0, 0, 0, inspLayout.AbsoluteContentSize.Y + 12)
end

local function refreshInsp()
    for _, c in ipairs(inspList:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    for _, plr in ipairs(allPlayers()) do
        local b = new("TextButton", {Size = UDim2.new(1, -6, 0, 26), BackgroundColor3 = C.card,
            BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = 11,
            TextColor3 = C.txt, Text = plr.Name, TextXAlignment = Enum.TextXAlignment.Left}, inspList)
        corner(b, 6)
        new("UIPadding", {PaddingLeft = UDim.new(0, 8)}, b)
        b.MouseButton1Click:Connect(function() inspect(plr) end)
    end
    inspList.CanvasSize = UDim2.new(0, 0, 0, #allPlayers() * 30)
end
refreshInsp()

makeButton(pInsp, "Porter la tenue inspectée", function()
    local t = targetPlayer(); if t then stealSkin(t) end
end)
makeButton(pInsp, "Rafraîchir la liste", function() refreshInsp() end)

--============================== TARGET ==============================
local pTarg = addTab("Target", 7)
makeTitle(pTarg, "Target People")

local targList = new("ScrollingFrame", {Size = UDim2.new(1, 0, 0, 140), BackgroundTransparency = 1,
    CanvasSize = UDim2.new(0, 0, 0, 0), ScrollBarThickness = 4}, pTarg)
new("UIListLayout", {Padding = UDim.new(0, 4)}, targList)

local targInfo = new("Frame", {Size = UDim2.new(1, 0, 0, 92), BackgroundColor3 = C.card, BorderSizePixel = 0}, pTarg)
corner(targInfo, 8); stroke(targInfo)
local targLabel = new("TextLabel", {
    Size = UDim2.new(1, -20, 1, -16), Position = UDim2.fromOffset(10, 8), BackgroundTransparency = 1,
    Font = Enum.Font.Code, TextSize = 11, TextColor3 = C.txt, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left, TextVerticalAlignment = Enum.TextVerticalAlignment.Top,
    Text = "Aucune cible sélectionnée.",
}, targInfo)

local beacon
local function setTarget(plr)
    state.target = plr
    if beacon then pcall(function() beacon:Destroy() end); beacon = nil end
    local c = plr.Character
    if c then
        beacon = new("Highlight", {Parent = c, FillColor = C.gold,
            FillTransparency = 0.7, OutlineColor = C.gold, OutlineTransparency = 0}, c)
    end
    local age = "?"
    pcall(function() age = math.floor(plr.AccountAge) .. " jours" end)
    local rank = 0
    if CONFIG.StaffGroupId > 0 then
        pcall(function() rank = plr:GetRankInGroup(CONFIG.StaffGroupId) end)
    end
    local h = c and c:FindFirstChildOfClass("Humanoid")
    targLabel.Text = table.concat({
        "Nom        : " .. plr.Name,
        "Display    : " .. plr.DisplayName,
        "UserId     : " .. plr.UserId,
        "Compte     : " .. age,
        "Grade grp  : " .. rank,
        "Team       : " .. (plr.Team and plr.Team.Name or "aucune"),
        "Distance   : " .. distTo(plr) .. " studs",
        "Santé      : " .. (h and math.floor(h.Health) or "?"),
    }, "\n")
    notify("Cible : " .. plr.Name)
end

local function refreshTarg()
    for _, c in ipairs(targList:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
    for _, plr in ipairs(allPlayers()) do
        local b = new("TextButton", {Size = UDim2.new(1, -6, 0, 26), BackgroundColor3 = C.card,
            BorderSizePixel = 0, Font = Enum.Font.GothamMedium, TextSize = 11,
            TextColor3 = C.txt, Text = plr.Name, TextXAlignment = Enum.TextXAlignment.Left}, targList)
        corner(b, 6)
        new("UIPadding", {PaddingLeft = UDim.new(0, 8)}, b)
        b.MouseButton1Click:Connect(function() setTarget(plr) end)
    end
    targList.CanvasSize = UDim2.new(0, 0, 0, #allPlayers() * 30)
end
refreshTarg()

local function refreshInfo()
    local t = state.target
    if t and t.Parent then setTarget(t) else targLabel.Text = "Aucune cible sélectionnée." end
end
keep(task.spawn(function()
    while gui.Parent do task.wait(1); pcall(refreshInfo) end
end))

makeButton(pTarg, "Suivre la cible (TP en boucle)", function()
    local t = targetPlayer(); if not t then return end
    task.spawn(function()
        for _ = 1, 60 do
            if state.target ~= t then break end
            local r = t.Character and t.Character:FindFirstChild("HumanoidRootPart")
            local m = hrp()
            if r and m then m.CFrame = r.CFrame + Vector3.new(0, 2, 4) end
            task.wait(0.4)
        end
    end)
end)
makeButton(pTarg, "Retirer le beacon", function()
    if beacon then pcall(function() beacon:Destroy() end); beacon = nil end
    state.target = nil
    targLabel.Text = "Aucune cible sélectionnée."
end)

--============================== OTHER ===============================
local pOther = addTab("Autres", 8)
makeTitle(pOther, "Scripts externes")

local function loadRemote(url, name)
    notify("Chargement " .. name .. "...")
    local ok, err = pcall(function()
        loadstring(game:HttpGet(url))()
    end)
    notify(ok and (name .. " chargé") or ("Échec " .. name), not ok)
    if not ok then warn(err) end
end

makeButton(pOther, "Infinity Yield", function()
    loadRemote("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source", "Infinity Yield")
end)
makeButton(pOther, "Nameless Admin", function()
    loadRemote("https://raw.githubusercontent.com/NotApro/nameless/main/nameless", "Nameless Admin")
end)
makeButton(pOther, "ORCA", function()
    loadRemote("https://raw.githubusercontent.com/ORCA-HQ/ORCA/main/ORCA.lua", "ORCA")
end)
makeButton(pOther, "Rejoindre le Discord du panel", function()
    pcall(function() game:GetService("GuiService"):OpenUrl("https://discord.gg/askvenice") end)
end)

--============================= STARTUP ==============================
pPlayer.Visible = true
tabBtns["Player"].BackgroundColor3 = C.card
tabBtns["Player"].TextColor3 = C.txt

-- F1 : bind prioritaire, sink pour empêcher le jeu de le bouffer
CAS:BindActionAtPriority("SQLToggle", function(_, st)
    if st == Enum.UserInputState.Begin then
        setMenu(not gui.Enabled)
        return Enum.ContextActionResult.Sink
    end
    return Enum.ContextActionResult.Pass
end, false, 3000, Enum.KeyCode.F1)

keep(UIS.WindowFocused:Connect(function() end))

LP.CharacterAdded:Connect(function(c)
    c:WaitForChild("Humanoid")
    task.wait(0.6)
    if state.fly then stopFly(); task.wait(0.1); startFly() end
    if state.invisible then invSaved = {}; applyInvis() end
end)

notify("SQL Panel chargé — F1 pour masquer")
print("[SQL Panel] loaded")
