-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  CRYPTIX BRM5 v5 — ESP · Config · Skybox · Weather · Charms      ║
-- ║                    Glass GUI · Music · Script Auto-Exec          ║
-- ╚══════════════════════════════════════════════════════════════════╝

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local HttpService      = game:GetService("HttpService")
local SoundService     = game:GetService("SoundService")
local Lighting         = game:GetService("Lighting")
local CoreGui          = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera

if type(gethui) == "function" then
    local ok, hui = pcall(gethui)
    if ok and hui then CoreGui = hui end
end

local GUI_NAME = "CRYPTIX_BRM5"

for _, c in ipairs({ CoreGui, LocalPlayer:FindFirstChild("PlayerGui") }) do
    if c then
        for _, n in ipairs({ GUI_NAME, GUI_NAME .. "_Toasts", "CRYPTIX_Music" }) do
            local old = c:FindFirstChild(n)
            if old then pcall(function() old:Destroy() end) end
        end
    end
end

-- ════════════════════════════════════════════════════════════════════
--  CONFIG DEFAULTS
-- ════════════════════════════════════════════════════════════════════

local Config = {
    -- ESP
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
    ESPHighlight         = true,
    ESPHighlightOutline  = 0.8,
    ESPColor             = Color3.fromRGB(180, 160, 255),
    ESPHealthColor       = Color3.fromRGB(80, 220, 120),
    ESPTracerColor       = Color3.fromRGB(255, 100, 100),
    -- Skybox
    SkyboxPreset         = "Default",
    -- Weather
    WeatherMode          = "None",
    WeatherVolume        = 0.6,
    -- Charms
    CharmEnabled         = false,
    CharmImageId         = "",
    CharmSize            = 0.15,
    -- GUI
    GUIGlass             = true,
    GUIOpacity           = 0.72,
    GUIRadius            = 14,
    GUIBgImage           = "",
    GUIBgImageTrans      = 0.55,
    GUIBgImageDarken     = 0.25,
    GUIBgImageMode       = "Fill",
    -- Script autoload
    ScriptURL            = "https://raw.githubusercontent.com/caremar96-ui/cryptix_brm5.lua/main/cryptix_brm5.lua",
    GUISilent            = false,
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
    if not name or name == "" or not hasFileApi() then return false end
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
    if not name or name == "" or not hasFileApi() then return false end
    local path = CONFIG_FOLDER .. "/" .. name .. ".json"
    if not isfile(path) then return false end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
    if not ok or type(data) ~= "table" then return false end
    for k, v in pairs(data) do Config[k] = deserializeValue(v) end
    return true
end

local function deleteConfig(name)
    if not name or name == "" or not hasFileApi() then return false end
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
--  SCRIPT AUTO-EXEC (executor autoexec + queue_on_teleport)
-- ════════════════════════════════════════════════════════════════════

local function detectExecutor()
    if identifyexecutor then
        local ok, name = pcall(identifyexecutor)
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    return "Unknown"
end

local function getWorkspaceFolder()
    if type(getworkspacefolder) ~= "function" then return nil end
    local ok, ws = pcall(getworkspacefolder)
    if ok and type(ws) == "string" and ws ~= "" then return ws end
    return nil
end

local function pathIsFolder(p)
    if type(isfolder) ~= "function" then return false end
    local ok, v = pcall(isfolder, p)
    return ok and v
end

local function pathIsFile(p)
    if type(isfile) ~= "function" then return false end
    local ok, v = pcall(isfile, p)
    return ok and v
end

local function getAutoExecFolder()
    local ws = getWorkspaceFolder()
    if not ws then return nil end

    local ex = detectExecutor()
    local known = {
        ["Synapse X"] = { ws .. "/autoexec", ws .. "/scripts" },
        ["Synapse"]   = { ws .. "/autoexec", ws .. "/scripts" },
        ["Fluxus"]    = { ws .. "/autoexec" },
        ["Krnl"]      = { ws .. "/autoexec" },
        ["Delta"]     = { ws .. "/AutoExecute", ws .. "/autoexec" },
        ["Arceus X"]  = { ws .. "/autoexec" },
        ["Arceus"]    = { ws .. "/autoexec" },
        ["Vega"]      = { ws .. "/autoexec" },
        ["Comet"]     = { ws .. "/autoexec" },
        ["Trigon"]    = { ws .. "/autoexec" },
        ["Script-Ware"] = { ws .. "/autoexec" },
        ["Electron"]  = { ws .. "/autoexec" },
        ["Wave"]      = { ws .. "/autoexec" },
        ["Solara"]    = { ws .. "/autoexec", ws .. "/scripts" },
        ["Xeno"]      = { ws .. "/autoexec" },
        ["MacSploit"] = { ws .. "/autoexec" },
    }

    if known[ex] then
        for _, p in ipairs(known[ex]) do
            if pathIsFolder(p) then return p end
        end
    end

    for _, name in ipairs({ "autoexec", "AutoExecute", "auto-execute", "scripts", "AutoExec", "Auto Exec" }) do
        local p = ws .. "/" .. name
        if pathIsFolder(p) then return p end
    end

    return ws .. "/autoexec"
end

local function ensurePath(path)
    if pathIsFolder(path) then return true end
    if type(makefolder) ~= "function" or type(isfolder) ~= "function" then return false end

    local sep = path:find("\\") and "\\" or "/"
    local parts = {}
    for part in path:gmatch("[^/\\]+") do
        table.insert(parts, part)
    end
    if #parts == 0 then return false end

    local acc = ""
    for i, p in ipairs(parts) do
        acc = (i == 1) and p or (acc .. sep .. p)
        if not pathIsFolder(acc) then
            local ok = pcall(makefolder, acc)
            if not ok then return false end
        end
    end
    return true
end

local function installAutoExec(url)
    if not url or url == "" then return false, "URL is empty" end
    if type(writefile) ~= "function" or type(getworkspacefolder) ~= "function" then
        return false, "executor has no file API"
    end

    local folder = getAutoExecFolder()
    if not folder then return false, "cannot find workspace folder" end

    if not ensurePath(folder) then
        return false, "cannot create autoexec folder"
    end

    local loader = string.format(
        "-- CRYPTIX BRM5 autoload loader (managed by GUI)\nloadstring(game:HttpGet(%q))()\n",
        url
    )

    local file = folder .. "/cryptix_brm5_autoload.lua"
    local ok, err = pcall(writefile, file, loader)
    if ok then return true, file end
    return false, tostring(err)
end

local function isAutoExecInstalled()
    if type(getworkspacefolder) ~= "function" then return false end
    local folder = getAutoExecFolder()
    if not folder then return false end
    local file = folder .. "/cryptix_brm5_autoload.lua"
    return pathIsFile(file), file
end

local function removeAutoExec()
    if type(getworkspacefolder) ~= "function" then return false end
    local folder = getAutoExecFolder()
    if not folder then return false end
    local file = folder .. "/cryptix_brm5_autoload.lua"
    if pathIsFile(file) and type(delfile) == "function" then
        local ok = pcall(delfile, file)
        return ok
    end
    return false
end

local function queueOnTeleportLoader(url)
    if not url or url == "" then return false, "URL is empty" end
    local q = queue_on_teleport
        or (syn and syn.queue_on_teleport)
        or (fluxus and fluxus.queue_on_teleport)
        or (krnl and krnl.queue_on_teleport)
        or (http and http.queue_on_teleport)
    if type(q) ~= "function" then return false, "queue_on_teleport unavailable" end
    local loader = string.format("loadstring(game:HttpGet(%q))()", url)
    local ok = pcall(q, loader)
    if ok then return true, "queued for next teleport" end
    return false, "queue call failed"
end

-- ════════════════════════════════════════════════════════════════════
--  PALETTE + HELPERS
-- ════════════════════════════════════════════════════════════════════

local C = {
    bg           = Color3.fromRGB(10, 11, 15),
    surface      = Color3.fromRGB(19, 21, 27),
    surfaceHover = Color3.fromRGB(30, 33, 42),
    surfaceSel   = Color3.fromRGB(46, 36, 88),
    text         = Color3.fromRGB(242, 244, 250),
    textMuted    = Color3.fromRGB(140, 146, 168),
    textDim      = Color3.fromRGB(88, 94, 116),
    accent       = Color3.fromRGB(130, 90, 255),
    accentSoft   = Color3.fromRGB(180, 160, 255),
    success      = Color3.fromRGB(110, 220, 150),
    danger       = Color3.fromRGB(255, 90, 90),
    spotify      = Color3.fromRGB(30, 215, 96),
    glassStroke  = Color3.fromRGB(255, 255, 255),
}

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function corner(o, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 6)
    c.Parent = o
    return c
end

local function glassStroke(frame, thickness, alpha)
    local s = Instance.new("UIStroke")
    s.Thickness = thickness or 1
    s.Transparency = alpha or 0.75
    s.Color = C.glassStroke
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = frame
    return s
end

local function execRequest(opts)
    local req = (syn and syn.request) or (http and http.request) or http_request or request
    if type(req) ~= "function" then return nil end
    local ok, res = pcall(function() return req(opts) end)
    return ok and res or nil
end

local function httpGet(url)
    if type(game.HttpGet) == "function" then
        local ok, res = pcall(function() return game:HttpGet(url) end)
        if ok and res and res ~= "" then return res end
    end
    local r = execRequest({ Url = url, Method = "GET" })
    return r and r.Body or nil
end

local function normalizeAssetId(id)
    if not id then return nil end
    id = tostring(id):gsub("%s", "")
    if id == "" then return nil end
    if id:match("^rbxassetid://") then return id end
    if id:match("^%d+$") then return "rbxassetid://" .. id end
    return nil
end

-- ════════════════════════════════════════════════════════════════════
--  TOAST SYSTEM
-- ════════════════════════════════════════════════════════════════════

local ToastSG = Instance.new("ScreenGui")
ToastSG.Name = GUI_NAME .. "_Toasts"
ToastSG.ResetOnSpawn = false
ToastSG.IgnoreGuiInset = true
ToastSG.DisplayOrder = 999999
pcall(function() if syn and syn.protect_gui then syn.protect_gui(ToastSG) end end)
local tok, _ = pcall(function() ToastSG.Parent = CoreGui end)
if not tok or not ToastSG.Parent then ToastSG.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local ToastHolder = new("Frame", {
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -16, 0, 16),
    Size = UDim2.fromOffset(280, 300),
    BackgroundTransparency = 1,
}, ToastSG)
new("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    VerticalAlignment = Enum.VerticalAlignment.Top,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
}, ToastHolder)

