-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  CRYPTIX BRM5 v2 — ESP + Configs + Music Player                  ║
-- ╚══════════════════════════════════════════════════════════════════╝

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local HttpService      = game:GetService("HttpService")
local SoundService     = game:GetService("SoundService")
local CoreGui          = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

if type(gethui) == "function" then
    local ok, hui = pcall(gethui)
    if ok and hui then CoreGui = hui end
end

local GUI_NAME = "CRYPTIX_BRM5"
for _, c in ipairs({ CoreGui, LocalPlayer:FindFirstChild("PlayerGui") }) do
    if c then
        for _, n in ipairs({ GUI_NAME, "CRYPTIX_BRM5_Loading", "CRYPTIX_Music" }) do
            local old = c:FindFirstChild(n)
            if old then pcall(function() old:Destroy() end) end
        end
    end
end

-- ════════════════════════════════════════════════════════════════════
--  CONFIG DEFAULTS
-- ════════════════════════════════════════════════════════════════════

local Config = {
    ESPEnabled           = true,
    ESPIgnoreTeam        = true,
    ESPShowSelf          = false,
    ESPShowNPCs          = true,
    ESPMaxDistance       = 1000,
    ESPFadeWithDistance  = true,

    ESPBox               = true,
    ESPBoxStyle          = "Full",
    ESPBoxThickness      = 1.5,

    ESPSkeleton          = true,
    ESPSkeletonThickness = 1.5,

    ESPHealth            = true,
    ESPHealthSide        = "Left",
    ESPHealthWidth       = 3,

    ESPName              = true,
    ESPNameSize          = 13,
    ESPDistance          = true,
    ESPDistanceSize      = 11,

    ESPTracer            = false,
    ESPTracerOrigin      = "Bottom",
    ESPTracerThickness   = 1.5,

    ESPColor             = Color3.fromRGB(180, 160, 255),
    ESPHealthColor       = Color3.fromRGB(80, 220, 120),
    ESPTracerColor       = Color3.fromRGB(255, 100, 100),

    ESPHighlight         = true,
    ESPHighlightOutline  = 0.8,
}

-- ════════════════════════════════════════════════════════════════════
--  CONFIG MANAGER
-- ════════════════════════════════════════════════════════════════════

local CONFIG_FOLDER = "CRYPTIX_Configs"
local AUTOLOAD_FILE = CONFIG_FOLDER .. "/autoload.txt"

local function hasFileApi()
    return type(isfile) == "function"
        and type(writefile) == "function"
        and type(readfile) == "function"
        and type(isfolder) == "function"
        and type(makefolder) == "function"
end

local function ensureFolder()
    if not hasFileApi() then return end
    pcall(function()
        if not isfolder(CONFIG_FOLDER) then makefolder(CONFIG_FOLDER) end
    end)
end

local function serializeValue(v)
    local t = typeof(v)
    if t == "Color3" then return { __type = "Color3", hex = v:ToHex() } end
    if t == "EnumItem" then return { __type = "EnumItem", enum = tostring(v) } end
    return v
end

local function deserializeValue(v)
    if type(v) ~= "table" then return v end
    if v.__type == "Color3" then
        local ok, c = pcall(function() return Color3.fromHex(v.hex) end)
        return ok and c or Color3.new(1, 1, 1)
    end
    if v.__type == "EnumItem" then
        local ok, e = pcall(function()
            local cat, item = v.enum:match("^Enum%.(%w+)%.(%w+)$")
            return Enum[cat][item]
        end)
        return ok and e or nil
    end
    return v
end

local function listConfigs()
    local names = {}
    if not hasFileApi() then return names end
    ensureFolder()
    pcall(function()
        if isfolder(CONFIG_FOLDER) then
            for _, path in ipairs(listfiles(CONFIG_FOLDER)) do
                local filename = path:match("([^\\/]+)$")
                if filename and filename:sub(-5) == ".json" then
                    table.insert(names, filename:sub(1, -6))
                end
            end
        end
    end)
    table.sort(names)
    return names
end

local function saveConfig(name)
    if not name or name == "" then return false end
    if not hasFileApi() then return false end
    ensureFolder()
    local data = {}
    for k, v in pairs(Config) do data[k] = serializeValue(v) end
    local ok, json = pcall(function() return HttpService:JSONEncode(data) end)
    if not ok then return false end
    return pcall(function()
        writefile(CONFIG_FOLDER .. "/" .. name .. ".json", json)
    end)
end

local function loadConfig(name)
    if not name or name == "" then return false end
    if not hasFileApi() then return false end
    local path = CONFIG_FOLDER .. "/" .. name .. ".json"
    if not isfile(path) then return false end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
    if not ok or type(data) ~= "table" then return false end
    for k, v in pairs(data) do Config[k] = deserializeValue(v) end
    return true
end

local function deleteConfig(name)
    if not name or name == "" then return false end
    if not hasFileApi() then return false end
    local path = CONFIG_FOLDER .. "/" .. name .. ".json"
    if not isfile(path) then return false end
    local ok = pcall(function() delfile(path) end)
    if ok and getAutoload() == name then
        pcall(function() writefile(AUTOLOAD_FILE, "") end)
    end
    return ok
end

function getAutoload()
    if not hasFileApi() then return nil end
    if not isfile(AUTOLOAD_FILE) then return nil end
    local ok, txt = pcall(function() return readfile(AUTOLOAD_FILE) end)
    if not ok or not txt then return nil end
    txt = txt:gsub("%s+", "")
    return txt ~= "" and txt or nil
end

function setAutoload(name)
    if not hasFileApi() then return false end
    ensureFolder()
    return pcall(function() writefile(AUTOLOAD_FILE, name or "") end)
end

ensureFolder()

-- ════════════════════════════════════════════════════════════════════
--  LOADING SCREEN
-- ════════════════════════════════════════════════════════════════════

local function buildLoadingScreen()
    local sg = Instance.new("ScreenGui")
    sg.Name = "CRYPTIX_BRM5_Loading"
    sg.IgnoreGuiInset = true
    sg.ResetOnSpawn = false
    sg.DisplayOrder = 999999
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(sg) end end)
    local ok = pcall(function() sg.Parent = CoreGui end)
    if not ok or not sg.Parent then sg.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    local bg = Instance.new("Frame")
    bg.Size = UDim2.fromScale(1, 1)
    bg.BackgroundColor3 = Color3.fromRGB(6, 6, 10)
    bg.BorderSizePixel = 0
    bg.Parent = sg

    local center = Instance.new("Frame")
    center.AnchorPoint = Vector2.new(0.5, 0.5)
    center.Position = UDim2.fromScale(0.5, 0.5)
    center.Size = UDim2.fromOffset(560, 200)
    center.BackgroundTransparency = 1
    center.Parent = bg

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 86)
    title.BackgroundTransparency = 1
    title.Text = "CRYPTIX BRM5"
    title.TextColor3 = Color3.fromRGB(235, 235, 255)
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 64
    title.Parent = center

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1, 0, 0, 26)
    sub.Position = UDim2.fromOffset(0, 82)
    sub.BackgroundTransparency = 1
    sub.Text = "ESP · CONFIG · MUSIC"
    sub.TextColor3 = Color3.fromRGB(120, 120, 155)
    sub.Font = Enum.Font.GothamMedium
    sub.TextSize = 13
    sub.Parent = center

    local track = Instance.new("Frame")
    track.AnchorPoint = Vector2.new(0.5, 0)
    track.Position = UDim2.new(0.5, 0, 1, 22)
    track.Size = UDim2.new(0, 380, 0, 4)
    track.BackgroundColor3 = Color3.fromRGB(30, 30, 46)
    track.BorderSizePixel = 0
    track.Parent = center
    local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(1, 0); tc.Parent = track

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(130, 90, 255)
    fill.BorderSizePixel = 0
    fill.Parent = track
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(1, 0); fc.Parent = fill

    local status = Instance.new("TextLabel")
    status.AnchorPoint = Vector2.new(0.5, 0)
    status.Position = UDim2.new(0.5, 0, 1, 40)
    status.Size = UDim2.fromOffset(380, 20)
    status.BackgroundTransparency = 1
    status.Text = "initializing..."
    status.TextColor3 = Color3.fromRGB(120, 120, 155)
    status.Font = Enum.Font.Gotham
    status.TextSize = 12
    status.Parent = center

    local function setProgress(v, txt)
        v = math.clamp(v, 0, 1)
        TweenService:Create(fill, TweenInfo.new(0.35), { Size = UDim2.new(v, 0, 1, 0) }):Play()
        if txt then status.Text = txt end
    end

    task.spawn(function()
        local steps = {
            { 0.3, "loading esp module..." },
            { 0.6, "loading configs..." },
            { 0.85, "loading music..." },
            { 0.96, "ready." },
        }
        for _, s in ipairs(steps) do
            task.wait(0.28)
            setProgress(s[1], s[2])
        end
    end)

    local function dismiss()
        local fo = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        for _, obj in ipairs(sg:GetDescendants()) do
            if obj:IsA("GuiObject") then
                pcall(function()
                    TweenService:Create(obj, fo, { BackgroundTransparency = 1 }):Play()
                    if obj:IsA("TextLabel") then
                        TweenService:Create(obj, fo, { TextTransparency = 1 }):Play()
                    end
                end)
            end
        end
        task.wait(0.55)
        sg:Destroy()
    end

    return dismiss
end

local dismissLoading = buildLoadingScreen()

-- ════════════════════════════════════════════════════════════════════
--  COLOR PALETTE + HELPERS
-- ════════════════════════════════════════════════════════════════════

local C = {
    bg           = Color3.fromRGB(11, 12, 16),
    surface      = Color3.fromRGB(20, 22, 28),
    surfaceHover = Color3.fromRGB(30, 33, 42),
    text         = Color3.fromRGB(242, 244, 250),
    textMuted    = Color3.fromRGB(140, 146, 168),
    textDim      = Color3.fromRGB(88, 94, 116),
    accent       = Color3.fromRGB(130, 90, 255),
    accentSoft   = Color3.fromRGB(180, 160, 255),
    success      = Color3.fromRGB(110, 220, 150),
    danger       = Color3.fromRGB(255, 90, 90),
    spotify      = Color3.fromRGB(30, 215, 96),
}

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local function corner(o, r)
    new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

local function execRequest(opts)
    local req = (syn and syn.request) or (http and http.request) or http_request or request
    if type(req) ~= "function" then return nil end
    local ok, res = pcall(function() return req(opts) end)
    if ok and res then return res end
    return nil
end

local function httpGet(url)
    if type(game.HttpGet) == "function" then
        local ok, res = pcall(function() return game:HttpGet(url) end)
        if ok and res and res ~= "" then return res end
    end
    local r = execRequest({ Url = url, Method = "GET" })
    if r and r.Body then return r.Body end
    return nil
end

-- ════════════════════════════════════════════════════════════════════
--  ESP ENGINE
-- ════════════════════════════════════════════════════════════════════

local function makeDrawing(kind, props)
    if not Drawing or not Drawing.new then return nil end
    local ok, d = pcall(function() return Drawing.new(kind) end)
    if not ok or not d then return nil end
    if props then
        for k, v in pairs(props) do pcall(function() d[k] = v end) end
    end
    return d
end

local function removeDrawing(d)
    if d then pcall(function() d:Remove() end) end
end

local ESPObjects = {}

local function createESP(model)
    local o = {}

    o.Box = makeDrawing("Square", {
        Visible = false, Filled = false, Thickness = Config.ESPBoxThickness,
        Color = Config.ESPColor,
    })

    o.Corners = {}
    for i = 1, 8 do
        table.insert(o.Corners, makeDrawing("Line", {
            Visible = false, Thickness = Config.ESPBoxThickness, Color = Config.ESPColor,
        }))
    end

    o.Name = makeDrawing("Text", {
        Visible = false, Size = Config.ESPNameSize, Center = true,
        Outline = true, OutlineColor = Color3.new(0, 0, 0),
    })

    o.Distance = makeDrawing("Text", {
        Visible = false, Size = Config.ESPDistanceSize, Center = true,
        Outline = true, OutlineColor = Color3.new(0, 0, 0),
    })

    o.HealthBg = makeDrawing("Square", {
        Visible = false, Filled = true, Thickness = 0, Transparency = 0.4,
        Color = Color3.new(0, 0, 0),
    })

    o.HealthBar = makeDrawing("Square", {
        Visible = false, Filled = true, Thickness = 0, Color = Config.ESPHealthColor,
    })

    o.Tracer = makeDrawing("Line", {
        Visible = false, Thickness = Config.ESPTracerThickness, Color = Config.ESPTracerColor,
    })

    o.Skeleton = {}
    local joints = {}
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("Motor6D") or d:IsA("Weld") then
            local p0, p1 = d.Part0, d.Part1
            if p0 and p1 and p0:IsA("BasePart") and p1:IsA("BasePart") then
                table.insert(joints, { p0, p1 })
            end
        end
    end
    for _ = 1, #joints do
        table.insert(o.Skeleton, makeDrawing("Line", {
            Visible = false, Thickness = Config.ESPSkeletonThickness, Color = Config.ESPColor,
        }))
    end
    o.Joints = joints

    return o
end

local function destroyESP(model)
    local o = ESPObjects[model]
    if not o then return end
    removeDrawing(o.Box)
    for _, l in ipairs(o.Corners) do removeDrawing(l) end
    removeDrawing(o.Name)
    removeDrawing(o.Distance)
    removeDrawing(o.HealthBg)
    removeDrawing(o.HealthBar)
    removeDrawing(o.Tracer)
    for _, l in ipairs(o.Skeleton) do removeDrawing(l) end
    if o.Highlight then pcall(function() o.Highlight:Destroy() end) end
    ESPObjects[model] = nil
end

local function destroyAllESP()
    for model in pairs(ESPObjects) do destroyESP(model) end
end

