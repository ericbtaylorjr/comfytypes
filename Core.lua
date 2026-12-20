local addonName, ns = ...
local L = ns.L

ns.defaults = {
  labelFont = "Game default",
  labelSize = 13,
  labelColor = { r = 1, g = 0.82, b = 0 },
  valueFont = "Game default",
  valueSize = 13,
  valueColor = { r = 1, g = 1, b = 1 },
  bgColor = { r = 0.06, g = 0.06, b = 0.08 },
  bgAlpha = 0.85,
  borderColor = { r = 0, g = 0, b = 0 },
  shown = true,
  locked = false,
  width = 260,
  showTitle = true,
  showTime = true,
  showSeason = true,
  season = "Auto",
}

ns.fonts = {
  -- The client's own font, which has the characters its language needs.
  ["Game default"] = STANDARD_TEXT_FONT,
  ["Friz Quadrata"] = "Fonts\\FRIZQT__.TTF",
  ["Arial Narrow"] = "Fonts\\ARIALN.TTF",
  ["Morpheus"] = "Fonts\\MORPHEUS.TTF",
  ["Skurri"] = "Fonts\\SKURRI.TTF",
}

-- Built-in fonts, plus any registered with LibSharedMedia by other addons.
function ns.FontList()
  local lsm = LibStub and LibStub("LibSharedMedia-3.0", true)
  if lsm then
    for name, path in pairs(lsm:HashTable("font")) do
      ns.fonts[name] = ns.fonts[name] or path
    end
  end
  local names = {}
  for name in pairs(ns.fonts) do names[#names + 1] = name end
  table.sort(names)
  return names
end

---------------------------------------------------------------------------
-- Biomes
---------------------------------------------------------------------------

local byName -- [map id][localized area name] = { area ids }

local function AreasNamed(mapID, name)
  if not byName then byName = {} end
  if not byName[mapID] then
    local index = {}
    for id, area in pairs(ns.areas) do
      if area[1] == mapID then
        local areaName = C_Map.GetAreaInfo(id)
        if areaName then
          index[areaName] = index[areaName] or {}
          table.insert(index[areaName], id)
        end
      end
    end
    byName[mapID] = index
  end
  return name and name ~= "" and byName[mapID][name] or nil
end

local function IsInside(id, names)
  while id and ns.areas[id] do
    if names[C_Map.GetAreaInfo(id) or ""] then return true end
    id = ns.areas[id][2]
  end
  return false
end

-- The area the player is in: the sub-zone if it is known, else the zone.
local function CurrentArea()
  local mapID = select(8, GetInstanceInfo())
  if not mapID then return end
  local zone = GetRealZoneText()
  local sub = GetSubZoneText()
  local matches = AreasNamed(mapID, sub)
  if matches then
    -- Sub-zone names repeat, so prefer the one inside the current zone.
    for _, id in ipairs(matches) do
      if IsInside(id, { [zone] = true }) then return id end
    end
    return matches[1]
  end
  matches = AreasNamed(mapID, zone)
  if matches then
    table.sort(matches)
    return matches[1]
  end
end

-- A sub-zone counts as every zone around it too, so collect biomes up the chain.
local function CurrentBiomes()
  local id = CurrentArea()
  if not id then return L["Unknown area"] end
  local seen, list = {}, {}
  while id and ns.areas[id] do
    local area = ns.areas[id]
    for i = 3, #area do
      if not seen[area[i]] then
        seen[area[i]] = true
        list[#list + 1] = L[area[i]]
      end
    end
    id = area[2]
  end
  if #list == 0 then return L["None"] end
  table.sort(list)
  return table.concat(list, ", ")
end

---------------------------------------------------------------------------
-- Time of day and season
---------------------------------------------------------------------------

local function TimeOfDay()
  if not (C_DateAndTime and C_DateAndTime.IsDayTime) then return L["Unknown"] end
  return C_DateAndTime.IsDayTime() and L["Day"] or L["Night"]
end

ns.seasons = { "Auto", "Spring", "Summer", "Autumn", "Winter" }

-- The game has no call for the season, so "Auto" estimates it from the month of the server's date.
local monthSeason = {
  "Winter", "Winter", "Spring", "Spring", "Spring", "Summer",
  "Summer", "Summer", "Autumn", "Autumn", "Autumn", "Winter",
}

local function Season()
  if ns.db.season ~= "Auto" then return L[ns.db.season] end
  return L[monthSeason[C_DateAndTime.GetCurrentCalendarTime().month]]
end

---------------------------------------------------------------------------
-- Target
---------------------------------------------------------------------------

local function IsSecret(value)
  return issecretvalue ~= nil and issecretvalue(value)
end

local function TargetInfo()
  if not UnitExists("target") then
    return L["No target"], "-", "-"
  end
  if C_Secrets and C_Secrets.ShouldUnitIdentityBeSecret and C_Secrets.ShouldUnitIdentityBeSecret("target") then
    return L["Hidden by the game"], L["Hidden"], L["Hidden"]
  end
  local name = UnitName("target")
  local creatureType = UnitCreatureType("target")
  local family = UnitCreatureFamily("target")
  if IsSecret(name) or IsSecret(creatureType) or IsSecret(family) then
    return L["Hidden by the game"], L["Hidden"], L["Hidden"]
  end
  return name or L["Unknown"], creatureType or L["None"], family or L["None"]
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------

local PADDING = 10
-- The space the column of close, cog and lock buttons takes from the top right corner, and the least height
-- that holds the column with the resize corner under it.
local BUTTONS_WIDTH, BUTTONS_HEIGHT, MIN_HEIGHT = 30, 68, 88
local MIN_WIDTH, MAX_WIDTH, MAX_HEIGHT = 180, 800, 600

local window = CreateFrame("Frame", "ComfyTypesWindow", UIParent, "BackdropTemplate")
window:SetSize(260, 120)
window:SetPoint("CENTER", 300, 0)
window:SetBackdrop({
  bgFile = "Interface\\Buttons\\WHITE8X8",
  edgeFile = "Interface\\Buttons\\WHITE8X8",
  edgeSize = 1,
})
window:SetClampedToScreen(true)
window:SetMovable(true)
window:EnableMouse(true)
window:RegisterForDrag("LeftButton")
window:SetScript("OnDragStart", function(self)
  if ns.db.locked then return end
  self.dragging = true
  self:StartMoving()
end)
-- The window is always held by its top left corner, so it grows downward and to the right. The game picks
-- its own anchor for a dragged frame, so it is set again after a move and saved that way.
local function AnchorTopLeft()
  local left, top = window:GetLeft(), window:GetTop()
  if not left or not top then return end
  local x, y = left, top - UIParent:GetHeight()
  window:ClearAllPoints()
  window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, y)
  ns.db.position = { "TOPLEFT", "TOPLEFT", x, y }
end
window:SetScript("OnDragStop", function(self)
  self:StopMovingOrSizing()
  self.dragging = false
  AnchorTopLeft()
end)

-- Every button uses a white texture from Media, tinted to match the border.
local MEDIA = "Interface\\AddOns\\comfytypes\\Media\\"
local ICON_SIZE, ICON_GAP = 16, 6
local buttons = {}

local function IconButton(name, size)
  local button = CreateFrame("Button", nil, window)
  button:SetSize(size, size)
  button.icon = button:CreateTexture(nil, "ARTWORK")
  button.icon:SetAllPoints()
  button.icon:SetTexture(MEDIA .. name)
  button.icon:SetAlpha(0.75)
  button:HookScript("OnEnter", function(self) self.icon:SetAlpha(1) end)
  button:HookScript("OnLeave", function(self) self.icon:SetAlpha(0.75) end)
  buttons[#buttons + 1] = button
  return button
end

-- text is a function, so a tooltip can follow the button's state.
local function ShowTooltip(owner, text)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(text())
  GameTooltip:Show()
end

local function AddTooltip(button, text)
  button:HookScript("OnEnter", function(self) ShowTooltip(self, text) end)
  button:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- The border color, unless it would vanish into the background (black on black by default).
local function IconColor()
  local function Brightness(c) return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b end
  local border, background = ns.db.borderColor, ns.db.bgColor
  if math.abs(Brightness(border) - Brightness(background)) < 0.25 then
    local shade = Brightness(background) < 0.5 and 0.7 or 0.2
    return shade, shade, shade
  end
  return border.r, border.g, border.b
end

-- Dragging the bottom right corner resizes the window; text keeps its size, with the top left corner held still.
local grip = IconButton("grip", 12)
grip:SetPoint("BOTTOMRIGHT", -3, 3)

local function Cursor()
  local x, y = GetCursorPosition()
  local scale = UIParent:GetEffectiveScale()
  return x / scale, y / scale
end

local function StopSizing()
  if not grip:GetScript("OnUpdate") then return end
  grip:SetScript("OnUpdate", nil)
  AnchorTopLeft()
end

grip:SetScript("OnMouseDown", function(_, button)
  if button ~= "LeftButton" then return end
  local startX, startY = Cursor()
  local startWidth, startHeight = window:GetWidth(), window:GetHeight()
  local left, top = window:GetLeft(), window:GetTop()
  window:ClearAllPoints()
  window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
  local lastX, lastY = startX, startY
  grip:SetScript("OnUpdate", function()
    local x, y = Cursor()
    if x == lastX and y == lastY then return end
    lastX, lastY = x, y
    ns.db.width = math.min(MAX_WIDTH, math.max(MIN_WIDTH, startWidth + x - startX))
    ns.db.height = math.min(MAX_HEIGHT, math.max(0, startHeight + startY - y))
    ns.Refresh()
  end)
end)
grip:SetScript("OnMouseUp", StopSizing)
grip:HookScript("OnHide", StopSizing)

window:Hide()

local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("TOPLEFT", PADDING, -PADDING)

local close = IconButton("close", ICON_SIZE)
close:SetPoint("TOPRIGHT", -8, -8)
close:HookScript("OnClick", function() ns.SetShown(false) end)
AddTooltip(close, function() return L["Close window"] end)

local cog = IconButton("cog", ICON_SIZE)
cog:SetPoint("TOP", close, "BOTTOM", 0, -ICON_GAP)
cog:SetScript("OnClick", function() ns.OpenOptions() end)
AddTooltip(cog, function() return L["Open options"] end)

local lock = IconButton("unlock", ICON_SIZE)
lock:SetPoint("TOP", cog, "BOTTOM", 0, -ICON_GAP)

-- Shows the current state on the icon and hides the resize corner while locked.
local function UpdateLock()
  lock.icon:SetTexture(MEDIA .. (ns.db.locked and "lock" or "unlock"))
  grip:SetShown(not ns.db.locked)
end

local function LockText()
  return ns.db.locked and L["Unlock window"] or L["Lock window"]
end

lock:SetScript("OnClick", function()
  ns.db.locked = not ns.db.locked
  UpdateLock()
  ShowTooltip(lock, LockText)
end)
AddTooltip(lock, LockText)

local rows = {}
for i = 1, 6 do
  local label = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  label:SetJustifyH("LEFT")
  local value = window:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  value:SetJustifyH("LEFT")
  value:SetWordWrap(true)
  rows[i] = { label = label, value = value }
end

-- Stacks the rows that have an entry and hides the rest.
local function Show(entries)
  local db = ns.db
  -- Nudge the smaller text down so a label and its value sit on about the same line.
  local labelDrop = math.max(0, db.valueSize - db.labelSize) * 0.8
  local valueDrop = math.max(0, db.labelSize - db.valueSize) * 0.8
  local width = db.width
  window:SetWidth(width)
  title:SetShown(db.showTitle)
  local y = db.showTitle and PADDING + title:GetStringHeight() + 8 or PADDING
  -- Values share one column, just past the widest label showing.
  local labelWidth = 0
  for i, entry in ipairs(entries) do
    rows[i].label:SetText(entry[1] .. ":")
    labelWidth = math.max(labelWidth, rows[i].label:GetStringWidth())
  end
  local x = PADDING + labelWidth + 8
  for i, row in ipairs(rows) do
    local entry = entries[i]
    row.label:SetShown(entry ~= nil)
    row.value:SetShown(entry ~= nil)
    if entry then
      row.label:ClearAllPoints()
      row.label:SetPoint("TOPLEFT", PADDING, -(y + labelDrop))
      row.value:ClearAllPoints()
      row.value:SetPoint("TOPLEFT", x, -(y + valueDrop))
      -- Rows beside the buttons wrap short of them.
      local right = y < BUTTONS_HEIGHT and BUTTONS_WIDTH or PADDING
      row.value:SetWidth(math.max(20, width - x - right))
      row.value:SetText(entry[2])
      y = y + math.max(row.label:GetStringHeight() + labelDrop, row.value:GetStringHeight() + valueDrop) + 4
    end
  end
  -- The chosen height, but never so short that the text spills out.
  window:SetHeight(math.max(y + PADDING, db.height or 0, MIN_HEIGHT))
  -- Done once the height is right, so a window saved or reset to another anchor stays where it was.
  if not window.dragging and window:GetPoint() ~= "TOPLEFT" then AnchorTopLeft() end
end

function ns.Refresh()
  if not ns.db or not window:IsShown() then return end
  local name, creatureType, family = TargetInfo()
  local entries = { { L["Biome"], CurrentBiomes() } }
  if ns.db.showTime then entries[#entries + 1] = { L["Time"], TimeOfDay() } end
  if ns.db.showSeason then entries[#entries + 1] = { L["Season"], Season() } end
  entries[#entries + 1] = { L["Target"], name }
  entries[#entries + 1] = { L["Type"], creatureType }
  entries[#entries + 1] = { L["Family"], family }
  Show(entries)
end

local function Style(text, fontName, size, color)
  text:SetFont(ns.fonts[fontName] or ns.fonts[ns.defaults.labelFont], size, "")
  text:SetTextColor(color.r, color.g, color.b)
end

function ns.ApplyStyle()
  local db = ns.db
  ns.FontList()
  -- The title follows the label style, one size up.
  Style(title, db.labelFont, db.labelSize + 1, db.labelColor)
  title:SetText("Comfy Types")
  for _, row in ipairs(rows) do
    Style(row.label, db.labelFont, db.labelSize, db.labelColor)
    Style(row.value, db.valueFont, db.valueSize, db.valueColor)
  end
  window:SetBackdropColor(db.bgColor.r, db.bgColor.g, db.bgColor.b, db.bgAlpha)
  window:SetBackdropBorderColor(db.borderColor.r, db.borderColor.g, db.borderColor.b, 1)
  for _, button in ipairs(buttons) do
    button.icon:SetVertexColor(IconColor())
  end
  UpdateLock()
  ns.Refresh()
end

-- Every setting, plus the window's size and position. Whether the window is open is left alone.
function ns.ResetDefaults()
  for key, value in pairs(ns.defaults) do
    if key ~= "shown" then
      ns.db[key] = type(value) == "table" and CopyTable(value) or value
    end
  end
  ns.db.height, ns.db.position = nil, nil
  window:ClearAllPoints()
  window:SetPoint("CENTER", 300, 0)
  ns.ApplyStyle()
end

function ns.SetShown(shown)
  ns.db.shown = shown
  window:SetShown(shown)
  ns.Refresh()
end

---------------------------------------------------------------------------
-- Events and slash command
---------------------------------------------------------------------------

window:SetScript("OnShow", function() ns.Refresh() end)

local events = CreateFrame("Frame")
for _, event in ipairs({
  "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED",
  "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
}) do
  events:RegisterEvent(event)
end

events:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" then
    if arg1 ~= addonName then return end
    ComfyTypesDB = ComfyTypesDB or {}
    ns.db = ComfyTypesDB
    -- 1.1 and earlier had one font setting and a purple default border.
    ns.db.labelFont = ns.db.labelFont or ns.db.font
    ns.db.valueFont = ns.db.valueFont or ns.db.font
    ns.db.labelSize = ns.db.labelSize or ns.db.fontSize
    ns.db.valueSize = ns.db.valueSize or ns.db.fontSize
    ns.db.font, ns.db.fontSize = nil, nil
    local border = ns.db.borderColor
    if border and border.r == 0.55 and border.g == 0.45 and border.b == 0.85 then
      ns.db.borderColor = nil
    end
    for key, value in pairs(ns.defaults) do
      if ns.db[key] == nil then
        ns.db[key] = type(value) == "table" and CopyTable(value) or value
      end
    end
    -- 1.3 scaled the window; convert its saved position back to unscaled units.
    if ns.db.scale and ns.db.position then
      ns.db.position[3] = ns.db.position[3] * ns.db.scale
      ns.db.position[4] = ns.db.position[4] * ns.db.scale
    end
    ns.db.scale = nil
    if ns.db.position then
      local point, relativePoint, x, y = unpack(ns.db.position)
      window:ClearAllPoints()
      window:SetPoint(point, UIParent, relativePoint, x, y)
    end
    ns.RegisterOptions()
  elseif event == "PLAYER_ENTERING_WORLD" then
    -- Fonts from other addons are registered by now.
    ns.ApplyStyle()
    window:SetShown(ns.db.shown)
    -- Day and night change without an event.
    ns.ticker = ns.ticker or C_Timer.NewTicker(10, ns.Refresh)
  else
    ns.Refresh()
  end
end)

SLASH_COMFYTYPES1 = "/comfy"
SlashCmdList.COMFYTYPES = function(message)
  local command = strtrim(message or ""):lower()
  if command == "" then
    ns.SetShown(not window:IsShown())
  elseif command == "options" then
    ns.OpenOptions()
  elseif command == "reset" then
    StaticPopup_Show("COMFYTYPES_RESET")
  else
    print(L["Comfy Types commands: /comfy (show or hide), /comfy options, /comfy reset"])
  end
end