local toastOrder = 0
local function toast(text, color)
    toastOrder = toastOrder + 1
    local card = new("Frame", {
        Size = UDim2.fromOffset(280, 44),
        BackgroundColor3 = C.surface,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        LayoutOrder = toastOrder,
    }, ToastHolder)
    corner(card, 10)
    glassStroke(card, 1, 0.65)

    new("Frame", {
        Size = UDim2.new(0, 3, 1, -8),
        Position = UDim2.fromOffset(0, 4),
        BackgroundColor3 = color or C.accent,
        BorderSizePixel = 0,
    }, card)

    new("TextLabel", {
        Size = UDim2.new(1, -20, 1, 0),
        Position = UDim2.fromOffset(14, 0),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = C.text,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, card)

    card.Position = UDim2.fromOffset(300, 0)
    TweenService:Create(card, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
        Position = UDim2.fromOffset(0, 0),
    }):Play()

    task.delay(2.5, function()
        TweenService:Create(card, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
            Position = UDim2.fromOffset(300, 0),
            BackgroundTransparency = 1,
        }):Play()
        task.wait(0.3)
        card:Destroy()
    end)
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
    o.Box = makeDrawing("Square", { Visible = false, Filled = false, Thickness = Config.ESPBoxThickness, Color = Config.ESPColor })
    o.Corners = {}
    for _ = 1, 8 do
        table.insert(o.Corners, makeDrawing("Line", { Visible = false, Thickness = Config.ESPBoxThickness, Color = Config.ESPColor }))
    end
    o.Name = makeDrawing("Text", { Visible = false, Size = Config.ESPNameSize, Center = true, Outline = true, OutlineColor = Color3.new(0, 0, 0) })
    o.Distance = makeDrawing("Text", { Visible = false, Size = Config.ESPDistanceSize, Center = true, Outline = true, OutlineColor = Color3.new(0, 0, 0) })
    o.HealthBg = makeDrawing("Square", { Visible = false, Filled = true, Thickness = 0, Transparency = 0.4, Color = Color3.new(0, 0, 0) })
    o.HealthBar = makeDrawing("Square", { Visible = false, Filled = true, Thickness = 0, Color = Config.ESPHealthColor })
    o.Tracer = makeDrawing("Line", { Visible = false, Thickness = Config.ESPTracerThickness, Color = Config.ESPTracerColor })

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
        table.insert(o.Skeleton, makeDrawing("Line", { Visible = false, Thickness = Config.ESPSkeletonThickness, Color = Config.ESPColor }))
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

local function readHealthPct(model, hum)
    if hum then
        local h, m = hum.Health, hum.MaxHealth
        if type(h) == "number" and type(m) == "number" and m > 0 then
            return math.clamp(h / m, 0, 1)
        end
    end
    local ah = model:GetAttribute("Health") or model:GetAttribute("HP") or model:GetAttribute("hp")
    if type(ah) == "number" then
        local am = model:GetAttribute("MaxHealth") or model:GetAttribute("maxHealth") or model:GetAttribute("MaxHP") or 100
        return math.clamp(ah / am, 0, 1)
    end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("NumberValue") and (d.Name == "Health" or d.Name == "HP" or d.Name == "hp") then
            local mx = model:FindFirstChild("MaxHealth") or model:FindFirstChild("Health") or model:FindFirstChild("MaxHP")
            local mv = (mx and mx.Value) or 100
            if mv > 0 then return math.clamp(d.Value / mv, 0, 1) end
        end
    end
    return 1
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
                local root = desc:FindFirstChild("HumanoidRootPart") or desc:FindFirstChild("Torso") or desc:FindFirstChild("UpperTorso") or desc:FindFirstChild("Head")
                local head = desc:FindFirstChild("Head")
                if root and head then
                    local owner = resolvePlayerFromModel(desc)
                    if shouldShowESP(desc, owner) then
                        local dist = (root.Position - myPos).Magnitude
                        if dist <= Config.ESPMaxDistance then
                            aliveModels[desc] = true
                            local o = ESPObjects[desc]
                            if not o then o = createESP(desc); ESPObjects[desc] = o end
                            local alpha = fadeAlpha(dist)

                            if Config.ESPHighlight then
                                if not o.Highlight or not o.Highlight.Parent then
                                    local hl = Instance.new("Highlight")
                                    hl.Parent = desc; hl.Adornee = desc; hl.Enabled = true
                                    hl.OutlineTransparency = Config.ESPHighlightOutline
                                    hl.FillTransparency = 1
                                    o.Highlight = hl
                                end
                            elseif o.Highlight then
                                pcall(function() o.Highlight:Destroy() end); o.Highlight = nil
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
                                            local c1,c2,c3,c4,c5,c6,c7,c8 = table.unpack(o.Corners)
                                            local function seg(line, from, to)
                                                if line then
                                                    line.Visible = true; line.From = from; line.To = to
                                                    line.Color = Config.ESPColor; line.Thickness = Config.ESPBoxThickness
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
                                                o.Box.Visible = true; o.Box.Position = boxTop; o.Box.Size = boxSize
                                                o.Box.Color = Config.ESPColor; o.Box.Thickness = Config.ESPBoxThickness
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
                                        o.Name.Size = Config.ESPNameSize; o.Name.Color = Config.ESPColor
                                        o.Name.Transparency = 1 - alpha
                                    elseif o.Name then o.Name.Visible = false end

                                    if Config.ESPDistance and o.Distance then
                                        o.Distance.Visible = true
                                        o.Distance.Text = string.format("%dm", math.floor(dist))
                                        o.Distance.Position = Vector2.new(x + width / 2, y + height + 2)
                                        o.Distance.Size = Config.ESPDistanceSize; o.Distance.Color = Config.ESPColor
                                        o.Distance.Transparency = 1 - alpha
                                    elseif o.Distance then o.Distance.Visible = false end

                                    if Config.ESPHealth and o.HealthBar and o.HealthBg then
                                        local hpPct = readHealthPct(desc, hum)
                                        local barW = Config.ESPHealthWidth
                                        local barX = (Config.ESPHealthSide == "Right") and (x + width + 3) or (x - barW - 3)
                                        o.HealthBg.Visible = true
                                        o.HealthBg.Position = Vector2.new(barX, y)
                                        o.HealthBg.Size = Vector2.new(barW, height)
                                        o.HealthBg.Transparency = 0.4 + (1 - alpha) * 0.5
                                        o.HealthBar.Visible = true
                                        o.HealthBar.Position = Vector2.new(barX, y + height * (1 - hpPct))
                                        o.HealthBar.Size = Vector2.new(barW, math.max(0.01, height * hpPct))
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
                                                else line.Visible = false end
                                            end
                                        end
                                    elseif o.Skeleton then
                                        for _, line in ipairs(o.Skeleton) do line.Visible = false end
                                    end

                                    if Config.ESPTracer and o.Tracer then
                                        local origin
                                        if Config.ESPTracerOrigin == "Top" then origin = Vector2.new(vpSize.X / 2, 0)
                                        elseif Config.ESPTracerOrigin == "Center" then origin = Vector2.new(vpSize.X / 2, vpSize.Y / 2)
                                        else origin = Vector2.new(vpSize.X / 2, vpSize.Y) end
                                        o.Tracer.Visible = true
                                        o.Tracer.From = origin
                                        o.Tracer.To = Vector2.new(x + width / 2, y + height / 2)
                                        o.Tracer.Color = Config.ESPTracerColor
                                        o.Tracer.Thickness = Config.ESPTracerThickness
                                        o.Tracer.Transparency = 1 - alpha
                                    elseif o.Tracer then o.Tracer.Visible = false end
                                end
                            else
                                if o.Box then o.Box.Visible = false end
                                for _, l in ipairs(o.Corners) do l.Visible = false end
                                if o.Name then o.Name.Visible = false end
                                if o.Distance then o.Distance.Visible = false end
                                if o.HealthBg then o.HealthBg.Visible = false end
                                if o.HealthBar then o.HealthBar.Visible = false end
                                if o.Tracer then o.Tracer.Visible = false end
                                if o.Skeleton then for _, line in ipairs(o.Skeleton) do line.Visible = false end end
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
        if not aliveModels[model] or not model.Parent then destroyESP(model) end
    end

    if not Config.ESPTracer then
        for _, o in pairs(ESPObjects) do
            if o.Tracer and o.Tracer.Visible then o.Tracer.Visible = false end
        end
    end
end

-- ════════════════════════════════════════════════════════════════════
--  SKYBOX
-- ════════════════════════════════════════════════════════════════════

local SKYBOX_PRESETS = {
    Default = false,
    Night = {
        Bk = "rbxassetid://159454299", Dn = "rbxassetid://159454296",
        Ft = "rbxassetid://159454293", Lf = "rbxassetid://159454286",
        Rt = "rbxassetid://159454300", Up = "rbxassetid://159454288",
    },
    Sunset = {
        Bk = "rbxassetid://157951210", Dn = "rbxassetid://157951186",
        Ft = "rbxassetid://157951208", Lf = "rbxassetid://157951179",
        Rt = "rbxassetid://157951194", Up = "rbxassetid://157951219",
    },
    Cloudy = {
        Bk = "rbxassetid://570557514", Dn = "rbxassetid://570557552",
        Ft = "rbxassetid://570557439", Lf = "rbxassetid://570557386",
        Rt = "rbxassetid://570557475", Up = "rbxassetid://570557491",
    },
    Space = {
        Bk = "rbxassetid://150397643", Dn = "rbxassetid://150397660",
        Ft = "rbxassetid://150397620", Lf = "rbxassetid://150397633",
        Rt = "rbxassetid://150397649", Up = "rbxassetid://150397613",
    },
}

local SkyboxCustom = { Bk = "", Dn = "", Ft = "", Lf = "", Rt = "", Up = "" }

local function getSky()
    local sky = Lighting:FindFirstChildOfClass("Sky")
    if not sky then sky = Instance.new("Sky"); sky.Parent = Lighting end
    return sky
end

local function applySkybox(presetName)
    if presetName == "Default" then
        local sky = Lighting:FindFirstChildOfClass("Sky")
        if sky then sky:Destroy() end
        return
    end
    local preset = SKYBOX_PRESETS[presetName]
    if not preset then return end
    local sky = getSky()
    for k, id in pairs(preset) do pcall(function() sky[k] = id end) end
end

local function applyCustomSkybox()
    local any = false
    for _, v in pairs(SkyboxCustom) do if v ~= "" then any = true end end
    if not any then return end
    local sky = getSky()
    for k, id in pairs(SkyboxCustom) do
        if id ~= "" then pcall(function() sky[k] = id end) end
    end
end

local function applySkyboxFromConfig()
    if Config.SkyboxPreset == "Custom" then applyCustomSkybox() else applySkybox(Config.SkyboxPreset) end
end

-- ════════════════════════════════════════════════════════════════════
--  WEATHER
-- ════════════════════════════════════════════════════════════════════

local Weather = { part = nil, rain = nil, snow = nil, rainSound = nil, windSound = nil }
local RAIN_SOUND_ID = "rbxassetid://9112854440"
local WIND_SOUND_ID = "rbxassetid://9112854439"
local SNOW_TEXTURE  = "rbxasset://textures/particles/sparkles_main.dds"
local RAIN_TEXTURE  = "rbxasset://textures/particles/sparkles_main.dds"

local function ensureWeather()
    if Weather.part and Weather.part.Parent then return end

    local p = Instance.new("Part")
    p.Name = "CRYPTIX_Weather"
    p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false
    p.Transparency = 1; p.Size = Vector3.new(1, 1, 1); p.Parent = workspace
    Weather.part = p

    local rain = Instance.new("ParticleEmitter")
    rain.Name = "Rain"; rain.Enabled = false; rain.Texture = RAIN_TEXTURE
    rain.Rate = 800; rain.Lifetime = NumberRange.new(0.5, 0.9); rain.Speed = NumberRange.new(120, 170)
    rain.SpreadAngle = Vector2.new(2, 2); rain.EmissionDirection = Enum.NormalId.Bottom
    rain.Size = NumberSequence.new(0.35); rain.Squash = NumberSequence.new(8)
    rain.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0.9) })
    rain.Color = ColorSequence.new(Color3.fromRGB(190, 210, 235))
    rain.Acceleration = Vector3.new(0, -70, 0)
    rain.Parent = p
    Weather.rain = rain

    local snow = Instance.new("ParticleEmitter")
    snow.Name = "Snow"; snow.Enabled = false; snow.Texture = SNOW_TEXTURE
    snow.Rate = 260; snow.Lifetime = NumberRange.new(3, 5); snow.Speed = NumberRange.new(5, 12)
    snow.SpreadAngle = Vector2.new(30, 30); snow.EmissionDirection = Enum.NormalId.Bottom
    snow.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 0.2),
    })
    snow.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.7, 0.3), NumberSequenceKeypoint.new(1, 1),
    })
    snow.Color = ColorSequence.new(Color3.fromRGB(245, 248, 255))
    snow.LightEmission = 0.35; snow.Rotation = NumberRange.new(0, 360); snow.RotSpeed = NumberRange.new(-40, 40)
    snow.Acceleration = Vector3.new(3, -6, 0)
    snow.Parent = p
    Weather.snow = snow

    local function mkSound(id)
        local s = Instance.new("Sound")
        s.SoundId = id; s.Looped = true; s.Volume = 0; s.Parent = SoundService
        return s
    end
    Weather.rainSound = mkSound(RAIN_SOUND_ID)
    Weather.windSound = mkSound(WIND_SOUND_ID)
