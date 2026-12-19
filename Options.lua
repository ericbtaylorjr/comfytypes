local _, ns = ...
local L = ns.L

local category

-- Each control adds a function that redraws it from the saved settings.
local refreshers = {}

local function Label(panel, text, y)
  local label = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  label:SetPoint("TOPLEFT", 16, y)
  label:SetText(L[text])
  return label
end

local function FontDropdown(panel, text, y, key)
  Label(panel, text, y)
  local dropdown = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
  dropdown:SetPoint("TOPLEFT", 240, y + 6)
  dropdown:SetWidth(220)
  dropdown:SetupMenu(function(_, root)
    root:SetScrollMode(400)
    for _, name in ipairs(ns.FontList()) do
      root:CreateRadio(L[name],
        function() return ns.db[key] == name end,
        function()
          ns.db[key] = name
          ns.ApplyStyle()
        end)
    end
  end)
  refreshers[#refreshers + 1] = function() dropdown:GenerateMenu() end
end

local function Slider(panel, text, y, min, max, step, format, get, set)
  Label(panel, text, y)
  local slider = CreateFrame("Slider", nil, panel, "UISliderTemplate")
  slider:SetPoint("TOPLEFT", 240, y + 2)
  slider:SetSize(220, 17)
  slider:SetMinMaxValues(min, max)
  slider:SetValueStep(step)
  slider:SetObeyStepOnDrag(true)
  local value = slider:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  value:SetPoint("LEFT", slider, "RIGHT", 10, 0)
  slider:SetValue(get())
  value:SetText(format(get()))
  slider:SetScript("OnValueChanged", function(_, new)
    set(new)
    value:SetText(format(new))
    ns.ApplyStyle()
  end)
  refreshers[#refreshers + 1] = function()
    slider:SetValue(get())
    value:SetText(format(get()))
  end
end

local function ColorSwatch(panel, text, y, key)
  Label(panel, text, y)
  local button = CreateFrame("Button", nil, panel, "BackdropTemplate")
  button:SetPoint("TOPLEFT", 240, y + 4)
  button:SetSize(40, 20)
  button:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1,
  })
  button:SetBackdropBorderColor(1, 1, 1, 1)

  local function Set(r, g, b)
    ns.db[key] = { r = r, g = g, b = b }
    button:SetBackdropColor(r, g, b, 1)
    ns.ApplyStyle()
  end
  local function Redraw()
    local color = ns.db[key]
    button:SetBackdropColor(color.r, color.g, color.b, 1)
  end
  Redraw()
  refreshers[#refreshers + 1] = Redraw

  button:SetScript("OnClick", function()
    local old = ns.db[key]
    ColorPickerFrame:SetupColorPickerAndShow({
      r = old.r, g = old.g, b = old.b,
      hasOpacity = false,
      swatchFunc = function() Set(ColorPickerFrame:GetColorRGB()) end,
      cancelFunc = function() Set(old.r, old.g, old.b) end,
    })
  end)
end

local function Checkbox(panel, text, y, key)
  Label(panel, text, y)
  local box = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
  box:SetPoint("TOPLEFT", 236, y + 8)
  box:SetSize(28, 28)
  box:SetChecked(ns.db[key])
  box:SetScript("OnClick", function(self)
    ns.db[key] = self:GetChecked() and true or false
    ns.ApplyStyle()
  end)
  refreshers[#refreshers + 1] = function() box:SetChecked(ns.db[key]) end
end

local function SeasonDropdown(panel, y)
  Label(panel, "Season", y)
  local dropdown = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
  dropdown:SetPoint("TOPLEFT", 240, y + 6)
  dropdown:SetWidth(220)
  dropdown:SetupMenu(function(_, root)
    for _, name in ipairs(ns.seasons) do
      root:CreateRadio(name == "Auto" and L["Auto (by server date)"] or L[name],
        function() return ns.db.season == name end,
        function()
          ns.db.season = name
          ns.ApplyStyle()
        end)
    end
  end)
  refreshers[#refreshers + 1] = function() dropdown:GenerateMenu() end
end

StaticPopupDialogs["COMFYTYPES_RESET"] = {
  text = L["Reset all Comfy Types settings to their defaults, including the window's size and position?"],
  button1 = YES,
  button2 = NO,
  OnAccept = function()
    ns.ResetDefaults()
    for _, refresh in ipairs(refreshers) do refresh() end
  end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
  preferredIndex = 3,
}

function ns.RegisterOptions()
  local panel = CreateFrame("Frame")

  local heading = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  heading:SetPoint("TOPLEFT", 16, -16)
  heading:SetText("Comfy Types")

  local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset:SetPoint("TOPRIGHT", -16, -12)
  reset:SetText(L["Reset to defaults"])
  reset:SetSize(math.max(140, reset:GetFontString():GetStringWidth() + 24), 24)
  reset:SetScript("OnClick", function() StaticPopup_Show("COMFYTYPES_RESET") end)

  -- Built on first show, so fonts from other addons are in the list.
  local built = false
  panel:SetScript("OnShow", function()
    if built then return end
    built = true
    local function Size(text, y, key)
      Slider(panel, text, y, 8, 24, 1,
        function(v) return tostring(math.floor(v + 0.5)) end,
        function() return ns.db[key] end,
        function(v) ns.db[key] = math.floor(v + 0.5) end)
    end
    FontDropdown(panel, "Label font", -56, "labelFont")
    Size("Label font size", -92, "labelSize")
    ColorSwatch(panel, "Label color", -128, "labelColor")
    FontDropdown(panel, "Value font", -164, "valueFont")
    Size("Value font size", -200, "valueSize")
    ColorSwatch(panel, "Value color", -236, "valueColor")
    ColorSwatch(panel, "Background color", -272, "bgColor")
    Slider(panel, "Background opacity", -308, 0, 1, 0.05,
      function(v) return math.floor(v * 100 + 0.5) .. "%" end,
      function() return ns.db.bgAlpha end,
      function(v) ns.db.bgAlpha = v end)
    ColorSwatch(panel, "Border color", -344, "borderColor")
    Checkbox(panel, "Show heading", -380, "showTitle")
    Checkbox(panel, "Show time of day", -416, "showTime")
    Checkbox(panel, "Show season", -452, "showSeason")
    SeasonDropdown(panel, -488)
  end)
  panel:Hide()

  category = Settings.RegisterCanvasLayoutCategory(panel, "Comfy Types")
  Settings.RegisterAddOnCategory(category)
end

function ns.OpenOptions()
  if InCombatLockdown() then
    print(L["Comfy Types: options can't be opened from here during combat."])
    return
  end
  Settings.OpenToCategory(category:GetID())
end
