-- BeamMarker - Shows beam effects on target marked units
-- Author: Brandon
-- For ESO Update 36+ (Firesong) Target Markers
-- Uses Lib3D for proper 3D world positioning

BeamMarker = BeamMarker or {}

local ADDON_NAME = "BeamMarker"
local defaults = {
    enabled = true,
    beamHeight = 256,      -- Height of beam in meters (MASSIVE!)
    beamWidth = 2,         -- Width in meters
    beamAlpha = 0.85,      -- Transparency
    pulseEffect = true,    -- Pulsing glow
}

-- Map marker types to colors (RGB) - matches ESO target marker icons
local MARKER_COLORS = {
    [1] = {1.0, 0.6, 0.0},   -- Orange triangle
    [2] = {0.8, 0.8, 0.8},   -- Gray skull  
    [3] = {1.0, 0.9, 0.2},   -- Yellow star
    [4] = {0.2, 0.6, 1.0},   -- Blue shield
    [5] = {0.0, 0.9, 0.4},   -- Green gem
    [6] = {1.0, 0.2, 0.2},   -- Red swords
    [7] = {0.6, 0.2, 0.9},   -- Purple moon
    [8] = {1.0, 0.4, 0.7},   -- Pink skull
}

local activeBeams = {}
local beamIndex = 0
local lib3D = nil  -- Will be set after libs load

-- Create a 3D beam control - THE CORRECT WAY!
local function CreateBeam3D(id)
    beamIndex = beamIndex + 1
    local beamName = ADDON_NAME .. "_Beam3D_" .. beamIndex
    local wm = WINDOW_MANAGER
    
    -- Create top level 3D control (parent container)
    local beam = wm:CreateTopLevelWindow(beamName)
    beam:SetDrawTier(DT_LOW)
    beam:SetDrawLayer(DL_BACKGROUND)
    beam:SetDrawLevel(0)
    beam:Create3DRenderSpace()
    beam:Set3DRenderSpaceOrigin(0, 0, 0)
    beam:SetHidden(true)
    
    -- Create texture for the beam - THIS IS THE KEY!
    local texture = wm:CreateControl(beamName .. "_Tex", beam, CT_TEXTURE)
    
    -- Use a solid/gradient texture that exists in ESO
    -- This one is a nice vertical gradient
    texture:SetTexture("EsoUI/Art/Miscellaneous/centerscreen_gradient.dds")
    
    -- CRITICAL: Texture needs its OWN 3D render space!
    texture:Create3DRenderSpace()
    
    -- CRITICAL: Set3DLocalDimensions on the TEXTURE - THIS MAKES IT BIG!
    -- Parameters are (width, height) in METERS in the game world!
    local height = BeamMarker.savedVars and BeamMarker.savedVars.beamHeight or defaults.beamHeight
    local width = BeamMarker.savedVars and BeamMarker.savedVars.beamWidth or defaults.beamWidth
    texture:Set3DLocalDimensions(width, height)
    
    texture:SetDrawLevel(3)
    texture:SetColor(1, 1, 1, defaults.beamAlpha)
    
    -- Use depth buffer so it renders properly in 3D space
    texture:Set3DRenderSpaceUsesDepthBuffer(true)
    
    beam.texture = texture
    beam.id = id
    
    return beam
end

-- Update beam appearance
local function SetBeamColor(beam, markerType)
    if not beam or not beam.texture then return end
    
    local color = MARKER_COLORS[markerType] or {1, 1, 1}
    beam.texture:SetColor(color[1], color[2], color[3], BeamMarker.savedVars.beamAlpha)
    beam.markerType = markerType
end

-- Update beam dimensions when settings change
local function UpdateBeamDimensions(beam)
    if not beam or not beam.texture then return end
    beam.texture:Set3DLocalDimensions(
        BeamMarker.savedVars.beamWidth,
        BeamMarker.savedVars.beamHeight
    )
end

-- Position beam at unit location in 3D space
local function PositionBeamAtUnit(beam, unitTag)
    if not beam or not beam.texture then return false end
    if not DoesUnitExist(unitTag) then return false end
    
    -- GetUnitWorldPosition returns: zoneId, worldX, worldY, worldZ (in CENTIMETERS!)
    local _, worldX, worldY, worldZ = GetUnitWorldPosition(unitTag)
    if not worldX or worldX == 0 then return false end
    
    -- CRITICAL: Use WorldPositionToGuiRender3DPosition() for proper coordinate conversion!
    -- This is the ESO API function that converts world coords to render space
    local guiX, guiY, guiZ = WorldPositionToGuiRender3DPosition(worldX, worldY, worldZ)
    
    -- Offset Y up so beam starts at unit's feet and goes UP into the sky
    local offsetY = BeamMarker.savedVars.beamHeight / 2
    
    -- Position the TEXTURE (not the parent control!)
    beam.texture:Set3DRenderSpaceOrigin(guiX, guiY + offsetY, guiZ)
    beam:SetHidden(false)
    
    return true
end