end

local function updateWeather()
    if Config.WeatherMode == "None" then
        if Weather.rain and Weather.rain.Enabled then Weather.rain.Enabled = false end
        if Weather.snow and Weather.snow.Enabled then Weather.snow.Enabled = false end
        if Weather.rainSound and Weather.rainSound.IsPlaying then Weather.rainSound:Stop() end
        if Weather.windSound and Weather.windSound.IsPlaying then Weather.windSound:Stop() end
        return
    end

    ensureWeather()
    local cam = workspace.CurrentCamera
    if Weather.part and cam then
        Weather.part.CFrame = cam.CFrame * CFrame.new(0, 35, -12)
    end

    Weather.rain.Enabled = (Config.WeatherMode == "Rain")
    Weather.snow.Enabled = (Config.WeatherMode == "Snow")
    Weather.rainSound.Volume = Config.WeatherVolume * 0.55
    Weather.windSound.Volume = Config.WeatherVolume * 0.40

    if Config.WeatherMode == "Rain" then
        if not Weather.rainSound.IsPlaying then pcall(function() Weather.rainSound:Play() end) end
        if not Weather.windSound.IsPlaying then pcall(function() Weather.windSound:Play() end) end
    elseif Config.WeatherMode == "Snow" then
        if Weather.rainSound.IsPlaying then pcall(function() Weather.rainSound:Stop() end) end
        if not Weather.windSound.IsPlaying then pcall(function() Weather.windSound:Play() end) end
    end
end

-- ════════════════════════════════════════════════════════════════════
--  WEAPON CHARMS
-- ════════════════════════════════════════════════════════════════════

local CharmSystem = { applied = {} }

local function removeCharmFromTool(tool)
    if not tool then return end
    local existing = tool:FindFirstChild("CRYPTIX_Charm")
    if existing then existing:Destroy() end
    CharmSystem.applied[tool] = nil
end

local function applyCharmToTool(tool)
    if not tool or not tool:IsA("Tool") then return end
    if not Config.CharmEnabled then return end
    local id = normalizeAssetId(Config.CharmImageId)
    if not id then return end
    if tool:FindFirstChild("CRYPTIX_Charm") then return end

    local handle = tool:FindFirstChild("Handle") or tool:FindFirstChild("HandlePart") or tool:FindFirstChildWhichIsA("BasePart")
    if not handle then return end

    local sz = Config.CharmSize
    local charm = Instance.new("Part")
    charm.Name = "CRYPTIX_Charm"
    charm.Size = Vector3.new(sz, sz, sz)
    charm.Anchored = false; charm.CanCollide = false; charm.CanTouch = false; charm.CanQuery = false
    charm.Massless = true
    charm.TopSurface = Enum.SurfaceType.Smooth; charm.BottomSurface = Enum.SurfaceType.Smooth
    pcall(function() charm.CustomPhysicalProperties = PhysicalProperties.new(0.01, 0, 0, 0, 0) end)

    local offsetY = -(handle.Size.Y / 2 + sz / 2 + 0.05)
    charm.CFrame = handle.CFrame * CFrame.new(0, offsetY, 0)

    for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom }) do
        local d = Instance.new("Decal")
        d.Face = face; d.Texture = id; d.Parent = charm
    end

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = charm; weld.Part1 = handle; weld.Parent = charm

    charm.Parent = tool
    CharmSystem.applied[tool] = true
end

local function applyCharmsToAllTools()
    local char = LocalPlayer.Character
    if not char then return end
    for _, child in ipairs(char:GetChildren()) do
        if child:IsA("Tool") then
            if Config.CharmEnabled then applyCharmToTool(child) else removeCharmFromTool(child) end
        end
    end
end

local function setupCharmListeners()
    local function onChar(char)
        if not char then return end
        char.ChildAdded:Connect(function(child)
            if child:IsA("Tool") and Config.CharmEnabled then
                task.wait(0.1)
                applyCharmToTool(child)
            end
        end)
        for _, child in ipairs(char:GetChildren()) do
            if child:IsA("Tool") and Config.CharmEnabled then applyCharmToTool(child) end
        end
    end
    onChar(LocalPlayer.Character)
    LocalPlayer.CharacterAdded:Connect(onChar)
end

-- ════════════════════════════════════════════════════════════════════
--  MUSIC
-- ════════════════════════════════════════════════════════════════════

local SoundsFolder
pcall(function()
    SoundsFolder = SoundService:FindFirstChild("CRYPTIX_Sounds")
    if not SoundsFolder then
        SoundsFolder = Instance.new("Folder")
        SoundsFolder.Name = "CRYPTIX_Sounds"; SoundsFolder.Parent = SoundService
    end
end)

