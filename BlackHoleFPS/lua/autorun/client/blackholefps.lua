-- BlackHoleFPS: client-side performance settings, HUD, alerts, profiles, rules, history and benchmark.
-- This is a normal Garry's Mod addon. It does not need LuauLib.
-- Type "blackholefps_config" in the console, or use the button in the C menu.
-- Game convars are changed with RunConsoleCommand, because the game blocks SetInt/Revert on them.


local OPTIONS = {
    -- Lighting
    { id = "shadows",     category = "Lighting", label = "Dynamic shadows off",       cvar = "r_shadows",               on = 0 },
    { id = "dynlights",   category = "Lighting", label = "Dynamic lights off",        cvar = "r_dynamic",               on = 0 },
    { id = "detailprops", category = "Lighting", label = "Detail props off",          cvar = "r_drawdetailprops",       on = 0 },

    -- Effects
    { id = "particles",   category = "Effects",  label = "Particles off",             cvar = "r_drawparticles",         on = 0 },
    { id = "motionblur",  category = "Effects",  label = "Motion blur off",           cvar = "mat_motion_blur_enabled", on = 0 },
    { id = "decals",      category = "Effects",  label = "Fewer decals (limit 50)",   cvar = "r_decals",                on = 50 },
    { id = "modeldecals", category = "Effects",  label = "Model decals off",          cvar = "r_drawmodeldecals",       on = 0 },
    { id = "ropes",       category = "Effects",  label = "Ropes off",                 cvar = "r_drawropes",             on = 0 },
    { id = "ragdolls",    category = "Effects",  label = "Ragdoll limit 5",           cvar = "g_ragdoll_maxcount",      on = 5 },

    -- World
    { id = "sky3d",       category = "World",    label = "3D skybox off",             cvar = "r_3dsky",                 on = 0 },
    { id = "waterrefl",   category = "World",    label = "Water reflections off",     cvar = "r_waterdrawreflection",   on = 0 },
    { id = "waterrefr",   category = "World",    label = "Water refraction off",      cvar = "r_waterdrawrefraction",   on = 0 },

    -- More lighting and post-processing (only shown if this build has the convar)
    { id = "specular",    category = "Lighting", label = "Specular lighting off",    cvar = "mat_specular",            on = 0 },
    { id = "bloom",       category = "Effects",  label = "Bloom off",                cvar = "mat_disable_bloom",       on = 1 },
    { id = "vignette",    category = "Effects",  label = "Vignette off",             cvar = "mat_vignette_enable",     on = 0 },
    { id = "flecks",      category = "Effects",  label = "Dust flecks off",          cvar = "r_drawflecks",            on = 0 },
    { id = "threadbones", category = "World",    label = "Threaded bone setup on (multi-core CPUs)", cvar = "cl_threaded_bone_setup", on = 1 },

    -- More graphics options (only shown if this build has the convar)
    { id = "lod",         category = "World",    label = "Lower model detail (r_lod 2)",         cvar = "r_lod",                on = 2 },
    { id = "radiosity",   category = "Lighting", label = "Lower radiosity (r_radiosity 1)",      cvar = "r_radiosity",          on = 1 },
    { id = "propsdist",   category = "World",    label = "Props draw distance 1500",             cvar = "r_propsmaxdist",       on = 1500 },
    { id = "fastnobump",  category = "Lighting", label = "Fast normal maps",                     cvar = "mat_fastnobump",       on = 1 },
}


local PRESETS = {
    vanilla = {},
    balanced = {
        shadows = true, particles = true, motionblur = true, sky3d = true,
    },
    max = {
        shadows = true, dynlights = true, detailprops = true, particles = true,
        motionblur = true, decals = true, ropes = true, ragdolls = true,
        sky3d = true, waterrefl = true, waterrefr = true,
    },
    ultralow = {
        shadows = true, dynlights = true, detailprops = true, particles = true,
        motionblur = true, decals = true, modeldecals = true, ropes = true,
        ragdolls = true, sky3d = true, waterrefl = true, waterrefr = true,
        specular = true, bloom = true, vignette = true, flecks = true,
        lod = true, radiosity = true,
    },
    visual = {
        modeldecals = true, waterrefl = true, waterrefr = true,
    },
    competitive = {
        motionblur = true, particles = true, ropes = true, ragdolls = true, detailprops = true,
    },
    screenshot = {},
}

-- Battery is manual: it applies the same options as Balanced
PRESETS.battery = PRESETS.balanced

local PRESET_NAMES = { "vanilla", "balanced", "max", "ultralow", "visual", "competitive", "battery", "screenshot" }

local PRESET_INFO = {
    vanilla     = "Engine defaults. Nothing is changed.",
    balanced    = "Turns off the most expensive shadows and effects, keeps most visuals.",
    max         = "Turns off almost every effect, for the highest FPS.",
    ultralow    = "Turns off every option in the list. Also used by the emergency button.",
    visual      = "Keeps the look. Only model decals and water reflections are reduced.",
    competitive = "Clean view for fights: no motion blur, particles, ropes or extra detail.",
    battery     = "Same as Balanced. Manual, because Lua cannot detect the laptop charger.",
    screenshot  = "Engine defaults, for screenshots and videos.",
}

local BENCH_STEPS = { "vanilla", "balanced", "max" }


local THEMES = {
    { name = "Classic", bg = Color(0, 0, 0),   text = Color(255, 255, 255), good = Color(120, 255, 120), mid = Color(255, 220, 100), bad = Color(255, 100, 100) },
    { name = "Ocean",   bg = Color(0, 20, 40), text = Color(220, 240, 255), good = Color(90, 220, 255),  mid = Color(140, 180, 255), bad = Color(255, 120, 160) },
    { name = "Pink",    bg = Color(40, 0, 30), text = Color(255, 230, 245), good = Color(255, 150, 220), mid = Color(255, 200, 120), bad = Color(255, 80, 120) },
}

-- Blue, orange and magenta are easier to tell apart for most types of color blindness
local COLORBLIND_THEME = {
    name = "Colorblind", bg = Color(0, 0, 0), text = Color(255, 255, 255),
    good = Color(80, 160, 255), mid = Color(255, 190, 60), bad = Color(220, 80, 220),
}

-- 4. SAVED SETTINGS (name, default)

local SETTING_DEFS = {
    { "blackholefps_counter",          "0" },
    { "blackholefps_graph",            "0" },
    { "blackholefps_frametime",        "0" },
    { "blackholefps_frametime_graph",  "0" },
    { "blackholefps_compact",          "0" },
    { "blackholefps_hud_bg",           "1" },
    { "blackholefps_hud_alpha",        "150" },
    { "blackholefps_hud_pos",          "1" },   -- 0 top-left, 1 top-right, 2 bottom-left, 3 bottom-right
    { "blackholefps_hud_size",         "2" },   -- 1 small, 2 medium, 3 large
    { "blackholefps_hud_theme",        "0" },   -- 0 classic, 1 ocean, 2 pink
    { "blackholefps_hud_below",        "0" },
    { "blackholefps_hud_x",            "-1" },  -- -1 means "use the corner from blackholefps_hud_pos"
    { "blackholefps_hud_y",            "-1" },
    { "blackholefps_hud_scale",        "100" }, -- 50 to 200 percent
    { "blackholefps_hud_bgfps",        "0" },   -- background color follows the FPS
    { "blackholefps_graph_style",      "0" },   -- 0 line, 1 area
    { "blackholefps_graph_drops",      "0" },   -- mark sudden drops on the graph
    { "blackholefps_thr_good",         "60" },  -- FPS at or above this is green
    { "blackholefps_thr_mid",          "30" },  -- FPS at or above this is yellow
    { "blackholefps_hud_shadow",       "1" },   -- text shadow for readability
    { "blackholefps_show_rule",        "0" },   -- show the active rule on the counter
    { "blackholefps_show_preset",      "0" },   -- show the last preset on the counter
    { "blackholefps_rule_chat",        "1" },   -- chat message when a rule changes the settings
    { "blackholefps_ui_sounds",        "0" },   -- sound when a preset is applied
    { "blackholefps_graph_h",          "50" },  -- graph height in pixels (30 to 120)
    { "blackholefps_bug_offscreen",    "0" },   -- keep windows on the screen
    { "blackholefps_bug_missing",      "0" },   -- warn about missing models
    { "blackholefps_bug_settings_auto", "0" },  -- back up sensitivity, mouse, FOV and volume
    { "blackholefps_bug_session",      "1" },   -- tell me when the last session did not close
    { "blackholefps_colorblind",       "0" },
    { "blackholefps_show_below",       "0" },
    { "blackholefps_show_trend",       "0" },
    { "blackholefps_show_avg5",        "0" },
    { "blackholefps_show_low",         "0" },
    { "blackholefps_show_minmax",      "0" },
    { "blackholefps_show_stutter",     "0" },
    { "blackholefps_show_clock",       "0" },
    { "blackholefps_show_ping",        "0" },
    { "blackholefps_show_players",     "0" },
    { "blackholefps_show_map",         "0" },
    { "blackholefps_show_mem",         "0" },
    { "blackholefps_show_ents",        "0" },
    { "blackholefps_show_tick",        "0" },
    { "blackholefps_npc_lod",          "0" },
    { "blackholefps_prop_lod",         "0" },
    { "blackholefps_player_lod",       "0" },
    { "blackholefps_small_prop_dist",  "0" },  -- hide small props farther than this (0 = off)
    { "blackholefps_warn_below",       "0" },
    { "blackholefps_warn_cooldown",    "60" },
    { "blackholefps_warn_sound",       "0" },
    { "blackholefps_ping_warn",        "0" },
    { "blackholefps_ent_warn",         "0" },
    { "blackholefps_spike_ms",         "0" },
    { "blackholefps_gc_interval",      "0" },
    { "blackholefps_mem_warn_mb",      "0" },
    { "blackholefps_auto_low",         "0" },
    { "blackholefps_sample_ms",        "100" },
    { "blackholefps_color_brightness", "0" },
    { "blackholefps_color_contrast",   "1" },
    { "blackholefps_color_saturation", "1" },
}

for _, opt in ipairs(OPTIONS) do
    CreateClientConVar("blackholefps_" .. opt.id, "0", true, false)
end

for _, def in ipairs(SETTING_DEFS) do
    CreateClientConVar(def[1], def[2], true, false)
end

CreateClientConVar("blackholefps_autoload", "", true, false)
CreateClientConVar("blackholefps_lastpreset", "", true, false)
CreateClientConVar("blackholefps_lasttab", "0", true, false)


local PROFILE_FILE = "blackholefps/profiles.json"
local BACKUP_FILE = "blackholefps/profiles_backup.json"
local SESSION_LOG = "blackholefps/session_log.txt"
local SESSION_CSV = "blackholefps/sessions.csv"
local BENCH_LOG = "blackholefps/benchmarks.txt"
local BENCH_LAST = "blackholefps/bench_last.json"
local SPIKE_LOG = "blackholefps/spikes.txt"
local HISTORY_FILE = "blackholefps/history.json"
local AUTO_FILE = "blackholefps/auto.json"
local CSV_HISTORY = "blackholefps/history.csv"
local HTML_REPORT = "blackholefps/report.html"


local function CVInt(name)
    local c = GetConVar(name)
    return c and c:GetInt() or 0
end

local function CVFloat(name)
    local c = GetConVar(name)
    return c and c:GetFloat() or 0
end

local function CVBool(name)
    local c = GetConVar(name)
    return c ~= nil and c:GetBool()
end

local function CVString(name)
    local c = GetConVar(name)
    return c and c:GetString() or ""
end

local function IsEnabled(id)
    return CVBool("blackholefps_" .. id)
end

local function ChatTip(text)
    chat.AddText(Color(255, 200, 80), "[BlackHoleFPS] ", color_white, text)
end

local function TickRate()
    local interval = engine.TickInterval and engine.TickInterval() or 0
    return interval > 0 and math.floor(1 / interval + 0.5) or 0
end

local function ReadJSON(path)
    local raw = file.Read(path, "DATA")
    return raw and util.JSONToTable(raw) or {}
end

local function WriteJSON(path, data)
    file.CreateDir("blackholefps")
    file.Write(path, util.TableToJSON(data, true))
end


local GRAPH_POINTS = 100
local recent = {}                 -- last 300 FPS samples
local graph = {}                  -- FPS history for the graph
local graphDrops = {}             -- true where the FPS fell sharply, same index as graph
local frameMs = {}                -- last 100 frame times in ms
local stutterTimes = {}           -- RealTime() of each frame slower than 50 ms
local secondAvgs = {}             -- one average per second, up to 5 minutes (300 entries)
local secSum, secCount, secStart = 0, 0, RealTime()
local prevFPS = nil

local sessionMin, sessionMax, sessionSum, sessionCount = math.huge, 0, 0, 0
local sessionBelow = 0
local startedAt = RealTime()
local lastSample = 0
local lastGC = RealTime()
local lowSince = nil
local lowAutoSince = nil
local autoLowDone = false
local lastWarnAt = {}
local tipShown = false

local trackedMap = game.GetMap()
local mapSum, mapCount = 0, 0

local benchmark = nil
local benchRunning = false
local undoState = nil
local toggled = false
local toggleBackup = nil

local ruleName = nil             -- name of the rule that is currently applied, or nil
local ruleBackup = nil           -- settings from before the first rule was applied

local lastBox = nil              -- where the counter was drawn last frame (used for dragging)
local dragMode = false
local dragOffset = nil
local currentSheet = nil