local function resolvePlayerFromModel(model)
    local ok, plr = pcall(function() return Players:GetPlayerFromCharacter(model) end)
    if ok and plr then return plr end

    for _, child in ipairs(model:GetChildren()) do
        if child:IsA("ObjectValue") and child.Name:lower():find("player") then
            if typeof(child.Value) == "Instance" and child.Value:IsA("Player") then
                return child.Value
            end
        end
    end

    local uid = model:GetAttribute("PlayerUserId") or model:GetAttribute("UserId")
    if type(uid) == "number" then
        local ok2, p = pcall(function() return Players:GetPlayerByUserId(uid) end)
        if ok2 and p then return p end
    end

    return nil
end

local function isOnLocalTeam(plr)
    if not plr then return false end
    if plr == LocalPlayer then return true end

    local myTeam, theirTeam = LocalPlayer.Team, plr.Team
    if myTeam and theirTeam then return myTeam == theirTeam end

    local myColor, theirColor = LocalPlayer.TeamColor, plr.TeamColor
    if myColor and theirColor and myColor ~= Enum.TeamColor.White then
        return myColor == theirColor
    end

    local mySquad = LocalPlayer:GetAttribute("Squad") or LocalPlayer:GetAttribute("TeamId")
    local theirSquad = plr:GetAttribute("Squad") or plr:GetAttribute("TeamId")
    if mySquad ~= nil and theirSquad ~= nil then return mySquad == theirSquad end

    return false
end

local function shouldShowESP(model, owner)
    if not owner then return Config.ESPShowNPCs end
    if owner == LocalPlayer then return Config.ESPShowSelf end
    if Config.ESPIgnoreTeam and isOnLocalTeam(owner) then return false end
    return true
end

local function fadeAlpha(dist)
    if not Config.ESPFadeWithDistance then return 1 end
    local maxD = Config.ESPMaxDistance
    if maxD <= 0 then return 1 end
    return math.clamp(1 - (dist / maxD) * 0.7, 0.15, 1)
end

local function updateESP()
    if not Config.ESPEnabled then
        destroyAllESP()
        return
    end

    local myPos = Camera.CFrame.Position
    local aliveModels = {}
    local vpSize = Camera.ViewportSize

    for _, desc in workspace:GetDescendants() do
        if desc.Name == "Male" and desc:IsA("Model") and desc:FindFirstChild("Humanoid") then
            local hum = desc:FindFirstChild("Humanoid")
            if hum and hum.Health > 0 then
                local root = desc:FindFirstChild("HumanoidRootPart")
                    or desc:FindFirstChild("Torso")
                    or desc:FindFirstChild("UpperTorso")
                    or desc:FindFirstChild("Head")
                local head = desc:FindFirstChild("Head")

                if root and head then
                    local owner = resolvePlayerFromModel(desc)
                    if shouldShowESP(desc, owner) then
                        local dist = (root.Position - myPos).Magnitude
                        if dist <= Config.ESPMaxDistance then
                            aliveModels[desc] = true
                            local o = ESPObjects[desc]
                            if not o then
                                o = createESP(desc)
                                ESPObjects[desc] = o
                            end

                            local alpha = fadeAlpha(dist)

                            if Config.ESPHighlight then
                                if not o.Highlight or not o.Highlight.Parent then
                                    local hl = Instance.new("Highlight")
                                    hl.Parent = desc
                                    hl.Adornee = desc
                                    hl.Enabled = true
                                    hl.OutlineTransparency = Config.ESPHighlightOutline
                                    hl.FillTransparency = 1
                                    o.Highlight = hl
                                end
                            elseif o.Highlight then
                                pcall(function() o.Highlight:Destroy() end)
                                o.Highlight = nil
                            end

                            local headPos = head.Position + Vector3.new(0, 1.2, 0)
                            local feetPos = root.Position - Vector3.new(0, 3, 0)
                            local headScreen, headOn = Camera:WorldToViewportPoint(headPos)
                            local feetScreen, feetOn = Camera:WorldToViewportPoint(feetPos)

                            if headOn and feetOn then
                                local height = math.abs(feetScreen.Y - headScreen.Y)
                                if height >= 4 then
                                    local width = height * 0.55
                                    local x = headScreen.X - width / 2
                                    local y = headScreen.Y
                                    local boxTop = Vector2.new(x, y)
                                    local boxSize = Vector2.new(width, height)

                                    if Config.ESPBox then
                                        if Config.ESPBoxStyle == "Corners" then
                                            if o.Box then o.Box.Visible = false end
                                            local segW = math.min(width * 0.28, 14)
                                            local segH = math.min(height * 0.22, 16)
                                            local c1,c2,c3,c4,c5,c6,c7,c8 =
                                                o.Corners[1],o.Corners[2],o.Corners[3],o.Corners[4],
                                                o.Corners[5],o.Corners[6],o.Corners[7],o.Corners[8]

                                            local function seg(line, from, to)
                                                if line then
                                                    line.Visible = true
                                                    line.From = from
                                                    line.To = to
                                                    line.Color = Config.ESPColor
                                                    line.Thickness = Config.ESPBoxThickness
                                                    line.Transparency = 1 - alpha
                                                end
                                            end

                                            local TL, TR = Vector2.new(x, y), Vector2.new(x + width, y)
                                            local BL, BR = Vector2.new(x, y + height), Vector2.new(x + width, y + height)

                                            seg(c1, TL, TL + Vector2.new(segW, 0))
                                            seg(c2, TL, TL + Vector2.new(0, segH))
                                            seg(c3, TR, TR - Vector2.new(segW, 0))
                                            seg(c4, TR, TR + Vector2.new(0, segH))
                                            seg(c5, BL, BL + Vector2.new(segW, 0))
                                            seg(c6, BL, BL - Vector2.new(0, segH))
                                            seg(c7, BR, BR - Vector2.new(segW, 0))
                                            seg(c8, BR, BR - Vector2.new(0, segH))
                                        else
                                            for _, l in ipairs(o.Corners) do l.Visible = false end
                                            if o.Box then
                                                o.Box.Visible = true
                                                o.Box.Position = boxTop
                                                o.Box.Size = boxSize
                                                o.Box.Color = Config.ESPColor
                                                o.Box.Thickness = Config.ESPBoxThickness
                                                o.Box.Transparency = 1 - alpha
                                            end
                                        end
                                    else
                                        if o.Box then o.Box.Visible = false end
                                        for _, l in ipairs(o.Corners) do l.Visible = false end
                                    end

                                    if Config.ESPName and o.Name then
                                        o.Name.Visible = true
                                        o.Name.Text = owner and owner.Name or desc.Name
                                        o.Name.Position = Vector2.new(x + width / 2, y - Config.ESPNameSize - 2)
                                        o.Name.Size = Config.ESPNameSize
                                        o.Name.Color = Config.ESPColor
                                        o.Name.Transparency = 1 - alpha
                                    elseif o.Name then
                                        o.Name.Visible = false
                                    end

                                    if Config.ESPDistance and o.Distance then
                                        o.Distance.Visible = true
                                        o.Distance.Text = string.format("%dm", math.floor(dist))
                                        o.Distance.Position = Vector2.new(x + width / 2, y + height + 2)
                                        o.Distance.Size = Config.ESPDistanceSize
                                        o.Distance.Color = Config.ESPColor
                                        o.Distance.Transparency = 1 - alpha
                                    elseif o.Distance then
                                        o.Distance.Visible = false
                                    end

                                    if Config.ESPHealth and o.HealthBar and o.HealthBg then
                                        local hpPct = 1
                                        if hum.MaxHealth and hum.MaxHealth > 0 then
                                            hpPct = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
                                        end
                                        local barW = Config.ESPHealthWidth
                                        local barX = (Config.ESPHealthSide == "Right")
                                            and (x + width + 3) or (x - barW - 3)

                                        o.HealthBg.Visible = true
                                        o.HealthBg.Position = Vector2.new(barX, y)
                                        o.HealthBg.Size = Vector2.new(barW, height)
                                        o.HealthBg.Transparency = 0.4 + (1 - alpha) * 0.5

                                        o.HealthBar.Visible = true
                                        o.HealthBar.Position = Vector2.new(barX, y + height * (1 - hpPct))
                                        o.HealthBar.Size = Vector2.new(barW, height * hpPct)
                                        o.HealthBar.Color = Color3.fromHSV(hpPct * 0.33, 1, 1)
                                        o.HealthBar.Transparency = 1 - alpha
                                    else
                                        if o.HealthBg then o.HealthBg.Visible = false end
                                        if o.HealthBar then o.HealthBar.Visible = false end
                                    end

                                    if Config.ESPSkeleton and o.Skeleton and o.Joints then
                                        for i, joint in ipairs(o.Joints) do
                                            local line = o.Skeleton[i]
                                            if line then
                                                local p0, p1 = joint[1], joint[2]
                                                local aS, aOn = Camera:WorldToViewportPoint(p0.Position)
                                                local bS, bOn = Camera:WorldToViewportPoint(p1.Position)
                                                if aOn and bOn then
                                                    line.Visible = true
                                                    line.From = Vector2.new(aS.X, aS.Y)
                                                    line.To = Vector2.new(bS.X, bS.Y)
                                                    line.Color = Config.ESPColor
                                                    line.Thickness = Config.ESPSkeletonThickness
                                                    line.Transparency = 1 - alpha
                                                else
                                                    line.Visible = false
                                                end
                                            end
                                        end
                                    elseif o.Skeleton then
                                        for _, line in ipairs(o.Skeleton) do line.Visible = false end
                                    end

                                    if Config.ESPTracer and o.Tracer then
                                        local origin
                                        if Config.ESPTracerOrigin == "Top" then
                                            origin = Vector2.new(vpSize.X / 2, 0)
                                        elseif Config.ESPTracerOrigin == "Center" then
                                            origin = Vector2.new(vpSize.X / 2, vpSize.Y / 2)
                                        else
                                            origin = Vector2.new(vpSize.X / 2, vpSize.Y)
                                        end
                                        o.Tracer.Visible = true
                                        o.Tracer.From = origin
                                        o.Tracer.To = Vector2.new(x + width / 2, y + height / 2)
                                        o.Tracer.Color = Config.ESPTracerColor
                                        o.Tracer.Thickness = Config.ESPTracerThickness
                                        o.Tracer.Transparency = 1 - alpha
                                    elseif o.Tracer then
                                        o.Tracer.Visible = false
                                    end
                                end
                            else
                                if o.Box then o.Box.Visible = false end
                                for _, l in ipairs(o.Corners) do l.Visible = false end
                                if o.Name then o.Name.Visible = false end
                                if o.Distance then o.Distance.Visible = false end
                                if o.HealthBg then o.HealthBg.Visible = false end
                                if o.HealthBar then o.HealthBar.Visible = false end
                                if o.Tracer then o.Tracer.Visible = false end
                                if o.Skeleton then
                                    for _, line in ipairs(o.Skeleton) do line.Visible = false end
                                end
                            end
                        end
                    else
                        destroyESP(desc)
                    end
                end
            end
        end
    end

    for model in pairs(ESPObjects) do
        if not aliveModels[model] or not model.Parent then
            destroyESP(model)
        end
    end
end

-- ════════════════════════════════════════════════════════════════════
--  MUSIC — CATALOG
-- ════════════════════════════════════════════════════════════════════

local SoundsFolder
pcall(function()
    SoundsFolder = SoundService:FindFirstChild("CRYPTIX_Sounds")
    if not SoundsFolder then
        SoundsFolder = Instance.new("Folder")
        SoundsFolder.Name = "CRYPTIX_Sounds"
        SoundsFolder.Parent = SoundService
    end
end)