-- Get or create beam for a unit
local function GetBeamForUnit(unitTag)
    if activeBeams[unitTag] then
        return activeBeams[unitTag]
    end
    
    local beam = CreateBeam3D(unitTag)
    activeBeams[unitTag] = beam
    return beam
end

-- Remove beam for unit
local function RemoveBeam(unitTag)
    local beam = activeBeams[unitTag]
    if beam then
        beam:SetHidden(true)
        -- Don't destroy, reuse later
    end
    activeBeams[unitTag] = nil
end

-- Remove all beams
local function RemoveAllBeams()
    for unitTag, beam in pairs(activeBeams) do
        if beam then
            beam:SetHidden(true)
        end
    end
    activeBeams = {}
end

-- Check if unit has a target marker
local function CheckUnitMarker(unitTag)
    if not BeamMarker.savedVars.enabled then return end
    if not DoesUnitExist(unitTag) then 
        RemoveBeam(unitTag)
        return 
    end
    
    -- Check for target marker type
    local markerType = nil
    if GetUnitTargetMarkerType then
        markerType = GetUnitTargetMarkerType(unitTag)
    end
    
    if markerType and markerType > 0 then
        local beam = GetBeamForUnit(unitTag)
        SetBeamColor(beam, markerType)
        PositionBeamAtUnit(beam, unitTag)
    else
        RemoveBeam(unitTag)
    end
end

-- Main update loop
local function OnUpdate()
    if not BeamMarker.savedVars.enabled then return end
    
    -- Update positions of active beams
    for unitTag, beam in pairs(activeBeams) do
        if DoesUnitExist(unitTag) then
            PositionBeamAtUnit(beam, unitTag)
            
            -- Pulse effect
            if BeamMarker.savedVars.pulseEffect and beam.texture then
                local time = GetGameTimeMilliseconds() / 1000
                local pulse = 0.6 + 0.4 * math.sin(time * 4)
                local color = MARKER_COLORS[beam.markerType] or {1, 1, 1}
                beam.texture:SetColor(color[1], color[2], color[3], BeamMarker.savedVars.beamAlpha * pulse)
            end
        else
            RemoveBeam(unitTag)
        end
    end
end

-- Event handlers
local function OnReticleTargetChanged()
    CheckUnitMarker("reticleover")
end

local function OnTargetMarkerUpdated(eventCode, unitTag, markerType)
    if not BeamMarker.savedVars.enabled then return end
    
    if markerType and markerType > 0 then
        local beam = GetBeamForUnit(unitTag)
        SetBeamColor(beam, markerType)
        PositionBeamAtUnit(beam, unitTag)
    else
        RemoveBeam(unitTag)
    end
end

-- Scan for marked units
local function ScanMarkedUnits()
    if not BeamMarker.savedVars.enabled then return end
    
    -- Check reticle target
    CheckUnitMarker("reticleover")
    
    -- Check group members
    local groupSize = GetGroupSize()
    if groupSize > 0 then
        for i = 1, groupSize do
            local unitTag = GetGroupUnitTagByIndex(i)
            if unitTag then
                CheckUnitMarker(unitTag)
            end
        end
    end
end