local CATALOG_RAW = [[
Blinding Lights|The Weeknd;Save Your Tears|The Weeknd;Starboy|The Weeknd;Die For You|The Weeknd;After Hours|The Weeknd;
Shape of You|Ed Sheeran;Perfect|Ed Sheeran;Bad Habits|Ed Sheeran;Photograph|Ed Sheeran;Shivers|Ed Sheeran;
As It Was|Harry Styles;Watermelon Sugar|Harry Styles;Adore You|Harry Styles;Sign of the Times|Harry Styles;
Levitating|Dua Lipa;Don't Start Now|Dua Lipa;New Rules|Dua Lipa;Cold Heart|Dua Lipa;
Uptown Funk|Mark Ronson;Just the Way You Are|Bruno Mars;24K Magic|Bruno Mars;Die With a Smile|Bruno Mars;
Rolling in the Deep|Adele;Someone Like You|Adele;Hello|Adele;Easy on Me|Adele;
bad guy|Billie Eilish;Happier Than Ever|Billie Eilish;Lovely|Billie Eilish;BIRDS OF A FEATHER|Billie Eilish;
Shallow|Lady Gaga;Poker Face|Lady Gaga;Bad Romance|Lady Gaga;
Vampire|Olivia Rodrigo;drivers license|Olivia Rodrigo;good 4 u|Olivia Rodrigo;
Anti-Hero|Taylor Swift;Shake It Off|Taylor Swift;Blank Space|Taylor Swift;Love Story|Taylor Swift;Cruel Summer|Taylor Swift;Fortnight|Taylor Swift;
Flowers|Miley Cyrus;Wrecking Ball|Miley Cyrus;Party in the U.S.A.|Miley Cyrus;
Senorita|Shawn Mendes;Treat You Better|Shawn Mendes;Stitches|Shawn Mendes;
Wolves|Selena Gomez;Lose You to Love Me|Selena Gomez;
Sunflower|Post Malone;Circles|Post Malone;Rockstar|Post Malone;Better Now|Post Malone;Congratulations|Post Malone;
SICKO MODE|Travis Scott;goosebumps|Travis Scott;HIGHEST IN THE ROOM|Travis Scott;FE!N|Travis Scott;
God's Plan|Drake;Hotline Bling|Drake;One Dance|Drake;In My Feelings|Drake;Rich Flex|Drake;
HUMBLE.|Kendrick Lamar;Alright|Kendrick Lamar;Not Like Us|Kendrick Lamar;Luther|Kendrick Lamar;
Lose Yourself|Eminem;Without Me|Eminem;Stan|Eminem;Rap God|Eminem;Till I Collapse|Eminem;
Numb|Linkin Park;In the End|Linkin Park;Faint|Linkin Park;
Smells Like Teen Spirit|Nirvana;Come As You Are|Nirvana;Lithium|Nirvana;
Bohemian Rhapsody|Queen;We Will Rock You|Queen;Don't Stop Me Now|Queen;Another One Bites the Dust|Queen;
Sweet Child O' Mine|Guns N' Roses;Welcome to the Jungle|Guns N' Roses;November Rain|Guns N' Roses;
Back In Black|AC/DC;Highway to Hell|AC/DC;Thunderstruck|AC/DC;
Billie Jean|Michael Jackson;Beat It|Michael Jackson;Thriller|Michael Jackson;Smooth Criminal|Michael Jackson;
Sorry|Justin Bieber;Love Yourself|Justin Bieber;Peaches|Justin Bieber;Baby|Justin Bieber;
Despacito|Luis Fonsi;Mi Gente|J Balvin;Taki Taki|DJ Snake;Bailando|Enrique Iglesias;
Dynamite|BTS;Butter|BTS;Boy With Luv|BTS;Spring Day|BTS;FAKE LOVE|BTS;
How You Like That|BLACKPINK;DDU-DU DDU-DU|BLACKPINK;Kill This Love|BLACKPINK;Pink Venom|BLACKPINK;
Gangnam Style|PSY;
Hype Boy|NewJeans;OMG|NewJeans;Ditto|NewJeans;Super Shy|NewJeans;
Supernova|aespa;Next Level|aespa;Savage|aespa;
Fancy|TWICE;TT|TWICE;What is Love?|TWICE;
God Menu|Stray Kids;MANIAC|Stray Kids;S-Class|Stray Kids;
Left and Right|Charlie Puth;Attention|Charlie Puth;We Don't Talk Anymore|Charlie Puth;See You Again|Wiz Khalifa;
Closer|The Chainsmokers;Something Just Like This|The Chainsmokers;Don't Let Me Down|The Chainsmokers;
Wake Me Up|Avicii;Hey Brother|Avicii;The Nights|Avicii;
Faded|Alan Walker;Alone|Alan Walker;
Titanium|David Guetta;Without You|David Guetta;Memories|David Guetta;Hey Mama|David Guetta;
Chandelier|Sia;Cheap Thrills|Sia;Unstoppable|Sia;
Roar|Katy Perry;Firework|Katy Perry;Dark Horse|Katy Perry;
Believer|Imagine Dragons;Thunder|Imagine Dragons;Radioactive|Imagine Dragons;Demons|Imagine Dragons;Enemy|Imagine Dragons;
Counting Stars|OneRepublic;Apologize|OneRepublic;Secrets|OneRepublic;
Viva La Vida|Coldplay;Yellow|Coldplay;Fix You|Coldplay;Hymn for the Weekend|Coldplay;A Sky Full of Stars|Coldplay;
Don't Stop Believin'|Journey;Mr. Brightside|The Killers;Africa|Toto;Take On Me|a-ha;
I Wanna Dance with Somebody|Whitney Houston;I Will Always Love You|Whitney Houston;
September|Earth, Wind & Fire;Stayin' Alive|Bee Gees;Dancing Queen|ABBA;Mamma Mia|ABBA;
I Want It That Way|Backstreet Boys;
What Makes You Beautiful|One Direction;Story of My Life|One Direction;Night Changes|One Direction;
Beautiful Things|Benson Boone;In the Stars|Benson Boone;
Stick Season|Noah Kahan;Dial Drunk|Noah Kahan;
Last Night|Morgan Wallen;Whiskey Glasses|Morgan Wallen;
Espresso|Sabrina Carpenter;Please Please Please|Sabrina Carpenter;Feather|Sabrina Carpenter;Taste|Sabrina Carpenter;
A Bar Song (Tipsy)|Shaboozey;Good Luck, Babe!|Chappell Roan;HOT TO GO!|Chappell Roan;
Too Sweet|Hozier;Take Me to Church|Hozier;
Halo|Beyoncé;Crazy in Love|Beyoncé;Single Ladies|Beyoncé;TEXAS HOLD 'EM|Beyoncé;
Umbrella|Rihanna;Diamonds|Rihanna;Work|Rihanna;We Found Love|Rihanna;Stay|Rihanna;
Moves Like Jagger|Maroon 5;Sugar|Maroon 5;Payphone|Maroon 5;Girls Like You|Maroon 5;Memories|Maroon 5;
Stressed Out|Twenty One Pilots;Heathens|Twenty One Pilots;Ride|Twenty One Pilots;
Riptide|Vance Joy;Ho Hey|The Lumineers;
Pompeii|Bastille;Happier|Marshmello;Silence|Marshmello;
Lucid Dreams|Juice WRLD;All Girls Are the Same|Juice WRLD;Robbery|Juice WRLD;
XO Tour Llif3|Lil Uzi Vert;Just Wanna Rock|Lil Uzi Vert;
Moonlight|XXXTENTACION;SAD!|XXXTENTACION;Jocelyn Flores|XXXTENTACION;
Bad and Boujee|Migos;Walk It Talk It|Migos;
Old Town Road|Lil Nas X;MONTERO|Lil Nas X;Industry Baby|Lil Nas X;
Thank U, Next|Ariana Grande;7 rings|Ariana Grande;No Tears Left to Cry|Ariana Grande;we can't be friends|Ariana Grande;
Say So|Doja Cat;Paint The Town Red|Doja Cat;Kiss Me More|Doja Cat;Woman|Doja Cat;
WAP|Cardi B;Up|Cardi B;Bodak Yellow|Cardi B;
STAY|The Kid LAROI;Without You|The Kid LAROI;
Heat Waves|Glass Animals;
abcdefu|GAYLE;
First Class|Jack Harlow;Lovin On Me|Jack Harlow;
Unholy|Sam Smith;Stay With Me|Sam Smith;
Kill Bill|SZA;Snooze|SZA;Good Days|SZA;
Calm Down|Rema;
Cupid|FIFTY FIFTY;
greedy|Tate McRae;exes|Tate McRae;
Water|Tyla;
yes, and?|Ariana Grande;
Million Dollar Baby|Tommy Richman;
I Had Some Help|Post Malone;
APT.|ROSÉ;
Timeless|The Weeknd;
Sticky|Tyler, The Creator;
Luther|Kendrick Lamar;
Anxiety|Doechii;
ordinary|Alex Warren;
Messy|Lola Young;
Golden|HUNTR/X;
Soda Pop|Saja Boys;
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
    local encoded = trackUrl:gsub("([^%w])", function(c) return string.format("%%%02X", string.byte(c)) end)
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

local MusicPlayer = {
    Playing = false, CurrentIndex = 0, CurrentSound = nil,
    Volume = 0.5, Loop = false, Shuffle = false,
    Playlist = {}, GUI = nil, Root = nil, UI = {}, Built = false,
}

function MusicPlayer:BuildUI()
    if self.Built then return end
    self.Built = true

    local sg = Instance.new("ScreenGui")
    sg.Name = "CRYPTIX_Music"; sg.ResetOnSpawn = false; sg.IgnoreGuiInset = true; sg.DisplayOrder = 99998
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(sg) end end)
    local ok, _ = pcall(function() sg.Parent = CoreGui end)
    if not ok or not sg.Parent then sg.Parent = LocalPlayer:WaitForChild("PlayerGui") end
    self.GUI = sg

    local root = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(420, 600), BackgroundColor3 = C.bg,
        BackgroundTransparency = Config.GUIGlass and Config.GUIOpacity or 0,
        BorderSizePixel = 0, Visible = false,
    }, sg)
    corner(root, Config.GUIRadius)
    if Config.GUIGlass then glassStroke(root, 1, 0.72) end
    self.Root = root

    local header = new("Frame", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1 }, root)
    new("TextLabel", {
        Size = UDim2.new(1, -100, 0, 24), Position = UDim2.fromOffset(16, 10),
        BackgroundTransparency = 1, Text = "CRYPTIX Music",
        TextColor3 = C.accentSoft, Font = Enum.Font.GothamBlack, TextSize = 20,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, header)

    local closeBtn = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(24, 24), BackgroundColor3 = C.surface,
        Text = "×", TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 16,
        AutoButtonColor = false,
    }, header)
    corner(closeBtn, 6)
    closeBtn.MouseButton1Click:Connect(function() self:Hide() end)

    local dragging, dragStart, startPos = false, nil, nil
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = Vector2.new(input.Position.X, input.Position.Y); startPos = root.Position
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
        Position = UDim2.fromOffset(12, 64), Size = UDim2.fromOffset(396, 60),
        BackgroundColor3 = C.surface, BackgroundTransparency = Config.GUIGlass and 0.3 or 0, BorderSizePixel = 0,
    }, root)
    corner(np, 8)
    if Config.GUIGlass then glassStroke(np, 1, 0.8) end

    self.UI.nowPlaying = new("TextLabel", {
        Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 8),
        BackgroundTransparency = 1, Text = "Nothing playing", TextColor3 = C.text,
        Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, np)

    self.UI.nowArtist = new("TextLabel", {
        Size = UDim2.new(1, -20, 0, 16), Position = UDim2.fromOffset(10, 30),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.textDim,
        Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, np)

    local controls = new("Frame", {
        Position = UDim2.fromOffset(12, 132), Size = UDim2.fromOffset(396, 44), BackgroundTransparency = 1,
    }, root)

    local function makeCtrl(text, x, w, cb)
        local btn = new("TextButton", {
            Position = UDim2.fromOffset(x, 4), Size = UDim2.fromOffset(w, 36),
            BackgroundColor3 = C.surface, Text = text, TextColor3 = C.text,
            Font = Enum.Font.GothamBold, TextSize = 16, AutoButtonColor = false,
        }, controls)
        corner(btn, 8)
        btn.MouseButton1Click:Connect(cb)
        return btn
    end

    self.UI.shuffle   = makeCtrl("🔀", 0, 60, function() self.Shuffle = not self.Shuffle; self:UpdateUI() end)
    self.UI.prev      = makeCtrl("⏮", 72, 60, function() self:Prev() end)
    self.UI.playPause = makeCtrl("▶", 144, 108, function() self:Toggle() end)
    self.UI.next      = makeCtrl("⏭", 264, 60, function() self:Next() end)
    self.UI.loop      = makeCtrl("🔁", 336, 60, function() self.Loop = not self.Loop; self:UpdateUI() end)

    local srcRow = new("Frame", {
        Position = UDim2.fromOffset(12, 190), Size = UDim2.fromOffset(396, 30), BackgroundTransparency = 1,
    }, root)

    local spotifyAddBtn = new("TextButton", {
        Size = UDim2.fromOffset(190, 28), BackgroundColor3 = C.spotify,
        Text = "＋ Spotify URL", TextColor3 = Color3.fromRGB(0, 0, 0),
        Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false,
    }, srcRow)
    corner(spotifyAddBtn, 6)
    spotifyAddBtn.MouseButton1Click:Connect(function() self:ShowAddModal() end)

    local topSongsBtn = new("TextButton", {
        Position = UDim2.fromOffset(198, 0), Size = UDim2.fromOffset(198, 28),
        BackgroundColor3 = C.accent, Text = "★ Top Songs (" .. #Catalog .. ")",
        TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamBold,
        TextSize = 12, AutoButtonColor = false,
    }, srcRow)
    corner(topSongsBtn, 6)
    topSongsBtn.MouseButton1Click:Connect(function() self:ShowTopSongsModal() end)

    new("TextLabel", {
        Size = UDim2.fromOffset(100, 20), Position = UDim2.fromOffset(12, 226),
        BackgroundTransparency = 1, Text = "PLAYLIST", TextColor3 = C.accent,
        Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
    }, root)

    local clearBtn = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 224),
        Size = UDim2.fromOffset(80, 22), BackgroundColor3 = C.surface, Text = "Clear",
        TextColor3 = C.danger, Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false,
    }, root)
    corner(clearBtn, 6)
    clearBtn.MouseButton1Click:Connect(function()
        self:Stop(); self.Playlist = {}; self:RebuildPlaylistUI()
    end)

    self.UI.playlistFrame = new("ScrollingFrame", {
        Position = UDim2.fromOffset(12, 254), Size = UDim2.fromOffset(396, 334),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.accent, CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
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
            Text = "Empty playlist", TextColor3 = C.textDim, Font = Enum.Font.Gotham,
            TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center,
        }, self.UI.playlistFrame)
        return
    end
    for i, song in ipairs(self.Playlist) do
        local row = new("Frame", {
            Size = UDim2.new(1, -8, 0, 50), BackgroundColor3 = C.surface,
            BackgroundTransparency = Config.GUIGlass and 0.3 or 0,
            BorderSizePixel = 0, LayoutOrder = i,
        }, self.UI.playlistFrame)
        corner(row, 6)

        new("TextLabel", {
            Size = UDim2.fromOffset(24, 50), Position = UDim2.fromOffset(6, 0),
            BackgroundTransparency = 1, Text = tostring(i), TextColor3 = C.textDim,
            Font = Enum.Font.GothamBold, TextSize = 12,
        }, row)

        new("TextLabel", {
            Size = UDim2.new(1, -140, 0, 20), Position = UDim2.fromOffset(32, 6),
            BackgroundTransparency = 1, Text = song.name, TextColor3 = C.text,
            Font = Enum.Font.GothamMedium, TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)

        new("TextLabel", {
            Size = UDim2.new(1, -140, 0, 16), Position = UDim2.fromOffset(32, 26),
            BackgroundTransparency = 1,
            Text = (song.artist or "Unknown") .. (song.id and "" or " · no ID"),
            TextColor3 = song.id and C.textDim or C.danger,
            Font = Enum.Font.Gotham, TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)

        local removeBtn = new("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0),
            Size = UDim2.fromOffset(24, 24), BackgroundColor3 = C.surfaceHover,
            Text = "×", TextColor3 = C.danger, Font = Enum.Font.GothamBold, TextSize = 14,
            AutoButtonColor = false,
        }, row)
        corner(removeBtn, 4)

        local idx = i
        removeBtn.MouseButton1Click:Connect(function() self:RemoveSong(idx) end)

        if song.id then
            local playBtn = new("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -32, 0.5, 0),
                Size = UDim2.fromOffset(24, 24), BackgroundColor3 = C.surfaceHover,
                Text = "▶", TextColor3 = C.accent, Font = Enum.Font.GothamBold,
                TextSize = 12, AutoButtonColor = false,
            }, row)
            corner(playBtn, 4)
            playBtn.MouseButton1Click:Connect(function() self:PlayIndex(idx) end)
        else
            local setBtn = new("TextButton", {
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -32, 0.5, 0),
                Size = UDim2.fromOffset(56, 24), BackgroundColor3 = C.accent,
                Text = "SET ID", TextColor3 = Color3.fromRGB(255, 255, 255),
                Font = Enum.Font.GothamBold, TextSize = 10, AutoButtonColor = false,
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
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(360, 200), BackgroundColor3 = C.bg,
        BackgroundTransparency = Config.GUIGlass and Config.GUIOpacity or 0,
        BorderSizePixel = 0, ZIndex = 20,
    }, self.GUI)
    corner(modal, 12)
    if Config.GUIGlass then glassStroke(modal, 1, 0.72) end

    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 6),
        BackgroundTransparency = 1, Text = "Roblox Audio ID for:",
        TextColor3 = C.accentSoft, Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 21,
    }, modal)

    new("TextLabel", {
        Size = UDim2.new(1, -24, 0, 20), Position = UDim2.fromOffset(12, 32),
        BackgroundTransparency = 1, Text = song.name .. " — " .. (song.artist or "Unknown"),
        TextColor3 = C.text, Font = Enum.Font.GothamMedium, TextSize = 12, ZIndex = 21,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, modal)

    local box = new("TextBox", {
        Position = UDim2.fromOffset(12, 62), Size = UDim2.new(1, -24, 0, 34),
        BackgroundColor3 = C.surface, BorderSizePixel = 0,
        PlaceholderText = "rbxassetid://... or numeric ID", PlaceholderColor3 = C.textDim,
        Text = song.id or "", TextColor3 = C.text, Font = Enum.Font.Gotham,
        TextSize = 12, ClearTextOnFocus = false, ZIndex = 21,
    }, modal)
    corner(box, 6)

    local saveBtn = new("TextButton", {
        Position = UDim2.fromOffset(12, 110), Size = UDim2.new(0.5, -16, 0, 34),
        BackgroundColor3 = C.accent, Text = "Save", TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, ZIndex = 21,
    }, modal)
    corner(saveBtn, 6)
    saveBtn.MouseButton1Click:Connect(function()
        local norm = normalizeAssetId(box.Text)
        if norm then
            song.id = norm
            AudioMap[keyOf(song.name, song.artist)] = norm
            saveAudioMap()
            modal:Destroy()
            self:RebuildPlaylistUI()
            self:UpdateUI()
            toast("Audio ID saved for " .. song.name, C.success)
        end
    end)

    local cancelBtn = new("TextButton", {
        Position = UDim2.new(0.5, 4, 0, 110), Size = UDim2.new(0.5, -16, 0, 34),
        BackgroundColor3 = C.surface, Text = "Cancel", TextColor3 = C.text,
        Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, ZIndex = 21,
    }, modal)
    corner(cancelBtn, 6)
    cancelBtn.MouseButton1Click:Connect(function() modal:Destroy() end)
end

function MusicPlayer:ShowAddModal()
    local modal = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(400, 280), BackgroundColor3 = C.bg,
        BackgroundTransparency = Config.GUIGlass and Config.GUIOpacity or 0,
        BorderSizePixel = 0, ZIndex = 10,
    }, self.GUI)
    corner(modal, 12)
    if Config.GUIGlass then glassStroke(modal, 1, 0.72) end

    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 8),
        BackgroundTransparency = 1, Text = "Add from Spotify",
        TextColor3 = C.spotify, Font = Enum.Font.GothamBold, TextSize = 16, ZIndex = 11,
    }, modal)

    local urlBox = new("TextBox", {
        Position = UDim2.fromOffset(16, 68), Size = UDim2.new(1, -32, 0, 36),
        BackgroundColor3 = C.surface, BorderSizePixel = 0,
        PlaceholderText = "https://open.spotify.com/track/...", PlaceholderColor3 = C.textDim,
        Text = "", TextColor3 = C.text, Font = Enum.Font.Gotham, TextSize = 12,
        ClearTextOnFocus = false, ZIndex = 11,
    }, modal)
    corner(urlBox, 8)

    local statusLbl = new("TextLabel", {
        Size = UDim2.new(1, -32, 0, 30), Position = UDim2.fromOffset(16, 110),
        BackgroundTransparency = 1, Text = "", TextColor3 = C.textMuted,
        Font = Enum.Font.Gotham, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, ZIndex = 11,
    }, modal)

    local addBtn = new("TextButton", {
        Position = UDim2.fromOffset(16, 230), Size = UDim2.new(0.5, -20, 0, 38),
        BackgroundColor3 = C.spotify, Text = "Resolve & Add",
        TextColor3 = Color3.fromRGB(0, 0, 0), Font = Enum.Font.GothamBold,
        TextSize = 13, AutoButtonColor = false, ZIndex = 11,
    }, modal)
    corner(addBtn, 8)

    local cancelBtn = new("TextButton", {
        Position = UDim2.new(0.5, 4, 0, 230), Size = UDim2.new(0.5, -20, 0, 38),
        BackgroundColor3 = C.surface, Text = "Cancel", TextColor3 = C.text,
        Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, ZIndex = 11,
    }, modal)
    corner(cancelBtn, 8)
    cancelBtn.MouseButton1Click:Connect(function() modal:Destroy() end)

    addBtn.MouseButton1Click:Connect(function()
        local url = urlBox.Text
        if not url or url == "" then
            statusLbl.Text = "Paste a URL first."; statusLbl.TextColor3 = C.danger; return
        end
        statusLbl.Text = "Resolving..."; statusLbl.TextColor3 = C.textMuted

        task.spawn(function()
            local tracks, err = resolveSpotifyUrl(url)
            if not tracks then
                statusLbl.Text = err or "Failed."; statusLbl.TextColor3 = C.danger; return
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
            toast(("Added %d track%s"):format(added, added == 1 and "" or "s"), C.spotify)
            task.wait(1.2)
            modal:Destroy()
        end)
    end)