local CATALOG_RAW = [[
-- POP 2010s-2020s
Blinding Lights|The Weeknd;Save Your Tears|The Weeknd;Starboy|The Weeknd;Die For You|The Weeknd;Can't Feel My Face|The Weeknd;The Hills|The Weeknd;After Hours|The Weeknd;Take My Breath|The Weeknd;Often|The Weeknd;Earned It|The Weeknd;I Feel It Coming|The Weeknd;Call Out My Name|The Weeknd;Reminder|The Weeknd;Sacrifice|The Weeknd;Heartless|The Weeknd;Timeless|The Weeknd;
Shape of You|Ed Sheeran;Perfect|Ed Sheeran;Bad Habits|Ed Sheeran;Photograph|Ed Sheeran;Thinking Out Loud|Ed Sheeran;Shivers|Ed Sheeran;Castle on the Hill|Ed Sheeran;Eyes Closed|Ed Sheeran;Happier|Ed Sheeran;Galway Girl|Ed Sheeran;Dive|Ed Sheeran;
Someone You Loved|Lewis Capaldi;Before You Go|Lewis Capaldi;Forget Me|Lewis Capaldi;Wish You the Best|Lewis Capaldi;
As It Was|Harry Styles;Watermelon Sugar|Harry Styles;Adore You|Harry Styles;Sign of the Times|Harry Styles;Late Night Talking|Harry Styles;Kiwi|Harry Styles;Lights Up|Harry Styles;Golden|Harry Styles;Falling|Harry Styles;
Levitating|Dua Lipa;Don't Start Now|Dua Lipa;New Rules|Dua Lipa;Physical|Dua Lipa;Break My Heart|Dua Lipa;Cold Heart|Dua Lipa;IDGAF|Dua Lipa;Houdini|Dua Lipa;Training Season|Dua Lipa;
Uptown Funk|Mark Ronson;Just the Way You Are|Bruno Mars;Locked Out of Heaven|Bruno Mars;That's What I Like|Bruno Mars;24K Magic|Bruno Mars;When I Was Your Man|Bruno Mars;Grenade|Bruno Mars;The Lazy Song|Bruno Mars;Die With a Smile|Bruno Mars;Talking to the Moon|Bruno Mars;It Will Rain|Bruno Mars;Marry You|Bruno Mars;
Rolling in the Deep|Adele;Someone Like You|Adele;Hello|Adele;Set Fire to the Rain|Adele;Easy on Me|Adele;Skyfall|Adele;When We Were Young|Adele;Send My Love|Adele;Oh My God|Adele;Rumour Has It|Adele;
bad guy|Billie Eilish;Happier Than Ever|Billie Eilish;Everything I Wanted|Billie Eilish;Therefore I Am|Billie Eilish;Lovely|Billie Eilish;Ocean Eyes|Billie Eilish;BIRDS OF A FEATHER|Billie Eilish;What Was I Made For|Billie Eilish;Lunch|Billie Eilish;CHIHIRO|Billie Eilish;When the Party's Over|Billie Eilish;bury a friend|Billie Eilish;
Shallow|Lady Gaga;Poker Face|Lady Gaga;Just Dance|Lady Gaga;Bad Romance|Lady Gaga;Born This Way|Lady Gaga;Rain on Me|Lady Gaga;Always Remember Us This Way|Lady Gaga;Die With A Smile|Lady Gaga;Telephone|Lady Gaga;Paparazzi|Lady Gaga;
Vampire|Olivia Rodrigo;drivers license|Olivia Rodrigo;good 4 u|Olivia Rodrigo;traitor|Olivia Rodrigo;deja vu|Olivia Rodrigo;obsessed|Olivia Rodrigo;brutal|Olivia Rodrigo;bad idea right?|Olivia Rodrigo;get him back!|Olivia Rodrigo;
Anti-Hero|Taylor Swift;Shake It Off|Taylor Swift;Blank Space|Taylor Swift;Love Story|Taylor Swift;Cruel Summer|Taylor Swift;Cardigan|Taylor Swift;Willow|Taylor Swift;Lover|Taylor Swift;Bad Blood|Taylor Swift;Look What You Made Me Do|Taylor Swift;You Belong With Me|Taylor Swift;All Too Well|Taylor Swift;Fortnight|Taylor Swift;I Can Do It With a Broken Heart|Taylor Swift;Down Bad|Taylor Swift;Style|Taylor Swift;Delicate|Taylor Swift;Karma|Taylor Swift;ME!|Taylor Swift;
Flowers|Miley Cyrus;Wrecking Ball|Miley Cyrus;Party in the U.S.A.|Miley Cyrus;Midnight Sky|Miley Cyrus;Used To Be Young|Miley Cyrus;We Can't Stop|Miley Cyrus;Jaded|Miley Cyrus;
Senorita|Shawn Mendes;Treat You Better|Shawn Mendes;There's Nothing Holdin' Me Back|Shawn Mendes;Stitches|Shawn Mendes;Wonder|Shawn Mendes;If I Can't Have You|Shawn Mendes;In My Blood|Shawn Mendes;
Wolves|Selena Gomez;Lose You to Love Me|Selena Gomez;Same Old Love|Selena Gomez;Hands to Myself|Selena Gomez;Good For You|Selena Gomez;Rare|Selena Gomez;Bad Liar|Selena Gomez;
Roar|Katy Perry;Firework|Katy Perry;Dark Horse|Katy Perry;Teenage Dream|Katy Perry;California Gurls|Katy Perry;Hot n Cold|Katy Perry;I Kissed a Girl|Katy Perry;
Thank U, Next|Ariana Grande;7 rings|Ariana Grande;No Tears Left to Cry|Ariana Grande;Into You|Ariana Grande;Side to Side|Ariana Grande;Problem|Ariana Grande;Break Free|Ariana Grande;Dangerous Woman|Ariana Grande;Positions|Ariana Grande;34+35|Ariana Grande;we can't be friends|Ariana Grande;God Is a Woman|Ariana Grande;One Last Time|Ariana Grande;yes, and?|Ariana Grande;
Say So|Doja Cat;Paint The Town Red|Doja Cat;Kiss Me More|Doja Cat;Need to Know|Doja Cat;Streets|Doja Cat;Woman|Doja Cat;Attention|Doja Cat;Agora Hills|Doja Cat;
Espresso|Sabrina Carpenter;Please Please Please|Sabrina Carpenter;Feather|Sabrina Carpenter;Taste|Sabrina Carpenter;Nonsense|Sabrina Carpenter;Bed Chem|Sabrina Carpenter;
Beautiful Things|Benson Boone;In the Stars|Benson Boone;Slow It Down|Benson Boone;Ghost Town|Benson Boone;
A Bar Song (Tipsy)|Shaboozey;Good Luck, Babe!|Chappell Roan;HOT TO GO!|Chappell Roan;Red Wine Supernova|Chappell Roan;Pink Pony Club|Chappell Roan;
Too Sweet|Hozier;Take Me to Church|Hozier;Someone New|Hozier;
Halo|Beyoncé;Crazy in Love|Beyoncé;Single Ladies|Beyoncé;TEXAS HOLD 'EM|Beyoncé;Irreplaceable|Beyoncé;Run the World (Girls)|Beyoncé;Formation|Beyoncé;Cuff It|Beyoncé;If I Were a Boy|Beyoncé;
Umbrella|Rihanna;Diamonds|Rihanna;Work|Rihanna;We Found Love|Rihanna;Stay|Rihanna;Disturbia|Rihanna;Needed Me|Rihanna;Love on the Brain|Rihanna;Only Girl (In the World)|Rihanna;What's My Name?|Rihanna;Rude Boy|Rihanna;S&M|Rihanna;
Moves Like Jagger|Maroon 5;Sugar|Maroon 5;Payphone|Maroon 5;She Will Be Loved|Maroon 5;Girls Like You|Maroon 5;Memories|Maroon 5;Animals|Maroon 5;Cold|Maroon 5;This Love|Maroon 5;
Cheap Thrills|Sia;Chandelier|Sia;Elastic Heart|Sia;Unstoppable|Sia;Snowman|Sia;Titanium|Sia;
Closer|The Chainsmokers;Something Just Like This|The Chainsmokers;Don't Let Me Down|The Chainsmokers;Roses|The Chainsmokers;
Wake Me Up|Avicii;Hey Brother|Avicii;Levels|Avicii;The Nights|Avicii;Waiting For Love|Avicii;
Faded|Alan Walker;Alone|Alan Walker;Sing Me to Sleep|Alan Walker;Darkside|Alan Walker;
Titanium|David Guetta;Without You|David Guetta;Memories|David Guetta;Hey Mama|David Guetta;Sexy Bitch|David Guetta;I'm Good (Blue)|David Guetta;
Believer|Imagine Dragons;Thunder|Imagine Dragons;Radioactive|Imagine Dragons;Demons|Imagine Dragons;Enemy|Imagine Dragons;Bones|Imagine Dragons;Whatever It Takes|Imagine Dragons;
Counting Stars|OneRepublic;Apologize|OneRepublic;Secrets|OneRepublic;I Lived|OneRepublic;
Viva La Vida|Coldplay;Yellow|Coldplay;Fix You|Coldplay;The Scientist|Coldplay;Hymn for the Weekend|Coldplay;Paradise|Coldplay;A Sky Full of Stars|Coldplay;Something Just Like This|Coldplay;Adventure of a Lifetime|Coldplay;

-- POP 2000s
Since U Been Gone|Kelly Clarkson;Because of You|Kelly Clarkson;Stronger (What Doesn't Kill You)|Kelly Clarkson;Behind These Hazel Eyes|Kelly Clarkson;
Toxic|Britney Spears;...Baby One More Time|Britney Spears;Oops!... I Did It Again|Britney Spears;Womanizer|Britney Spears;Gimme More|Britney Spears;
Bye Bye Bye|NSYNC;It's Gonna Be Me|NSYNC;
I Want It That Way|Backstreet Boys;Everybody (Backstreet's Back)|Backstreet Boys;As Long as You Love Me|Backstreet Boys;
Hips Don't Lie|Shakira;Waka Waka|Shakira;Chantaje|Shakira;La Tortura|Shakira;Beautiful Liar|Shakira;Try Everything|Shakira;Whenever, Wherever|Shakira;
Hollaback Girl|Gwen Stefani;Rich Girl|Gwen Stefani;The Sweet Escape|Gwen Stefani;
Bootylicious|Destiny's Child;Survivor|Destiny's Child;Say My Name|Destiny's Child;
I'm Like a Bird|Nelly Furtado;Promiscuous|Nelly Furtado;Maneater|Nelly Furtado;Say It Right|Nelly Furtado;
Get the Party Started|P!nk;So What|P!nk;Raise Your Glass|P!nk;Just Give Me a Reason|P!nk;Try|P!nk;What About Us|P!nk;
Beautiful|Christina Aguilera;Fighter|Christina Aguilera;Genie in a Bottle|Christina Aguilera;Dirrty|Christina Aguilera;
Sk8er Boi|Avril Lavigne;Complicated|Avril Lavigne;I'm with You|Avril Lavigne;Girlfriend|Avril Lavigne;
Mr. Brightside|The Killers;Somebody Told Me|The Killers;Human|The Killers;
Boulevard of Broken Dreams|Green Day;American Idiot|Green Day;Wake Me Up When September Ends|Green Day;21 Guns|Green Day;Basket Case|Green Day;
In Too Deep|Sum 41;Fat Lip|Sum 41;The Hell Song|Sum 41;
Sugar, We're Goin Down|Fall Out Boy;Thnks fr th Mmrs|Fall Out Boy;Centuries|Fall Out Boy;Uma Thurman|Fall Out Boy;
I Write Sins Not Tragedies|Panic! At The Disco;High Hopes|Panic! At The Disco;Death of a Bachelor|Panic! At The Disco;
Welcome to the Black Parade|My Chemical Romance;I'm Not Okay (I Promise)|My Chemical Romance;Teenagers|My Chemical Romance;Helena|My Chemical Romance;
Numb|Linkin Park;In the End|Linkin Park;Faint|Linkin Park;Crawling|Linkin Park;Breaking the Habit|Linkin Park;Somewhere I Belong|Linkin Park;What I've Done|Linkin Park;Bleed It Out|Linkin Park;
Bring Me to Life|Evanescence;My Immortal|Evanescence;Going Under|Evanescence;
Chop Suey!|System of a Down;Toxicity|System of a Down;Aerials|System of a Down;B.Y.O.B.|System of a Down;
Last Resort|Papa Roach;Scars|Papa Roach;
Headstrong|Trapt;
Blurry|Puddle of Mudd;
How You Remind Me|Nickelback;Photograph|Nickelback;Rockstar|Nickelback;Far Away|Nickelback;
It's My Life|Bon Jovi;Livin' on a Prayer|Bon Jovi;Always|Bon Jovi;You Give Love a Bad Name|Bon Jovi;

-- POP 90s
Wannabe|Spice Girls;2 Become 1|Spice Girls;Spice Up Your Life|Spice Girls;
No Scrubs|TLC;Waterfalls|TLC;Unpretty|TLC;
I Will Always Love You|Whitney Houston;I Wanna Dance with Somebody|Whitney Houston;Run to You|Whitney Houston;
Vogue|Madonna;Like a Prayer|Madonna;Material Girl|Madonna;Hung Up|Madonna;Frozen|Madonna;Ray of Light|Madonna;
Nothing Compares 2 U|Sinéad O'Connor;
Smells Like Teen Spirit|Nirvana;Come As You Are|Nirvana;Lithium|Nirvana;Heart-Shaped Box|Nirvana;In Bloom|Nirvana;
Black Hole Sun|Soundgarden;
Jeremy|Pearl Jam;Alive|Pearl Jam;Even Flow|Pearl Jam;Black|Pearl Jam;
Creep|Radiohead;Karma Police|Radiohead;No Surprises|Radiohead;High and Dry|Radiohead;
Wonderwall|Oasis;Champagne Supernova|Oasis;Don't Look Back in Anger|Oasis;
Song 2|Blur;Girls & Boys|Blur;
Common People|Pulp;
Bitter Sweet Symphony|The Verve;
Zombie|The Cranberries;Linger|The Cranberries;Dreams|The Cranberries;
Iris|Goo Goo Dolls;Slide|Goo Goo Dolls;
Torn|Natalie Imbruglia;
Kiss Me|Sixpence None the Richer;
Friday I'm in Love|The Cure;Lovesong|The Cure;Just Like Heaven|The Cure;
Losing My Religion|R.E.M.;Everybody Hurts|R.E.M.;Man on the Moon|R.E.M.;
Under the Bridge|Red Hot Chili Peppers;Californication|Red Hot Chili Peppers;Scar Tissue|Red Hot Chili Peppers;Give It Away|Red Hot Chili Peppers;Otherside|Red Hot Chili Peppers;
Sabotage|Beastie Boys;Intergalactic|Beastie Boys;Fight for Your Right|Beastie Boys;

-- POP 80s
Billie Jean|Michael Jackson;Beat It|Michael Jackson;Thriller|Michael Jackson;Smooth Criminal|Michael Jackson;Bad|Michael Jackson;Black or White|Michael Jackson;Man in the Mirror|Michael Jackson;The Way You Make Me Feel|Michael Jackson;Remember the Time|Michael Jackson;
Purple Rain|Prince;When Doves Cry|Prince;Kiss|Prince;1999|Prince;Little Red Corvette|Prince;
Like a Virgin|Madonna;
Sweet Dreams (Are Made of This)|Eurythmics;Here Comes the Rain Again|Eurythmics;
Tainted Love|Soft Cell;
Take On Me|a-ha;
Everybody Wants to Rule the World|Tears for Fears;Shout|Tears for Fears;
Africa|Toto;Rosanna|Toto;
Don't Stop Believin'|Journey;Any Way You Want It|Journey;Open Arms|Journey;Separate Ways|Journey;
Welcome to the Jungle|Guns N' Roses;Sweet Child O' Mine|Guns N' Roses;Paradise City|Guns N' Roses;November Rain|Guns N' Roses;Patience|Guns N' Roses;
Back In Black|AC/DC;Highway to Hell|AC/DC;Thunderstruck|AC/DC;You Shook Me All Night Long|AC/DC;T.N.T.|AC/DC;
Pour Some Sugar on Me|Def Leppard;Photograph|Def Leppard;
Jump|Van Halen;Panama|Van Halen;Hot for Teacher|Van Halen;
Eye of the Tiger|Survivor;
Girls Just Want to Have Fun|Cyndi Lauper;Time After Time|Cyndi Lauper;True Colors|Cyndi Lauper;
Walk Like an Egyptian|The Bangles;Eternal Flame|The Bangles;
Our House|Madness;
Dancing Queen|ABBA;Mamma Mia|ABBA;Gimme! Gimme! Gimme!|ABBA;Take a Chance on Me|ABBA;Waterloo|ABBA;
Stayin' Alive|Bee Gees;How Deep Is Your Love|Bee Gees;Night Fever|Bee Gees;
September|Earth, Wind & Fire;Boogie Wonderland|Earth, Wind & Fire;
I Will Survive|Gloria Gaynor;
Ring My Bell|Anita Ward;
Don't You Want Me|The Human League;
I Ran (So Far Away)|A Flock of Seagulls;
Blue Monday|New Order;

-- POP 60s-70s
Bohemian Rhapsody|Queen;We Will Rock You|Queen;Don't Stop Me Now|Queen;Another One Bites the Dust|Queen;Under Pressure|Queen;Somebody to Love|Queen;We Are the Champions|Queen;Killer Queen|Queen;
Hotel California|Eagles;Take It Easy|Eagles;Desperado|Eagles;Life in the Fast Lane|Eagles;
Stairway to Heaven|Led Zeppelin;Kashmir|Led Zeppelin;Whole Lotta Love|Led Zeppelin;Black Dog|Led Zeppelin;Immigrant Song|Led Zeppelin;
Hey Jude|The Beatles;Let It Be|The Beatles;Come Together|The Beatles;Here Comes the Sun|The Beatles;Yesterday|The Beatles;A Day in the Life|The Beatles;Something|The Beatles;Blackbird|The Beatles;In My Life|The Beatles;
Paint It Black|The Rolling Stones;(I Can't Get No) Satisfaction|The Rolling Stones;Sympathy for the Devil|The Rolling Stones;Gimme Shelter|The Rolling Stones;Angie|The Rolling Stones;
Brown Sugar|The Rolling Stones;
Light My Fire|The Doors;Riders on the Storm|The Doors;People Are Strange|The Doors;
Purple Haze|Jimi Hendrix;All Along the Watchtower|Jimi Hendrix;Voodoo Child|Jimi Hendrix;Hey Joe|Jimi Hendrix;
Fortunate Son|Creedence Clearwater Revival;Proud Mary|Creedence Clearwater Revival;Bad Moon Rising|Creedence Clearwater Revival;
Born to Run|Bruce Springsteen;Dancing in the Dark|Bruce Springsteen;Thunder Road|Bruce Springsteen;
Imagine|John Lennon;Jealous Guy|John Lennon;
What's Going On|Marvin Gaye;Let's Get It On|Marvin Gaye;Sexual Healing|Marvin Gaye;
Superstition|Stevie Wonder;Isn't She Lovely|Stevie Wonder;Sir Duke|Stevie Wonder;Signed, Sealed, Delivered|Stevie Wonder;
Respect|Aretha Franklin;Think|Aretha Franklin;I Say a Little Prayer|Aretha Franklin;
I Heard It Through the Grapevine|Marvin Gaye;
My Girl|The Temptations;Ain't Too Proud to Beg|The Temptations;
I Want You Back|The Jackson 5;ABC|The Jackson 5;
Papa's Got a Brand New Bag|James Brown;I Got You (I Feel Good)|James Brown;

-- HIP-HOP 2010s-2020s
SICKO MODE|Travis Scott;goosebumps|Travis Scott;HIGHEST IN THE ROOM|Travis Scott;FE!N|Travis Scott;MY EYES|Travis Scott;Butterfly Effect|Travis Scott;Antidote|Travis Scott;90210|Travis Scott;
God's Plan|Drake;Hotline Bling|Drake;One Dance|Drake;In My Feelings|Drake;Nice For What|Drake;Started From the Bottom|Drake;Rich Flex|Drake;Jimmy Cooks|Drake;First Person Shooter|Drake;Nokia|Drake;IDGAF|Drake;Rich Baby Daddy|Drake;Marvins Room|Drake;Headlines|Drake;
HUMBLE.|Kendrick Lamar;Alright|Kendrick Lamar;DNA.|Kendrick Lamar;Money Trees|Kendrick Lamar;Swimming Pools|Kendrick Lamar;Not Like Us|Kendrick Lamar;King Kunta|Kendrick Lamar;Luther|Kendrick Lamar;Squabble Up|Kendrick Lamar;TV Off|Kendrick Lamar;m.A.A.d city|Kendrick Lamar;Bitch, Don't Kill My Vibe|Kendrick Lamar;
Lose Yourself|Eminem;Without Me|Eminem;Stan|Eminem;The Real Slim Shady|Eminem;Rap God|Eminem;Till I Collapse|Eminem;Mockingbird|Eminem;Love The Way You Lie|Eminem;Not Afraid|Eminem;My Name Is|Eminem;Superman|Eminem;River|Eminem;
In Da Club|50 Cent;Candy Shop|50 Cent;Many Men|50 Cent;21 Questions|50 Cent;
Sunflower|Post Malone;Circles|Post Malone;Rockstar|Post Malone;Better Now|Post Malone;Congratulations|Post Malone;White Iverson|Post Malone;I Like You|Post Malone;Chemical|Post Malone;I Had Some Help|Post Malone;
WAP|Cardi B;Up|Cardi B;Bodak Yellow|Cardi B;I Like It|Cardi B;Please Me|Cardi B;
Lucid Dreams|Juice WRLD;All Girls Are the Same|Juice WRLD;Robbery|Juice WRLD;Wishing Well|Juice WRLD;
XO Tour Llif3|Lil Uzi Vert;Just Wanna Rock|Lil Uzi Vert;The Way Life Goes|Lil Uzi Vert;
Moonlight|XXXTENTACION;SAD!|XXXTENTACION;Jocelyn Flores|XXXTENTACION;Fuck Love|XXXTENTACION;changes|XXXTENTACION;Look At Me!|XXXTENTACION;
Bad and Boujee|Migos;Walk It Talk It|Migos;Stir Fry|Migos;
Mo Bamba|Sheck Wes;
Old Town Road|Lil Nas X;MONTERO|Lil Nas X;Industry Baby|Lil Nas X;Thats What I Want|Lil Nas X;
First Class|Jack Harlow;Lovin On Me|Jack Harlow;
The Box|Roddy Ricch;
ROCKSTAR|DaBaby;
Super Gremlin|Kodak Black;
Wait For U|Future;
Like That|Future;
Snooze|SZA;Kill Bill|SZA;Good Days|SZA;Shirt|SZA;
Creepin'|Metro Boomin;
Favorite Song|Toosii;
Sticky|Tyler, The Creator;Like Him|Tyler, The Creator;
Anxiety|Doechii;
Sailor Song|Gigi Perez;
Million Dollar Baby|Tommy Richman;

-- HIP-HOP 90s-2000s
Juicy|The Notorious B.I.G.;Big Poppa|The Notorious B.I.G.;Hypnotize|The Notorious B.I.G.;Mo Money Mo Problems|The Notorious B.I.G.;
Nuthin' but a 'G' Thang|Dr. Dre;Still D.R.E.|Dr. Dre;The Next Episode|Dr. Dre;California Love|2Pac;Changes|2Pac;Dear Mama|2Pac;Hit 'Em Up|2Pac;Ambitionz Az a Ridah|2Pac;
C.R.E.A.M.|Wu-Tang Clan;Protect Ya Neck|Wu-Tang Clan;
Ms. Jackson|OutKast;Hey Ya!|OutKast;Rosa Parks|OutKast;So Fresh, So Clean|OutKast;
Gold Digger|Kanye West;Stronger|Kanye West;Heartless|Kanye West;All of the Lights|Kanye West;Runaway|Kanye West;Power|Kanye West;Can't Tell Me Nothing|Kanye West;Flashing Lights|Kanye West;Bound 2|Kanye West;Famous|Kanye West;Black Skinhead|Kanye West;
Empire State of Mind|Jay-Z;99 Problems|Jay-Z;Hard Knock Life|Jay-Z;Ni**as in Paris|Jay-Z;
Ridin'|Chamillionaire;
Hate It or Love It|The Game;
Drop It Like It's Hot|Snoop Dogg;Gin and Juice|Snoop Dogg;Beautiful|Snoop Dogg;
Lean Back|Terror Squad;
Get Ur Freak On|Missy Elliott;Work It|Missy Elliott;Lose Control|Missy Elliott;
Hot in Herre|Nelly;Dilemma|Nelly;Ride wit Me|Nelly;
U Got It Bad|Usher;Yeah!|Usher;Burn|Usher;Confessions Part II|Usher;My Boo|Usher;
So Sick|Ne-Yo;Miss Independent|Ne-Yo;Closer|Ne-Yo;
Pony|Ginuwine;
I'll Make Love to You|Boyz II Men;End of the Road|Boyz II Men;On Bended Knee|Boyz II Men;Water Runs Dry|Boyz II Men;
This Is How We Do It|Montell Jordan;
Return of the Mack|Mark Morrison;
No Diggity|Blackstreet;
Thong Song|Sisqó;

-- ROCK / METAL
Master of Puppets|Metallica;Enter Sandman|Metallica;Nothing Else Matters|Metallica;One|Metallica;Fade to Black|Metallica;For Whom the Bell Tolls|Metallica;Seek & Destroy|Metallica;
Paranoid|Black Sabbath;Iron Man|Black Sabbath;War Pigs|Black Sabbath;Crazy Train|Ozzy Osbourne;
Ace of Spades|Motörhead;
Killing in the Name|Rage Against the Machine;Guerrilla Radio|Rage Against the Machine;
Down with the Sickness|Disturbed;The Sound of Silence|Disturbed;Stricken|Disturbed;
Duality|Slipknot;Psychosocial|Slipknot;Wait and Bleed|Slipknot;Before I Forget|Slipknot;
The Trooper|Iron Maiden;Run to the Hills|Iron Maiden;Fear of the Dark|Iron Maiden;Number of the Beast|Iron Maiden;
Smoke on the Water|Deep Purple;Highway Star|Deep Purple;
Born to Be Wild|Steppenwolf;
Tom Sawyer|Rush;Limelight|Rush;
Carry On Wayward Son|Kansas;Dust in the Wind|Kansas;
More Than a Feeling|Boston;
Free Bird|Lynyrd Skynyrd;Sweet Home Alabama|Lynyrd Skynyrd;
Wish You Were Here|Pink Floyd;Comfortably Numb|Pink Floyd;Another Brick in the Wall|Pink Floyd;Money|Pink Floyd;Time|Pink Floyd;
The Sound of Silence|Simon & Garfunkel;Mrs. Robinson|Simon & Garfunkel;Bridge over Troubled Water|Simon & Garfunkel;
House of the Rising Sun|The Animals;

-- COUNTRY
Last Night|Morgan Wallen;Whiskey Glasses|Morgan Wallen;You Proof|Morgan Wallen;Thinkin' Bout Me|Morgan Wallen;Wasted on You|Morgan Wallen;
Stick Season|Noah Kahan;Dial Drunk|Noah Kahan;Northern Attitude|Noah Kahan;Homesick|Noah Kahan;
Cruise|Florida Georgia Line;H.O.L.Y.|Florida Georgia Line;
Body Like a Back Road|Sam Hunt;
Meant to Be|Bebe Rexha;
Before He Cheats|Carrie Underwood;Jesus, Take the Wheel|Carrie Underwood;Blown Away|Carrie Underwood;
Need You Now|Lady A;
Tequila|Dan + Shay;Speechless|Dan + Shay;10,000 Hours|Dan + Shay;
God Gave Me You|Blake Shelton;Honey Bee|Blake Shelton;God's Country|Blake Shelton;
Live Like You Were Dying|Tim McGraw;Humble and Kind|Tim McGraw;
Friends in Low Places|Garth Brooks;The Dance|Garth Brooks;
Ring of Fire|Johnny Cash;Folsom Prison Blues|Johnny Cash;Hurt|Johnny Cash;
Take Me Home, Country Roads|John Denver;
Forever and Ever, Amen|Randy Travis;
I Walk the Line|Johnny Cash;
Jolene|Dolly Parton;9 to 5|Dolly Parton;
Man! I Feel Like a Woman!|Shania Twain;You're Still the One|Shania Twain;
On the Road Again|Willie Nelson;
Coal Miner's Daughter|Loretta Lynn;

-- LATIN
Despacito|Luis Fonsi;Mi Gente|J Balvin;Taki Taki|DJ Snake;Bailando|Enrique Iglesias;Danza Kuduro|Don Omar;Vivir Mi Vida|Marc Anthony;La Bicicleta|Carlos Vives;Propuesta Indecente|Romeo Santos;Havana|Camila Cabello;
Gasolina|Daddy Yankee;Lo Que Pasó, Pasó|Daddy Yankee;Con Calma|Daddy Yankee;Dura|Daddy Yankee;
Tusa|Karol G;PROVENZA|Karol G;Bichota|Karol G;TQG|Karol G;
MAMIII|Becky G;Mayores|Becky G;
Callaíta|Bad Bunny;Tití Me Preguntó|Bad Bunny;Yonaguni|Bad Bunny;Dakiti|Bad Bunny;Me Porto Bonito|Bad Bunny;Ojitos Lindos|Bad Bunny;Monaco|Bad Bunny;Si Veo a Tu Mamá|Bad Bunny;
La Canción|J Balvin;Ay Vamos|J Balvin;Morado|J Balvin;
Otro Trago|Sech;
Pepas|Farruko;
Todo de Ti|Rauw Alejandro;
La Curiosidad|Jay Wheeler;
Pareja del Año|Sebastián Yatra;

-- K-POP
Dynamite|BTS;Butter|BTS;Boy With Luv|BTS;Spring Day|BTS;FAKE LOVE|BTS;Blood Sweat & Tears|BTS;IDOL|BTS;ON|BTS;Black Swan|BTS;Life Goes On|BTS;Permission to Dance|BTS;Mic Drop|BTS;Run BTS|BTS;Fire|BTS;Dope|BTS;
How You Like That|BLACKPINK;DDU-DU DDU-DU|BLACKPINK;Kill This Love|BLACKPINK;Pink Venom|BLACKPINK;Shut Down|BLACKPINK;Lovesick Girls|BLACKPINK;Boombayah|BLACKPINK;As If It's Your Last|BLACKPINK;Playing With Fire|BLACKPINK;Whistle|BLACKPINK;
Gangnam Style|PSY;Gentleman|PSY;That That|PSY;
Hype Boy|NewJeans;OMG|NewJeans;Ditto|NewJeans;Super Shy|NewJeans;Attention|NewJeans;Cookie|NewJeans;
Supernova|aespa;Next Level|aespa;Savage|aespa;Whiplash|aespa;Drama|aespa;Spicy|aespa;
Magnetic|ILLIT;ANTIFRAGILE|LE SSERAFIM;UNFORGIVEN|LE SSERAFIM;EASY|LE SSERAFIM;Perfect Night|LE SSERAFIM;Smart|LE SSERAFIM;
Fancy|TWICE;TT|TWICE;Likey|TWICE;What is Love?|TWICE;The Feels|TWICE;SET ME FREE|TWICE;Cheer Up|TWICE;Feel Special|TWICE;
LOCO|ITZY;WANNABE|ITZY;DALLA DALLA|ITZY;UNTOUCHABLE|ITZY;
God Menu|Stray Kids;MANIAC|Stray Kids;S-Class|Stray Kids;Thunderous|Stray Kids;Back Door|Stray Kids;
MONEY|Lisa;LALISA|Lisa;Rockstar|Lisa;New Woman|Lisa;
SOLO|Jennie;You & Me|Jennie;
Love Dive|IVE;After LIKE|IVE;I AM|IVE;ELEVEN|IVE;Baddie|IVE;
TOMBOY|(G)I-DLE;Queencard|(G)I-DLE;Nxde|(G)I-DLE;

-- EDM / DANCE
Strobe|deadmau5;Ghosts 'n' Stuff|deadmau5;Raise Your Weapon|deadmau5;
Lean On|Major Lazer;Cold Water|Major Lazer;Light It Up|Major Lazer;
Cheerleader|OMI;
Watch Me (Whip/Nae Nae)|Silentó;
Turn Down for What|DJ Snake;Let Me Love You|DJ Snake;
Animals|Martin Garrix;In the Name of Love|Martin Garrix;Scared to Be Lonely|Martin Garrix;
Bangarang|Skrillex;Scary Monsters and Nice Sprites|Skrillex;Where Are Ü Now|Skrillex;
Clarity|Zedd;The Middle|Zedd;Stay|Zedd;Beautiful Now|Zedd;
Rather Be|Clean Bandit;Symphony|Clean Bandit;Rockabye|Clean Bandit;
This Is What You Came For|Calvin Harris;Summer|Calvin Harris;Feel So Close|Calvin Harris;We Found Love|Calvin Harris;
Don't You Worry Child|Swedish House Mafia;Save the World|Swedish House Mafia;
Sun Is Shining|Axwell /\ Ingrosso;
One Kiss|Calvin Harris;
Losing It|FISHER;
Rumble|Skrillex;

-- INDIE / ALTERNATIVE
Riptide|Vance Joy;Mess Is Mine|Vance Joy;
Ho Hey|The Lumineers;Ophelia|The Lumineers;Cleopatra|The Lumineers;
Home|Edward Sharpe & The Magnetic Zeros;
Pumped Up Kicks|Foster the People;Sit Next to Me|Foster the People;
Safe and Sound|Capital Cities;
Pompeii|Bastille;Happier|Bastille;Bad Blood|Bastille;
Somebody That I Used to Know|Gotye;
Electric Feel|MGMT;Kids|MGMT;Time to Pretend|MGMT;
Take a Walk|Passion Pit;
Little Talks|Of Monsters and Men;
Mountain Sound|Of Monsters and Men;
Dog Days Are Over|Florence + The Machine;Shake It Out|Florence + The Machine;
The Less I Know the Better|Tame Impala;Elephant|Tame Impala;Borderline|Tame Impala;
Do I Wanna Know?|Arctic Monkeys;R U Mine?|Arctic Monkeys;505|Arctic Monkeys;Fluorescent Adolescent|Arctic Monkeys;Why'd You Only Call Me When You're High?|Arctic Monkeys;
Take Me Out|Franz Ferdinand;
Seven Nation Army|The White Stripes;Icky Thump|The White Stripes;
Feel It Still|Portugal. The Man;
Tongue Tied|Grouplove;
We Are Young|fun.;Some Nights|fun.;Carry On|fun.;
Sweater Weather|The Neighbourhood;Daddy Issues|The Neighbourhood;
Cigarette Daydreams|Cage the Elephant;Ain't No Rest for the Wicked|Cage the Elephant;
Buddy Holly|Weezer;Say It Ain't So|Weezer;Island in the Sun|Weezer;Hash Pipe|Weezer;
Last Nite|The Strokes;Reptilia|The Strokes;Someday|The Strokes;

-- CLASSIC ROCK / 70s
Won't Get Fooled Again|The Who;Baba O'Riley|The Who;Pinball Wizard|The Who;
Layla|Derek and the Dominos;
Dream On|Aerosmith;Walk This Way|Aerosmith;I Don't Want to Miss a Thing|Aerosmith;Crazy|Aerosmith;
Roxanne|The Police;Every Breath You Take|The Police;Message in a Bottle|The Police;Every Little Thing She Does Is Magic|The Police;
Life on Mars?|David Bowie;Heroes|David Bowie;Space Oddity|David Bowie;Ziggy Stardust|David Bowie;Starman|David Bowie;Rebel Rebel|David Bowie;Changes|David Bowie;

-- SOUL / MOTOWN
Higher Ground|Stevie Wonder;You Are the Sunshine of My Life|Stevie Wonder;
Ain't No Mountain High Enough|Marvin Gaye;
Get Ready|The Temptations;
I'll Be There|The Jackson 5;
Stand by Me|Ben E. King;
Under the Boardwalk|The Drifters;
Shout|The Isley Brothers;
Midnight Train to Georgia|Gladys Knight & The Pips;
Ain't Nobody|Chaka Khan;
Killing Me Softly with His Song|Roberta Flack;

-- VIRAL / 2020s
Golden|HUNTR/X;Soda Pop|Saja Boys;How It's Done|HUNTR/X;
ordinary|Alex Warren;
Messy|Lola Young;
APT.|ROSÉ;
I Had Some Help|Post Malone;
Million Dollar Baby|Tommy Richman;
Espresso|Sabrina Carpenter;
A Bar Song (Tipsy)|Shaboozey;
Good Luck, Babe!|Chappell Roan;
Not Like Us|Kendrick Lamar;
Too Sweet|Hozier;
Like That|Future;
yes, and?|Ariana Grande;
Beautiful Things|Benson Boone;
TEXAS HOLD 'EM|Beyoncé;
Lovin On Me|Jack Harlow;
Water|Tyla;
greedy|Tate McRae;exes|Tate McRae;
Cupid|FIFTY FIFTY;
Calm Down|Rema;
Kill Bill|SZA;
Die With A Smile|Bruno Mars;
BIRDS OF A FEATHER|Billie Eilish;
Sailor Song|Gigi Perez;
Timeless|The Weeknd;
Sticky|Tyler, The Creator;
Anxiety|Doechii;
Luther|Kendrick Lamar;
Sao Paulo|The Weeknd;
Nokia|Drake;

-- 60s / 70s CLASSICS
All You Need Is Love|The Beatles;
You Can't Always Get What You Want|The Rolling Stones;
Break On Through|The Doors;
California Dreamin'|The Mamas & The Papas;
Monday, Monday|The Mamas & The Papas;
Good Vibrations|The Beach Boys;Wouldn't It Be Nice|The Beach Boys;God Only Knows|The Beach Boys;Surfin' U.S.A.|The Beach Boys;California Girls|The Beach Boys;
My Generation|The Who;
Sunshine of Your Love|Cream;
White Room|Cream;
Piece of My Heart|Janis Joplin;
Me and Bobby McGee|Janis Joplin;
How Will I Know|Whitney Houston;
Papa Don't Preach|Madonna;
]]

local Catalog = {}
local CatalogByKey = {}
local AudioMap = {}
local AUDIO_MAP_PATH = "CRYPTIX_Configs/audio_ids.json"

local function keyOf(title, artist)
    return (title .. "|" .. (artist or "Unknown")):lower()
end

local function loadAudioMap()
    if not hasFileApi() then return end
    pcall(function()
        if isfile(AUDIO_MAP_PATH) then
            local ok, data = pcall(function()
                return HttpService:JSONDecode(readfile(AUDIO_MAP_PATH))
            end)
            if ok and type(data) == "table" then
                for k, v in pairs(data) do AudioMap[k] = v end
            end
        end
    end)
end

local function saveAudioMap()
    if not hasFileApi() then return end
    pcall(function()
        ensureFolder()
        writefile(AUDIO_MAP_PATH, HttpService:JSONEncode(AudioMap))
    end)
end

local function buildCatalog()
    for line in CATALOG_RAW:gmatch("[^;\n]+") do
        line = line:gsub("^%s+", ""):gsub("%s+$", "")
        if line ~= "" and line:sub(1, 2) ~= "--" then
            local t, a = line:match("^(.-)|(.+)$")
            if t and a and t ~= "" then
                local k = keyOf(t, a)
                if not CatalogByKey[k] then
                    local entry = { title = t, artist = a, key = k }
                    table.insert(Catalog, entry)
                    CatalogByKey[k] = entry
                end
            end
        end
    end
    table.sort(Catalog, function(a, b) return a.title:lower() < b.title:lower() end)
end

loadAudioMap()
buildCatalog()

local function resolveAudioId(title, artist)
    local k = keyOf(title, artist)
    local id = AudioMap[k]
    if id and id ~= "" then return id end
    for ck, v in pairs(AudioMap) do
        local ct = ck:match("^(.-)|")
        if ct and ct == title:lower() and v and v ~= "" then return v end
    end
    return nil
end

local function normalizeAudioId(id)
    if not id then return nil end
    id = tostring(id):gsub("%s", "")
    if id == "" then return nil end
    if id:match("^rbxassetid://") then return id end
    if id:match("^%d+$") then return "rbxassetid://" .. id end
    return nil
end

local function parseSpotifyUrl(url)
    if type(url) ~= "string" then return nil, nil end
    url = url:gsub("%s", "")

    local uriKind, uriId = url:match("spotify:(%a+):([%w]+)")
    if uriKind then
        uriKind = uriKind:lower()
        if uriKind == "track" or uriKind == "album" or uriKind == "playlist" then
            return uriKind, uriId
        end
    end

    local uKind, uId = url:match("/(track|album|playlist)/([%w]+)")
    if uKind then return uKind:lower(), uId end

    return nil, nil
end

local function fetchTrackViaOEmbed(trackId)
    local trackUrl = "https://open.spotify.com/track/" .. trackId
    local encoded = trackUrl:gsub("([^%w])", function(c)
        return string.format("%%%02X", string.byte(c))
    end)
    local body = httpGet("https://open.spotify.com/oembed?url=" .. encoded)
    if not body then return nil end
    local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
    if not ok or type(data) ~= "table" then return nil end
    local title = data.title
    local artist = data.author_name or "Unknown"
    if not title then return nil end
    title = title:gsub("^%s+", ""):gsub("%s+$", "")
    return { title = title, artist = artist }
end

local function fetchTrackListViaEmbed(kind, id)
    local html = httpGet(("https://open.spotify.com/embed/%s/%s"):format(kind, id))
    if not html then return {} end
    local jsonStr = html:match('<script id="__NEXT_DATA__" type="application/json">(.-)</script>')
    if not jsonStr then return {} end
    local ok, data = pcall(function() return HttpService:JSONDecode(jsonStr) end)
    if not ok or type(data) ~= "table" then return {} end

    local tracks = {}
    local function dig(tbl)
        if type(tbl) ~= "table" then return end
        if type(tbl.trackList) == "table" then
            for _, t in ipairs(tbl.trackList) do
                if type(t) == "table" then
                    local title = t.title or t.name
                    local artist = t.subtitle or t.artist
                    if title and title ~= "" then
                        table.insert(tracks, { title = title, artist = artist or "Unknown" })
                    end
                end
            end
        end
        for k, v in pairs(tbl) do
            if type(v) == "table" and k ~= "trackList" then dig(v) end
        end
    end
    dig(data)
    return tracks
end

local function resolveSpotifyUrl(url)
    local kind, id = parseSpotifyUrl(url)
    if not kind then return nil, "Not a valid Spotify URL." end
    if kind == "track" then
        local t = fetchTrackViaOEmbed(id)
        if not t then return nil, "Could not resolve track." end
        return { t }
    end
    local list = fetchTrackListViaEmbed(kind, id)
    if #list == 0 then return nil, "Could not read track list." end
    return list
end

-- ════════════════════════════════════════════════════════════════════
--  MUSIC PLAYER
-- ════════════════════════════════════════════════════════════════════

local MusicPlayer = {
    Playing = false, CurrentIndex = 0, CurrentSound = nil,
    Volume = 0.5, Loop = false, Shuffle = false,
    Playlist = {}, GUI = nil, Root = nil, UI = {}, Built = false,
}

function MusicPlayer:BuildUI()
    if self.Built then return end
    self.Built = true

    local sg = Instance.new("ScreenGui")
    sg.Name = "CRYPTIX_Music"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 99998
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(sg) end end)
    local ok = pcall(function() sg.Parent = CoreGui end)
    if not ok or not sg.Parent then sg.Parent = LocalPlayer:WaitForChild("PlayerGui") end
    self.GUI = sg

    local root = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(420, 600),
        BackgroundColor3 = C.bg,
        BorderSizePixel = 0, Visible = false,
    }, sg)
    corner(root, 14)
    self.Root = root

    local header = new("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1 }, root)
    new("TextLabel", {
        Size = UDim2.new(1, -100, 0, 24), Position = UDim2.fromOffset(16, 10),
        BackgroundTransparency = 1, Text = "CRYPTIX Music",
        TextColor3 = C.accentSoft, Font = Enum.Font.GothamBlack,
        TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left,
    }, header)

    local closeBtn = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(24, 24), BackgroundColor3 = C.surface,
        Text = "×", TextColor3 = C.text, Font = Enum.Font.GothamBold,
        TextSize = 16, AutoButtonColor = false,
    }, header)
    corner(closeBtn, 6)
    closeBtn.MouseButton1Click:Connect(function() self:Hide() end)

    local dragging, dragStart, startPos = false, nil, nil
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            startPos = root.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            if dragStart and startPos then
                local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
                root.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end
    end)

    local np = new("Frame", {
        Position = UDim2.fromOffset(12, 64),
        Size = UDim2.fromOffset(396, 60),
        BackgroundColor3 = C.surface, BorderSizePixel = 0,
    }, root)
    corner(np, 8)

    self.UI.nowPlaying = new("TextLabel", {
        Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 8),
        BackgroundTransparency = 1, Text = "Nothing playing",
        TextColor3 = C.text, Font = Enum.Font.GothamBold,
        TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, np)

    self.UI.nowArtist = new("TextLabel", {
        Size = UDim2.new(1, -20, 0, 16), Position = UDim2.fromOffset(10, 30),
        BackgroundTransparency = 1, Text = "",
        TextColor3 = C.textDim, Font = Enum.Font.Gotham,
        TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, np)

    local controls = new("Frame", {
        Position = UDim2.fromOffset(12, 132),
        Size = UDim2.fromOffset(396, 44),
        BackgroundTransparency = 1,
    }, root)

    local function makeCtrl(text, x, w, cb)
        local btn = new("TextButton", {
            Position = UDim2.fromOffset(x, 4),
            Size = UDim2.fromOffset(w, 36),
            BackgroundColor3 = C.surface,
            Text = text, TextColor3 = C.text,
            Font = Enum.Font.GothamBold, TextSize = 16,
            AutoButtonColor = false,
        }, controls)
        corner(btn, 8)
        btn.MouseButton1Click:Connect(cb)
        return btn
    end

    self.UI.shuffle = makeCtrl("🔀", 0, 60, function() self.Shuffle = not self.Shuffle; self:UpdateUI() end)
    self.UI.prev = makeCtrl("⏮", 72, 60, function() self:Prev() end)
    self.UI.playPause = makeCtrl("▶", 144, 108, function() self:Toggle() end)
    self.UI.next = makeCtrl("⏭", 264, 60, function() self:Next() end)
    self.UI.loop = makeCtrl("🔁", 336, 60, function() self.Loop = not self.Loop; self:UpdateUI() end)

    local srcRow = new("Frame", {
        Position = UDim2.fromOffset(12, 190),
        Size = UDim2.fromOffset(396, 30),
        BackgroundTransparency = 1,
    }, root)

    local spotifyAddBtn = new("TextButton", {
        Size = UDim2.fromOffset(190, 28),
        BackgroundColor3 = C.spotify, Text = "＋ Spotify URL",
        TextColor3 = Color3.fromRGB(0, 0, 0),
        Font = Enum.Font.GothamBold, TextSize = 12,
        AutoButtonColor = false,
    }, srcRow)
    corner(spotifyAddBtn, 6)
    spotifyAddBtn.MouseButton1Click:Connect(function() self:ShowAddModal() end)

    local topSongsBtn = new("TextButton", {
        Position = UDim2.fromOffset(198, 0),
        Size = UDim2.fromOffset(198, 28),
        BackgroundColor3 = C.accent, Text = "★ Top Songs (" .. #Catalog .. ")",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.GothamBold, TextSize = 12,
        AutoButtonColor = false,
    }, srcRow)
    corner(topSongsBtn, 6)
    topSongsBtn.MouseButton1Click:Connect(function() self:ShowTopSongsModal() end)

    new("TextLabel", {
        Size = UDim2.fromOffset(100, 20), Position = UDim2.fromOffset(12, 226),
        BackgroundTransparency = 1, Text = "PLAYLIST",
        TextColor3 = C.accent, Font = Enum.Font.GothamBold,
        TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
    }, root)

    local clearBtn = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 224),
        Size = UDim2.fromOffset(80, 22),
        BackgroundColor3 = C.surface, Text = "Clear",
        TextColor3 = C.danger, Font = Enum.Font.GothamBold, TextSize = 11,
        AutoButtonColor = false,
    }, root)
    corner(clearBtn, 6)
    clearBtn.MouseButton1Click:Connect(function()
        self:Stop(); self.Playlist = {}; self:RebuildPlaylistUI()
    end)

    self.UI.playlistFrame = new("ScrollingFrame", {
        Position = UDim2.fromOffset(12, 254),
        Size = UDim2.fromOffset(396, 334),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.accent,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, root)
    new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, self.UI.playlistFrame)
    self.UI.playlistRows = {}