local function CurrentFPS()
    local sum, n = 0, 0

    for i = math.max(1, #recent - 4), #recent do
        sum = sum + recent[i]
        n = n + 1
    end

    return n > 0 and math.floor(sum / n + 0.5) or 0
end

local function OnePercentLow()
    if #recent < 10 then return 0 end

    local copy = {}
    for i, v in ipairs(recent) do copy[i] = v end
    table.sort(copy)

    local count = math.max(1, math.floor(#copy * 0.01 + 0.5))
    local sum = 0

    for i = 1, count do
        sum = sum + copy[i]
    end

    return math.floor(sum / count + 0.5)
end

local function StutterCount()
    local now = RealTime()
    local n = 0

    for _, t in ipairs(stutterTimes) do
        if now - t <= 10 then n = n + 1 end
    end

    return n
end

local function SessionAverage()
    return sessionCount > 0 and (sessionSum / sessionCount) or 0
end

local function SessionMin()
    return sessionMin == math.huge and 0 or sessionMin
end

-- The "low" threshold: the chat warning value if set, otherwise 60 FPS
local function BelowThreshold()
    local t = CVInt("blackholefps_warn_below")
    if t > 0 then return t end
    return 60
end

local function BelowPercent()
    if sessionCount == 0 then return 0 end
    return sessionBelow / sessionCount * 100
end

-- Average of the last 5 minutes, from the per-second averages
local function FiveMinAverage()
    if #secondAvgs == 0 then return 0 end

    local sum = 0
    for _, v in ipairs(secondAvgs) do
        sum = sum + v
    end

    return sum / #secondAvgs
end

-- "^" when the last 2 seconds are clearly higher than the 2 seconds before, "v" when lower, "-" when stable
local function TrendMark()
    if #recent < 40 then return "-" end

    local newSum, oldSum = 0, 0

    for i = #recent - 19, #recent do
        newSum = newSum + recent[i]
    end

    for i = #recent - 39, #recent - 20 do
        oldSum = oldSum + recent[i]
    end

    local newAvg, oldAvg = newSum / 20, oldSum / 20
    if oldAvg <= 0 then return "-" end

    local ratio = (newAvg - oldAvg) / oldAvg

    if ratio > 0.05 then
        return "^"
    elseif ratio < -0.05 then
        return "v"
    end

    return "-"
end

-- 8. COLOR (brightness, contrast, saturation)

local COLOR_ENGINE = {
    { own = "blackholefps_color_brightness", cvar = "pp_colormod_brightness" },
    { own = "blackholefps_color_contrast",   cvar = "pp_colormod_contrast" },
    { own = "blackholefps_color_saturation", cvar = "pp_colormod_color" },
}

-- Turns the color post-effect on only when a value differs from the engine default
local function ApplyColor()
    local changed = false

    for _, c in ipairs(COLOR_ENGINE) do
        local engineConvar = GetConVar(c.cvar)

        if engineConvar then
            local value = CVFloat(c.own)
            local default = tonumber(engineConvar:GetDefault()) or value

            if math.abs(value - default) > 0.001 then
                changed = true
            end

            RunConsoleCommand(c.cvar, tostring(value))
        end
    end

    RunConsoleCommand("pp_colormod", changed and "1" or "0")
end


local function GetState()
    local state = { options = {}, settings = {} }

    for _, opt in ipairs(OPTIONS) do
        state.options[opt.id] = IsEnabled(opt.id)
    end

    for _, def in ipairs(SETTING_DEFS) do
        state.settings[def[1]] = CVFloat(def[1])
    end

    return state
end

-- Builds the state for a preset, keeping the current HUD, alert and color settings
local function BuildState(name)
    local chosen = PRESETS[name] or {}
    local state = GetState()

    for _, opt in ipairs(OPTIONS) do
        state.options[opt.id] = chosen[opt.id] == true
    end

    return state
end

-- Applies every game convar: the optimized value if enabled, the engine default if not
local function ApplyAll()
    local applied, skipped = 0, 0

    for _, opt in ipairs(OPTIONS) do
        local convar = GetConVar(opt.cvar)

        if not convar then
            skipped = skipped + 1
        else
            local value = IsEnabled(opt.id) and opt.on or convar:GetDefault()
            RunConsoleCommand(opt.cvar, tostring(value))
            applied = applied + 1
        end
    end

    ApplyColor()

    print(string.format("[BlackHoleFPS] Applied %d option(s), %d not found in this build", applied, skipped))
end

-- Writes a whole state into the checkboxes and settings, then applies it
local function ApplyState(state)
    for _, opt in ipairs(OPTIONS) do
        GetConVar("blackholefps_" .. opt.id):SetInt(state.options[opt.id] and 1 or 0)
    end

    if state.settings then
        for name, value in pairs(state.settings) do
            local c = GetConVar(name)
            if c then c:SetFloat(value) end
        end
    end

    ApplyAll()
end

local function SetUndo()
    undoState = GetState()
end

local function UndoLast()
    if not undoState then
        print("[BlackHoleFPS] Nothing to undo yet")
        return
    end

    ApplyState(undoState)
    print("[BlackHoleFPS] Undo applied")
end

local function ApplyPreset(name)
    SetUndo()
    ApplyState(BuildState(name))
    GetConVar("blackholefps_lastpreset"):SetString(name)
    print("[BlackHoleFPS] Preset applied: " .. name)
    if CVBool("blackholefps_ui_sounds") then
        surface.PlaySound("buttons/button15.wav")
    end
end

local function ResetToDefault()
    SetUndo()

    for _, opt in ipairs(OPTIONS) do
        GetConVar("blackholefps_" .. opt.id):SetInt(0)
    end

    for _, def in ipairs(SETTING_DEFS) do
        GetConVar(def[1]):SetString(def[2])
    end

    for _, opt in ipairs(OPTIONS) do
        local convar = GetConVar(opt.cvar)
        if convar then
            RunConsoleCommand(opt.cvar, tostring(convar:GetDefault()))
        end
    end

    ApplyAll()
    print("[BlackHoleFPS] Everything reset to default")
end

-- Resets only the graphics options (HUD, colors, rules and profiles are kept)
function ResetGraphics()
    SetUndo()

    for _, opt in ipairs(OPTIONS) do
        GetConVar("blackholefps_" .. opt.id):SetInt(0)

        local convar = GetConVar(opt.cvar)
        if convar then
            RunConsoleCommand(opt.cvar, tostring(convar:GetDefault()))
        end
    end

    ApplyAll()
    print("[BlackHoleFPS] Graphics options reset to default (HUD and rules kept)")
end

-- Copies every setting as plain text to the clipboard, so it can be shared or pasted in a note
local function CopySettings()
    local state = GetState()
    local lines = { "BlackHoleFPS settings" }

    for _, opt in ipairs(OPTIONS) do
        table.insert(lines, opt.cvar .. " = " .. (state.options[opt.id] and "on" or "off"))
    end

    for _, def in ipairs(SETTING_DEFS) do
        table.insert(lines, def[1] .. " = " .. tostring(state.settings[def[1]]))
    end

    SetClipboardText(table.concat(lines, "\n"))
    print("[BlackHoleFPS] Settings copied to the clipboard")
end

-- Short summary of the current state, in the console
local function ShowStatus()
    local last = CVString("blackholefps_lastpreset")

    print("[BlackHoleFPS] Status")
    print("  Safe mode: " .. (safeMode and "ON" or "off"))
    print("  Active rule: " .. (ruleName or "none"))
    print("  Last preset: " .. (last ~= "" and last or "none"))
    print("  FPS now: " .. CurrentFPS() .. "   5 minute average: " .. math.floor(FiveMinAverage() + 0.5))
    print("  Counter: " .. (CVBool("blackholefps_counter") and "on" or "off") .. "   Drag mode: " .. (dragMode and "on" or "off"))
    print("  Rule errors: " .. errorCount .. "/" .. SAFE_LIMIT)
end

local function ConfirmReset()
    Derma_Query("Reset all BlackHoleFPS settings, colors and game convars to default?", "BlackHoleFPS",
        "Yes", function() ResetToDefault() end,
        "No", function() end)
end

-- Emergency: the lightest preset, one command
local function Emergency()
    ApplyPreset("ultralow")
    ChatTip("Emergency preset applied (Ultra low). Use Undo to go back.")
end


local function LoadProfiles()
    return ReadJSON(PROFILE_FILE)
end

local function SaveProfiles(profiles)
    WriteJSON(PROFILE_FILE, profiles)
end

local function ExportProfile(name)
    local profiles = LoadProfiles()

    if not profiles[name] then
        print("[BlackHoleFPS] No profile named " .. tostring(name))
        return
    end

    print("[BlackHoleFPS] Profile " .. name .. " (copy this JSON to share it):")
    print(util.TableToJSON(profiles[name]))
end

local function BackupProfiles()
    WriteJSON(BACKUP_FILE, LoadProfiles())
    print("[BlackHoleFPS] All profiles backed up to data/" .. BACKUP_FILE)
end

-- Copies the backup file over the current profiles
local function RestoreBackup()
    local raw = file.Read(BACKUP_FILE, "DATA")

    if not raw then
        print("[BlackHoleFPS] No backup file found. Use Backup first.")
        return
    end

    file.CreateDir("blackholefps")
    file.Write(PROFILE_FILE, raw)
    print("[BlackHoleFPS] Profiles restored from the backup")
end


local function CanWarn(key)
    local cooldown = math.max(CVInt("blackholefps_warn_cooldown"), 10)
    local now = RealTime()

    if lastWarnAt[key] and now - lastWarnAt[key] < cooldown then
        return false
    end

    lastWarnAt[key] = now
    return true
end

local function Warn(key, text)
    if not CanWarn(key) then return end

    ChatTip(text)

    if CVBool("blackholefps_warn_sound") then
        surface.PlaySound("buttons/button10.wav")
    end
end

local function CheckLowFPS(value, now)
    local threshold = CVInt("blackholefps_warn_below")

    if threshold <= 0 or value >= threshold then
        lowSince = nil
        return
    end

    lowSince = lowSince or now

    if now - lowSince >= 10 then
        Warn("lowfps", "FPS has been under " .. threshold .. " for a while. Try the Balanced preset in blackholefps_config.")
    end
end

local lastSpikeWrite = 0

local function MaybeLogSpike(ms)
    local threshold = CVFloat("blackholefps_spike_ms")

    if threshold <= 0 or ms < threshold then return end

    local now = RealTime()
    if now - lastSpikeWrite < 0.5 then return end
    lastSpikeWrite = now

    local ply = LocalPlayer()
    local pos = IsValid(ply) and ply:GetPos() or Vector(0, 0, 0)

    file.CreateDir("blackholefps")
    file.Append(SPIKE_LOG, string.format("%s %s %.1f ms at %.0f %.0f %.0f\n",
        os.date("%H:%M:%S"), game.GetMap(), ms, pos.x, pos.y, pos.z))
end

-- 12. HISTORY (per map and per server)

-- Adds the current samples to history.json (per map and per server), then starts counting again
local function FlushHistory()
    if mapCount <= 0 then return end

    local data = ReadJSON(HISTORY_FILE)
    local server = game.GetIPAddress() or "unknown"

    for _, key in ipairs({ "map:" .. trackedMap, "server:" .. server }) do
        local entry = data[key] or { sum = 0, count = 0 }
        entry.sum = entry.sum + mapSum
        entry.count = entry.count + mapCount
        data[key] = entry
    end

    WriteJSON(HISTORY_FILE, data)
    mapSum, mapCount = 0, 0
end

-- Flushes when the map changes, so each map gets its own numbers
local function CheckMapChange()
    local current = game.GetMap()

    if current ~= trackedMap then
        FlushHistory()
        trackedMap = current
        autoLowDone = false
    end
end

local function ShowHistory()
    local data = ReadJSON(HISTORY_FILE)
    local rows = {}

    for key, entry in pairs(data) do
        if entry.count and entry.count >= 30 and string.StartWith(key, "map:") then
            table.insert(rows, { name = string.sub(key, 5), avg = entry.sum / entry.count })
        end
    end

    table.sort(rows, function(a, b) return a.avg < b.avg end)

    print("[BlackHoleFPS] Maps where your PC works hardest (lowest average FPS first):")

    if #rows == 0 then
        print("  not enough data yet, play a bit more")
        return
    end

    for i = 1, math.min(5, #rows) do
        print(string.format("  %s: %d FPS average", rows[i].name, math.floor(rows[i].avg + 0.5)))
    end
end

-- Writes all history (maps and servers) to data/blackholefps/history.csv
local function ExportHistoryCSV()
    local data = ReadJSON(HISTORY_FILE)
    local lines = { "type,name,average,samples" }

    for key, entry in pairs(data) do
        if entry.count and entry.count > 0 then
            local kind, name = string.match(key, "^(%a+):(.*)$")
            table.insert(lines, string.format("%s,%s,%d,%d",
                kind or "", name or key, math.floor(entry.sum / entry.count + 0.5), entry.count))
        end
    end

    file.CreateDir("blackholefps")
    file.Write(CSV_HISTORY, table.concat(lines, "\n") .. "\n")
    print("[BlackHoleFPS] CSV written to data/" .. CSV_HISTORY)
end

-- Writes a readable HTML page with the session and the history, to open in a browser
local function WriteHTMLReport()
    local data = ReadJSON(HISTORY_FILE)
    local rows = {}

    for key, entry in pairs(data) do
        if entry.count and entry.count > 0 then
            local kind, name = string.match(key, "^(%a+):(.*)$")
            table.insert(rows, string.format("<tr><td>%s</td><td>%s</td><td>%d</td><td>%d</td></tr>",
                kind or "", name or key, math.floor(entry.sum / entry.count + 0.5), entry.count))
        end
    end

    local html = {
        "<!doctype html><html><head><meta charset='utf-8'><title>BlackHoleFPS report</title>",
        "<style>body{font-family:Tahoma,Arial;background:#1d1d24;color:#eee;padding:20px}",
        "table{border-collapse:collapse}td,th{border:1px solid #444;padding:6px 10px}th{background:#2d2d38}</style>",
        "</head><body><h1>BlackHoleFPS report</h1>",
        string.format("<p>Generated: %s</p>", os.date("%Y-%m-%d %H:%M")),
        string.format("<p>Session average: %d FPS, min %d, max %d, 1%% low %d, tickrate %d</p>",
            math.floor(SessionAverage() + 0.5), math.floor(SessionMin()), math.floor(sessionMax),
            OnePercentLow(), TickRate()),
        "<table><tr><th>Type</th><th>Name</th><th>Average FPS</th><th>Samples</th></tr>",
        table.concat(rows, "\n"),
        "</table></body></html>",
    }

    file.CreateDir("blackholefps")
    file.Write(HTML_REPORT, table.concat(html, "\n"))
    print("[BlackHoleFPS] HTML report written to data/" .. HTML_REPORT)
end

-- 13. RULES WITH PRIORITY (death > vehicle > weapon > server > map)

-- Returns the rule that should apply right now, or nil
local function FindActiveRule()
    local ply = LocalPlayer()
    if not IsValid(ply) then return nil end

    local data = ReadJSON(AUTO_FILE)

    if not ply:Alive() and data.death then
        return "death", data.death
    end

    if ply:InVehicle() and data.vehicle then
        return "vehicle", data.vehicle
    end

    local wep = ply:GetActiveWeapon()

    if IsValid(wep) and data.weapons and data.weapons[wep:GetClass()] then
        return "weapon:" .. wep:GetClass(), data.weapons[wep:GetClass()]
    end

    local server = game.GetIPAddress() or "unknown"

    if data.servers and data.servers[server] then
        return "server:" .. server, data.servers[server]
    end

    local map = game.GetMap()

    if data.maps and data.maps[map] then
        return "map:" .. map, data.maps[map]
    end

    return nil
end

-- Restores the settings from before the rules started (used when no rule is active)
local function RestoreAfterRules(backup)
    ApplyState(backup)
    ChatTip("No rule is active now. Your previous settings were restored.")
end

-- Safe mode: pauses the rules and keeps your settings. It also turns on by itself after repeated rule errors.
local safeMode = false
local SAFE_LIMIT = 5
local errorCount = 0

local function SetSafe(on, reason)
    if on == safeMode then return end

    safeMode = on

    if on then
        local backup = ruleBackup
        ruleName = nil
        ruleBackup = nil

        if backup then
            ApplyState(backup)
        end

        if reason == "errors" then
            ChatTip("Safe mode turned on after repeated errors. Use blackholefps_resume to turn the rules back on.")
        else
            ChatTip("Safe mode on: rules are paused and your settings are kept. Use blackholefps_resume to continue.")
        end
    else
        errorCount = 0
        ChatTip("Safe mode off: rules are running again.")
    end

    print("[BlackHoleFPS] Safe mode " .. (on and "ON" or "OFF") .. (reason and (" (" .. reason .. ")") or ""))
end

local function RulesStep()
    local name, preset = FindActiveRule()

    if name and PRESETS[preset] then
        if name ~= ruleName then
            if ruleBackup == nil then
                ruleBackup = GetState()
            end

            ruleName = name
            ApplyState(BuildState(preset))

            if CVBool("blackholefps_rule_chat") then
                ChatTip("Rule applied: " .. name .. " (" .. preset .. ")")
            end
        end
    elseif ruleName then
        local backup = ruleBackup
        ruleName = nil
        ruleBackup = nil

        if backup then
            RestoreAfterRules(backup)
        end
    end
end

-- Checks the rules every second. Errors are counted; after SAFE_LIMIT of them, safe mode turns on by itself.
timer.Create("BlackHoleFPS_Rules", 1, 0, function()
    if safeMode then return end

    local ok, err = pcall(RulesStep)

    if not ok then
        errorCount = errorCount + 1
        print("[BlackHoleFPS] Rule error " .. errorCount .. "/" .. SAFE_LIMIT .. ": " .. tostring(err))

        if errorCount >= SAFE_LIMIT then
            SetSafe(true, "errors")
        end
    end
end)

-- Sets one rule: group is "maps", "servers", "weapons", "vehicle" or "death". Preset "off" removes it.
local function SetRule(group, key, preset)
    if preset ~= "off" and not PRESETS[preset] then
        print("[BlackHoleFPS] Unknown preset: " .. tostring(preset))
        return
    end

    local data = ReadJSON(AUTO_FILE)
    local value

    if preset ~= "off" then
        value = preset
    end

    if key == nil then
        data[group] = value
    else
        data[group] = data[group] or {}
        data[group][key] = value
    end

    WriteJSON(AUTO_FILE, data)
    print(string.format("[BlackHoleFPS] Rule %s%s set to %s", group, key and (" for " .. key) or "", tostring(preset)))
end

local function ShowRules()
    local data = ReadJSON(AUTO_FILE)

    print("[BlackHoleFPS] Active rule: " .. (ruleName or "none"))
    print("[BlackHoleFPS] Priority: death > vehicle > weapon > server > map")
    print("  death: " .. tostring(data.death or "off"))
    print("  vehicle: " .. tostring(data.vehicle or "off"))

    for weapon, preset in pairs(data.weapons or {}) do
        print("  weapon " .. weapon .. ": " .. preset)
    end

    for server, preset in pairs(data.servers or {}) do
        print("  server " .. server .. ": " .. preset)
    end

    for map, preset in pairs(data.maps or {}) do
        print("  map " .. map .. ": " .. preset)
    end
end


hook.Add("Think", "BlackHoleFPS_Frames", function()
    local ms = FrameTime() * 1000

    table.insert(frameMs, ms)
    if #frameMs > 100 then table.remove(frameMs, 1) end

    if ms > 50 then
        table.insert(stutterTimes, RealTime())
    end

    while #stutterTimes > 0 and RealTime() - stutterTimes[1] > 10 do
        table.remove(stutterTimes, 1)
    end

    MaybeLogSpike(ms)
end)

hook.Add("Think", "BlackHoleFPS_Sample", function()
    local now = RealTime()
    local interval = math.max(CVInt("blackholefps_sample_ms"), 50) / 1000
    if now - lastSample < interval then return end
    lastSample = now

    local ft = FrameTime()
    local fps = ft > 0 and (1 / ft) or 0

    table.insert(recent, fps)
    if #recent > 300 then table.remove(recent, 1) end

    local dropped = prevFPS ~= nil and (fps - prevFPS) < -25
    prevFPS = fps

    table.insert(graph, fps)
    table.insert(graphDrops, dropped)

    if #graph > GRAPH_POINTS then
        table.remove(graph, 1)
        table.remove(graphDrops, 1)
    end

    sessionMin = math.min(sessionMin, fps)
    sessionMax = math.max(sessionMax, fps)
    sessionSum = sessionSum + fps
    sessionCount = sessionCount + 1

    if fps < BelowThreshold() then
        sessionBelow = sessionBelow + 1
    end

    secSum = secSum + fps
    secCount = secCount + 1

    if now - secStart >= 1 then
        table.insert(secondAvgs, secSum / secCount)

        if #secondAvgs > 300 then
            table.remove(secondAvgs, 1)
        end

        secSum = 0
        secCount = 0
        secStart = now
    end

    mapSum = mapSum + fps
    mapCount = mapCount + 1

    if benchmark then
        benchmark.sum = benchmark.sum + fps
        benchmark.count = benchmark.count + 1
    end

    CheckLowFPS(fps, now)

    if not tipShown and now - startedAt > 180 then
        tipShown = true

        if SessionAverage() < 45 then
            ChatTip("Your average FPS is " .. math.floor(SessionAverage() + 0.5) .. ". Open blackholefps_config and try Balanced.")
        end
    end
end)

-- Ping, entity and memory alerts, plus map change detection
timer.Create("BlackHoleFPS_Monitor", 5, 0, function()
    CheckMapChange()

    local ply = LocalPlayer()

    if IsValid(ply) then
        local limit = CVInt("blackholefps_ping_warn")
        local ping = ply:Ping()

        if limit > 0 and ping > limit then
            Warn("ping", "Your ping is " .. ping .. " ms (limit " .. limit .. ").")
        end
    end

    local entLimit = CVInt("blackholefps_ent_warn")
    if entLimit > 0 and ents.GetCount() > entLimit then
        Warn("ents", "Entity count is " .. ents.GetCount() .. " (limit " .. entLimit .. "). Consider prop LOD.")
    end

    local memLimit = CVInt("blackholefps_mem_warn_mb")
    if memLimit > 0 and collectgarbage("count") / 1024 > memLimit then
        Warn("mem", string.format("Lua memory is %.0f MB (limit %d). Run blackholefps_gc.", collectgarbage("count") / 1024, memLimit))
    end
end)

-- Saves the history every minute, so a crash does not lose the data
timer.Create("BlackHoleFPS_FlushHistory", 60, 0, FlushHistory)

-- Automatic low-FPS preset: applies Balanced once after 20 seconds under the threshold
timer.Create("BlackHoleFPS_AutoLow", 1, 0, function()
    local threshold = CVInt("blackholefps_auto_low")

    if threshold <= 0 then
        lowAutoSince = nil
        autoLowDone = false
        return
    end

    local fps = CurrentFPS()
    local now = RealTime()

    if fps < threshold then
        lowAutoSince = lowAutoSince or now

        if not autoLowDone and now - lowAutoSince >= 20 then
            autoLowDone = true
            ApplyPreset("balanced")
            ChatTip("FPS stayed under " .. threshold .. " for 20 seconds. Applied Balanced.")
        end
    else
        lowAutoSince = nil

        if fps > threshold + 15 then
            autoLowDone = false
        end
    end
end)

-- Hides far NPCs, props and players. Hidden entities are shown again when the option is turned off.
local hidden = { npc = {}, prop = {}, player = {} }

local function UpdateLOD(kind, convarName, list)
    local lod = CVFloat(convarName)
    local ply = LocalPlayer()

    if lod <= 0 or not IsValid(ply) then
        for ent in pairs(hidden[kind]) do
            if IsValid(ent) then ent:SetNoDraw(false) end
        end

        hidden[kind] = {}
        return
    end

    local origin = ply:GetPos()

    for _, ent in ipairs(list) do
        if IsValid(ent) and ent ~= ply then
            local far = origin:Distance(ent:GetPos()) > lod
            ent:SetNoDraw(far)
            hidden[kind][ent] = far or nil
        end
    end
end

-- Hides small physics props (under about 40 units) that are farther than the chosen distance
local hiddenSmall = {}

local function UpdateSmallProps()
    local dist = CVFloat("blackholefps_small_prop_dist")
    local ply = LocalPlayer()

    if dist <= 0 or not IsValid(ply) then
        for ent in pairs(hiddenSmall) do
            if IsValid(ent) then ent:SetNoDraw(false) end
        end

        hiddenSmall = {}
        return
    end

    local origin = ply:GetPos()

    for _, ent in ipairs(ents.FindByClass("prop_physics")) do
        if IsValid(ent) then
            local size = ent:OBBMaxs() - ent:OBBMins()
            local small = size:Length() < 40
            local far = origin:Distance(ent:GetPos()) > dist
            local hide = small and far
            ent:SetNoDraw(hide)
            hiddenSmall[ent] = hide or nil
        end
    end
end

timer.Create("BlackHoleFPS_LOD", 0.5, 0, function()
    UpdateLOD("npc", "blackholefps_npc_lod", ents.FindByClass("npc_*"))
    UpdateLOD("prop", "blackholefps_prop_lod", ents.FindByClass("prop_physics"))
    UpdateLOD("player", "blackholefps_player_lod", player.GetAll())
    UpdateSmallProps()
end)

local function DoGC()
    local before = collectgarbage("count")
    collectgarbage("collect")
    local after = collectgarbage("count")

    lastGC = RealTime()

    local text = string.format("Garbage collected: %.1f MB -> %.1f MB", before / 1024, after / 1024)
    print("[BlackHoleFPS] " .. text)
    ChatTip(text)
end

timer.Create("BlackHoleFPS_AutoGC", 30, 0, function()
    local interval = CVInt("blackholefps_gc_interval")

    if interval > 0 and RealTime() - lastGC >= interval * 60 then
        DoGC()
    end
end)

-- Session summary: one text line and one CSV line when the game closes
hook.Add("ShutDown", "BlackHoleFPS_SessionLog", function()
    FlushHistory()

    if sessionCount == 0 then return end

    local minutes = (RealTime() - startedAt) / 60

    file.CreateDir("blackholefps")

    file.Append(SESSION_LOG, string.format("session: %.1f min, average FPS %d, min %d, max %d, below %d%%\n",
        minutes, math.floor(SessionAverage() + 0.5), math.floor(SessionMin()), math.floor(sessionMax),
        math.floor(BelowPercent() + 0.5)))

    if not file.Exists(SESSION_CSV, "DATA") then
        file.Append(SESSION_CSV, "date,map,minutes,average,min,max\n")
    end

    file.Append(SESSION_CSV, string.format("%s,%s,%.1f,%d,%d,%d\n",
        os.date("%Y-%m-%d %H:%M"), game.GetMap(), minutes,
        math.floor(SessionAverage() + 0.5), math.floor(SessionMin()), math.floor(sessionMax)))
end)


local function RecommendFrom(results)
    local byName = {}

    for _, r in ipairs(results) do
        byName[r.name] = r.avg
    end

    local balanced, max = byName.balanced or 0, byName.max or 0

    -- If Max is barely faster than Balanced, Balanced is the better choice
    if max > 0 and balanced > 0 and max <= balanced * 1.05 then
        return "balanced"
    end

    local best = results[1]

    for _, r in ipairs(results) do
        if r.avg > best.avg then best = r end
    end

    return best.name
end

local function GetState2() return GetState() end

local function FinishBenchmark(results)
    local last = ReadJSON(BENCH_LAST)

    print("[BlackHoleFPS] Benchmark results:")

    for _, r in ipairs(results) do
        local extra = ""

        if last[r.name] then
            extra = string.format("  (%+d vs last run)", r.avg - last[r.name])
        end

        print(string.format("  %s: %d FPS average%s", r.name, r.avg, extra))
    end

    local recommended = RecommendFrom(results)
    print("[BlackHoleFPS] Recommended preset for this PC: " .. recommended)

    local parts, newLast = {}, {}

    for _, r in ipairs(results) do
        table.insert(parts, r.name .. "=" .. r.avg)
        newLast[r.name] = r.avg
    end

    file.CreateDir("blackholefps")
    file.Append(BENCH_LOG, string.format("%s %s :: %s :: recommended %s\n",
        os.date("%Y-%m-%d %H:%M"), game.GetMap(), table.concat(parts, " "), recommended))
    WriteJSON(BENCH_LAST, newLast)

    ChatTip("Benchmark finished. Recommended for this PC: " .. recommended .. ". Details in the console.")
end

local function RunBenchmark()
    if benchRunning then
        print("[BlackHoleFPS] A benchmark is already running")
        return
    end

    benchRunning = true
    local original = GetState()
    local results = {}
    local step = 0

    local function NextStep()
        step = step + 1

        if step > #BENCH_STEPS then
            ApplyState(original)
            benchRunning = false
            FinishBenchmark(results)
            return
        end

        local name = BENCH_STEPS[step]
        ApplyState(BuildState(name))

        timer.Simple(2, function()
            benchmark = { sum = 0, count = 0 }

            timer.Simple(5, function()
                local avg = benchmark.count > 0 and (benchmark.sum / benchmark.count) or 0
                table.insert(results, { name = name, avg = math.floor(avg + 0.5) })
                benchmark = nil
                NextStep()
            end)
        end)
    end

    print("[BlackHoleFPS] Benchmark started, about 25 seconds. Stay still and do not open menus.")
    NextStep()
end


local function ShowStats()
    local minutes = (RealTime() - startedAt) / 60

    print(string.format("[BlackHoleFPS] Session %.1f min: average %d, min %d, max %d, 1%% low %d, stutters (10s) %d, tickrate %d, below %d FPS: %.0f%%",
        minutes, math.floor(SessionAverage() + 0.5), math.floor(SessionMin()), math.floor(sessionMax),
        OnePercentLow(), StutterCount(), TickRate(), BelowThreshold(), BelowPercent()))
    print(string.format("[BlackHoleFPS] 5 minute average: %d FPS", math.floor(FiveMinAverage() + 0.5)))
end

local function ResetStats()
    sessionMin, sessionMax, sessionSum, sessionCount = math.huge, 0, 0, 0
    sessionBelow = 0
    startedAt = RealTime()
    print("[BlackHoleFPS] Session stats reset")
end

-- Copies a short system and session report to the clipboard
local function Report()
    local j = jit or {}
    local ply = LocalPlayer()

    local lines = {
        "BlackHoleFPS report",
        "Garry's Mod version: " .. tostring(VERSION),
        "LuaJIT: " .. tostring(j.version or "unknown") .. " (" .. tostring(j.os or "?") .. " " .. tostring(j.arch or "?") .. ")",
        "Map: " .. game.GetMap(),
        "Server: " .. tostring(game.GetIPAddress()),
        "Players: " .. player.GetCount(),
        "Tickrate: " .. TickRate(),
        "Ping: " .. (IsValid(ply) and ply:Ping() or 0) .. " ms",
        string.format("Session average FPS: %d", math.floor(SessionAverage() + 0.5)),
        string.format("Lua memory: %.1f MB", collectgarbage("count") / 1024),
    }

    local text = table.concat(lines, "\n")
    print(text)
    SetClipboardText(text)
    print("[BlackHoleFPS] Report copied to the clipboard")
end

local function ReportChanged()
    local count = 0
    print("[BlackHoleFPS] Game convars that differ from default:")

    for _, opt in ipairs(OPTIONS) do
        local c = GetConVar(opt.cvar)

        if c and c:GetString() ~= c:GetDefault() then
            count = count + 1
            print(string.format("  %s = %s (default %s)", opt.cvar, c:GetString(), c:GetDefault()))
        end
    end

    print("[BlackHoleFPS] " .. count .. " convar(s) changed")
end

local function CheckSupport()
    local missing = 0

    for _, opt in ipairs(OPTIONS) do
        if not GetConVar(opt.cvar) then
            missing = missing + 1
            print("  missing in this build: " .. opt.cvar)
        end
    end

    print("[BlackHoleFPS] Support check: " .. missing .. " game convar(s) missing")
end

-- Checks the mod's files and data, and prints OK or PROBLEM for each one
local function HealthCheck()
    local problems = 0

    local function check(label, ok)
        print(string.format("  [%s] %s", ok and "OK" or "PROBLEM", label))

        if not ok then
            problems = problems + 1
        end
    end


    for _, path in ipairs({ PROFILE_FILE, HISTORY_FILE, AUTO_FILE, BENCH_LAST }) do
        local raw = file.Read(path, "DATA")
        check(path .. " is valid JSON (or missing, which is fine)", raw == nil or util.JSONToTable(raw) ~= nil)
    end

    local missing = 0

    for _, opt in ipairs(OPTIONS) do
        if not GetConVar(opt.cvar) then
            missing = missing + 1
        end
    end

    check("all game convars exist in this build (" .. missing .. " missing)", missing == 0)

    print("[BlackHoleFPS] Health check finished: " .. problems .. " problem(s)")
end

local function DiagnoseHooks()
    local counts = {}

    for event, list in pairs(hook.GetTable()) do
        local n = 0

        for _ in pairs(list) do
            n = n + 1
        end

        table.insert(counts, { event = event, count = n })
    end

    table.sort(counts, function(a, b) return a.count > b.count end)

    print("[BlackHoleFPS] Events with the most hooks (a hint, not a measurement):")

    for i = 1, math.min(8, #counts) do
        print(string.format("  %s: %d hooks", counts[i].event, counts[i].count))
    end
end

local function ListAddons()
    local mounted = 0

    for _, addon in ipairs(engine.GetAddons()) do
        if addon.mounted and addon.wsid then
            mounted = mounted + 1
            print(string.format("  %s (%s)", tostring(addon.title), tostring(addon.wsid)))
        end
    end

    print("[BlackHoleFPS] Mounted Workshop addons: " .. mounted)
    print("[BlackHoleFPS] Note: hook counts are per event, not per addon.")
    DiagnoseHooks()
end

local ADVANCED_HINTS = {
    { cvar = "r_propsmaxdist",         value = "1500", note = "props farther than this are not drawn" },
    { cvar = "cl_threaded_bone_setup", value = "1",    note = "moves bone setup to another thread (multi-core CPUs)" },
}

local function ShowAdvancedHints()
    print("[BlackHoleFPS] Advanced convars (not applied automatically):")

    for _, hint in ipairs(ADVANCED_HINTS) do
        local exists = GetConVar(hint.cvar) ~= nil
        print(string.format("  %s = %s  (%s)%s", hint.cvar, hint.value, hint.note,
            exists and "" or "  [not in this build]"))
    end
end

-- Text for the diagnostics panel
local function DiagnosticsText()
    local ply = LocalPlayer()

    local lines = {
        "FPS now: " .. CurrentFPS(),
        "1% low: " .. OnePercentLow(),
        "Session average: " .. math.floor(SessionAverage() + 0.5),
        "5 minute average: " .. math.floor(FiveMinAverage() + 0.5),
        "Stutters (10s): " .. StutterCount(),
        string.format("Below %d FPS: %.0f%%", BelowThreshold(), BelowPercent()),
        "Tickrate: " .. TickRate(),
        "Ping: " .. (IsValid(ply) and ply:Ping() or 0) .. " ms",
        string.format("Lua memory: %.1f MB", collectgarbage("count") / 1024),
        "Entities: " .. ents.GetCount(),
        "Players: " .. player.GetCount(),
        "Map: " .. game.GetMap(),
        "Active rule: " .. (ruleName or "none"),
    }

    return table.concat(lines, "\n")
end

local diagFrame

local function OpenDiagnostics()
    if IsValid(diagFrame) then
        diagFrame:Remove()
    end

    diagFrame = vgui.Create("DFrame")
    diagFrame:SetTitle("BlackHoleFPS diagnostics")
    diagFrame:SetSize(380, 380)
    diagFrame:Center()
    diagFrame:MakePopup()

    local label = vgui.Create("DLabel", diagFrame)
    label:SetPos(12, 34)
    label:SetSize(356, 280)
    label:SetWrap(true)
    label:SetText(DiagnosticsText())

    local refresh = vgui.Create("DButton", diagFrame)
    refresh:SetPos(12, 330)
    refresh:SetSize(160, 28)
    refresh:SetText("Refresh")
    refresh.DoClick = function()
        label:SetText(DiagnosticsText())
    end
end

local COMMANDS = {
    "blackholefps_config             open the settings window",
    "blackholefps_open <tab>         open the window on a tab: hud, graphics, color, presets, tools, profiles",
    "blackholefps_preset <name>      apply a preset: vanilla, balanced, max, ultralow, visual, competitive, battery, screenshot",
    "blackholefps_emergency          apply the lightest preset (Ultra low)",
    "blackholefps_toggle             Max on, press again to restore your settings",
    "blackholefps_undo               undo the last preset, load or reset",
    "blackholefps_reset              reset everything to default",
    "blackholefps_hud_toggle         show or hide the FPS box",
    "blackholefps_graph_toggle       show or hide the FPS graph",
    "blackholefps_drag               drag the FPS box with the mouse (ESC to finish)",
    "blackholefps_hud_resetpos       put the FPS box back in its corner",
    "blackholefps_gc                 run garbage collection now",
    "blackholefps_benchmark          run the benchmark (about 25 seconds)",
    "blackholefps_stats              session stats and 5 minute average",
    "blackholefps_reset_stats        reset session stats",
    "blackholefps_history            worst maps by average FPS",
    "blackholefps_export_history     write history to data/blackholefps/history.csv",
    "blackholefps_report_html        write a readable report to data/blackholefps/report.html",
    "blackholefps_report             copy a system report to the clipboard",
    "blackholefps_diag               open the diagnostics panel",
    "blackholefps_health             check the mod's files and data",
    "blackholefps_restore_backup     restore profiles from the backup file",
    "blackholefps_auto_map <name>    rule for this map (or off)",
    "blackholefps_auto_server <name> rule for this server (or off)",
    "blackholefps_auto_weapon <name> rule for the weapon you are holding (or off)",
    "blackholefps_auto_vehicle <name> rule while in a vehicle (or off)",
    "blackholefps_auto_death <name>  rule while dead (or off)",
    "blackholefps_rules              show all rules and which one is active",
    "blackholefps_changed            list game convars changed by BlackHoleFPS",
    "blackholefps_check              check missing convars in this build",
    "blackholefps_export <name>      print a saved profile as JSON",
    "blackholefps_addons             list Workshop addons and hook counts",
    "blackholefps_advanced           advanced convar tips (printed only)",
    "blackholefps_diagnose           hook counts per event",
    "blackholefps_apply              apply the current checkboxes",
    "blackholefps_help               show this list",
}

table.insert(COMMANDS, "blackholefps_pause              safe mode on: pauses the rules, keeps your settings")
table.insert(COMMANDS, "blackholefps_resume             safe mode off: rules run again")
table.insert(COMMANDS, "blackholefps_safe_toggle        switch safe mode on or off")
table.insert(COMMANDS, "blackholefps_reset_graphics     reset only the graphics options")
table.insert(COMMANDS, "blackholefps_copy_settings      copy all settings to the clipboard")
table.insert(COMMANDS, "blackholefps_status             short summary of the current state")

table.insert(COMMANDS, "blackholefps_fix_windows        move off-screen windows back on the screen")
table.insert(COMMANDS, "blackholefps_fix_menus          reload the menus and release the mouse")
table.insert(COMMANDS, "blackholefps_backup_settings    save sensitivity, mouse, FOV and volume")
table.insert(COMMANDS, "blackholefps_restore_settings   restore that backup")
table.insert(COMMANDS, "blackholefps_check_models       list missing models near you")

table.insert(COMMANDS, "blackholefps_customize_reset    reset the look of the C button and the window")

local function ShowHelp()
    print("[BlackHoleFPS] Commands:")

    for _, line in ipairs(COMMANDS) do
        print("  " .. line)
    end
end

local function TogglePreset()
    if toggled then
        ApplyState(toggleBackup)
        toggled = false
        print("[BlackHoleFPS] Your previous settings were restored")
    else
        toggleBackup = GetState()
        ApplyPreset("max")
        toggled = true
        print("[BlackHoleFPS] Max preset ON, press again to restore")
    end
end

-- 17. HUD (position, scale, drag, graph, trend and colors)

local SIZE_BASE = { 12, 15, 20 }
local fontsMade = {}

-- Returns a font name and line height for the chosen size, scaled by blackholefps_hud_scale
local function FontFor(sizeIndex)
    local scale = math.Clamp(CVInt("blackholefps_hud_scale"), 50, 200)
    local size = math.max(8, math.floor(SIZE_BASE[sizeIndex] * scale / 100 + 0.5))
    local name = "BlackHoleFPS_Font_" .. size

    if not fontsMade[name] then
        surface.CreateFont(name, { font = "Tahoma", size = size, weight = 700, antialias = true, extended = true })
        fontsMade[name] = true
    end

    return name, math.floor(size * 1.35 + 0.5)
end

local function GetTheme()
    if CVBool("blackholefps_colorblind") then
        return COLORBLIND_THEME
    end

    return THEMES[math.Clamp(CVInt("blackholefps_hud_theme") + 1, 1, #THEMES)]
end

local function FPSColor(fps, theme)
    if fps >= CVInt("blackholefps_thr_good") then return theme.good end
    if fps >= CVInt("blackholefps_thr_mid") then return theme.mid end
    return theme.bad
end

-- Top-left corner of the box: the saved position if the box was dragged, otherwise one of the four corners
local function GetBoxPos(w, h)
    local hx, hy = CVInt("blackholefps_hud_x"), CVInt("blackholefps_hud_y")

    if hx >= 0 and hy >= 0 then
        return math.Clamp(hx, 0, math.max(ScrW() - w, 0)), math.Clamp(hy, 0, math.max(ScrH() - h, 0))
    end

    local pos = CVInt("blackholefps_hud_pos")
    local right = pos == 1 or pos == 3
    local bottom = pos == 2 or pos == 3
    local x = right and (ScrW() - w - 10) or 10
    local y = bottom and (ScrH() - h - 10) or 10

    return x, y
end

local function BuildHUDLines(fps, theme)
    local lines = {}

    local first = "FPS: " .. fps
    if CVBool("blackholefps_show_trend") then
        first = first .. "  " .. TrendMark()
    end
    if CVBool("blackholefps_frametime") then
        first = first .. string.format("  (%.1f ms)", FrameTime() * 1000)
    end
    table.insert(lines, { text = first, color = FPSColor(fps, theme) })

    local function add(text)
        table.insert(lines, { text = text, color = theme.text })
    end

    if safeMode then
        add("SAFE MODE (rules paused)")
    end

    if CVBool("blackholefps_show_rule") then
        add("Rule: " .. (ruleName or "none"))
    end

    if CVBool("blackholefps_show_preset") then
        local last = CVString("blackholefps_lastpreset")
        add("Preset: " .. (last ~= "" and last or "none"))
    end

    if CVBool("blackholefps_show_low") then
        add("1% low: " .. OnePercentLow())
    end

    if CVBool("blackholefps_show_avg5") then
        add("5 min avg: " .. math.floor(FiveMinAverage() + 0.5))
    end

    if CVBool("blackholefps_show_below") then
        add(string.format("Below %d: %.0f%%", BelowThreshold(), BelowPercent()))
    end

    if CVBool("blackholefps_show_minmax") then
        add(string.format("Min %.0f  Max %.0f", SessionMin(), sessionMax))
    end

    if CVBool("blackholefps_show_stutter") then
        add("Stutters (10s): " .. StutterCount())
    end

    if CVBool("blackholefps_show_tick") then
        add("Tickrate: " .. TickRate())
    end

    if CVBool("blackholefps_show_clock") then
        add(os.date("%H:%M:%S"))
    end

    local ply = LocalPlayer()

    if CVBool("blackholefps_show_ping") and IsValid(ply) then
        add("Ping: " .. ply:Ping() .. " ms")
    end

    if CVBool("blackholefps_show_players") then
        add("Players: " .. player.GetCount())
    end

    if CVBool("blackholefps_show_map") then
        add("Map: " .. game.GetMap())
    end

    if CVBool("blackholefps_show_mem") then
        add(string.format("Lua mem: %.1f MB", collectgarbage("count") / 1024))
    end

    if CVBool("blackholefps_show_ents") then
        add("Entities: " .. ents.GetCount())
    end

    return lines
end

-- Line graph or area graph, with red marks where the FPS fell sharply
local function DrawGraph(x, y, w, h)
    surface.SetDrawColor(0, 0, 0, 150)
    surface.DrawRect(x, y, w, h)

    local area = CVInt("blackholefps_graph_style") == 1
    local marks = CVBool("blackholefps_graph_drops")
    local theme = GetTheme()
    local base = y + h

    for i = 2, #graph do
        local v1 = math.Clamp(graph[i - 1] / 120, 0, 1)
        local v2 = math.Clamp(graph[i] / 120, 0, 1)

        local x1 = x + (GRAPH_POINTS - #graph + i - 2) / (GRAPH_POINTS - 1) * w
        local x2 = x + (GRAPH_POINTS - #graph + i - 1) / (GRAPH_POINTS - 1) * w
        local y1 = y + h - v1 * h
        local y2 = y + h - v2 * h

        if area then
            surface.SetDrawColor(theme.good.r, theme.good.g, theme.good.b, 70)
            surface.DrawPoly({ { x = x1, y = base }, { x = x1, y = y1 }, { x = x2, y = y2 }, { x = x2, y = base } })
        end

        surface.SetDrawColor(theme.good.r, theme.good.g, theme.good.b, 255)
        surface.DrawLine(x1, y1, x2, y2)

        if marks and graphDrops[i] then
            surface.SetDrawColor(255, 60, 60, 255)
            surface.DrawLine(x2, y, x2, base)
        end
    end
end

local function DrawFrameBars(x, y, w, h)
    surface.SetDrawColor(0, 0, 0, 150)
    surface.DrawRect(x, y, w, h)

    for i, ms in ipairs(frameMs) do
        local bh = math.Clamp(ms / 50, 0, 1) * h
        local bx = x + (i - 1) / 100 * w

        if ms > 33 then
            surface.SetDrawColor(255, 120, 120, 255)
        else
            surface.SetDrawColor(120, 220, 120, 255)
        end

        surface.DrawRect(bx, y + h - bh, math.max(w / 100 - 1, 1), bh)
    end
end

local function DrawHUD(fps)
    local theme = GetTheme()
    local lines = BuildHUDLines(fps, theme)
    local sizeIndex = math.Clamp(CVInt("blackholefps_hud_size"), 1, 3)
    local font, lh = FontFor(sizeIndex)

    if CVBool("blackholefps_compact") then
        local parts = {}

        for _, l in ipairs(lines) do
            table.insert(parts, l.text)
        end

        lines = { { text = table.concat(parts, "  |  "), color = lines[1].color } }
    end

    surface.SetFont(font)
    local maxW = 0

    for _, l in ipairs(lines) do
        local w = surface.GetTextSize(l.text)
        maxW = math.max(maxW, w)
    end

    local boxW = maxW + 16
    local boxH = #lines * lh + 8
    local x, y = GetBoxPos(boxW, boxH)
    lastBox = { x = x, y = y, w = boxW, h = boxH }

    if CVBool("blackholefps_hud_bg") then
        local alpha = math.Clamp(CVInt("blackholefps_hud_alpha"), 0, 255)
        local bg = theme.bg

        if CVBool("blackholefps_hud_bgfps") then
            bg = FPSColor(fps, theme)
        end

        surface.SetDrawColor(bg.r, bg.g, bg.b, alpha)
        surface.DrawRect(x, y, boxW, boxH)
    end

    for i, l in ipairs(lines) do
        local tx, ty = x + 8, y + 4 + (i - 1) * lh
        if CVBool("blackholefps_hud_shadow") then
            draw.SimpleText(l.text, font, tx + 1, ty + 1, Color(0, 0, 0, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
        draw.SimpleText(l.text, font, tx, ty, l.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    -- Graphs go below the box when it is in the top half of the screen, and above it otherwise
    local nearBottom = y > ScrH() / 2
    local graphOn = CVBool("blackholefps_graph")

    if graphOn then
        local gh = math.Clamp(CVInt("blackholefps_graph_h"), 30, 120)
        local gy = nearBottom and (y - gh - 4) or (y + boxH + 4)
        DrawGraph(x, gy, boxW, gh)
    end

    if CVBool("blackholefps_frametime_graph") then
        local offset = graphOn and (math.Clamp(CVInt("blackholefps_graph_h"), 30, 120) + 4) or 0
        local by = nearBottom and (y - offset - 44) or (y + boxH + 4 + offset)
        DrawFrameBars(x, by, boxW, 40)
    end
end

-- Drag mode: the mouse moves the FPS box. While dragging, movement, looking, jumping,
-- attacks and binds are blocked. CTRL saves the position, ESC cancels it.
local dragStartX, dragStartY = -1, -1
local dragFrozenAngles = nil
local prevCtrl, prevEsc = false, false

local function KeyDown(key)
    return input.IsKeyDown(key)
end

local function StopDrag(save)
    if not dragMode then return end

    dragMode = false
    dragOffset = nil
    dragFrozenAngles = nil
    gui.EnableScreenClicker(false)

    if save then
        ChatTip("Counter position saved.")
        print("[BlackHoleFPS] Counter position saved")
    else
        GetConVar("blackholefps_hud_x"):SetInt(dragStartX)
        GetConVar("blackholefps_hud_y"):SetInt(dragStartY)
        ChatTip("Drag cancelled. The counter went back to where it was.")
    end
end

local function StartDrag()
    if not CVBool("blackholefps_counter") then
        print("[BlackHoleFPS] Turn on the FPS counter first")
        return
    end

    if dragMode then return end

    dragStartX = CVInt("blackholefps_hud_x")
    dragStartY = CVInt("blackholefps_hud_y")
    dragMode = true
    dragOffset = nil
    prevCtrl = KeyDown(KEY_LCONTROL) or KeyDown(KEY_RCONTROL)
    prevEsc = KeyDown(KEY_ESCAPE)

    local ply = LocalPlayer()
    if IsValid(ply) then
        dragFrozenAngles = ply:EyeAngles()
    end

    gui.EnableScreenClicker(true)
    ChatTip("Drag mode: move the FPS box with the mouse. CTRL saves, ESC cancels.")
end

local function HandleDrag()
    if not dragMode or not lastBox then return end

    local mx, my = gui.MouseX(), gui.MouseY()

    if input.IsMouseDown(MOUSE_LEFT) then
        if not dragOffset then
            local inside = mx >= lastBox.x and mx <= lastBox.x + lastBox.w and my >= lastBox.y and my <= lastBox.y + lastBox.h

            if inside then
                dragOffset = { mx - lastBox.x, my - lastBox.y }
            end
        end

        if dragOffset then
            local nx = math.Clamp(mx - dragOffset[1], 0, ScrW() - lastBox.w)
            local ny = math.Clamp(my - dragOffset[2], 0, ScrH() - lastBox.h)

            GetConVar("blackholefps_hud_x"):SetInt(math.floor(nx))
            GetConVar("blackholefps_hud_y"):SetInt(math.floor(ny))

            lastBox.x = nx
            lastBox.y = ny
        end
    else
        dragOffset = nil
    end
end

-- Watches CTRL (save) and ESC (cancel). Opening the game menu also cancels, so the mouse is never left stuck.
hook.Add("Think", "BlackHoleFPS_DragKeys", function()
    if not dragMode then return end

    local ctrl = KeyDown(KEY_LCONTROL) or KeyDown(KEY_RCONTROL)
    local esc = KeyDown(KEY_ESCAPE)

    if ctrl and not prevCtrl then
        StopDrag(true)
    elseif esc and not prevEsc then
        StopDrag(false)
    end

    prevCtrl = ctrl
    prevEsc = esc
end)

-- Stops the player from moving, looking, jumping and attacking while dragging
hook.Add("CreateMove", "BlackHoleFPS_DragBlock", function(cmd)
    if not dragMode then return end

    cmd:SetForwardMove(0)
    cmd:SetSideMove(0)
    cmd:SetUpMove(0)
    cmd:SetButtons(0)

    if dragFrozenAngles then
        cmd:SetViewAngles(dragFrozenAngles)
    end

    return true
end)

-- Blocks key binds (jump, use, weapons, etc.) while dragging
hook.Add("PlayerBindPress", "BlackHoleFPS_DragBinds", function()
    if dragMode then return true end
end)

local function ResetPosition()
    GetConVar("blackholefps_hud_x"):SetInt(-1)
    GetConVar("blackholefps_hud_y"):SetInt(-1)
    print("[BlackHoleFPS] Counter position reset to the corner")
end

hook.Add("HUDPaint", "BlackHoleFPS_HUD", function()
    HandleDrag()

    if dragMode then
        draw.SimpleText("DRAG MODE: move the box with the mouse. CTRL = save, ESC = cancel",
            "DermaDefaultBold", ScrW() / 2, 40, Color(255, 220, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end

    if not CVBool("blackholefps_counter") then return end

    local fps = CurrentFPS()
    local below = CVInt("blackholefps_hud_below")

    if below > 0 and fps >= below then return end

    DrawHUD(fps)
end)


-- Forward declaration: the window is built in section 19, but the C menu button needs it now
local OpenWindow

-- Finds the Customize button by its text (works for "Customize", "Customizar" and "Personalizar")
local function FindCustomizeButton(panel)
    for _, child in ipairs(panel:GetChildren()) do
        if child:GetClassName() == "DButton" and child.GetText then
            local text = string.lower(child:GetText() or "")

            if string.find(text, "custom", 1, true) or string.find(text, "personal", 1, true) then
                return child
            end
        end

        local found = FindCustomizeButton(child)
        if found then return found end
    end

    return nil
end

-- Removes buttons added by an earlier open of the menu
local function RemoveOldContextButtons(panel)
    for _, child in ipairs(panel:GetChildren()) do
        if child.BlackHoleFPSButton then
            child:Remove()
        else
            RemoveOldContextButtons(child)
        end
    end
end

-- CUSTOMIZE: look of the C menu button and the BlackHoleFPS window

CreateClientConVar("blackholefps_cbtn_style", "0", true, false)       -- 0 dark, 1 blue accent, 2 light, 3 outlined
CreateClientConVar("blackholefps_cbtn_radius", "4", true, false)      -- corner radius 0..12
CreateClientConVar("blackholefps_cbtn_height", "24", true, false)     -- height 18..40
CreateClientConVar("blackholefps_cbtn_font", "1", true, false)        -- 0 small, 1 normal, 2 bold, 3 large
CreateClientConVar("blackholefps_cbtn_width", "100", true, false)     -- percent of the header width, 50..100
CreateClientConVar("blackholefps_cbtn_text", "BlackHoleFPS settings", true, false)
CreateClientConVar("blackholefps_cbtn_accent", "0", true, false)      -- 0/1 colored bar on the left
CreateClientConVar("blackholefps_cbtn_hoverlift", "1", true, false)   -- 0/1 brighter on hover
CreateClientConVar("blackholefps_win_style", "0", true, false)        -- 0 default, 1 dark blue, 2 light, 3 mono

local CBTN_STYLES = {
    [0] = { bg = Color(45, 45, 54),    hover = Color(70, 70, 82),   text = Color(235, 235, 240), border = Color(0, 0, 0, 0) },
    [1] = { bg = Color(38, 70, 120),   hover = Color(55, 95, 155),  text = Color(255, 255, 255), border = Color(0, 0, 0, 0) },
    [2] = { bg = Color(225, 225, 232), hover = Color(245, 245, 252), text = Color(30, 30, 40),   border = Color(160, 160, 170) },
    [3] = { bg = Color(30, 30, 36),    hover = Color(40, 40, 48),   text = Color(235, 235, 240), border = Color(120, 200, 255) },
}

local CBTN_FONTS = { "DermaDefault", "DermaDefault", "DermaDefaultBold", "DermaLarge" }

-- Styles a button of the C menu from the saved look (see the Customize tab)
local function StyleContextButton(btn, label)
    local style = CBTN_STYLES[math.Clamp(CVInt("blackholefps_cbtn_style"), 0, 3)]
    local radius = math.Clamp(CVInt("blackholefps_cbtn_radius"), 0, 12)
    local font = CBTN_FONTS[math.Clamp(CVInt("blackholefps_cbtn_font") + 1, 1, 4)]
    local accent = CVBool("blackholefps_cbtn_accent")
    local lift = CVBool("blackholefps_cbtn_hoverlift")

    btn:SetText("")
    btn.Hovered = false

    btn.OnCursorEntered = function(self)
        self.Hovered = true
    end

    btn.OnCursorExited = function(self)
        self.Hovered = false
    end

    btn.Paint = function(self, w, h)
        local bg = style.bg

        if self.Hovered and lift then
            bg = style.hover
        end

        draw.RoundedBox(radius, 0, 0, w, h, bg)

        if style.border.a > 0 then
            surface.SetDrawColor(style.border)
            surface.DrawOutlinedRect(0, 0, w, h)
        end

        if accent then
            draw.RoundedBox(0, 0, 0, 4, h, Color(255, 200, 80))
        end

        draw.SimpleText(label, font, w / 2, h / 2, style.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

-- Finds the "Player Model" header label (English or Portuguese text)
local function FindPlayerModelHeader(panel)
    for _, child in ipairs(panel:GetChildren()) do
        if child.GetClassName and child:GetClassName() == "Label" and child.GetText then
            local text = string.lower(child:GetText() or "")

            if string.find(text, "player model", 1, true) or string.find(text, "modelo", 1, true) then
                return child
            end
        end

        local found = FindPlayerModelHeader(child)
        if found then return found end
    end

    return nil
end

-- Context buttons, stacked under the "Player Model" header.
-- Other BlackHoleFPS addons add their buttons with a hook, and their buttons appear first:
--   hook.Add("BlackHoleFPS_ContextItems", "name", function(items) table.insert(items, { text = "...", action = fn }) end)
-- The BlackHoleFPS button is always the last one.
local function AddContextButton()
    if not IsValid(g_ContextMenu) then return end

    RemoveOldContextButtons(g_ContextMenu)

    local header = FindPlayerModelHeader(g_ContextMenu)

    if not IsValid(header) then
        print("[BlackHoleFPS] Could not find the Player Model header in the C menu. Use blackholefps_config instead.")
        return
    end

    local items = {}
    hook.Run("BlackHoleFPS_ContextItems", items)

    local ownText = CVString("blackholefps_cbtn_text")

    if ownText == "" then
        ownText = "BlackHoleFPS settings"
    end

    table.insert(items, { text = ownText, action = function() OpenWindow() end })

    local height = math.Clamp(CVInt("blackholefps_cbtn_height"), 18, 40)
    local gap = 3
    local maxW = math.min(math.max(header:GetWide(), 160), 220)
    local width = math.floor(maxW * math.Clamp(CVInt("blackholefps_cbtn_width"), 50, 100) / 100)

    local hx, hy = header:LocalToScreen(0, 0)
    local px, py = g_ContextMenu:ScreenToLocal(hx, hy)
    local x = px + math.floor((maxW - width) / 2)

    for i, item in ipairs(items) do
        local btn = vgui.Create("DButton", g_ContextMenu)
        btn.BlackHoleFPSButton = true
        btn:SetSize(width, height)
        btn:SetPos(x, py + header:GetTall() + 4 + (i - 1) * (height + gap))
        StyleContextButton(btn, item.text)
        btn:MoveToFront()
        btn.DoClick = item.action
    end
end

hook.Add("OnContextMenuOpen", "BlackHoleFPS_ContextButton", function()
    timer.Simple(0.1, AddContextButton)
end)


local frame

local function AddCheck(parent, text, convar, tip)
    local box = vgui.Create("DCheckBoxLabel", parent)
    box:Dock(TOP)
    box:DockMargin(8, 4, 8, 0)
    box:SetText(text)
    box:SetConVar(convar)
    box:SizeToContents()

    if tip then box:SetTooltip(tip) end

    return box
end

local function AddSlider(parent, text, convar, min, max, decimals, tip)
    local s = vgui.Create("DNumSlider", parent)
    s:Dock(TOP)
    s:DockMargin(8, 4, 8, 0)
    s:SetTall(24)
    s:SetText(text)
    s:SetMin(min)
    s:SetMax(max)
    s:SetDecimals(decimals)
    s:SetConVar(convar)

    if tip then s:SetTooltip(tip) end

    return s
end

local function AddButton(parent, text, action, tip)
    local b = vgui.Create("DButton", parent)
    b:Dock(TOP)
    b:DockMargin(8, 4, 8, 0)
    b:SetTall(26)
    b:SetText(text)
    b.DoClick = action

    if tip then b:SetTooltip(tip) end

    return b
end

local function AddLabel(parent, text, color)
    local l = vgui.Create("DLabel", parent)
    l:Dock(TOP)
    l:DockMargin(8, 6, 8, 0)
    l:SetWrap(true)
    l:SetAutoStretchVertical(true)
    l:SetText(text)

    if color then l:SetTextColor(color) end

    return l
end

-- Stores the real convar value; the menu index is i, the value is i - 1 + offset
local function AddCombo(parent, text, convar, choices, offset)
    AddLabel(parent, text)

    local combo = vgui.Create("DComboBox", parent)
    combo:Dock(TOP)
    combo:DockMargin(8, 2, 8, 0)
    combo:SetTall(24)

    local current = CVInt(convar)

    for i, name in ipairs(choices) do
        local value = i - 1 + offset
        combo:AddChoice(name, value)

        if value == current then
            combo:ChooseOptionID(i)
        end
    end

    combo.OnSelect = function(_, _, _, value)
        GetConVar(convar):SetInt(value)
    end

    return combo
end

local function NewTab(sheet, name, icon)
    local panel = vgui.Create("DScrollPanel", sheet)
    panel:Dock(FILL)
    sheet:AddSheet(name, panel, icon)
    return panel
end

-- Shared helpers for other BlackHoleFPS addons (BlackHoleFPS Server-Sided adds its tab with these)
BlackHoleFPS = BlackHoleFPS or {}
BlackHoleFPS.Helpers = {
    AddCheck = AddCheck,
    AddSlider = AddSlider,
    AddButton = AddButton,
    AddLabel = AddLabel,
    AddCombo = AddCombo,
    NewTab = NewTab,
}

-- Opens the BlackHoleFPS window on a tab, by the tab's name (for example "LuaController")
BlackHoleFPS.OpenTab = function(tabName)
    OpenWindow()

    if not currentSheet then return end

    for _, item in ipairs(currentSheet.Items) do
        if item.Tab and item.Tab.GetText and item.Tab:GetText() == tabName then
            currentSheet:SetActiveTab(item.Tab)
            return
        end
    end
end

local function BuildHUDTab(sheet)
    local p = NewTab(sheet, "HUD", "icon16/monitor.png")

    AddCheck(p, "Show FPS counter", "blackholefps_counter", "Shows the FPS box. Hotkey: blackholefps_hud_toggle")
    AddCheck(p, "Show FPS graph (10 seconds)", "blackholefps_graph")
    AddCheck(p, "Show frame time in the counter", "blackholefps_frametime")
    AddCheck(p, "Show frame time bars", "blackholefps_frametime_graph", "Red bars are frames slower than 33 ms")
    AddCheck(p, "Compact mode (one line)", "blackholefps_compact")
    AddCheck(p, "Show background box", "blackholefps_hud_bg")
    AddSlider(p, "Background opacity (0 to 255)", "blackholefps_hud_alpha", 0, 255, 0)
    AddCheck(p, "Background color follows the FPS (green, yellow, red)", "blackholefps_hud_bgfps")
    AddCheck(p, "Colorblind-friendly colors (blue, orange, magenta)", "blackholefps_colorblind")
    AddCheck(p, "Show trend arrow (^ rising, v falling, - stable)", "blackholefps_show_trend")
    AddCheck(p, "Show 1% low FPS", "blackholefps_show_low", "Average of the slowest 1% of recent frames")
    AddCheck(p, "Show 5 minute average", "blackholefps_show_avg5")
    AddCheck(p, "Show percent of time below the threshold", "blackholefps_show_below", "Threshold: the chat warning value, or 60 if that is 0")
    AddCheck(p, "Show min and max FPS (this session)", "blackholefps_show_minmax")
    AddCheck(p, "Show stutter count (last 10 seconds)", "blackholefps_show_stutter", "Frames slower than 50 ms")
    AddCheck(p, "Show tickrate", "blackholefps_show_tick")
    AddCheck(p, "Show clock", "blackholefps_show_clock")
    AddCheck(p, "Show ping", "blackholefps_show_ping")
    AddCheck(p, "Show player count", "blackholefps_show_players")
    AddCheck(p, "Show map name", "blackholefps_show_map")
    AddCheck(p, "Show Lua memory", "blackholefps_show_mem")
    AddCheck(p, "Show entity count", "blackholefps_show_ents")

    AddCombo(p, "Position (used until the box is dragged)", "blackholefps_hud_pos", { "Top left", "Top right", "Bottom left", "Bottom right" }, 0)
    AddCombo(p, "Size", "blackholefps_hud_size", { "Small", "Medium", "Large" }, 1)
    AddCombo(p, "Color theme", "blackholefps_hud_theme", { "Classic", "Ocean", "Pink" }, 0)
    AddCombo(p, "Graph style", "blackholefps_graph_style", { "Line", "Area" }, 0)
    AddCheck(p, "Mark sudden FPS drops on the graph (red lines)", "blackholefps_graph_drops")
    AddCheck(p, "Text shadow (easier to read)", "blackholefps_hud_shadow")
    AddCheck(p, "Show the active rule on the counter", "blackholefps_show_rule")
    AddCheck(p, "Show the last preset on the counter", "blackholefps_show_preset")
    AddCheck(p, "Chat message when a rule changes the settings", "blackholefps_rule_chat")
    AddCheck(p, "Sound when a preset is applied", "blackholefps_ui_sounds")
    AddSlider(p, "Graph height (30 to 120)", "blackholefps_graph_h", 30, 120, 0)
    AddSlider(p, "FPS counts as good (green) from", "blackholefps_thr_good", 10, 240, 0)
    AddSlider(p, "FPS counts as medium (yellow) from", "blackholefps_thr_mid", 10, 240, 0)

    AddSlider(p, "Counter scale (50 to 200 %)", "blackholefps_hud_scale", 50, 200, 0)
    AddSlider(p, "Show only when FPS is below (0 = always)", "blackholefps_hud_below", 0, 200, 0,
        "Useful to see the counter only when something is wrong")

    AddButton(p, "Drag the counter with the mouse", function()
        if IsValid(frame) then frame:Close() end
        StartDrag()
    end, "Closes this window. Drag the box, then press ESC to save the position.")

    AddButton(p, "Put the counter back in its corner", ResetPosition)

    AddLabel(p, "Hotkeys (open the console and run):\n  bind k blackholefps_hud_toggle\n  bind g blackholefps_graph_toggle", Color(200, 200, 200))
end

local function BuildGraphicsTab(sheet)
    local p = NewTab(sheet, "Graphics", "icon16/picture.png")
    local last = nil

    for _, opt in ipairs(OPTIONS) do
        if opt.category ~= last then
            AddLabel(p, opt.category, Color(255, 200, 80))
            last = opt.category
        end

        if GetConVar(opt.cvar) then
            AddCheck(p, opt.label, "blackholefps_" .. opt.id)
        end
    end

    AddSlider(p, "Hide NPCs farther than (0 = off)", "blackholefps_npc_lod", 0, 3000, 0)
    AddSlider(p, "Hide props farther than (0 = off)", "blackholefps_prop_lod", 0, 3000, 0,
        "Only physics props. Hidden props come back when this is set to 0")
    AddSlider(p, "Hide small props farther than (0 = off)", "blackholefps_small_prop_dist", 0, 3000, 0,
        "Props under about 40 units. Used together with the prop option above, the last one to change wins")
    AddSlider(p, "Hide other players farther than (0 = off)", "blackholefps_player_lod", 0, 3000, 0)

    AddButton(p, "Apply graphics options now", ApplyAll, "Applies the checked options to the game")
    AddButton(p, "Reset only graphics to default", ResetGraphics, "HUD, colors, rules and profiles are kept")
end

local function BuildColorTab(sheet)
    local p = NewTab(sheet, "Color", "icon16/color_swatch.png")

    AddLabel(p, "Adjust the image of the game. Changes apply as you move the sliders.", Color(255, 255, 255))

    local function Slider(text, convar, min, max, decimals)
        local s = AddSlider(p, text, convar, min, max, decimals)
        s.OnValueChanged = function() ApplyColor() end
        return s
    end

    Slider("Brightness (-1 to 1)", "blackholefps_color_brightness", -1, 1, 2)
    Slider("Contrast (0 to 2)", "blackholefps_color_contrast", 0, 2, 2)
    Slider("Saturation (0 to 2)", "blackholefps_color_saturation", 0, 2, 2)

    AddButton(p, "Reset colors to default", function()
        GetConVar("blackholefps_color_brightness"):SetString("0")
        GetConVar("blackholefps_color_contrast"):SetString("1")
        GetConVar("blackholefps_color_saturation"):SetString("1")
        ApplyColor()
        OpenWindow()
    end)
end

local function BuildPresetsTab(sheet)
    local p = NewTab(sheet, "Presets", "icon16/star.png")

    local last = CVString("blackholefps_lastpreset")
    AddLabel(p, "Last applied: " .. (last ~= "" and last or "none"))

    local info = AddLabel(p, "Pick a preset to see what it does.", Color(255, 255, 255))

    for _, name in ipairs(PRESET_NAMES) do
        local label = string.upper(string.sub(name, 1, 1)) .. string.sub(name, 2)

        AddButton(p, label, function()
            info:SetText(PRESET_INFO[name])
            ApplyPreset(name)
        end, PRESET_INFO[name])
    end

    AddButton(p, "EMERGENCY: lightest preset", Emergency, "Applies Ultra low at once. Undo brings your settings back.")
end

local function BuildToolsTab(sheet)
    local p = NewTab(sheet, "Tools", "icon16/wrench.png")

    AddLabel(p, "Alerts and automation", Color(255, 200, 80))

    AddSlider(p, "Warn when FPS stays under (0 = off)", "blackholefps_warn_below", 0, 120, 0)
    AddSlider(p, "Auto Balanced when FPS stays under (0 = off)", "blackholefps_auto_low", 0, 120, 0,
        "After 20 seconds under this value, Balanced is applied once")
    AddSlider(p, "Alert cooldown (seconds)", "blackholefps_warn_cooldown", 10, 600, 0)
    AddCheck(p, "Play a sound with alerts", "blackholefps_warn_sound")
    AddSlider(p, "Warn when ping is above (ms, 0 = off)", "blackholefps_ping_warn", 0, 500, 0)
    AddSlider(p, "Warn when entities are above (0 = off)", "blackholefps_ent_warn", 0, 20000, 0)
    AddSlider(p, "Warn when Lua memory is above (MB, 0 = off)", "blackholefps_mem_warn_mb", 0, 4096, 0)
    AddSlider(p, "Log frames slower than (ms, 0 = off)", "blackholefps_spike_ms", 0, 200, 0,
        "Writes to data/blackholefps/spikes.txt")
    AddSlider(p, "Auto garbage collect every (minutes, 0 = off)", "blackholefps_gc_interval", 0, 60, 0)
    AddSlider(p, "FPS sampling (ms)", "blackholefps_sample_ms", 50, 500, 0)

    AddLabel(p, "Tools", Color(255, 200, 80))

    AddButton(p, "Run garbage collection now", DoGC)
    AddButton(p, "Benchmark (about 25 seconds)", RunBenchmark, "Runs Vanilla, Balanced and Max, then recommends one")
    AddButton(p, "Diagnostics panel", OpenDiagnostics, "A small window with the main numbers")
    AddButton(p, "Show session stats (console)", ShowStats)
    AddButton(p, "Reset session min/max/average", ResetStats)
    AddButton(p, "Show worst maps (console)", ShowHistory)
    AddButton(p, "Export history to CSV (data/blackholefps/history.csv)", ExportHistoryCSV)
    AddButton(p, "Write HTML report (data/blackholefps/report.html)", WriteHTMLReport)
    AddButton(p, "Copy system report to clipboard", Report)
    AddButton(p, "Copy all settings to clipboard", CopySettings)
    AddButton(p, "Show status (console)", ShowStatus)
    AddButton(p, "Show rules (console)", ShowRules)
    AddButton(p, "Health check (console)", HealthCheck, "Checks the mod's files and data")
    AddButton(p, "Show changed convars (console)", ReportChanged)
    AddButton(p, "Support check (console)", CheckSupport)
    AddButton(p, "Show Workshop addons (console)", ListAddons)
    AddButton(p, "Advanced convar tips (console)", ShowAdvancedHints)
    AddButton(p, "Undo last preset, load or reset", UndoLast)
    AddButton(p, "Show all commands (console)", ShowHelp)
end

local function BuildRulesTab(sheet)
    local p = NewTab(sheet, "Rules", "icon16/lightning.png")

    AddLabel(p, "Rules apply automatically, in this order: death, vehicle, weapon, server, map. The first one that matches wins. When no rule matches, your previous settings come back.", Color(255, 255, 255))

    AddLabel(p, "Use the console for the rules that need the current situation:", Color(200, 200, 200))
    AddLabel(p, "  blackholefps_auto_weapon <preset> (the weapon you are holding)\n  blackholefps_auto_vehicle <preset>\n  blackholefps_auto_death <preset>\n  blackholefps_auto_map <preset>\n  blackholefps_auto_server <preset>\n\nUse off instead of a preset to remove a rule. Run blackholefps_rules to see them all.", Color(200, 200, 200))

    AddButton(p, "Show all rules (console)", ShowRules)
    AddButton(p, "SAFE MODE ON: pause the rules", function() SetSafe(true, "manual") end, "Keeps your settings, stops the rules")
    AddButton(p, "SAFE MODE OFF: resume the rules", function() SetSafe(false) end)
end

local function BuildProfilesTab(sheet)
    local p = NewTab(sheet, "Profiles", "icon16/disk.png")
    local selected = nil

    local nameEntry = vgui.Create("DTextEntry", p)
    nameEntry:Dock(TOP)
    nameEntry:DockMargin(8, 6, 8, 0)
    nameEntry:SetTall(24)
    nameEntry:SetPlaceholderText("Profile name")

    AddButton(p, "Save current settings as profile", function()
        local name = string.Trim(nameEntry:GetValue())

        if name == "" then
            print("[BlackHoleFPS] Type a profile name first")
            return
        end

        local profiles = LoadProfiles()
        profiles[name] = GetState()
        SaveProfiles(profiles)
        print("[BlackHoleFPS] Profile saved: " .. name)
        OpenWindow()
    end)

    local combo = vgui.Create("DComboBox", p)
    combo:Dock(TOP)
    combo:DockMargin(8, 6, 8, 0)
    combo:SetTall(24)
    combo:SetValue("Select a profile")

    for name in pairs(LoadProfiles()) do
        combo:AddChoice(name)
    end

    combo.OnSelect = function(_, _, value)
        selected = value
    end

    AddButton(p, "Load selected profile", function()
        if not selected then
            print("[BlackHoleFPS] Pick a profile first")
            return
        end

        local state = LoadProfiles()[selected]

        if not state then
            print("[BlackHoleFPS] Profile not found")
            return
        end

        SetUndo()
        ApplyState(state)
        print("[BlackHoleFPS] Profile loaded: " .. selected)
    end)

    AddButton(p, "Delete selected profile", function()
        if not selected then
            print("[BlackHoleFPS] Pick a profile first")
            return
        end

        local profiles = LoadProfiles()
        profiles[selected] = nil
        SaveProfiles(profiles)
        print("[BlackHoleFPS] Profile deleted: " .. selected)
        OpenWindow()
    end)

    AddButton(p, "Export selected profile (console)", function()
        if not selected then
            print("[BlackHoleFPS] Pick a profile first")
            return
        end

        ExportProfile(selected)
    end)

    AddButton(p, "Auto-load selected profile on start", function()
        if not selected then
            print("[BlackHoleFPS] Pick a profile first")
            return
        end

        GetConVar("blackholefps_autoload"):SetString(selected)
        print("[BlackHoleFPS] Will auto-load on start: " .. selected)
    end)

    AddButton(p, "Turn off auto-load", function()
        GetConVar("blackholefps_autoload"):SetString("")
        print("[BlackHoleFPS] Auto-load turned off")
    end)

    local importEntry = vgui.Create("DTextEntry", p)
    importEntry:Dock(TOP)
    importEntry:DockMargin(8, 6, 8, 0)
    importEntry:SetTall(24)
    importEntry:SetPlaceholderText("Paste profile JSON here")

    AddButton(p, "Import profile (uses the name above)", function()
        local data = util.JSONToTable(importEntry:GetValue())

        if type(data) ~= "table" or type(data.options) ~= "table" then
            print("[BlackHoleFPS] Invalid profile JSON")
            return
        end

        local name = string.Trim(nameEntry:GetValue())
        if name == "" then name = "imported" end

        local profiles = LoadProfiles()
        profiles[name] = data
        SaveProfiles(profiles)
        print("[BlackHoleFPS] Imported profile: " .. name)
        OpenWindow()
    end)

    AddButton(p, "Backup all profiles to a file", BackupProfiles)
    AddButton(p, "Restore profiles from the backup file", function()
        RestoreBackup()
        OpenWindow()
    end, "Replaces the current profiles with the last backup")
    AddButton(p, "Reset everything to default", ConfirmReset, "Asks before resetting")
end

-- BUGS CORRECTOR (fixes and workarounds for common problems)

local BUGFIX_DIR = "blackholefps/bugfix"
local SETTINGS_BACKUP = "blackholefps/bugfix/settings_backup.json"
local CRASH_FLAG = "blackholefps/bugfix/running.txt"

-- Settings that the backup saves and restores
local BACKUP_CVARS = { "sensitivity", "m_yaw", "m_pitch", "fov_desired", "volume" }

-- Pulls every window that is off the screen back inside it. Returns how many were moved.
local function BringWindowsBack()
    local moved = 0

    for _, pnl in ipairs(vgui.GetWorldPanel():GetChildren()) do
        if IsValid(pnl) and pnl:GetClassName() == "DFrame" and pnl:IsVisible() then
            local x, y = pnl:GetPos()
            local w, h = pnl:GetSize()
            local nx = math.Clamp(x, 0, math.max(ScrW() - w, 0))
            local ny = math.Clamp(y, 0, math.max(ScrH() - h, 0))

            if nx ~= x or ny ~= y then
                pnl:SetPos(nx, ny)
                moved = moved + 1
            end
        end
    end

    return moved
end

-- Reloads the spawn menu and releases the mouse, for menus that stopped responding
local function FixMenus()
    RunConsoleCommand("spawnmenu_reload")
    gui.EnableScreenClicker(false)

    if dragMode then
        StopDrag(false)
    end

    print("[BlackHoleFPS] Menus reloaded and the mouse was released")
end

local function SaveSettingsBackup()
    local data = {}

    for _, name in ipairs(BACKUP_CVARS) do
        local c = GetConVar(name)

        if c then
            data[name] = c:GetString()
        end
    end

    file.CreateDir(BUGFIX_DIR)
    file.Write(SETTINGS_BACKUP, util.TableToJSON(data, true))
    print("[BlackHoleFPS] Settings saved to data/" .. SETTINGS_BACKUP)
end

local function RestoreSettingsBackup()
    local data = ReadJSON(SETTINGS_BACKUP)

    if next(data) == nil then
        print("[BlackHoleFPS] No settings backup found yet")
        return
    end

    for name, value in pairs(data) do
        RunConsoleCommand(name, tostring(value))
    end

    print("[BlackHoleFPS] Settings restored from the backup")
end

-- Models used by entities around you that the game cannot find. Each model is reported once.
local reportedModels = {}

local function CheckMissingModels()
    local count = 0

    for _, ent in ipairs(ents.GetAll()) do
        if IsValid(ent) then
            local model = ent:GetModel()

            if model and model ~= "" and not reportedModels[model] and not util.IsValidModel(model) then
                reportedModels[model] = true
                count = count + 1
                print(string.format("[BlackHoleFPS] Missing model: %s (class %s). Install the addon that adds it, or ignore it if it is intentional.",
                    model, ent:GetClass()))
            end
        end
    end

    return count
end

-- Says so when the last session did not close cleanly (the flag file is only removed on a normal close)
local function CheckPreviousSession()
    if not file.Exists(CRASH_FLAG, "DATA") then return end

    if CVBool("blackholefps_bug_session") then
        local last = file.Read(CRASH_FLAG, "DATA") or "an unknown map"
        ChatTip("The last session did not close cleanly (crash or forced close). It was on: " .. last .. ". Your settings were kept.")
    end
end

timer.Simple(3, function()
    CheckPreviousSession()
    file.CreateDir(BUGFIX_DIR)
    file.Write(CRASH_FLAG, game.GetMap())
end)

timer.Create("BlackHoleFPS_Bug_Offscreen", 10, 0, function()
    if CVBool("blackholefps_bug_offscreen") then
        BringWindowsBack()
    end
end)

timer.Create("BlackHoleFPS_Bug_Models", 5, 0, function()
    if CVBool("blackholefps_bug_missing") then
        CheckMissingModels()
    end
end)

timer.Create("BlackHoleFPS_Bug_Settings", 300, 0, function()
    if CVBool("blackholefps_bug_settings_auto") then
        SaveSettingsBackup()
    end
end)

timer.Create("BlackHoleFPS_Bug_Session", 30, 0, function()
    file.CreateDir(BUGFIX_DIR)
    file.Write(CRASH_FLAG, game.GetMap())
end)

hook.Add("ShutDown", "BlackHoleFPS_Bug_Shutdown", function()
    file.Delete(CRASH_FLAG)
end)

concommand.Add("blackholefps_fix_windows", function()
    print("[BlackHoleFPS] Moved " .. BringWindowsBack() .. " window(s) back on the screen")
end)

concommand.Add("blackholefps_fix_menus", FixMenus)
concommand.Add("blackholefps_backup_settings", SaveSettingsBackup)
concommand.Add("blackholefps_restore_settings", RestoreSettingsBackup)

concommand.Add("blackholefps_check_models", function()
    print("[BlackHoleFPS] Found " .. CheckMissingModels() .. " new missing model(s)")
end)

local function BuildBugsTab(sheet)
    local p = NewTab(sheet, "Bugs Corrector", "icon16/bug.png")

    AddLabel(p, "Fixes and workarounds for common problems in Garry's Mod and in addons. Each automatic option is off unless you turn it on.", Color(255, 255, 255))

    AddLabel(p, "Windows and menus", Color(255, 200, 80))
    AddCheck(p, "Keep every window on the screen (checks every 10 seconds)", "blackholefps_bug_offscreen",
        "Windows that were dragged or opened off the screen are pulled back")
    AddButton(p, "Bring off-screen windows back now", function()
        print("[BlackHoleFPS] Moved " .. BringWindowsBack() .. " window(s) back on the screen")
    end)
    AddButton(p, "Reload menus and release the mouse", FixMenus, "Fixes a spawn menu or C menu that stopped responding")

    AddLabel(p, "Missing content", Color(255, 200, 80))
    AddCheck(p, "Warn in the console about missing models (checks every 5 seconds)", "blackholefps_bug_missing",
        "Only models of entities near you are checked")
    AddButton(p, "Check missing models now", function()
        print("[BlackHoleFPS] Found " .. CheckMissingModels() .. " new missing model(s)")
    end)

    AddLabel(p, "Settings backup", Color(255, 200, 80))
    AddCheck(p, "Back up sensitivity, mouse, FOV and volume every 5 minutes", "blackholefps_bug_settings_auto")
    AddButton(p, "Back up these settings now", SaveSettingsBackup)
    AddButton(p, "Restore the last backup", RestoreSettingsBackup, "Puts back sensitivity, mouse, FOV and volume")

    AddLabel(p, "Sessions and reports", Color(255, 200, 80))
    AddCheck(p, "Tell me when the last session did not close cleanly", "blackholefps_bug_session")
    AddButton(p, "Show addon and hook report (console)", ListAddons)

    AddLabel(p, "What this tab cannot do (and why)", Color(160, 160, 160))
    AddLabel(p, "- Clearing every material cache: Lua cannot clear it. Use Reload menus, or restart the game.", Color(160, 160, 160))
    AddLabel(p, "- Translating every red error: Lua cannot read the console errors of other addons.", Color(160, 160, 160))
    AddLabel(p, "- Fixing the HUD of other addons: only windows (DFrame) are moved. Other HUDs are drawn by their own code.", Color(160, 160, 160))
    AddLabel(p, "- Finding the addon that causes a conflict: the report shows hook counts per event, not per addon.", Color(160, 160, 160))
end

local WINDOW_STYLES = {
    [1] = { bg = Color(18, 28, 48),    bar = Color(30, 60, 110),   text = Color(235, 240, 255) },
    [2] = { bg = Color(235, 235, 240), bar = Color(200, 200, 215), text = Color(30, 30, 40) },
    [3] = { bg = Color(20, 20, 20),    bar = Color(40, 40, 40),    text = Color(230, 230, 230) },
}

-- Changes how the BlackHoleFPS window is painted. Style 0 keeps the default look.
local function ApplyWindowStyle(frame)
    local style = WINDOW_STYLES[CVInt("blackholefps_win_style")]

    if not style then return end

    frame.Paint = function(self, w, h)
        draw.RoundedBox(6, 0, 0, w, h, style.bg)
        draw.RoundedBoxEx(6, 0, 0, w, 24, style.bar, true, true, false, false)
        draw.SimpleText(self:GetTitle(), "DermaDefaultBold", 8, 12, style.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

local function ResetLook()
    RunConsoleCommand("blackholefps_cbtn_style", "0")
    RunConsoleCommand("blackholefps_cbtn_radius", "4")
    RunConsoleCommand("blackholefps_cbtn_height", "24")
    RunConsoleCommand("blackholefps_cbtn_font", "1")
    RunConsoleCommand("blackholefps_cbtn_width", "100")
    RunConsoleCommand("blackholefps_cbtn_text", "BlackHoleFPS settings")
    RunConsoleCommand("blackholefps_cbtn_accent", "0")
    RunConsoleCommand("blackholefps_cbtn_hoverlift", "1")
    RunConsoleCommand("blackholefps_win_style", "0")
    print("[BlackHoleFPS] Look reset to default")
end

local function BuildCustomizeTab(sheet)
    local p = NewTab(sheet, "Customize", "icon16/paintbrush.png")

    AddLabel(p, "Change how the C menu button and the BlackHoleFPS window look. The C menu button changes the next time you open the C menu.", Color(255, 255, 255))

    AddLabel(p, "C menu button", Color(255, 200, 80))
    AddCombo(p, "Colors", "blackholefps_cbtn_style", { "Dark", "Blue accent", "Light", "Outlined" }, 0)
    AddCombo(p, "Font", "blackholefps_cbtn_font", { "Small", "Normal", "Bold", "Large" }, 0)
    AddSlider(p, "Corner radius (0 to 12)", "blackholefps_cbtn_radius", 0, 12, 0)
    AddSlider(p, "Button height (18 to 40)", "blackholefps_cbtn_height", 18, 40, 0)
    AddSlider(p, "Button width (50 to 100 %)", "blackholefps_cbtn_width", 50, 100, 0)
    AddCheck(p, "Colored bar on the left", "blackholefps_cbtn_accent")
    AddCheck(p, "Brighten the button on hover", "blackholefps_cbtn_hoverlift")

    AddLabel(p, "Button text", Color(200, 200, 200))

    local entry = vgui.Create("DTextEntry", p)
    entry:Dock(TOP)
    entry:DockMargin(8, 2, 8, 0)
    entry:SetTall(24)
    entry:SetText(CVString("blackholefps_cbtn_text"))
    entry:SetMaximumCharCount(32)

    AddButton(p, "Use this text", function()
        RunConsoleCommand("blackholefps_cbtn_text", string.Trim(entry:GetValue()))
        print("[BlackHoleFPS] Button text saved. It applies the next time you open the C menu.")
    end)

    AddLabel(p, "Preview", Color(200, 200, 200))

    local preview = vgui.Create("DButton", p)
    preview:Dock(TOP)
    preview:DockMargin(8, 4, 8, 0)
    preview:SetTall(math.Clamp(CVInt("blackholefps_cbtn_height"), 18, 40))
    StyleContextButton(preview, CVString("blackholefps_cbtn_text") ~= "" and CVString("blackholefps_cbtn_text") or "BlackHoleFPS settings")

    AddLabel(p, "Window", Color(255, 200, 80))
    AddCombo(p, "Window style", "blackholefps_win_style", { "Default", "Dark blue", "Light", "Mono" }, 0)

    AddButton(p, "Reset the look to default", ResetLook, "Button, colors, font, text and window style")
end

local function BuildCreditsTab(sheet)
    local p = NewTab(sheet, "Credits", "icon16/user.png")

    AddLabel(p, "BlackHoleFPS", Color(255, 200, 80))
    AddLabel(p, "Version 0.3 (safe mode and credits)", Color(160, 160, 160))

    AddLabel(p, "Created by RATOZO: the idea, the direction, the testing, and the feedback that shaped every feature.", Color(255, 255, 255))
    AddLabel(p, "Written with Claude (AI, by Anthropic): Claude wrote most of the code from RATOZO's descriptions and test logs.", Color(255, 255, 255))
    AddLabel(p, "Thanks to everyone who tested the mod and reported bugs.", Color(255, 255, 255))
    AddLabel(p, "Garry's Mod is made by Facepunch Studios.", Color(200, 200, 200))
end

-- Assigns the forward-declared OpenWindow (do not use "local" here, or the C menu button keeps a nil)
OpenWindow = function()
    if IsValid(frame) then
        frame:Remove()
    end

    frame = vgui.Create("DFrame")
    frame:SetTitle("BlackHoleFPS")
    frame:SetSize(560, 640)
    frame:Center()
    frame:MakePopup()

    local sheet = vgui.Create("DPropertySheet", frame)
    sheet:Dock(FILL)
    sheet:DockMargin(6, 28, 6, 6)

    BuildHUDTab(sheet)
    BuildGraphicsTab(sheet)
    BuildColorTab(sheet)
    BuildPresetsTab(sheet)
    BuildRulesTab(sheet)
    BuildToolsTab(sheet)
    BuildProfilesTab(sheet)
    hook.Run("BlackHoleFPS_BuildTabs", sheet)
    BuildCustomizeTab(sheet)
    BuildBugsTab(sheet)
    BuildCreditsTab(sheet)

    currentSheet = sheet

    -- Remember the last tab. The new tab is always the last argument of the callback.
    sheet.OnActiveTabChanged = function(...)
        local args = { ... }
        local new = args[#args]

        for i, item in ipairs(sheet.Items) do
            if item.Tab == new then
                GetConVar("blackholefps_lasttab"):SetInt(i - 1)
                break
            end
        end
    end

    local idx = CVInt("blackholefps_lasttab")
    if sheet.Items[idx + 1] then
        sheet:SetActiveTab(sheet.Items[idx + 1].Tab)
    end

    ApplyWindowStyle(frame)
end


local TAB_NAMES = { "hud", "graphics", "color", "presets", "rules", "tools", "profiles", "credits" }

concommand.Add("blackholefps_config", function() OpenWindow() end)

concommand.Add("blackholefps_open", function(_, _, args)
    OpenWindow()

    local wanted = string.lower(args[1] or "hud")

    for i, name in ipairs(TAB_NAMES) do
        if name == wanted and currentSheet and currentSheet.Items[i] then
            currentSheet:SetActiveTab(currentSheet.Items[i].Tab)
        end
    end
end)

concommand.Add("blackholefps_apply", ApplyAll)
concommand.Add("blackholefps_reset", ResetToDefault)
concommand.Add("blackholefps_undo", UndoLast)
concommand.Add("blackholefps_toggle", TogglePreset)
concommand.Add("blackholefps_emergency", Emergency)
concommand.Add("blackholefps_benchmark", RunBenchmark)
concommand.Add("blackholefps_gc", DoGC)
concommand.Add("blackholefps_stats", ShowStats)
concommand.Add("blackholefps_reset_stats", ResetStats)
concommand.Add("blackholefps_history", ShowHistory)
concommand.Add("blackholefps_export_history", ExportHistoryCSV)
concommand.Add("blackholefps_report_html", WriteHTMLReport)
concommand.Add("blackholefps_report", Report)
concommand.Add("blackholefps_diag", OpenDiagnostics)
concommand.Add("blackholefps_health", HealthCheck)
concommand.Add("blackholefps_restore_backup", RestoreBackup)
concommand.Add("blackholefps_rules", ShowRules)
concommand.Add("blackholefps_changed", ReportChanged)
concommand.Add("blackholefps_check", CheckSupport)
concommand.Add("blackholefps_addons", ListAddons)
concommand.Add("blackholefps_diagnose", DiagnoseHooks)
concommand.Add("blackholefps_advanced", ShowAdvancedHints)
concommand.Add("blackholefps_help", ShowHelp)
concommand.Add("blackholefps_drag", StartDrag)
concommand.Add("blackholefps_drag_stop", function() StopDrag(true) end)
concommand.Add("blackholefps_hud_resetpos", ResetPosition)
concommand.Add("blackholefps_pause", function() SetSafe(true, "manual") end)
concommand.Add("blackholefps_resume", function() SetSafe(false) end)
concommand.Add("blackholefps_safe_toggle", function() SetSafe(not safeMode, "manual") end)
concommand.Add("blackholefps_reset_graphics", ResetGraphics)
concommand.Add("blackholefps_copy_settings", CopySettings)
concommand.Add("blackholefps_status", ShowStatus)
concommand.Add("blackholefps_customize_reset", ResetLook)
concommand.Add("blackholefps_fix_windows", function() print("[BlackHoleFPS] Moved " .. BringWindowsBack() .. " window(s) back on the screen") end)
concommand.Add("blackholefps_fix_menus", FixMenus)
concommand.Add("blackholefps_backup_settings", SaveSettingsBackup)
concommand.Add("blackholefps_restore_settings", RestoreSettingsBackup)
concommand.Add("blackholefps_check_models", function() print("[BlackHoleFPS] Found " .. CheckMissingModels() .. " new missing model(s)") end)

concommand.Add("blackholefps_preset", function(_, _, args)
    local name = args[1]

    if name and PRESETS[name] then
        ApplyPreset(name)
    else
        print("[BlackHoleFPS] Unknown preset. Use: " .. table.concat(PRESET_NAMES, ", "))
    end
end)

concommand.Add("blackholefps_auto_map", function(_, _, args)
    SetRule("maps", game.GetMap(), args[1] or "off")
end)

concommand.Add("blackholefps_auto_server", function(_, _, args)
    SetRule("servers", game.GetIPAddress() or "unknown", args[1] or "off")
end)

concommand.Add("blackholefps_auto_weapon", function(_, _, args)
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local wep = ply:GetActiveWeapon()

    if not IsValid(wep) then
        print("[BlackHoleFPS] You are not holding a weapon")
        return
    end

    SetRule("weapons", wep:GetClass(), args[1] or "off")
end)

concommand.Add("blackholefps_auto_vehicle", function(_, _, args)
    SetRule("vehicle", nil, args[1] or "off")
end)

concommand.Add("blackholefps_auto_death", function(_, _, args)
    SetRule("death", nil, args[1] or "off")
end)

concommand.Add("blackholefps_export", function(_, _, args)
    if not args[1] then
        print("[BlackHoleFPS] Usage: blackholefps_export <profile name>")
        return
    end

    ExportProfile(args[1])
end)

concommand.Add("blackholefps_hud_toggle", function()
    GetConVar("blackholefps_counter"):SetInt(CVBool("blackholefps_counter") and 0 or 1)
end)

concommand.Add("blackholefps_graph_toggle", function()
    GetConVar("blackholefps_graph"):SetInt(CVBool("blackholefps_graph") and 0 or 1)
end)


local function HasSavedChoices()
    for _, opt in ipairs(OPTIONS) do
        if IsEnabled(opt.id) then return true end
    end

    return CVInt("blackholefps_npc_lod") > 0
        or CVInt("blackholefps_prop_lod") > 0
        or CVInt("blackholefps_player_lod") > 0
        or CVFloat("blackholefps_color_brightness") ~= 0
        or CVFloat("blackholefps_color_contrast") ~= 1
        or CVFloat("blackholefps_color_saturation") ~= 1
end

-- Wait a few seconds, then load the auto-load profile, or re-apply the saved choices.
-- Map, server, weapon, vehicle and death rules are handled by the rules timer.
timer.Simple(3, function()
    local autoload = CVString("blackholefps_autoload")
    local profiles = LoadProfiles()

    if autoload ~= "" and profiles[autoload] then
        ApplyState(profiles[autoload])
        print("[BlackHoleFPS] Auto-loaded profile: " .. autoload)
    elseif HasSavedChoices() then
        ApplyAll()
    end
end)