end

function MusicPlayer:ShowTopSongsModal()
    local modal = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(460, 560), BackgroundColor3 = C.bg,
        BackgroundTransparency = Config.GUIGlass and Config.GUIOpacity or 0,
        BorderSizePixel = 0, ZIndex = 10,
    }, self.GUI)
    corner(modal, 12)
    if Config.GUIGlass then glassStroke(modal, 1, 0.72) end

    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 8),
        BackgroundTransparency = 1, Text = "Top Songs (" .. #Catalog .. ")",
        TextColor3 = C.accentSoft, Font = Enum.Font.GothamBold, TextSize = 16, ZIndex = 11,
    }, modal)

    local searchBox = new("TextBox", {
        Position = UDim2.fromOffset(16, 54), Size = UDim2.new(1, -32, 0, 32),
        BackgroundColor3 = C.surface, BorderSizePixel = 0,
        PlaceholderText = "Search...", PlaceholderColor3 = C.textDim,
        Text = "", TextColor3 = C.text, Font = Enum.Font.Gotham, TextSize = 12,
        ClearTextOnFocus = false, ZIndex = 11,
    }, modal)
    corner(searchBox, 8)

    local listFrame = new("ScrollingFrame", {
        Position = UDim2.fromOffset(16, 94), Size = UDim2.new(1, -32, 1, -150),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.accent, CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = 11,
    }, modal)
    new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, listFrame)

    local closeBtn = new("TextButton", {
        AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10),
        Size = UDim2.fromOffset(160, 30), BackgroundColor3 = C.surface, Text = "Close",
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
            local match = filter == "" or entry.title:lower():find(filter, 1, true) ~= nil or entry.artist:lower():find(filter, 1, true) ~= nil
            if match then
                shown = shown + 1
                if shown <= 400 then
                    local row = new("Frame", {
                        Size = UDim2.new(1, -8, 0, 40), BackgroundColor3 = C.surface,
                        BorderSizePixel = 0, LayoutOrder = shown,
                    }, listFrame)
                    corner(row, 6)

                    new("TextLabel", {
                        Size = UDim2.new(1, -70, 0, 18), Position = UDim2.fromOffset(10, 4),
                        BackgroundTransparency = 1, Text = entry.title, TextColor3 = C.text,
                        Font = Enum.Font.GothamMedium, TextSize = 12,
                        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                    }, row)

                    local hasId = AudioMap[entry.key] and AudioMap[entry.key] ~= ""
                    new("TextLabel", {
                        Size = UDim2.new(1, -70, 0, 14), Position = UDim2.fromOffset(10, 22),
                        BackgroundTransparency = 1,
                        Text = entry.artist .. (hasId and " · ID ✓" or " · no ID"),
                        TextColor3 = hasId and C.success or C.textDim,
                        Font = Enum.Font.Gotham, TextSize = 10,
                        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                    }, row)

                    local addBtn = new("TextButton", {
                        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
                        Size = UDim2.fromOffset(52, 26), BackgroundColor3 = C.accent,
                        Text = "＋", TextColor3 = Color3.fromRGB(255, 255, 255),
                        Font = Enum.Font.GothamBold, TextSize = 14, AutoButtonColor = false,
                    }, row)
                    corner(addBtn, 6)
                    addBtn.MouseButton1Click:Connect(function()
                        local id = resolveAudioId(entry.title, entry.artist)
                        self:AddTrack(entry.title, entry.artist, id)
                        toast("Added " .. entry.title, C.accent)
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
        id = normalizeAssetId(audioId),
    })
    self:RebuildPlaylistUI()
    self:UpdateUI()
end

function MusicPlayer:PlayIndex(index)
    if #self.Playlist == 0 or index < 1 or index > #self.Playlist then return end
    local song = self.Playlist[index]
    if not song.id then self:PromptAudioId(index); return end

    if self.CurrentSound then
        pcall(function() self.CurrentSound:Stop(); self.CurrentSound:Destroy() end)
        self.CurrentSound = nil
    end

    local sound = Instance.new("Sound")
    sound.SoundId = song.id; sound.Volume = self.Volume; sound.Looped = self.Loop
    sound.Parent = SoundsFolder or SoundService
    pcall(function() sound:Play() end)

    self.CurrentSound = sound; self.CurrentIndex = index; self.Playing = true
    sound.Ended:Connect(function()
        if not self.Loop then self:Next() end
    end)
    self:UpdateUI()
end