end

function MusicPlayer:RebuildPlaylistUI()
    if not self.UI.playlistFrame then return end
    for _, c in ipairs(self.UI.playlistFrame:GetChildren()) do
        if c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
    end
    self.UI.playlistRows = {}

    if #self.Playlist == 0 then
        new("TextLabel", {
            Size = UDim2.new(1, -20, 0, 60), BackgroundTransparency = 1,
            Text = "Empty playlist",
            TextColor3 = C.textDim, Font = Enum.Font.Gotham, TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Center,
        }, self.UI.playlistFrame)
        return
    end

    for i, song in ipairs(self.Playlist) do
        local row = new("Frame", {
            Size = UDim2.new(1, -8, 0, 50),
            BackgroundColor3 = C.surface, BorderSizePixel = 0,
            LayoutOrder = i,
        }, self.UI.playlistFrame)
        corner(row, 6)

        new("TextLabel", {
            Size = UDim2.fromOffset(24, 50), Position = UDim2.fromOffset(6, 0),
            BackgroundTransparency = 1, Text = tostring(i),
            TextColor3 = C.textDim, Font = Enum.Font.GothamBold, TextSize = 12,
        }, row)

        new("TextLabel", {
            Size = UDim2.new(1, -140, 0, 20), Position = UDim2.fromOffset(32, 6),
            BackgroundTransparency = 1, Text = song.name,
            TextColor3 = C.text, Font = Enum.Font.GothamMedium,
            TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)

        new("TextLabel", {
            Size = UDim2.new(1, -140, 0, 16), Position = UDim2.fromOffset(32, 26),
            BackgroundTransparency = 1,
            Text = (song.artist or "Unknown") .. (song.id and "" or " · no ID"),
            TextColor3 = song.id and C.textDim or C.danger,
            Font = Enum.Font.Gotham, TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)

        local removeBtn = new("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0),
            Size = UDim2.fromOffset(24, 24),
            BackgroundColor3 = C.surfaceHover, Text = "×",
            TextColor3 = C.danger, Font = Enum.Font.GothamBold, TextSize = 14,
            AutoButtonColor = false,
        }, row)
        corner(removeBtn, 4)

        local idx = i
        removeBtn.MouseButton1Click:Connect(function() self:RemoveSong(idx) end)

        if song.id then
            local playBtn = new("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -32, 0.5, 0),
                Size = UDim2.fromOffset(24, 24),
                BackgroundColor3 = C.surfaceHover, Text = "▶",
                TextColor3 = C.accent, Font = Enum.Font.GothamBold, TextSize = 12,
                AutoButtonColor = false,
            }, row)
            corner(playBtn, 4)
            playBtn.MouseButton1Click:Connect(function() self:PlayIndex(idx) end)
        else
            local setBtn = new("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -32, 0.5, 0),
                Size = UDim2.fromOffset(56, 24),
                BackgroundColor3 = C.accent, Text = "SET ID",
                TextColor3 = Color3.fromRGB(255, 255, 255),
                Font = Enum.Font.GothamBold, TextSize = 10,
                AutoButtonColor = false,
            }, row)
            corner(setBtn, 4)
            setBtn.MouseButton1Click:Connect(function() self:PromptAudioId(idx) end)
        end

        self.UI.playlistRows[i] = row
    end