-- Slash commands
local function SlashHandler(args)
    args = string.lower(args or "")
    
    if args == "on" then
        BeamMarker.savedVars.enabled = true
        d("|c00FF00[BeamMarker]|r Enabled")
        ScanMarkedUnits()
    elseif args == "off" then
        BeamMarker.savedVars.enabled = false
        RemoveAllBeams()
        d("|cFF0000[BeamMarker]|r Disabled")
    elseif args == "toggle" then
        BeamMarker.savedVars.enabled = not BeamMarker.savedVars.enabled
        if BeamMarker.savedVars.enabled then
            d("|c00FF00[BeamMarker]|r Enabled")
            ScanMarkedUnits()
        else
            RemoveAllBeams()
            d("|cFF0000[BeamMarker]|r Disabled")
        end
    elseif args == "pulse" then
        BeamMarker.savedVars.pulseEffect = not BeamMarker.savedVars.pulseEffect
        d("[BeamMarker] Pulse: " .. (BeamMarker.savedVars.pulseEffect and "ON" or "OFF"))
    elseif args:match("^height%s+%d+") then
        local h = tonumber(args:match("%d+"))
        if h and h > 0 and h <= 200 then
            BeamMarker.savedVars.beamHeight = h
            -- Update existing beams
            for _, beam in pairs(activeBeams) do
                UpdateBeamDimensions(beam)
            end
            d("[BeamMarker] Height: " .. h .. "m")
        else
            d("[BeamMarker] Height must be 1-200 meters")
        end
    elseif args:match("^width%s+%d+") then
        local w = tonumber(args:match("%d+"))
        if w and w > 0 and w <= 20 then
            BeamMarker.savedVars.beamWidth = w
            -- Update existing beams
            for _, beam in pairs(activeBeams) do
                UpdateBeamDimensions(beam)
            end
            d("[BeamMarker] Width: " .. w .. "m")
        else
            d("[BeamMarker] Width must be 1-20 meters")
        end
    elseif args == "test" then
        d("|cFFFF00[BeamMarker]|r Creating test beam on player...")
        
        -- Remove old test beam if exists
        if activeBeams["player_test"] then
            activeBeams["player_test"]:SetHidden(true)
            activeBeams["player_test"] = nil
        end
        
        local beam = CreateBeam3D("player_test")
        SetBeamColor(beam, 6)  -- Red
        
        local _, worldX, worldY, worldZ = GetUnitWorldPosition("player")
        d("World Position: X=" .. tostring(worldX) .. " Y=" .. tostring(worldY) .. " Z=" .. tostring(worldZ))
        
        if worldX and worldX ~= 0 then
            local guiX, guiY, guiZ = WorldPositionToGuiRender3DPosition(worldX, worldY, worldZ)
            d("GUI Position: X=" .. string.format("%.2f", guiX) .. " Y=" .. string.format("%.2f", guiY) .. " Z=" .. string.format("%.2f", guiZ))
            
            local offsetY = BeamMarker.savedVars.beamHeight / 2
            beam.texture:Set3DRenderSpaceOrigin(guiX, guiY + offsetY, guiZ)
            beam:SetHidden(false)
            activeBeams["player_test"] = beam
            
            d("|c00FF00[BeamMarker]|r Test beam created! Height: " .. BeamMarker.savedVars.beamHeight .. "m, Width: " .. BeamMarker.savedVars.beamWidth .. "m")
            d("|cFFFF00LOOK UP!|r The beam should be above you!")
        else
            d("|cFF0000[BeamMarker]|r Failed - GetUnitWorldPosition returned 0")
        end
        
        -- Check Lib3D status
        if Lib3D then
            d("Lib3D: Loaded, Valid Zone: " .. tostring(Lib3D:IsValidZone()))
        else
            d("Lib3D: |cFFFF00NOT LOADED|r (optional)")
        end
    elseif args == "debug" then
        d("|cFFFF00[BeamMarker] Debug Info:|r")
        local count = 0
        for _ in pairs(activeBeams) do count = count + 1 end
        d("Active beams: " .. count)
        d("Lib3D loaded: " .. tostring(Lib3D ~= nil))
        if Lib3D then
            d("Lib3D valid zone: " .. tostring(Lib3D:IsValidZone()))
        end
        local _, wx, wy, wz = GetUnitWorldPosition("player")
        d("Player world pos: " .. tostring(wx) .. ", " .. tostring(wy) .. ", " .. tostring(wz))
    else
        d("|cFFFF00[BeamMarker] Commands:|r")
        d("  /bm on|off|toggle - Enable/disable")
        d("  /bm pulse - Toggle pulse effect")
        d("  /bm height # - Set height (1-500 meters)")
        d("  /bm width # - Set width (1-50 meters)")
        d("  /bm test - Create test beam on yourself")
        d("  /bm debug - Show debug info")
        d("Status: " .. (BeamMarker.savedVars.enabled and "|c00FF00ON|r" or "|cFF0000OFF|r"))
        d("Size: " .. BeamMarker.savedVars.beamHeight .. "m tall x " .. BeamMarker.savedVars.beamWidth .. "m wide")
    end
end

-- Initialize
local function OnAddonLoaded(eventCode, addonName)
    if addonName ~= ADDON_NAME then return end
    
    -- Check for Lib3D
    if Lib3D then
        lib3D = Lib3D
        d("|c00FF00[BeamMarker]|r Lib3D detected!")
    end
    
    BeamMarker.savedVars = ZO_SavedVars:NewAccountWide("BeamMarkerSavedVars", 2, nil, defaults)
    
    -- Register events
    EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_RETICLE_TARGET_CHANGED, OnReticleTargetChanged)
    
    -- Register for target marker event if available
    if EVENT_UNIT_TARGET_MARKER_UPDATED then
        EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_UNIT_TARGET_MARKER_UPDATED, OnTargetMarkerUpdated)
    end
    
    -- Clear beams on zone change (3D render space resets)
    EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_PLAYER_ACTIVATED, function()
        RemoveAllBeams()
        zo_callLater(ScanMarkedUnits, 1000)
    end)
    
    -- Update loop (30fps)
    EVENT_MANAGER:RegisterForUpdate(ADDON_NAME, 33, OnUpdate)
    
    -- Slash commands
    SLASH_COMMANDS["/beammarker"] = SlashHandler
    SLASH_COMMANDS["/bm"] = SlashHandler
    
    -- Initial scan
    zo_callLater(ScanMarkedUnits, 2000)
    
    EVENT_MANAGER:UnregisterForEvent(ADDON_NAME, EVENT_ADD_ON_LOADED)
    
    d("|c00FFFF[BeamMarker]|r v1.4 Loaded - Type |cFFFF00/bm test|r to create a test beam!")
end

EVENT_MANAGER:RegisterForEvent(ADDON_NAME, EVENT_ADD_ON_LOADED, OnAddonLoaded)