function MusicPlayer:Next()
    if #self.Playlist == 0 then return end
    local nextIdx
    if self.Shuffle then nextIdx = math.random(1, #self.Playlist)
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
    self.Playing = false; self.CurrentIndex = 0; self:UpdateUI()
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
local Searchables = {}
local SectionContainers = {}
local TabFrames = {}
local TabButtons = {}
local TabIndicators = {}

local function refreshAll()
    for _, fn in ipairs(guiRefreshers) do pcall(fn) end
end

local function filterSearch(query)
    query = query:lower():gsub("^%s+", ""):gsub("%s+$", "")
    local searching = query ~= ""
    if searching then
        for _, sec in ipairs(SectionContainers) do
            if sec.container then sec.container.Visible = true end
            if sec.header then sec.header.Text = "▾  " .. sec.title end
            sec.collapsed = false
        end
    end
    for _, entry in ipairs(Searchables) do
        if not searching then entry.row.Visible = true
        else entry.row.Visible = entry.text:find(query, 1, true) ~= nil end
    end
end

local function registerSearchable(row, text)
    table.insert(Searchables, { row = row, text = text:lower() })
end

local function buildGUI()
    local sg = Instance.new("ScreenGui")
    sg.Name = GUI_NAME; sg.ResetOnSpawn = false; sg.IgnoreGuiInset = true; sg.DisplayOrder = 99999
    pcall(function() if syn and syn.protect_gui then syn.protect_gui(sg) end end)
    local ok, _ = pcall(function() sg.Parent = CoreGui end)
    if not ok or not sg.Parent then sg.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    local root = new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -640, 0.5, 0),
        Size = UDim2.fromOffset(640, 480), BackgroundColor3 = C.bg,
        BackgroundTransparency = Config.GUIGlass and Config.GUIOpacity or 0,
        BorderSizePixel = 0, ClipsDescendants = true,
    }, sg)
    corner(root, Config.GUIRadius)
    if Config.GUIGlass then glassStroke(root, 1, 0.72) end

    local bgImage = new("ImageLabel", {
        Name = "GUI_BgImage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        BorderSizePixel = 0, Image = Config.GUIBgImage, ImageTransparency = Config.GUIBgImageTrans,
        ScaleType = (Config.GUIBgImageMode == "Fit" and Enum.ScaleType.Fit)
            or (Config.GUIBgImageMode == "Tile" and Enum.ScaleType.Tile)
            or Enum.ScaleType.Crop,
        ZIndex = 0,
    }, root)
    corner(bgImage, Config.GUIRadius)

    local bgDark = new("Frame", {
        Name = "GUI_BgDark", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = Config.GUIBgImage ~= "" and (1 - Config.GUIBgImageDarken) or 1,
        BorderSizePixel = 0, ZIndex = 0,
    }, root)
    corner(bgDark, Config.GUIRadius)

    table.insert(guiRefreshers, function()
        bgImage.Image = Config.GUIBgImage
        bgImage.ImageTransparency = Config.GUIBgImageTrans
        bgImage.ScaleType = (Config.GUIBgImageMode == "Fit" and Enum.ScaleType.Fit)
            or (Config.GUIBgImageMode == "Tile" and Enum.ScaleType.Tile)
            or Enum.ScaleType.Crop
        bgDark.BackgroundTransparency = Config.GUIBgImage ~= "" and (1 - Config.GUIBgImageDarken) or 1
        root.BackgroundTransparency = Config.GUIGlass and Config.GUIOpacity or 0
        for _, c in ipairs(root:GetChildren()) do
            if c:IsA("UICorner") then c.CornerRadius = UDim.new(0, Config.GUIRadius) end
        end
        local stroke = root:FindFirstChildOfClass("UIStroke")
        if Config.GUIGlass and not stroke then glassStroke(root, 1, 0.72)
        elseif not Config.GUIGlass and stroke then stroke:Destroy() end
    end)

    local header = new("Frame", { Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, ZIndex = 3 }, root)
    new("TextLabel", {
        Size = UDim2.new(1, -100, 0, 22), Position = UDim2.fromOffset(18, 10),
        BackgroundTransparency = 1, Text = "CRYPTIX",
        TextColor3 = C.accentSoft, Font = Enum.Font.GothamBlack, TextSize = 20,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, header)

    new("TextLabel", {
        Size = UDim2.new(1, -100, 0, 14), Position = UDim2.fromOffset(18, 30),
        BackgroundTransparency = 1, Text = "BRM5 · v5",
        TextColor3 = C.textDim, Font = Enum.Font.GothamMedium, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, header)

    local closeBtn = new("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(26, 26), BackgroundColor3 = C.surface,
        BackgroundTransparency = Config.GUIGlass and 0.4 or 0,
        Text = "×", TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 16,
        AutoButtonColor = false,
    }, header)
    corner(closeBtn, 8)
    closeBtn.MouseButton1Click:Connect(function()
        State.GUIOpen = false
        TweenService:Create(root, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
            Position = UDim2.new(0, -640, 0.5, 0),
        }):Play()
    end)

    local dragging, dragStart, startPos = false, nil, nil
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = Vector2.new(input.Position.X, input.Position.Y); startPos = root.Position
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

    local searchHolder = new("Frame", {
        Position = UDim2.fromOffset(126, 50), Size = UDim2.fromOffset(500, 32), BackgroundTransparency = 1, ZIndex = 3,
    }, root)

    local searchBox = new("TextBox", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.surface,
        BackgroundTransparency = Config.GUIGlass and 0.35 or 0,
        BorderSizePixel = 0, PlaceholderText = "🔍  search settings...",
        PlaceholderColor3 = C.textDim, Text = "", TextColor3 = C.text,
        Font = Enum.Font.GothamMedium, TextSize = 12, ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
    }, searchHolder)
    corner(searchBox, 8)
    new("UIPadding", { PaddingLeft = UDim.new(0, 10) }, searchBox)
    if Config.GUIGlass then glassStroke(searchBox, 1, 0.85) end
    searchBox:GetPropertyChangedSignal("Text"):Connect(function() filterSearch(searchBox.Text) end)

    local sidebar = new("Frame", {
        Position = UDim2.fromOffset(8, 90), Size = UDim2.fromOffset(110, 360), BackgroundTransparency = 1, ZIndex = 2,
    }, root)
    new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, sidebar)

    local content = new("Frame", {
        Position = UDim2.fromOffset(126, 90), Size = UDim2.fromOffset(500, 360),
        BackgroundColor3 = C.surface,
        BackgroundTransparency = Config.GUIGlass and 0.3 or 0,
        BorderSizePixel = 0, ZIndex = 2,
    }, root)
    corner(content, 10)
    new("UIPadding", {
        PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
        PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
    }, content)
    if Config.GUIGlass then glassStroke(content, 1, 0.85) end

    local curtain = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.bg,
        BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 99, Visible = false,
    }, content)
    corner(curtain, 10)

    local statusBar = new("Frame", {
        Position = UDim2.fromOffset(8, 454), Size = UDim2.fromOffset(624, 20),
        BackgroundTransparency = 1, ZIndex = 3,
    }, root)
    local statusText = new("TextLabel", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
        Text = "ESP: ON · Weather: None · Charms: Off",
        TextColor3 = C.textMuted, Font = Enum.Font.GothamMedium, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, statusBar)
    new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, statusText)

    table.insert(guiRefreshers, function()
        content.BackgroundTransparency = Config.GUIGlass and 0.3 or 0
        searchBox.BackgroundTransparency = Config.GUIGlass and 0.35 or 0
        for _, b in pairs(TabButtons) do
            if b:IsDescendantOf(root) then b.BackgroundTransparency = Config.GUIGlass and 0.35 or 0 end
        end
    end)

    local function selectTab(name)
        curtain.Visible = true
        curtain.BackgroundTransparency = 0
        for n, f in pairs(TabFrames) do f.Visible = (n == name) end
        for n, b in pairs(TabButtons) do
            TweenService:Create(b, TweenInfo.new(0.15), {
                BackgroundColor3 = (n == name) and C.accent or C.surface,
            }):Play()
        end
        for n, ind in pairs(TabIndicators) do
            ind.BackgroundTransparency = (n == name) and 0 or 1
        end
        TweenService:Create(curtain, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
        task.delay(0.25, function() curtain.Visible = false end)
        if TabFrames[name] and TabFrames[name]:IsA("ScrollingFrame") then
            pcall(function() TabFrames[name].CanvasPosition = Vector2.new(0, 0) end)
        end
    end

    local function createTab(name, icon)
        local container = new("Frame", {
            Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, LayoutOrder = #TabButtons + 1,
        }, sidebar)

        local indicator = new("Frame", {
            Size = UDim2.new(0, 3, 1, -10), Position = UDim2.fromOffset(0, 5),
            BackgroundColor3 = C.accent, BackgroundTransparency = 1, BorderSizePixel = 0,
        }, container)
        corner(indicator, 2)
        TabIndicators[name] = indicator

        local btn = new("TextButton", {
            Size = UDim2.new(1, -6, 1, 0), Position = UDim2.fromOffset(6, 0),
            BackgroundColor3 = C.surface,
            BackgroundTransparency = Config.GUIGlass and 0.35 or 0,
            Text = (icon or "") .. "  " .. name,
            TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
        }, container)
        corner(btn, 8)
        new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, btn)
        btn.MouseButton1Click:Connect(function() selectTab(name) end)
        TabButtons[name] = btn

        local frame = new("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 3, ScrollBarImageColor3 = C.accent,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false,
        }, content)
        new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, frame)
        TabFrames[name] = frame

        return frame
    end

    local orderByParent = setmetatable({}, { __mode = "k" })
    local function nextOrder(parent)
        orderByParent[parent] = (orderByParent[parent] or 0) + 1
        return orderByParent[parent]
    end

    local function makeSection(parent, title)
        local sectionHolder = new("Frame", {
            Size = UDim2.new(1, -10, 0, 0), BackgroundTransparency = 1,
            LayoutOrder = nextOrder(parent), AutomaticSize = Enum.AutomaticSize.Y,
        }, parent)
        new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, sectionHolder)

        local headerBtn = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = C.bg,
            BackgroundTransparency = Config.GUIGlass and 0.4 or 0,
            Text = "▾  " .. title, TextColor3 = C.accent,
            Font = Enum.Font.GothamBold, TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
            LayoutOrder = 1,
        }, sectionHolder)
        corner(headerBtn, 4)
        new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, headerBtn)

        local container = new("Frame", {
            Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1,
            LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.Y,
        }, sectionHolder)
        new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, container)

        local sec = { header = headerBtn, container = container, title = title, collapsed = false }
        table.insert(SectionContainers, sec)

        headerBtn.MouseButton1Click:Connect(function()
            sec.collapsed = not sec.collapsed
            container.Visible = not sec.collapsed
            headerBtn.Text = (sec.collapsed and "▸  " or "▾  ") .. title
        end)

        return container
    end

    local function makeToggle(parent, label, key)
        local row = new("Frame", {
            Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.bg,
            BackgroundTransparency = Config.GUIGlass and 0.35 or 0,
            BorderSizePixel = 0, LayoutOrder = nextOrder(parent),
        }, parent)
        corner(row, 6)

        new("TextLabel", {
            Size = UDim2.new(1, -62, 1, 0), Position = UDim2.fromOffset(12, 0),
            BackgroundTransparency = 1, Text = label, TextColor3 = C.text,
            Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        local btn = new("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
            Size = UDim2.fromOffset(42, 20), BackgroundColor3 = C.surfaceHover,
            Text = "", AutoButtonColor = false,
        }, row)
        corner(btn, 10)

        local thumb = new("Frame", {
            Size = UDim2.fromOffset(16, 16), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
        }, btn)
        corner(thumb, 8)

        local function refresh()
            local v = Config[key]
            TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundColor3 = v and C.accent or C.surfaceHover }):Play()
            TweenService:Create(thumb, TweenInfo.new(0.15), { Position = v and UDim2.fromOffset(23, 2) or UDim2.fromOffset(2, 2) }):Play()
        end
        table.insert(guiRefreshers, refresh)
        refresh()

        btn.MouseButton1Click:Connect(function()
            Config[key] = not Config[key]
            refresh()
            if key == "ESPTracer" and not Config.ESPTracer then
                for _, o in pairs(ESPObjects) do
                    if o.Tracer then o.Tracer.Visible = false end
                end
            end
            if key == "GUIGlass" or key == "CharmEnabled" then
                refreshAll()
                if key == "CharmEnabled" then
                    applyCharmsToAllTools()
                    toast("Charms " .. (Config.CharmEnabled and "enabled" or "disabled"), C.accent)
                end
            end
        end)

        registerSearchable(row, label)
        return row
    end

    local function makeSlider(parent, label, key, minV, maxV, isInt)
        local row = new("Frame", {
            Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = C.bg,
            BackgroundTransparency = Config.GUIGlass and 0.35 or 0,
            BorderSizePixel = 0, LayoutOrder = nextOrder(parent),
        }, parent)
        corner(row, 6)

        new("TextLabel", {
            Size = UDim2.new(1, -70, 0, 20), Position = UDim2.fromOffset(12, 4),
            BackgroundTransparency = 1, Text = label, TextColor3 = C.text,
            Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        local valLbl = new("TextLabel", {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 4),
            Size = UDim2.fromOffset(55, 20), BackgroundTransparency = 1,
            Text = tostring(Config[key]), TextColor3 = C.accent,
            Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right,
        }, row)

        local track = new("Frame", {
            AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -10),
            Size = UDim2.new(1, -24, 0, 5), BackgroundColor3 = C.surfaceHover, BorderSizePixel = 0,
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
            Size = UDim2.fromOffset(11, 11), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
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
            if key:sub(1, 3) == "GUI" then refreshAll() end
        end

        track.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging2 = true; setFromX(input.Position.X)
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
        registerSearchable(row, label)
        return row
    end

    local function makeCycle(parent, label, key, options)
        local row = new("Frame", {
            Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.bg,
            BackgroundTransparency = Config.GUIGlass and 0.35 or 0,
            BorderSizePixel = 0, LayoutOrder = nextOrder(parent),
        }, parent)
        corner(row, 6)

        new("TextLabel", {
            Size = UDim2.new(1, -120, 1, 0), Position = UDim2.fromOffset(12, 0),
            BackgroundTransparency = 1, Text = label, TextColor3 = C.text,
            Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        local valBtn = new("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
            Size = UDim2.fromOffset(96, 22), BackgroundColor3 = C.surfaceHover,
            Text = tostring(Config[key]), TextColor3 = C.accentSoft,
            Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false,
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
            if key == "SkyboxPreset" then applySkyboxFromConfig(); toast("Skybox: " .. Config[key], C.accent) end
            if key == "GUIBgImageMode" then refreshAll() end
        end)

        refresh()
        registerSearchable(row, label)
        return row
    end

    local COLOR_PRESETS = {
        { color = Color3.fromRGB(180, 160, 255) }, { color = Color3.fromRGB(255, 80, 80) },
        { color = Color3.fromRGB(100, 255, 150) }, { color = Color3.fromRGB(100, 160, 255) },
        { color = Color3.fromRGB(255, 220, 100) }, { color = Color3.fromRGB(100, 240, 240) },
        { color = Color3.fromRGB(255, 120, 200) }, { color = Color3.fromRGB(240, 240, 240) },
    }

    local function makeColors(parent, label, key)
        local row = new("Frame", {
            Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = C.bg,
            BackgroundTransparency = Config.GUIGlass and 0.35 or 0,
            BorderSizePixel = 0, LayoutOrder = nextOrder(parent),
        }, parent)
        corner(row, 6)

        new("TextLabel", {
            Size = UDim2.new(1, -40, 0, 16), Position = UDim2.fromOffset(12, 4),
            BackgroundTransparency = 1, Text = label, TextColor3 = C.text,
            Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        }, row)

        local preview = new("Frame", {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4),
            Size = UDim2.fromOffset(24, 14), BackgroundColor3 = Config[key], BorderSizePixel = 0,
        }, row)
        corner(preview, 4)

        for i, preset in ipairs(COLOR_PRESETS) do
            local col = (i - 1) % 8
            local rowIdx = math.floor((i - 1) / 8)
            local sw = new("TextButton", {
                Position = UDim2.fromOffset(12 + col * 34, 26 + rowIdx * 18),
                Size = UDim2.fromOffset(30, 14), BackgroundColor3 = preset.color,
                BorderSizePixel = 0, Text = "", AutoButtonColor = false,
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
        registerSearchable(row, label)
        return row
    end

    local function makeButton(parent, label, callback, color)
        local btn = new("TextButton", {
            Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = color or C.accent,
            Text = label, TextColor3 = Color3.fromRGB(255, 255, 255),
            Font = Enum.Font.GothamBold, TextSize = 12,
            AutoButtonColor = false, LayoutOrder = nextOrder(parent),
        }, parent)
        corner(btn, 6)
        btn.MouseButton1Click:Connect(callback)
        registerSearchable(btn, label)
        return btn
    end

    -- TAB: ESP
    local espTab = createTab("ESP", "◈")
    makeSection(espTab, "MAIN")
    makeToggle(espTab, "ESP Enabled",        "ESPEnabled")
    makeToggle(espTab, "Ignore Teammates",   "ESPIgnoreTeam")
    makeToggle(espTab, "Show Self",          "ESPShowSelf")
    makeToggle(espTab, "Show NPCs",          "ESPShowNPCs")
    makeToggle(espTab, "Fade With Distance", "ESPFadeWithDistance")
    makeSlider(espTab, "Max Distance", "ESPMaxDistance", 100, 5000, true)

    makeSection(espTab, "BOX")
    makeToggle(espTab, "Box", "ESPBox")
    makeCycle (espTab, "Box Style", "ESPBoxStyle", { "Full", "Corners" })
    makeSlider(espTab, "Box Thickness", "ESPBoxThickness", 1, 5, false)

    makeSection(espTab, "SKELETON")
    makeToggle(espTab, "Skeleton", "ESPSkeleton")
    makeSlider(espTab, "Skeleton Thickness", "ESPSkeletonThickness", 1, 5, false)

    makeSection(espTab, "HEALTH")
    makeToggle(espTab, "Health Bar", "ESPHealth")
    makeCycle (espTab, "Health Side", "ESPHealthSide", { "Left", "Right" })
    makeSlider(espTab, "Health Width", "ESPHealthWidth", 2, 10, true)

    makeSection(espTab, "INFO")
    makeToggle(espTab, "Name",          "ESPName")
    makeSlider(espTab, "Name Size",     "ESPNameSize", 10, 22, true)
    makeToggle(espTab, "Distance",      "ESPDistance")
    makeSlider(espTab, "Distance Size", "ESPDistanceSize", 10, 22, true)

    makeSection(espTab, "TRACER")
    makeToggle(espTab, "Tracer",        "ESPTracer")
    makeCycle (espTab, "Tracer Origin", "ESPTracerOrigin", { "Bottom", "Top", "Center" })
    makeSlider(espTab, "Tracer Thickness", "ESPTracerThickness", 1, 5, false)

    makeSection(espTab, "HIGHLIGHT")
    makeToggle(espTab, "Highlight", "ESPHighlight")
    makeSlider(espTab, "Highlight Outline", "ESPHighlightOutline", 0, 1, false)

    makeSection(espTab, "COLORS")
    makeColors(espTab, "ESP Color",    "ESPColor")
    makeColors(espTab, "Health Color", "ESPHealthColor")
    makeColors(espTab, "Tracer Color", "ESPTracerColor")

    -- TAB: EFFECTS
    local effectsTab = createTab("Effects", "✦")
    makeSection(effectsTab, "SKYBOX")
    makeCycle(effectsTab, "Skybox Preset", "SkyboxPreset", { "Default", "Night", "Sunset", "Cloudy", "Space", "Custom" })

    for _, k in ipairs({ "Bk", "Dn", "Ft", "Lf", "Rt", "Up" }) do
        local row = new("Frame", {
            Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = nextOrder(effectsTab),
        }, effectsTab)
        new("TextLabel", {
            Size = UDim2.fromOffset(34, 28), BackgroundTransparency = 1, Text = k,
            TextColor3 = C.textMuted, Font = Enum.Font.GothamBold, TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)
        local box = new("TextBox", {
            Position = UDim2.fromOffset(38, 2), Size = UDim2.new(1, -42, 0, 24),
            BackgroundColor3 = C.bg, BorderSizePixel = 0,
            PlaceholderText = "rbxassetid://...", PlaceholderColor3 = C.textDim,
            Text = SkyboxCustom[k] or "", TextColor3 = C.text,
            Font = Enum.Font.Gotham, TextSize = 11, ClearTextOnFocus = false,
        }, row)
        corner(box, 4)
        box:GetPropertyChangedSignal("Text"):Connect(function() SkyboxCustom[k] = box.Text end)
    end

    makeButton(effectsTab, "Apply Custom Skybox", function()
        Config.SkyboxPreset = "Custom"
        applyCustomSkybox()
        refreshAll()
        toast("Custom skybox applied", C.accent)
    end, C.accent)

    makeSection(effectsTab, "WEATHER")
    makeCycle(effectsTab, "Weather Mode", "WeatherMode", { "None", "Rain", "Snow" })
    makeSlider(effectsTab, "Weather Volume", "WeatherVolume", 0, 1, false)

    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1,
        Text = "Rain = streaks + rain + wind. Snow = flakes + wind.",
        TextColor3 = C.textDim, Font = Enum.Font.Gotham, TextSize = 10,
        TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = nextOrder(effectsTab),
    }, effectsTab)

    -- TAB: WEAPON
    local weaponTab = createTab("Weapon", "⚔")
    makeSection(weaponTab, "CHARM")
    makeToggle(weaponTab, "Enable Charms", "CharmEnabled")

    local charmIdRow = new("Frame", {
        Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = nextOrder(weaponTab),
    }, weaponTab)
    local charmIdBox = new("TextBox", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.bg, BorderSizePixel = 0,
        PlaceholderText = "Charm image: rbxassetid://... or ID",
        PlaceholderColor3 = C.textDim, Text = Config.CharmImageId,
        TextColor3 = C.text, Font = Enum.Font.Gotham, TextSize = 11, ClearTextOnFocus = false,
    }, charmIdRow)
    corner(charmIdBox, 6)
    new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, charmIdBox)
    charmIdBox:GetPropertyChangedSignal("Text"):Connect(function()
        Config.CharmImageId = charmIdBox.Text
        if Config.CharmEnabled then applyCharmsToAllTools() end
    end)

    makeSlider(weaponTab, "Charm Size", "CharmSize", 0.05, 0.5, false)
    makeButton(weaponTab, "Apply Charm Now", function()
        applyCharmsToAllTools()
        toast("Charm applied to equipped tools", C.success)
    end, C.accent)
    makeButton(weaponTab, "Remove All Charms", function()
        if LocalPlayer.Character then
            for _, child in ipairs(LocalPlayer.Character:GetChildren()) do
                if child:IsA("Tool") then removeCharmFromTool(child) end
            end
        end
        toast("Charms removed", C.danger)
    end, C.danger)

    -- TAB: GUI
    local guiTab = createTab("GUI", "◐")
    makeSection(guiTab, "STYLE")
    makeToggle(guiTab, "Glass Effect", "GUIGlass")
    makeSlider(guiTab, "Window Opacity", "GUIOpacity", 0, 1, false)
    makeSlider(guiTab, "Corner Radius", "GUIRadius", 0, 30, true)

    makeSection(guiTab, "BACKGROUND IMAGE")
    local bgImageBox = new("TextBox", {
        Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.bg, BorderSizePixel = 0,
        PlaceholderText = "rbxassetid://1234567890", PlaceholderColor3 = C.textDim,
        Text = Config.GUIBgImage, TextColor3 = C.text, Font = Enum.Font.Gotham,
        TextSize = 11, ClearTextOnFocus = false, LayoutOrder = nextOrder(guiTab),
    }, guiTab)
    corner(bgImageBox, 6)
    new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, bgImageBox)
    bgImageBox:GetPropertyChangedSignal("Text"):Connect(function()
        local txt = bgImageBox.Text:gsub("%s", "")
        if txt ~= "" and not txt:match("^rbxassetid://") and txt:match("^%d+$") then
            txt = "rbxassetid://" .. txt
        end
        Config.GUIBgImage = txt
        refreshAll()
    end)

    makeSlider(guiTab, "Image Transparency", "GUIBgImageTrans", 0, 1, false)
    makeSlider(guiTab, "Image Darken", "GUIBgImageDarken", 0, 1, false)
    makeCycle (guiTab, "Image Mode", "GUIBgImageMode", { "Fill", "Fit", "Tile" })
    makeButton(guiTab, "Clear Background Image", function()
        Config.GUIBgImage = ""
        bgImageBox.Text = ""
        refreshAll()
        toast("Background cleared", C.textMuted)
    end, C.danger)

    makeSection(guiTab, "PRESETS")
    makeButton(guiTab, "Preset · Dark Glass", function()
        Config.GUIGlass = true; Config.GUIOpacity = 0.72; Config.GUIRadius = 14
        Config.GUIBgImage = ""; bgImageBox.Text = ""
        refreshAll(); toast("Dark Glass applied", C.accent)
    end, C.accent)
    makeButton(guiTab, "Preset · Solid", function()
        Config.GUIGlass = false; Config.GUIOpacity = 0; Config.GUIRadius = 8
        refreshAll(); toast("Solid applied", C.accent)
    end, C.surface)
    makeButton(guiTab, "Preset · Frosted Heavy", function()
        Config.GUIGlass = true; Config.GUIOpacity = 0.52; Config.GUIRadius = 20
        refreshAll(); toast("Frosted Heavy applied", C.accent)
    end, C.accentSoft)

    -- TAB: STARTUP (NEW — script auto-exec)
    local startupTab = createTab("Startup", "⚡")
    makeSection(startupTab, "SCRIPT AUTOLOAD")

    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1,
        Text = "Auto-runs the script every time you join a game.\nUses your executor's autoexec folder + teleport queue.",
        TextColor3 = C.textDim, Font = Enum.Font.Gotham, TextSize = 10,
        TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = nextOrder(startupTab),
    }, startupTab)

    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
        Text = "Script URL (raw)", TextColor3 = C.textMuted,
        Font = Enum.Font.GothamMedium, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(startupTab),
    }, startupTab)

    local urlBox = new("TextBox", {
        Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = C.bg, BorderSizePixel = 0,
        PlaceholderText = "https://raw.githubusercontent.com/.../cryptix.lua",
        PlaceholderColor3 = C.textDim, Text = Config.ScriptURL or "",
        TextColor3 = C.text, Font = Enum.Font.Gotham, TextSize = 11,
        ClearTextOnFocus = false, LayoutOrder = nextOrder(startupTab),
    }, startupTab)
    corner(urlBox, 6)
    new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, urlBox)
    urlBox:GetPropertyChangedSignal("Text"):Connect(function()
        Config.ScriptURL = urlBox.Text
    end)

    local aeStatus = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1,
        Text = "checking...", TextColor3 = C.textMuted, Font = Enum.Font.Gotham,
        TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = nextOrder(startupTab),
    }, startupTab)

    local function refreshAutoExecStatus()
        local installed = isAutoExecInstalled()
        if installed then
            aeStatus.Text = "✓ Auto-exec installed"
            aeStatus.TextColor3 = C.success
        else
            aeStatus.Text = "✗ Auto-exec not installed"
            aeStatus.TextColor3 = C.textMuted
        end
    end
    refreshAutoExecStatus()
    table.insert(guiRefreshers, refreshAutoExecStatus)

    local startupBtnRow = new("Frame", {
        Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1,
        LayoutOrder = nextOrder(startupTab),
    }, startupTab)

    local function sBtn(text, x, w, color, cb)
        local b = new("TextButton", {
            Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, 32),
            BackgroundColor3 = color or C.surface, Text = text, TextColor3 = C.text,
            Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false,
        }, startupBtnRow)
        corner(b, 6)
        b.MouseButton1Click:Connect(cb)
        return b
    end

    sBtn("Install", 0, 110, C.accent, function()
        local url = Config.ScriptURL
        if not url or url == "" then
            toast("Paste the script URL first", C.danger); return
        end
        local ok, result = installAutoExec(url)
        if ok then
            toast("Installed → " .. tostring(result), C.success)
            refreshAutoExecStatus()
        else
            toast("Failed: " .. tostring(result), C.danger)
        end
    end)

    sBtn("Remove", 116, 90, C.danger, function()
        if removeAutoExec() then
            toast("Auto-exec removed", C.success)
            refreshAutoExecStatus()
        else
            toast("Nothing to remove", C.textMuted)
        end
    end)

    sBtn("Queue Teleport", 212, 130, C.accentSoft, function()
        local url = Config.ScriptURL
        if not url or url == "" then
            toast("Paste the script URL first", C.danger); return
        end
        local ok, msg = queueOnTeleportLoader(url)
        toast("Teleport: " .. tostring(msg), ok and C.success or C.danger)
    end)

    sBtn("Get URL", 348, 100, C.surface, function()
        toast("GitHub → your file → Raw button → copy URL", C.accentSoft)
    end)

    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1,
        Text = "How to get the URL:\n• GitHub → your script file → click 'Raw' → copy URL\n• Pastebin → use the /raw/ link\n• URL must return plain Lua text, not an HTML page",
        TextColor3 = C.textDim, Font = Enum.Font.Gotham, TextSize = 9,
        TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = nextOrder(startupTab),
    }, startupTab)

    -- TAB: CONFIG
    local configTab = createTab("Config", "▤")
    makeSection(configTab, "CONFIG LIST")

    local cfgNameBox = new("TextBox", {
        Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.bg, BorderSizePixel = 0,
        PlaceholderText = "config name", PlaceholderColor3 = C.textDim,
        Text = State.CurrentConfig or "", TextColor3 = C.text,
        Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false,
        LayoutOrder = nextOrder(configTab),
    }, configTab)
    corner(cfgNameBox, 6)
    new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, cfgNameBox)

    local cfgStatus = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
        Text = "autoload: " .. (getAutoload() or "none"),
        TextColor3 = C.textDim, Font = Enum.Font.Gotham, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(configTab),
    }, configTab)

    local cfgListFrame = new("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 130), BackgroundColor3 = C.bg,
        BackgroundTransparency = Config.GUIGlass and 0.4 or 0,
        BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.accent,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y, LayoutOrder = nextOrder(configTab),
    }, configTab)
    corner(cfgListFrame, 6)
    new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, cfgListFrame)

    local function refreshConfigList()
        for _, c in ipairs(cfgListFrame:GetChildren()) do
            if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
        end
        local names = listConfigs()
        if #names == 0 then
            new("TextLabel", {
                Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = "No configs yet",
                TextColor3 = C.textDim, Font = Enum.Font.Gotham, TextSize = 11,
            }, cfgListFrame)
            return
        end
        local autoloadName = getAutoload()
        for i, name in ipairs(names) do
            local row = new("TextButton", {
                Size = UDim2.new(1, -4, 0, 24),
                BackgroundColor3 = (name == State.CurrentConfig) and C.accent or C.bg,
                Text = (name == autoloadName and "★ " or "") .. name,
                TextColor3 = C.text, Font = Enum.Font.GothamMedium, TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
                LayoutOrder = i,
            }, cfgListFrame)
            corner(row, 4)
            new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, row)

            local clickedName = name
            row.MouseButton1Click:Connect(function()
                if loadConfig(clickedName) then
                    State.CurrentConfig = clickedName
                    cfgNameBox.Text = clickedName
                    refreshAll()
                    refreshConfigList()
                    applySkyboxFromConfig()
                    applyCharmsToAllTools()
                    cfgStatus.Text = "loaded: " .. clickedName
                    cfgStatus.TextColor3 = C.success
                    toast("Loaded: " .. clickedName, C.success)
                end
            end)
        end
    end

    local cfgButtonRow = new("Frame", {
        Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, LayoutOrder = nextOrder(configTab),
    }, configTab)

    local function smallBtn(text, x, w, color, cb)
        local b = new("TextButton", {
            Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, 30),
            BackgroundColor3 = color or C.surface, Text = text, TextColor3 = C.text,
            Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false,
        }, cfgButtonRow)
        corner(b, 6)
        b.MouseButton1Click:Connect(cb)
        return b
    end

    smallBtn("Save", 0, 112, C.accent, function()
        local name = cfgNameBox.Text:gsub("%s+", "_")
        if name == "" then cfgStatus.Text = "enter a name"; cfgStatus.TextColor3 = C.danger; return end
        if saveConfig(name) then
            State.CurrentConfig = name
            refreshConfigList()
            cfgStatus.Text = "saved: " .. name; cfgStatus.TextColor3 = C.success
            toast("Saved: " .. name, C.success)
        else
            cfgStatus.Text = "save failed"; cfgStatus.TextColor3 = C.danger
        end
    end)

    smallBtn("New", 120, 112, C.success, function()
        local name = cfgNameBox.Text:gsub("%s+", "_")
        if name == "" then cfgStatus.Text = "enter a name"; cfgStatus.TextColor3 = C.danger; return end
        saveConfig(name)
        State.CurrentConfig = name
        refreshConfigList()
        cfgStatus.Text = "created: " .. name; cfgStatus.TextColor3 = C.success
        toast("Created: " .. name, C.success)
    end)

    smallBtn("Delete", 240, 112, C.danger, function()
        local name = cfgNameBox.Text:gsub("%s+", "_")
        if name == "" then return end
        if deleteConfig(name) then
            if State.CurrentConfig == name then State.CurrentConfig = nil end
            refreshConfigList()
            cfgStatus.Text = "deleted: " .. name; cfgStatus.TextColor3 = C.textMuted
            toast("Deleted: " .. name, C.danger)
        end
    end)

    smallBtn("Auto", 360, 112, C.accentSoft, function()
        local name = cfgNameBox.Text:gsub("%s+", "_")
        if name == "" then return end
        setAutoload(name)
        refreshConfigList()
        cfgStatus.Text = "autoload: " .. name; cfgStatus.TextColor3 = C.success
        toast("Config autoload: " .. name, C.accentSoft)
    end)

    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1,
        Text = "auto = load this CONFIG every time script starts (not the script itself)",
        TextColor3 = C.textDim, Font = Enum.Font.Gotham, TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(configTab),
    }, configTab)

    refreshConfigList()

    -- TAB: MUSIC
    local musicTab = createTab("Music", "♪")
    makeSection(musicTab, "MUSIC PLAYER")
    makeButton(musicTab, "Open Music Player", function() MusicPlayer:Show() end, C.accent)
    makeButton(musicTab, "★ Browse Top Songs (" .. #Catalog .. ")", function()
        MusicPlayer:BuildUI()
        MusicPlayer:ShowTopSongsModal()
    end, C.surface)
    makeButton(musicTab, "＋ Add Spotify URL", function()
        MusicPlayer:BuildUI()
        MusicPlayer:ShowAddModal()
    end, C.spotify)

    selectTab("ESP")

    task.spawn(function()
        while root.Parent do
            statusText.Text = ("ESP: %s · Weather: %s · Charms: %s · Skybox: %s")
                :format(Config.ESPEnabled and "ON" or "OFF", Config.WeatherMode,
                        Config.CharmEnabled and "On" or "Off", Config.SkyboxPreset)
            task.wait(0.5)
        end
    end)

    State.GUIRoot = root
    State.GUIScreen = sg
    State.ToggleGUI = function()
        State.GUIOpen = not State.GUIOpen
        local target = State.GUIOpen and UDim2.new(0, 16, 0.5, 0) or UDim2.new(0, -640, 0.5, 0)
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

    applySkyboxFromConfig()
    setupCharmListeners()

    buildGUI()

    task.wait(0.2)
    if State.ToggleGUI and not State.GUIOpen then
        State.ToggleGUI()
    end
    if not Config.GUISilent then
        toast("CRYPTIX loaded", C.accent)
    end
end)

-- LOOPS
RunService.RenderStepped:Connect(function()
    pcall(updateESP)
    pcall(updateWeather)
end)