end

function MusicPlayer:PromptAudioId(index)
    local song = self.Playlist[index]
    if not song then return end
    local modal = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(360, 200),
        BackgroundColor3 = C.bg, BorderSizePixel = 0, ZIndex = 20,
    }, self.GUI)
    corner(modal, 12)

    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 6),
        BackgroundTransparency = 1, Text = "Roblox Audio ID for:",
        TextColor3 = C.accentSoft, Font = Enum.Font.GothamBold,
        TextSize = 14, ZIndex = 21,
    }, modal)

    new("TextLabel", {
        Size = UDim2.new(1, -24, 0, 20), Position = UDim2.fromOffset(12, 32),
        BackgroundTransparency = 1,
        Text = song.name .. " — " .. (song.artist or "Unknown"),
        TextColor3 = C.text, Font = Enum.Font.GothamMedium,
        TextSize = 12, ZIndex = 21, TextTruncate = Enum.TextTruncate.AtEnd,
    }, modal)

    local box = new("TextBox", {
        Position = UDim2.fromOffset(12, 62),
        Size = UDim2.new(1, -24, 0, 34),
        BackgroundColor3 = C.surface, BorderSizePixel = 0,
        PlaceholderText = "rbxassetid://... or numeric ID",
        PlaceholderColor3 = C.textDim,
        Text = song.id or "",
        TextColor3 = C.text, Font = Enum.Font.Gotham,
        TextSize = 12, ClearTextOnFocus = false, ZIndex = 21,
    }, modal)
    corner(box, 6)

    local saveBtn = new("TextButton", {
        Position = UDim2.fromOffset(12, 110),
        Size = UDim2.new(0.5, -16, 0, 34),
        BackgroundColor3 = C.accent, Text = "Save",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.GothamBold, TextSize = 12,
        AutoButtonColor = false, ZIndex = 21,
    }, modal)
    corner(saveBtn, 6)
    saveBtn.MouseButton1Click:Connect(function()
        local norm = normalizeAudioId(box.Text)
        if norm then
            song.id = norm
            AudioMap[keyOf(song.name, song.artist)] = norm
            saveAudioMap()
            modal:Destroy()
            self:RebuildPlaylistUI()
            self:UpdateUI()
        end
    end)

    local cancelBtn = new("TextButton", {
        Position = UDim2.new(0.5, 4, 0, 110),
        Size = UDim2.new(0.5, -16, 0, 34),
        BackgroundColor3 = C.surface, Text = "Cancel",
        TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 12,
        AutoButtonColor = false, ZIndex = 21,
    }, modal)
    corner(cancelBtn, 6)
    cancelBtn.MouseButton1Click:Connect(function() modal:Destroy() end)
end

function MusicPlayer:ShowAddModal()
    local modal = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(400, 280),
        BackgroundColor3 = C.bg, BorderSizePixel = 0, ZIndex = 10,
    }, self.GUI)
    corner(modal, 12)

    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 8),
        BackgroundTransparency = 1, Text = "Add from Spotify",
        TextColor3 = C.spotify, Font = Enum.Font.GothamBold,
        TextSize = 16, ZIndex = 11,
    }, modal)

    local urlBox = new("TextBox", {
        Position = UDim2.fromOffset(16, 68),
        Size = UDim2.new(1, -32, 0, 36),
        BackgroundColor3 = C.surface, BorderSizePixel = 0,
        PlaceholderText = "https://open.spotify.com/track/...",
        PlaceholderColor3 = C.textDim,
        Text = "", TextColor3 = C.text, Font = Enum.Font.Gotham,
        TextSize = 12, ClearTextOnFocus = false, ZIndex = 11,
    }, modal)
    corner(urlBox, 8)

    local statusLbl = new("TextLabel", {
        Size = UDim2.new(1, -32, 0, 30), Position = UDim2.fromOffset(16, 110),
        BackgroundTransparency = 1, Text = "",
        TextColor3 = C.textMuted, Font = Enum.Font.Gotham,
        TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true, ZIndex = 11,
    }, modal)

    local addBtn = new("TextButton", {
        Position = UDim2.fromOffset(16, 230),
        Size = UDim2.new(0.5, -20, 0, 38),
        BackgroundColor3 = C.spotify, Text = "Resolve & Add",
        TextColor3 = Color3.fromRGB(0, 0, 0),
        Font = Enum.Font.GothamBold, TextSize = 13,
        AutoButtonColor = false, ZIndex = 11,
    }, modal)
    corner(addBtn, 8)

    local cancelBtn = new("TextButton", {
        Position = UDim2.new(0.5, 4, 0, 230),
        Size = UDim2.new(0.5, -20, 0, 38),
        BackgroundColor3 = C.surface, Text = "Cancel",
        TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 12,
        AutoButtonColor = false, ZIndex = 11,
    }, modal)
    corner(cancelBtn, 8)
    cancelBtn.MouseButton1Click:Connect(function() modal:Destroy() end)

    addBtn.MouseButton1Click:Connect(function()
        local url = urlBox.Text
        if not url or url == "" then
            statusLbl.Text = "Paste a URL first."
            statusLbl.TextColor3 = C.danger
            return
        end
        statusLbl.Text = "Resolving..."
        statusLbl.TextColor3 = C.textMuted

        task.spawn(function()
            local tracks, err = resolveSpotifyUrl(url)
            if not tracks then
                statusLbl.Text = err or "Failed."
                statusLbl.TextColor3 = C.danger
                return
            end
            local added, withId = 0, 0
            for _, t in ipairs(tracks) do
                local id = resolveAudioId(t.title, t.artist)
                self:AddTrack(t.title, t.artist, id)
                added = added + 1
                if id then withId = withId + 1 end
            end
            statusLbl.Text = ("Added %d (%d with IDs)"):format(added, withId)
            statusLbl.TextColor3 = C.success
            task.wait(1.2)
            modal:Destroy()
        end)
    end)
end

function MusicPlayer:ShowTopSongsModal()
    local modal = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(460, 560),
        BackgroundColor3 = C.bg, BorderSizePixel = 0, ZIndex = 10,
    }, self.GUI)
    corner(modal, 12)

    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 8),
        BackgroundTransparency = 1, Text = "Top Songs (" .. #Catalog .. ")",
        TextColor3 = C.accentSoft, Font = Enum.Font.GothamBold,
        TextSize = 16, ZIndex = 11,
    }, modal)

    local searchBox = new("TextBox", {
        Position = UDim2.fromOffset(16, 54),
        Size = UDim2.new(1, -32, 0, 32),
        BackgroundColor3 = C.surface, BorderSizePixel = 0,
        PlaceholderText = "Search...",
        PlaceholderColor3 = C.textDim,
        Text = "", TextColor3 = C.text, Font = Enum.Font.Gotham,
        TextSize = 12, ClearTextOnFocus = false, ZIndex = 11,
    }, modal)
    corner(searchBox, 8)

    local listFrame = new("ScrollingFrame", {
        Position = UDim2.fromOffset(16, 94),
        Size = UDim2.new(1, -32, 1, -150),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.accent,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = 11,
    }, modal)
    new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, listFrame)

    local closeBtn = new("TextButton", {
        AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10),
        Size = UDim2.fromOffset(160, 30),
        BackgroundColor3 = C.surface, Text = "Close",
        TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 12,
        AutoButtonColor = false, ZIndex = 11,
    }, modal)
    corner(closeBtn, 6)
    closeBtn.MouseButton1Click:Connect(function() modal:Destroy() end)

    local function render(filter)
        for _, c in ipairs(listFrame:GetChildren()) do
            if c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
        end
        filter = (filter or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")

        local shown = 0
        for _, entry in ipairs(Catalog) do
            local match = filter == ""
                or entry.title:lower():find(filter, 1, true) ~= nil
                or entry.artist:lower():find(filter, 1, true) ~= nil
            if match then
                shown = shown + 1
                if shown <= 400 then
                    local row = new("Frame", {
                        Size = UDim2.new(1, -8, 0, 40),
                        BackgroundColor3 = C.surface,
                        BorderSizePixel = 0, LayoutOrder = shown,
                    }, listFrame)
                    corner(row, 6)

                    new("TextLabel", {
                        Size = UDim2.new(1, -70, 0, 18), Position = UDim2.fromOffset(10, 4),
                        BackgroundTransparency = 1, Text = entry.title,
                        TextColor3 = C.text, Font = Enum.Font.GothamMedium,
                        TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    }, row)

                    local hasId = AudioMap[entry.key] and AudioMap[entry.key] ~= ""
                    new("TextLabel", {
                        Size = UDim2.new(1, -70, 0, 14), Position = UDim2.fromOffset(10, 22),
                        BackgroundTransparency = 1,
                        Text = entry.artist .. (hasId and " · ID ✓" or " · no ID"),
                        TextColor3 = hasId and C.success or C.textDim,
                        Font = Enum.Font.Gotham, TextSize = 10,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                    }, row)

                    local addBtn = new("TextButton", {
                        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
                        Size = UDim2.fromOffset(52, 26),
                        BackgroundColor3 = C.accent, Text = "＋",
                        TextColor3 = Color3.fromRGB(255, 255, 255),
                        Font = Enum.Font.GothamBold, TextSize = 14,
                        AutoButtonColor = false,
                    }, row)
                    corner(addBtn, 6)
                    addBtn.MouseButton1Click:Connect(function()
                        local id = resolveAudioId(entry.title, entry.artist)
                        self:AddTrack(entry.title, entry.artist, id)
                    end)
                end
            end
        end
    end

    searchBox:GetPropertyChangedSignal("Text"):Connect(function() render(searchBox.Text) end)
    render("")
end

function MusicPlayer:AddTrack(title, artist, audioId)
    table.insert(self.Playlist, {
        name = (title and title ~= "") and title or "Untitled",
        artist = (artist and artist ~= "") and artist or "Unknown",
        id = normalizeAudioId(audioId),
    })
    self:RebuildPlaylistUI()
    self:UpdateUI()
end

function MusicPlayer:PlayIndex(index)
    if #self.Playlist == 0 then return end
    if index < 1 or index > #self.Playlist then return end
    local song = self.Playlist[index]
    if not song.id then self:PromptAudioId(index); return end

    if self.CurrentSound then
        pcall(function() self.CurrentSound:Stop(); self.CurrentSound:Destroy() end)
        self.CurrentSound = nil
    end

    local sound = Instance.new("Sound")
    sound.SoundId = song.id
    sound.Volume = self.Volume
    sound.Looped = self.Loop
    sound.Parent = SoundsFolder or SoundService
    pcall(function() sound:Play() end)

    self.CurrentSound = sound
    self.CurrentIndex = index
    self.Playing = true

    sound.Ended:Connect(function()
        if not self.Loop then self:Next() end
    end)

    self:UpdateUI()
end

function MusicPlayer:Next()
    if #self.Playlist == 0 then return end
    local nextIdx
    if self.Shuffle then
        nextIdx = math.random(1, #self.Playlist)
    else
        nextIdx = self.CurrentIndex + 1
        if nextIdx > #self.Playlist then nextIdx = 1 end
    end
    local tries = 0
    while self.Playlist[nextIdx] and not self.Playlist[nextIdx].id and tries < #self.Playlist do
        nextIdx = nextIdx + 1
        if nextIdx > #self.Playlist then nextIdx = 1 end
        tries = tries + 1
    end
    if tries >= #self.Playlist then return end
    self:PlayIndex(nextIdx)
end

function MusicPlayer:Prev()
    if #self.Playlist == 0 then return end
    local prevIdx = self.CurrentIndex - 1
    if prevIdx < 1 then prevIdx = #self.Playlist end
    local tries = 0
    while self.Playlist[prevIdx] and not self.Playlist[prevIdx].id and tries < #self.Playlist do
        prevIdx = prevIdx - 1
        if prevIdx < 1 then prevIdx = #self.Playlist end
        tries = tries + 1
    end
    if tries >= #self.Playlist then return end
    self:PlayIndex(prevIdx)
end

function MusicPlayer:Toggle()
    if self.Playing and self.CurrentSound then
        pcall(function() self.CurrentSound:Pause() end)
        self.Playing = false
    elseif self.CurrentSound then
        pcall(function() self.CurrentSound:Resume() end)
        self.Playing = true
    elseif #self.Playlist > 0 then
        for i = 1, #self.Playlist do
            if self.Playlist[i].id then self:PlayIndex(i); return end
        end
    end
    self:UpdateUI()
end

function MusicPlayer:Stop()
    if self.CurrentSound then
        pcall(function() self.CurrentSound:Stop(); self.CurrentSound:Destroy() end)
        self.CurrentSound = nil
    end
    self.Playing = false
    self.CurrentIndex = 0
    self:UpdateUI()
end

function MusicPlayer:UpdateUI()
    if not self.UI or not self.UI.nowPlaying then return end
    if self.CurrentIndex > 0 and self.Playlist[self.CurrentIndex] then
        local song = self.Playlist[self.CurrentIndex]
        self.UI.nowPlaying.Text = song.name
        self.UI.nowArtist.Text = song.artist or "Unknown"
    else
        self.UI.nowPlaying.Text = "Nothing playing"
        self.UI.nowArtist.Text = ""
    end
    if self.UI.playPause then self.UI.playPause.Text = self.Playing and "⏸" or "▶" end
    if self.UI.shuffle then self.UI.shuffle.TextColor3 = self.Shuffle and C.accent or C.textMuted end
    if self.UI.loop then self.UI.loop.TextColor3 = self.Loop and C.accent or C.textMuted end
end

function MusicPlayer:RemoveSong(index)
    if index < 1 or index > #self.Playlist then return end
    table.remove(self.Playlist, index)
    if self.CurrentIndex == index then self:Stop()
    elseif self.CurrentIndex > index then self.CurrentIndex = self.CurrentIndex - 1 end
    self:RebuildPlaylistUI()
    self:UpdateUI()
end

function MusicPlayer:Show()
    self:BuildUI()
    if not self.Built then return end
    self.Root.Visible = true
    self:RebuildPlaylistUI()
    self:UpdateUI()
end

function MusicPlayer:Hide()
    if self.Root then self.Root.Visible = false end
end

-- ════════════════════════════════════════════════════════════════════
--  MAIN GUI
-- ════════════════════════════════════════════════════════════════════

local State = { GUIOpen = false, GUIRoot = nil, GUIScreen = nil, ToggleGUI = nil, CurrentConfig = nil }
local guiRefreshers = {}

local function refreshAll()
    for _, fn in ipairs(guiRefreshers) do pcall(fn) end
end

local function buildGUI()
    local sg = Instance.new("ScreenGui")
    sg.Name = GUI_NAME
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 99999
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(sg) end end)
    local ok = pcall(function() sg.Parent = CoreGui end)
    if not ok or not sg.Parent then sg.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    local root = new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, -440, 0.5, 0),
        Size = UDim2.fromOffset(340, 500),
        BackgroundColor3 = C.bg,
        BorderSizePixel = 0,
    }, sg)
    corner(root, 14)

    local header = new("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1 }, root)

    new("TextLabel", {
        Size = UDim2.new(1, -100, 0, 24), Position = UDim2.fromOffset(16, 10),
        BackgroundTransparency = 1, Text = "CRYPTIX BRM5",
        TextColor3 = C.accentSoft, Font = Enum.Font.GothamBlack,
        TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left,
    }, header)

    new("TextLabel", {
        Size = UDim2.new(1, -100, 0, 14), Position = UDim2.fromOffset(16, 34),
        BackgroundTransparency = 1, Text = "esp · config · music",
        TextColor3 = C.textDim, Font = Enum.Font.GothamMedium,
        TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
    }, header)

    local closeBtn = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(24, 24), BackgroundColor3 = C.surface,
        Text = "×", TextColor3 = C.text, Font = Enum.Font.GothamBold,
        TextSize = 16, AutoButtonColor = false,
    }, header)
    corner(closeBtn, 6)
    closeBtn.MouseButton1Click:Connect(function()
        State.GUIOpen = false
        TweenService:Create(root, TweenInfo.new(0.25), { Position = UDim2.new(0, -440, 0.5, 0) }):Play()
    end)

    local dragging, dragStart, startPos = false, nil, nil
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            startPos = root.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            if dragStart and startPos then
                local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
                root.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end
    end)

    local list = new("ScrollingFrame", {
        Position = UDim2.fromOffset(12, 64),
        Size = UDim2.fromOffset(316, 420),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.accent,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, root)
    new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)

    local order = 0
    local function nextOrder() order = order + 1; return order end

    local function makeSection(title)
        new("TextLabel", {
            Size = UDim2.new(1, -10, 0, 22), BackgroundTransparency = 1,
            Text = title, TextColor3 = C.accent, Font = Enum.Font.GothamBold,
            TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
            LayoutOrder = nextOrder(),
        }, list)
    end

    local function makeToggle(label, key)
        local row = new("Frame", {
            Size = UDim2.new(1, -10, 0, 34),
            BackgroundColor3 = C.surface, BorderSizePixel = 0,
            LayoutOrder = nextOrder(),
        }, list)
        corner(row, 6)

        new("TextLabel", {
            Size = UDim2.new(1, -60, 1, 0), Position = UDim2.fromOffset(12, 0),
            BackgroundTransparency = 1, Text = label,
            TextColor3 = C.text, Font = Enum.Font.GothamMedium, TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        local btn = new("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
            Size = UDim2.fromOffset(42, 20),
            BackgroundColor3 = C.surfaceHover, Text = "", AutoButtonColor = false,
        }, row)
        corner(btn, 10)

        local thumb = new("Frame", {
            Size = UDim2.fromOffset(16, 16),
            Position = UDim2.fromOffset(2, 2),
            BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
        }, btn)
        corner(thumb, 8)

        local function refresh()
            local v = Config[key]
            btn.BackgroundColor3 = v and C.accent or C.surfaceHover
            thumb.Position = v and UDim2.fromOffset(23, 2) or UDim2.fromOffset(2, 2)
        end
        table.insert(guiRefreshers, refresh)
        refresh()

        btn.MouseButton1Click:Connect(function()
            Config[key] = not Config[key]
            refresh()
        end)
    end

    local function makeSlider(label, key, minV, maxV, isInt)
        local row = new("Frame", {
            Size = UDim2.new(1, -10, 0, 46),
            BackgroundColor3 = C.surface, BorderSizePixel = 0,
            LayoutOrder = nextOrder(),
        }, list)
        corner(row, 6)

        new("TextLabel", {
            Size = UDim2.new(1, -70, 0, 20), Position = UDim2.fromOffset(12, 4),
            BackgroundTransparency = 1, Text = label,
            TextColor3 = C.text, Font = Enum.Font.GothamMedium, TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        local valLbl = new("TextLabel", {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 4),
            Size = UDim2.fromOffset(55, 20), BackgroundTransparency = 1,
            Text = tostring(Config[key]),
            TextColor3 = C.accent, Font = Enum.Font.GothamBold, TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Right,
        }, row)

        local track = new("Frame", {
            AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -10),
            Size = UDim2.new(1, -24, 0, 5),
            BackgroundColor3 = C.surfaceHover, BorderSizePixel = 0,
        }, row)
        corner(track, 3)

        local fill = new("Frame", {
            Size = UDim2.new((Config[key] - minV) / (maxV - minV), 0, 1, 0),
            BackgroundColor3 = C.accent, BorderSizePixel = 0,
        }, track)
        corner(fill, 3)

        local knob = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new((Config[key] - minV) / (maxV - minV), 0, 0.5, 0),
            Size = UDim2.fromOffset(11, 11),
            BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
        }, track)
        corner(knob, 6)

        local function refresh()
            local v = Config[key]
            local rel = math.clamp((v - minV) / (maxV - minV), 0, 1)
            fill.Size = UDim2.new(rel, 0, 1, 0)
            knob.Position = UDim2.new(rel, 0, 0.5, 0)
            valLbl.Text = isInt and tostring(math.floor(v)) or tostring(math.floor(v * 100) / 100)
        end
        table.insert(guiRefreshers, refresh)

        local dragging2 = false
        local function setFromX(x)
            local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
            local v = minV + (maxV - minV) * rel
            if isInt then v = math.floor(v + 0.5) end
            Config[key] = v
            refresh()
        end

        track.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging2 = true
                setFromX(input.Position.X)
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then dragging2 = false end
                end)
            end
        end)
        UserInputService.InputChanged:Connect(function(input)
            if dragging2 and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                setFromX(input.Position.X)
            end
        end)

        refresh()
    end

    local function makeCycle(label, key, options)
        local row = new("Frame", {
            Size = UDim2.new(1, -10, 0, 34),
            BackgroundColor3 = C.surface, BorderSizePixel = 0,
            LayoutOrder = nextOrder(),
        }, list)
        corner(row, 6)

        new("TextLabel", {
            Size = UDim2.new(1, -120, 1, 0), Position = UDim2.fromOffset(12, 0),
            BackgroundTransparency = 1, Text = label,
            TextColor3 = C.text, Font = Enum.Font.GothamMedium, TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        local valBtn = new("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
            Size = UDim2.fromOffset(96, 22),
            BackgroundColor3 = C.surfaceHover,
            Text = tostring(Config[key]),
            TextColor3 = C.accentSoft, Font = Enum.Font.GothamBold, TextSize = 12,
            AutoButtonColor = false,
        }, row)
        corner(valBtn, 6)

        local function refresh() valBtn.Text = tostring(Config[key]) end
        table.insert(guiRefreshers, refresh)

        valBtn.MouseButton1Click:Connect(function()
            local current = Config[key]
            local idx = 1
            for i, opt in ipairs(options) do
                if opt == current then idx = i; break end
            end
            idx = idx % #options + 1
            Config[key] = options[idx]
            refresh()
        end)

        refresh()
    end

    local COLOR_PRESETS = {
        { name = "Purple", color = Color3.fromRGB(180, 160, 255) },
        { name = "Red",    color = Color3.fromRGB(255, 80, 80) },
        { name = "Green",  color = Color3.fromRGB(100, 255, 150) },
        { name = "Blue",   color = Color3.fromRGB(100, 160, 255) },
        { name = "Yellow", color = Color3.fromRGB(255, 220, 100) },
        { name = "Cyan",   color = Color3.fromRGB(100, 240, 240) },
        { name = "Pink",   color = Color3.fromRGB(255, 120, 200) },
        { name = "White",  color = Color3.fromRGB(240, 240, 240) },
    }

    local function makeColors(label, key)
        local row = new("Frame", {
            Size = UDim2.new(1, -10, 0, 62),
            BackgroundColor3 = C.surface, BorderSizePixel = 0,
            LayoutOrder = nextOrder(),
        }, list)
        corner(row, 6)

        new("TextLabel", {
            Size = UDim2.new(1, -40, 0, 16), Position = UDim2.fromOffset(12, 4),
            BackgroundTransparency = 1, Text = label,
            TextColor3 = C.text, Font = Enum.Font.GothamMedium, TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        local preview = new("Frame", {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4),
            Size = UDim2.fromOffset(24, 14),
            BackgroundColor3 = Config[key], BorderSizePixel = 0,
        }, row)
        corner(preview, 4)

        for i, preset in ipairs(COLOR_PRESETS) do
            local col = (i - 1) % 8
            local rowIdx = math.floor((i - 1) / 8)
            local sw = new("TextButton", {
                Position = UDim2.fromOffset(12 + col * 34, 26 + rowIdx * 18),
                Size = UDim2.fromOffset(30, 14),
                BackgroundColor3 = preset.color,
                BorderSizePixel = 0,
                Text = "", AutoButtonColor = false,
            }, row)
            corner(sw, 3)
            sw.MouseButton1Click:Connect(function()
                Config[key] = preset.color
                preview.BackgroundColor3 = preset.color
            end)
        end

        local function refresh() preview.BackgroundColor3 = Config[key] end
        table.insert(guiRefreshers, refresh)
        refresh()
    end

    local function makeButton(label, callback, color)
        local btn = new("TextButton", {
            Size = UDim2.new(1, -10, 0, 32),
            BackgroundColor3 = color or C.accent,
            Text = label,
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Font = Enum.Font.GothamBold, TextSize = 12,
            AutoButtonColor = false,
            LayoutOrder = nextOrder(),
        }, list)
        corner(btn, 6)
        btn.MouseButton1Click:Connect(callback)
        return btn
    end

    -- CONFIG SECTION
    makeSection("CONFIG")

    local cfgNameBox = new("TextBox", {
        Size = UDim2.new(1, -10, 0, 32),
        BackgroundColor3 = C.surface,
        BorderSizePixel = 0,
        PlaceholderText = "config name",
        PlaceholderColor3 = C.textDim,
        Text = State.CurrentConfig or "",
        TextColor3 = C.text, Font = Enum.Font.Gotham,
        TextSize = 12, ClearTextOnFocus = false,
        LayoutOrder = nextOrder(),
    }, list)
    corner(cfgNameBox, 6)

    local cfgStatus = new("TextLabel", {
        Size = UDim2.new(1, -10, 0, 16),
        BackgroundTransparency = 1,
        Text = "autoload: " .. (getAutoload() or "none"),
        TextColor3 = C.textDim, Font = Enum.Font.Gotham,
        TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = nextOrder(),
    }, list)

    local cfgListFrame = new("ScrollingFrame", {
        Size = UDim2.new(1, -10, 0, 96),
        BackgroundColor3 = C.bg,
        BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.accent,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        LayoutOrder = nextOrder(),
    }, list)
    new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, cfgListFrame)

    local function refreshConfigList()
        for _, c in ipairs(cfgListFrame:GetChildren()) do
            if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
        end
        local names = listConfigs()
        if #names == 0 then
            new("TextLabel", {
                Size = UDim2.new(1, 0, 0, 30),
                BackgroundTransparency = 1, Text = "No configs yet",
                TextColor3 = C.textDim, Font = Enum.Font.Gotham, TextSize = 11,
            }, cfgListFrame)
            return
        end
        local autoloadName = getAutoload()
        for i, name in ipairs(names) do
            local row = new("TextButton", {
                Size = UDim2.new(1, -4, 0, 24),
                BackgroundColor3 = (name == State.CurrentConfig) and C.accent or C.surface,
                Text = (name == autoloadName and "★ " or "") .. name,
                TextColor3 = C.text,
                Font = Enum.Font.GothamMedium, TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                AutoButtonColor = false,
                LayoutOrder = i,
            }, cfgListFrame)
            corner(row, 4)
            new("UIPadding", { PaddingLeft = UDim.new(0, 6) }, row)

            local clickedName = name
            row.MouseButton1Click:Connect(function()
                if loadConfig(clickedName) then
                    State.CurrentConfig = clickedName
                    cfgNameBox.Text = clickedName
                    refreshAll()
                    refreshConfigList()
                    cfgStatus.Text = "loaded: " .. clickedName
                    cfgStatus.TextColor3 = C.success
                end
            end)
        end
    end

    local cfgButtonRow = new("Frame", {
        Size = UDim2.new(1, -10, 0, 30),
        BackgroundTransparency = 1,
        LayoutOrder = nextOrder(),
    }, list)

    local function smallBtn(text, x, w, color, cb)
        local b = new("TextButton", {
            Position = UDim2.fromOffset(x, 0),
            Size = UDim2.fromOffset(w, 30),
            BackgroundColor3 = color or C.surface,
            Text = text,
            TextColor3 = C.text,
            Font = Enum.Font.GothamBold, TextSize = 11,
            AutoButtonColor = false,
        }, cfgButtonRow)
        corner(b, 6)
        b.MouseButton1Click:Connect(cb)
        return b
    end

    smallBtn("Save", 0, 66, C.accent, function()
        local name = cfgNameBox.Text:gsub("%s+", "_")
        if name == "" then
            cfgStatus.Text = "enter a name"; cfgStatus.TextColor3 = C.danger; return
        end
        if saveConfig(name) then
            State.CurrentConfig = name
            refreshConfigList()
            cfgStatus.Text = "saved: " .. name
            cfgStatus.TextColor3 = C.success
        else
            cfgStatus.Text = "save failed"
            cfgStatus.TextColor3 = C.danger
        end
    end)

    smallBtn("New", 72, 66, C.success, function()
        local name = cfgNameBox.Text:gsub("%s+", "_")
        if name == "" then
            cfgStatus.Text = "enter a name"; cfgStatus.TextColor3 = C.danger; return
        end
        saveConfig(name)
        State.CurrentConfig = name
        refreshConfigList()
        cfgStatus.Text = "created: " .. name
        cfgStatus.TextColor3 = C.success
    end)

    smallBtn("Delete", 144, 66, C.danger, function()
        local name = cfgNameBox.Text:gsub("%s+", "_")
        if name == "" then return end
        if deleteConfig(name) then
            if State.CurrentConfig == name then State.CurrentConfig = nil end
            refreshConfigList()
            cfgStatus.Text = "deleted: " .. name
            cfgStatus.TextColor3 = C.textMuted
        end
    end)

    smallBtn("Auto", 216, 66, C.accentSoft, function()
        local name = cfgNameBox.Text:gsub("%s+", "_")
        if name == "" then return end
        setAutoload(name)
        refreshConfigList()
        cfgStatus.Text = "autoload: " .. name
        cfgStatus.TextColor3 = C.success
    end)

    new("TextLabel", {
        Size = UDim2.new(1, -10, 0, 12),
        BackgroundTransparency = 1,
        Text = "auto = load this config every time the script starts",
        TextColor3 = C.textDim, Font = Enum.Font.Gotham,
        TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = nextOrder(),
    }, list)

    refreshConfigList()

    -- ESP
    makeSection("ESP · MAIN")
    makeToggle("ESP Enabled",        "ESPEnabled")
    makeToggle("Ignore Teammates",   "ESPIgnoreTeam")
    makeToggle("Show Self",          "ESPShowSelf")
    makeToggle("Show NPCs",          "ESPShowNPCs")
    makeToggle("Fade With Distance", "ESPFadeWithDistance")
    makeSlider("Max Distance", "ESPMaxDistance", 100, 5000, true)

    makeSection("ESP · BOX")
    makeToggle("Box", "ESPBox")
    makeCycle ("Box Style", "ESPBoxStyle", { "Full", "Corners" })
    makeSlider("Box Thickness", "ESPBoxThickness", 1, 5, false)

    makeSection("ESP · SKELETON")
    makeToggle("Skeleton", "ESPSkeleton")
    makeSlider("Skeleton Thickness", "ESPSkeletonThickness", 1, 5, false)

    makeSection("ESP · HEALTH")
    makeToggle("Health Bar", "ESPHealth")
    makeCycle ("Health Side", "ESPHealthSide", { "Left", "Right" })
    makeSlider("Health Width", "ESPHealthWidth", 2, 10, true)

    makeSection("ESP · INFO")
    makeToggle("Name",          "ESPName")
    makeSlider("Name Size",     "ESPNameSize", 10, 22, true)
    makeToggle("Distance",      "ESPDistance")
    makeSlider("Distance Size", "ESPDistanceSize", 10, 22, true)

    makeSection("ESP · TRACER")
    makeToggle("Tracer",       "ESPTracer")
    makeCycle ("Tracer Origin","ESPTracerOrigin", { "Bottom", "Top", "Center" })
    makeSlider("Tracer Thickness", "ESPTracerThickness", 1, 5, false)

    makeSection("ESP · HIGHLIGHT")
    makeToggle("Highlight", "ESPHighlight")
    makeSlider("Highlight Outline", "ESPHighlightOutline", 0, 1, false)

    makeSection("ESP · COLORS")
    makeColors("ESP Color",    "ESPColor")
    makeColors("Health Color", "ESPHealthColor")
    makeColors("Tracer Color", "ESPTracerColor")

    makeSection("MUSIC")
    makeButton("Open Music Player", function() MusicPlayer:Show() end, C.accent)
    makeButton("★ Browse Top Songs", function()
        MusicPlayer:BuildUI()
        MusicPlayer:ShowTopSongsModal()
    end, C.surface)
    makeButton("＋ Add Spotify URL", function()
        MusicPlayer:BuildUI()
        MusicPlayer:ShowAddModal()
    end, C.spotify)

    State.GUIRoot = root
    State.GUIScreen = sg
    State.ToggleGUI = function()
        State.GUIOpen = not State.GUIOpen
        local target = State.GUIOpen and UDim2.new(0, 24, 0.5, 0) or UDim2.new(0, -440, 0.5, 0)
        TweenService:Create(root, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = target,
        }):Play()
    end
end

-- INPUT
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.RightControl then
        if State.ToggleGUI then State.ToggleGUI() end
    end
end)

-- BOOT
task.spawn(function()
    local autoName = getAutoload()
    if autoName and loadConfig(autoName) then
        State.CurrentConfig = autoName
    end

    task.wait(1.5)
    dismissLoading()

    buildGUI()

    task.wait(0.2)
    if State.ToggleGUI and not State.GUIOpen then
        State.ToggleGUI()
    end
end)

-- ESP LOOP
RunService.RenderStepped:Connect(function()
    pcall(updateESP)
end)