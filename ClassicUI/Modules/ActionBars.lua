local L = LibStub("AceLocale-3.0"):GetLocale("ClassicUI")
local M = ClassicUI:NewModule("ActionBars")

-- Layout changes move protected action-bar frames. Doing that during combat is
-- blocked (and partial updates leave KActionBars/QbUI layouts half-applied), so
-- defer every layout pass until PLAYER_REGEN_ENABLED fires.
local function CombatDeferred()
	if InCombatLockdown() then
		M.pending = true
		return true
	end
	return false
end
M.displayName = L["Bottom panel"]

local _G = _G
local ipairs, pairs = ipairs, pairs
local InCombatLockdown = InCombatLockdown

local BUTTONS = "Interface\\Buttons\\"
local MAINMENU = "Interface\\MainMenuBar\\"
local DWARF = MAINMENU .. "UI-MainMenuBar-Dwarf"
local QUICKSLOT = BUTTONS .. "UI-Quickslot"
local QUICKSLOT2 = BUTTONS .. "UI-Quickslot2"
local DEPRESS = BUTTONS .. "UI-Quickslot-Depress"
local HILIGHT = BUTTONS .. "ButtonHilight-Square"
local CHECKED = BUTTONS .. "CheckButtonHilight"
local SHAPESHIFT = "Interface\\ShapeshiftBar\\ShapeshiftBar"

local BAR_COORDS = { { 0.83203125, 1 }, { 0.58203125, 0.75 }, { 0.33203125, 0.5 }, { 0.08203125, 0.25 } }
local XP_COORDS = { { 0.79296875, 0.83203125 }, { 0.54296875, 0.58203125 }, { 0.29296875, 0.33203125 }, { 0.04296875, 0.08203125 } }
local REP_COORDS = { { 0, 0.171875 }, { 0.171875, 0.34375 }, { 0.34375, 0.515625 }, { 0.515625, 0.6875 } }
local MAXLEVEL_COORDS = { { 0, 0.21875 }, { 0.25, 0.46875 }, { 0.5, 0.71875 }, { 0.75, 0.96875 } }

local MICRO_BUTTONS = {
	{ "CharacterMicroButton" },
	{ "SpellbookMicroButton", "Spellbook" },
	{ "TalentMicroButton", "Talents" },
	{ "AchievementMicroButton", "Achievement" },
	{ "QuestLogMicroButton", "Quest" },
	{ "SocialsMicroButton", "Socials" },
	{ "GuildMicroButton", "GUILD" },
	{ "LFDMicroButton", "LFG" },
	{ "CollectionsMicroButton", "Mounts" },
	{ "EJMicroButton", "EJ" },
	{ "StoreMicroButton", "BStore" },
	{ "MainMenuMicroButton", "MainMenu" },
}

local VEHICLE_MICRO_BUTTONS = {
	"CharacterMicroButton", "SpellbookMicroButton", "AchievementMicroButton", "QuestLogMicroButton", "SocialsMicroButton",
	"GuildMicroButton", "LFDMicroButton", "CollectionsMicroButton", "EJMicroButton", "MainMenuMicroButton",
}

local BAR_BUTTONS = {
	ActionButton = 12,
	MultiBarBottomLeftButton = 12,
	MultiBarBottomRightButton = 12,
	MultiBarRightButton = 12,
	MultiBarLeftButton = 12,
	StanceButton = 10,
	PossessButton = 2,
	PetActionButton = 10,
	VehicleMenuBarActionButton = 6,
}

local StanceBar = StanceBar or _G.StanceBar
local PossessActionBar = PossessActionBar or _G.PossessActionBar
local VehicleMenuBar = VehicleMenuBar or _G.VehicleMenuBar
local possessBackgrounds = {}

local VEHICLE = "Interface\\Vehicles\\UI-Vehicles-"
local ENDCAP = VEHICLE .. "Endcap"
local ORGANIC = VEHICLE .. "Elements-Organic"
local BOTTLE = VEHICLE .. "Endcap-Organic-bottle"
local FUELTANK = VEHICLE .. "FuelTank"
local BORDER = "Interface\\Vehicles\\UI-Vehicle-Frame-Border"
local BORDER_ORGANIC = BORDER .. "-Organic"
local TOOLTIP_BG = "Interface\\Tooltips\\UI-Tooltip-Background"

-- width and art[12] are indexed by pitch state: 1 = no pitch, 2 = pitch
local VEHICLE_SKINS = {
	Mechanical = {
		width = { 888, 970 },
		micro = -341,
		actions = { -735, 15, 1 },
		pitchUp = { 38, 36, "BOTTOMLEFT", 146, 41 },
		pitchDown = { 38, 36, "BOTTOMLEFT", 146, 3 },
		leave = { 50, 47, "BOTTOMRIGHT", -148, 18 },
		slider = { 31, 80, 192, 3, ENDCAP, marker = { 1, 0, 0 } },
		health = { 33, 72, "BOTTOMLEFT", 96, 10 },
		power = { 33, 72, "BOTTOMRIGHT", -98, 10 },
		healthBG = { 38, 92, -2, FUELTANK, 0.5390625, 0.953125, 0, 1 },
		powerBG = { 38, 92, -2, FUELTANK, 0.5390625, 0.953125, 0, 1 },
		overlay = { 44, 92, -5, FUELTANK, 0.015625, 0.4921875, 0, 1 },
		art = {
			{ "BACKGROUND", 141, 74, "BOTTOMLEFT", 0, 0, ENDCAP, 0, 0.55078125, 0, 0.2890625 },
			{ "BACKGROUND", 141, 74, "BOTTOMRIGHT", 0, 0, ENDCAP, 0.55078125, 0, 0, 0.2890625 },
			{ "ARTWORK", 24, 96, "BOTTOMLEFT", 128, 0, ENDCAP, 0.50390625, 0.59765625, 0.30859375, 0.68359375 },
			{ "BORDER", 44, 92, "BOTTOMLEFT", 145, -6, ENDCAP, 0.21484375, 0.38671875, 0.3203125, 0.6796875, 1 },
			{ "ARTWORK", 24, 96, "BOTTOMRIGHT", -128, 0, ENDCAP, 0.90625, 1, 0.30859375, 0.68359375 },
			{ "ARTWORK", 52, 96, "BOTTOMLEFT", 182, 0, ENDCAP, 0.59765625, 0.80078125, 0.30859375, 0.68359375, 1 },
			{ "BORDER", 533, 85, "BOTTOMRIGHT", -212, 0, ENDCAP, 0, 2.08203125, 0.68359375, 1, nil, true },
			{ "BORDER", 54, 92, "BOTTOMRIGHT", -145, -5, ENDCAP, 0, 0.2109375, 0.3203125, 0.6796875 },
			{ "ARTWORK", 26, 96, "BOTTOMRIGHT", -193, 0, ENDCAP, 0.59765625, 0.69921875, 0.30859375, 0.68359375 },
			{ "ARTWORK", 26, 96, "BOTTOMRIGHT", -335, 0, ENDCAP, 0.80078125, 0.90234375, 0.30859375, 0.68359375 },
			{ "ARTWORK", 30, 16, "BOTTOMLEFT", 152, 80, BORDER, 0.25, 0.71875, 0, 1, 1 },
			{ "ARTWORK", 375, 16, "BOTTOMRIGHT", -361, 80, BORDER, 0, 5.859375, 0, 1, nil, true },
			{ "ARTWORK", 375, 16, "BOTTOMRIGHT", -361, -3, BORDER, 0, 5.859375, 0, 1, nil, true },
			{ "ARTWORK", 41, 16, "BOTTOMRIGHT", -152, 80, BORDER, 0.1796875, 0.8203125, 0, 1 },
			{ "ARTWORK", 116, 16, "BOTTOMRIGHT", -219, 80, BORDER, 0, 1.8125, 0, 1, nil, true },
			{ "ARTWORK", 24, 50, "BOTTOMLEFT", 128, 0, ENDCAP, 0.70703125, 0.80078125, 0.48828125, 0.68359375, 2 },
		},
	},
	Natural = {
		width = { 869, 942 },
		micro = -365,
		actions = { -820, 26, 0.85 },
		pitchUp = { 34, 35, "BOTTOMLEFT", 166, 41 },
		pitchDown = { 34, 35, "BOTTOMLEFT", 166, 3 },
		leave = { 50, 47, "BOTTOMRIGHT", -177, 15 },
		slider = { 31, 82, 204, 0, ORGANIC, overlay = { 1, 0, 0 } },
		health = { 38, 74, "BOTTOMLEFT", 119, 3 },
		power = { 38, 74, "BOTTOMRIGHT", -119, 3 },
		healthBG = { 40, 83, -2, TOOLTIP_BG, 0, 1, 0, 1, tooltip = true },
		powerBG = { 40, 83, -2, TOOLTIP_BG, 0.5390625, 0.953125, 0, 1, tooltip = true },
		overlay = { 46, 105, -5, BOTTLE, 0.46484375, 0.66015625, 0.0390625, 0.9375 },
		art = {
			{ "OVERLAY", 114, 128, "BOTTOMLEFT", 5, -15, BOTTLE, 0, 0.4453125, 0, 1 },
			{ "OVERLAY", 114, 128, "BOTTOMRIGHT", -6, -15, BOTTLE, 0.4453125, 0, 0, 1 },
			{ "ARTWORK", 92, 26, "BOTTOMRIGHT", -159, 73, ORGANIC, 0.640625, 1, 0.0546875, 0.15625 },
			{ "BORDER", 76, 91, "BOTTOMRIGHT", -161, -10, ORGANIC, 0.00390625, 0.30078125, 0.3203125, 0.67578125 },
			{ "BACKGROUND", 470, 85, "BOTTOMRIGHT", -237, 0, ORGANIC, 0, 1.8359375, 0.68359375, 1, nil, true },
			{ "BORDER", 473, 16, "BOTTOMRIGHT", -237, 79, BORDER_ORGANIC, 0, 8.3125, 0, 1, nil, true },
			{ "BORDER", 17, 84, "BOTTOMRIGHT", -363, 0, ORGANIC, 0.93359375, 1, 0.3515625, 0.6796875 },
			{ "ARTWORK", 110, 25, "BOTTOMLEFT", 159, 76, ORGANIC, 0, 0.4296875, 0.0390625, 0.13671875 },
			{ "BORDER", 18, 84, "BOTTOMLEFT", 221, 0, ORGANIC, 0.859375, 0.9296875, 0.3515625, 0.6796875, 1 },
			{ "BORDER", 18, 84, "BOTTOMLEFT", 200, 0, ORGANIC, 0.859375, 0.9296875, 0.3515625, 0.6796875, 1 },
			{ "BORDER", 48, 87, "BOTTOMLEFT", 160, -3, ORGANIC, 0.515625, 0.703125, 0.32421875, 0.6640625, 1 },
			{ "BORDER", 328, 16, "BOTTOMRIGHT", -377, 0, BORDER_ORGANIC, 0, 8.3125, 0, 1, nil, true },
			{ "ARTWORK", 77, 20, "BOTTOMRIGHT", -377, -3, ORGANIC, 0.640625, 1, 0.0546875, 0.15625 },
			{ "ARTWORK", 77, 20, "BOTTOMRIGHT", -629, -3, ORGANIC, 1, 0.640625, 0.0546875, 0.15625 },
			{ "ARTWORK", 31, 21, "BOTTOMRIGHT", -370, 75, ORGANIC, 0.640625, 0.78125, 0.06640625, 0.15625 },
			{ "OVERLAY", 9, 103, "BOTTOMRIGHT", -158, 0, BOTTLE, 0.71484375, 0.7578125, 0, 1 },
			{ "OVERLAY", 9, 103, "BOTTOMLEFT", 158, 0, BOTTLE, 0.7578125, 0.71484375, 0, 1 },
		},
	},
}

local VEHICLE_DF_ART = {
	"_BG", "EndCapL", "EndCapR", "_Border", "Divider1", "Divider2", "Divider3", "ExitBG", "MicroBGL", "MicroBGR", "_MicroBGMid",
	"ButtonBGL", "ButtonBGR", "_ButtonBGMid", "PitchOverlay", "PitchButtonBG", "PitchBG", "PitchMarker",
}

local hider = CreateFrame("Frame")
hider:Hide()

local skinned = {}
local grayHotKey = {}
local normalSize = {}
local microTexture = {}
local vehicleButton = {}
local hiddenMicro = {}
local vehicleArt

local function Base(frame, method, ...)
	return getmetatable(frame).__index[method](frame, ...)
end

local function Place(frame, point, relativeTo, relativePoint, x, y)
	frame:ClearAllPoints()
	frame:SetPoint(point, relativeTo, relativePoint, x, y)
end

local function PlaceBase(frame, point, relativeTo, relativePoint, x, y)
	Base(frame, "ClearAllPoints")
	Base(frame, "SetPoint", point, relativeTo, relativePoint, x, y)
end

local function IsDefault(frame)
	return not frame.IsInDefaultPosition or frame:IsInDefaultPosition()
end

local function SetTex(tex, file, left, right, top, bottom)
	tex:SetTexture(file)
	tex:SetTexCoord(left or 0, right or 1, top or 0, bottom or 1)
end

local function NewTexture(parent, name, layer, file, width, height, left, right, top, bottom)
	local tex = parent:CreateTexture(name, layer)
	SetTex(tex, file, left, right, top, bottom)
	tex:SetSize(width, height)
	return tex
end

local function FillButton(tex, owner, file, blend)
	if not tex then
		return
	end
	SetTex(tex, file)
	tex:ClearAllPoints()
	tex:SetAllPoints(owner)
	tex:SetAlpha(1)
	if blend then
		tex:SetBlendMode(blend)
	end
end

local function GrayHotKey(hotkey, r, g, b)
	if r > 0.79 and r < 0.81 and g > 0.79 and g < 0.81 and b > 0.79 and b < 0.81 then
		hotkey:SetVertexColor(0.6, 0.6, 0.6)
	end
end

local function PlaceHotKey(button)
	local hotkey = button.HotKey or _G[button:GetName() .. "HotKey"]
	if not skinned[button] or not hotkey then
		return
	end
	if vehicleButton[button] then
		Place(hotkey, "TOPLEFT", button, "TOPLEFT", -20, -4)
	else
		Place(hotkey, "TOPLEFT", button, "TOPLEFT", hotkey:GetText() == RANGE_INDICATOR and 1 or -2, -2)
	end
end

local function UpdateNormalTexture(button)
	if not skinned[button] then
		return
	end
	local normal = _G[button:GetName() .. "NormalTexture"]
	if not normal then
		return
	end
	local empty = button.action and not HasAction(button.action)
	SetTex(normal, empty and QUICKSLOT or QUICKSLOT2)
end

local function SkinActionButton(button)
	local name = button:GetName()
	local size = normalSize[button] or 66

	if button.SlotArt then
		button.SlotArt:Hide()
		button.SlotBackground:Hide()
	end

	local icon = button.icon or _G[name .. "Icon"]
	if icon then
		icon:ClearAllPoints()
		icon:SetAllPoints(button)
		icon:SetTexCoord(0, 1, 0, 1)
	end

	local normal = _G[name .. "NormalTexture"]
	if normal then
		normal:SetDrawLayer("ARTWORK")
		normal:ClearAllPoints()
		normal:SetPoint("CENTER", button, "CENTER", 0, -1)
		normal:SetSize(size, size)
		normal:SetVertexColor(1, 1, 1, name:find("^MultiBar") and 0.5 or 1)
	end
	skinned[button] = true
	UpdateNormalTexture(button)

	local pushed = button:GetPushedTexture()
	FillButton(pushed, button, DEPRESS)
	if pushed then
		pushed:SetDrawLayer("ARTWORK")
	end
	FillButton(button:GetHighlightTexture(), button, HILIGHT, "ADD")
	FillButton(button:GetCheckedTexture(), button, CHECKED, "ADD")
	FillButton(button.Flash or _G[name .. "Flash"], button, BUTTONS .. "UI-QuickslotRed")
	FillButton(button.NewActionTexture, button, HILIGHT, "ADD")

	local hotkey = button.HotKey or _G[name .. "HotKey"]
	if hotkey then
		hotkey:SetSize(36, 10)
		hotkey:SetFont("Fonts\\ARIALN.TTF", 12, "OUTLINE, THICKOUTLINE, MONOCHROME")
		if not grayHotKey[hotkey] then
			grayHotKey[hotkey] = true
			hooksecurefunc(hotkey, "SetVertexColor", GrayHotKey)
		end
		GrayHotKey(hotkey, hotkey:GetTextColor())
		PlaceHotKey(button)
	end

	local count = button.Count or _G[name .. "Count"]
	if count then
		Place(count, "BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)
	end

	local border = button.Border or _G[name .. "Border"]
	if border then
		SetTex(border, BUTTONS .. "UI-ActionButton-Border")
		border:SetBlendMode("ADD")
		Place(border, "CENTER", button, "CENTER", 0, 0)
		border:SetSize(62, 62)
	end

	local spell = button.SpellHighlightTexture
	if spell then
		SetTex(spell, "Interface\\ContainerFrame\\Bags", 0.408203, 0.494141, 0.179688, 0.351563)
		Place(spell, "CENTER", button, "CENTER", 0, 0)
		spell:SetSize(44, 44)
	end

	if button.FlyoutBorderShadow then
		Place(button.FlyoutBorderShadow, "CENTER", button, "CENTER", 0, 0)
		button.FlyoutBorderShadow:SetSize(48, 48)
	end

	local cooldown = button.cooldown or _G[name .. "Cooldown"]
	if cooldown then
		if vehicleButton[button] then
			cooldown:ClearAllPoints()
			cooldown:SetAllPoints(button)
		else
			Place(cooldown, "CENTER", button, "CENTER", 0, -1)
			cooldown:SetSize(36, 36)
		end
	end
end

local function SetButtonSize(prefix, size)
	for i = 1, BAR_BUTTONS[prefix] do
		local button = _G[prefix .. i]
		if button and normalSize[button] ~= size then
			normalSize[button] = size
			SkinActionButton(button)
		end
	end
end

local function Gap(prefix, i, size)
	if prefix == "StanceButton" then
		return i == 2 and 8 or 7
	elseif prefix == "PetActionButton" and i == 7 then
		return 7
	end
	return size == 36 and 6 or 8
end

local function ButtonX(prefix, index, x, size)
	for i = 2, index do
		x = x + size + Gap(prefix, i, size)
	end
	return x
end

local function LayoutButtons(prefix, anchor, horizontal, x, y, size)
	for i = 1, BAR_BUTTONS[prefix] do
		local button = _G[prefix .. i]
		if button then
			if button.container then
				button.container:SetScale(1)
			end
			button:SetSize(size, size)
			button:ClearAllPoints()
			if horizontal then
				button:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", ButtonX(prefix, i, x, size), y)
			else
				button:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", x, y - (i - 1) * 42)
			end
		end
	end
end

local function PlaceBar(bar, width, height, point, relativeTo, relativePoint, x, y)
	if not bar then
		return
	end
	Base(bar, "SetScale", 1)
	Base(bar, "SetSize", width, height)
	if IsDefault(bar) then
		PlaceBase(bar, point, relativeTo, relativePoint, x, y)
	end
end

local function ShownWatchBars()
	local xp, rep
	for _, container in ipairs(StatusTrackingBarManager.barContainers or {}) do
		if container.shownBar == MainMenuExpBar then
			xp = true
		elseif container.shownBar == ReputationWatchBar then
			rep = true
		end
	end
	return xp, rep
end

function M:CreateArt()
	for i = 1, 4 do
		local tex = NewTexture(MainMenuBar, "MainMenuBarTexture" .. (i - 1), "BACKGROUND", DWARF, 256, 43, 0, 1, BAR_COORDS[i][1], BAR_COORDS[i][2])
		tex:SetPoint("BOTTOM", MainMenuBar, "BOTTOM", (i - 1) * 256 - 384, 0)
	end

	local art = MainMenuBarArtFrame
	art.LeftEndCap:Hide()
	art.RightEndCap:Hide()
	local endcap = MAINMENU .. "UI-MainMenuBar-EndCap-Dwarf"
	NewTexture(art, "MainMenuBarLeftEndCap", "OVERLAY", endcap, 128, 128):SetPoint("BOTTOM", art, "BOTTOM", -544, 0)
	NewTexture(art, "MainMenuBarRightEndCap", "OVERLAY", endcap, 128, 128, 1, 0, 0, 1):SetPoint("BOTTOM", art, "BOTTOM", 544, 0)

	MainMenuBar.BackgroundArt:SetParent(hider)
	MainMenuBar.BorderArt:SetParent(hider)

	local maxBar = CreateFrame("Frame", "MainMenuBarMaxLevelBar", MainMenuBar)
	-- An attribute, not a field: the bar layout reads it and a field written here would taint it.
	maxBar:SetAttribute("ignoreInLayout", true)
	maxBar:SetSize(1024, 7)
	maxBar:SetPoint("TOP", MainMenuBar, "TOP", 0, -11)
	maxBar:Hide()
	for i = 1, 4 do
		local tex = NewTexture(maxBar, "MainMenuMaxLevelBar" .. (i - 1), "BACKGROUND", MAINMENU .. "UI-MainMenuBar-MaxLevel", 256, 7, 0, 1, MAXLEVEL_COORDS[i][1], MAXLEVEL_COORDS[i][2])
		tex:SetPoint("BOTTOM", maxBar, "TOP", (i - 1) * 256 - 384, 0)
	end

	local page = MainMenuBar.ActionBarPageNumber
	page.Text:SetFontObject(GameFontNormalSmall)
	Place(page.Text, "CENTER", art, "CENTER", 30, -5)
	for _, info in ipairs({ { page.UpButton, "Up", -22 }, { page.DownButton, "Down", -42 } }) do
		local button, dir = info[1], info[2]
		button:SetSize(32, 32)
		button:SetHitRectInsets(6, 6, 7, 7)
		Place(button, "CENTER", art, "TOPLEFT", 522, info[3])
		local prefix = MAINMENU .. "UI-MainMenu-Scroll" .. dir .. "Button-"
		FillButton(button.NormalTexture, button, prefix .. "Up")
		FillButton(button.PushedTexture, button, prefix .. "Down")
		FillButton(button.DisabledTexture, button, BUTTONS .. "UI-ScrollBar-Scroll" .. dir .. "Button-Disabled")
		FillButton(button.HighlightTexture, button, prefix .. "Highlight", "ADD")
	end
	MainMenuBarPageNumber = MainMenuBarPageNumber or page.Text
	ActionBarUpButton = ActionBarUpButton or page.UpButton
	ActionBarDownButton = ActionBarDownButton or page.DownButton

	if StanceBar then
		self.shapeshiftLeft = NewTexture(StanceBar, "ShapeshiftBarLeft", "BACKGROUND", SHAPESHIFT, 47, 38, 0, 0.734375, 0, 0.296875)
		self.shapeshiftLeft:SetPoint("BOTTOMLEFT", StanceBar, "BOTTOMLEFT", 0, 0)
		self.shapeshiftMiddle = NewTexture(StanceBar, "ShapeshiftBarMiddle", "BACKGROUND", "Interface\\ShapeshiftBar\\ShapeshiftBarMiddle", 37, 38)
		self.shapeshiftRight = NewTexture(StanceBar, "ShapeshiftBarRight", "BACKGROUND", SHAPESHIFT, 43, 38, 0.328125, 1, 0.3125, 0.6015625)
	else
		self.shapeshiftLeft = MainMenuBar:CreateTexture(nil, "BACKGROUND")
		self.shapeshiftMiddle = MainMenuBar:CreateTexture(nil, "BACKGROUND")
		self.shapeshiftRight = MainMenuBar:CreateTexture(nil, "BACKGROUND")
	end

	if PossessActionBar then
		possessBackgrounds[1] = NewTexture(PossessActionBar, "PossessBackground1", "BACKGROUND", SHAPESHIFT, 47, 38, 0, 0.734375, 0, 0.296875)
		possessBackgrounds[1]:SetPoint("BOTTOMLEFT", PossessActionBar, "BOTTOMLEFT", 0, 0)
		possessBackgrounds[2] = NewTexture(PossessActionBar, "PossessBackground2", "BORDER", SHAPESHIFT, 43, 38, 0.328125, 1, 0.3125, 0.6015625)
		possessBackgrounds[2]:SetPoint("LEFT", possessBackgrounds[1], "RIGHT", 0, 0)
	end

	if PetActionBarFrame then
		self.petLeft = NewTexture(PetActionBarFrame, "SlidingActionBarTexture0", "BACKGROUND", "Interface\\PetActionBar\\UI-PetBar", 256, 44, 0, 1, 0.015625, 0.359375)
		self.petLeft:SetPoint("TOPLEFT", PetActionBarFrame, "TOPLEFT", 0, 0)
		self.petRight = NewTexture(PetActionBarFrame, "SlidingActionBarTexture1", "BACKGROUND", "Interface\\PetActionBar\\UI-PetBar", 184, 44, 0, 0.71875, 0.375, 0.71875)
		self.petRight:SetPoint("LEFT", self.petLeft, "RIGHT", 0, 0)
	end
end

function M:UpdateArt()
	if CombatDeferred() then return end
	local art = MainMenuBarArtFrame
	art:Show()
	art:SetScale(1)
	art:SetFrameLevel(MainMenuBar:GetFrameLevel() + 6)
	MainMenuBar.ActionBarPageNumber:SetScale(1)
end

function M:HideDividers()
	if not MainMenuBar.HorizontalDividersPool then
		return
	end
	for _, pool in ipairs({ MainMenuBar.HorizontalDividersPool, MainMenuBar.VerticalDividersPool }) do
		for divider in pool:EnumerateActive() do
			divider:Hide()
		end
	end
end

function M:UpdateShapeshiftArt(forms, bottomLeft)
	local left, middle, right = self.shapeshiftLeft, self.shapeshiftMiddle, self.shapeshiftRight
	if not left then
		return
	end
	left:SetShown(not bottomLeft)
	right:SetShown(not bottomLeft)
	middle:Hide()
	right:ClearAllPoints()
	if forms <= 1 then
		right:SetPoint("LEFT", left, "LEFT", 12, 0)
	elseif forms == 2 then
		right:SetPoint("LEFT", left, "RIGHT", 0, 0)
	else
		middle:SetShown(not bottomLeft)
		Place(middle, "LEFT", left, "RIGHT", 0, 0)
		middle:SetWidth(37 * (forms - 2))
		middle:SetTexCoord(0, forms - 2, 0, 1)
		right:SetPoint("LEFT", middle, "RIGHT", 0, 0)
	end
	SetButtonSize("StanceButton", bottomLeft and 50 or 64)
end

function M:UpdateBars()
	local xp, rep = ShownWatchBars()
	local repOffset = (xp and rep) and 9 or 0
	local maxOffset = (not xp and not rep) and -5 or 0
	local bottomLeft = MultiBarBottomLeft:IsShown()
	local bottomRight = MultiBarBottomRight:IsShown()
	local forms = GetNumShapeshiftForms()
	local multiCast = HasMultiCastActionBar and HasMultiCastActionBar()
	local barsY = 57 + repOffset + maxOffset
	local top = 53 + (bottomLeft and 45 or 0) + repOffset + maxOffset

	self:UpdateShapeshiftArt(forms, bottomLeft)

	if InCombatLockdown() then
		self.pending = true
		return
	end
	self.pending = nil

	PlaceBar(MainMenuBar, 1024, 53, "BOTTOM", UIParent, "BOTTOM", 0, 0)
	LayoutButtons("ActionButton", MainMenuBar, true, 8, 4, 36)

	PlaceBar(MultiBarBottomLeft, 500, 38, "BOTTOMLEFT", UIParent, "BOTTOM", -504, barsY)
	PlaceBar(MultiBarBottomRight, 500, 38, "BOTTOMLEFT", UIParent, "BOTTOM", 6, barsY)
	PlaceBar(MultiBarRight, 38, 500, "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, 98 + repOffset)
	PlaceBar(MultiBarLeft, 38, 500, "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -43, 98 + repOffset)
	for _, bar in ipairs({ MultiBarBottomLeft, MultiBarBottomRight, MultiBarRight, MultiBarLeft }) do
		Base(bar, "SetFrameStrata", "HIGH")
	end
	LayoutButtons("MultiBarBottomLeftButton", MultiBarBottomLeft, true, 0, 0, 36)
	LayoutButtons("MultiBarBottomRightButton", MultiBarBottomRight, true, 0, 0, 36)
	LayoutButtons("MultiBarRightButton", MultiBarRight, false, 0, 0, 36)
	LayoutButtons("MultiBarLeftButton", MultiBarLeft, false, 0, 0, 36)

	PlaceBar(StanceBar, 29, 32, "BOTTOMLEFT", UIParent, "BOTTOM", -482, top)
	LayoutButtons("StanceButton", StanceBar, true, forms == 1 and 12 or 10, 3, 30)
	PlaceBar(PossessActionBar, 29, 32, "BOTTOMLEFT", UIParent, "BOTTOM", -482, top)
	LayoutButtons("PossessButton", PossessActionBar, true, 10, 3, 30)
	if MultiCastActionBarFrame and IsDefault(MultiCastActionBarFrame) then
		PlaceBase(MultiCastActionBarFrame, "BOTTOMLEFT", UIParent, "BOTTOM", -482, top)
	end

	local leave = MainMenuBarVehicleLeaveButton
	local leaveShown = leave:IsShown()
	local leaveX = 40
	if leaveShown then
		local leaveY = top
		if PossessActionBar and PossessActionBar:IsShown() then
			leaveX, leaveY = 138, top + 2
		elseif forms > 0 then
			leaveX, leaveY = 30 + ButtonX("StanceButton", forms, forms == 1 and 12 or 10, 30) + 60, top + 2
		elseif multiCast then
			leaveX, leaveY = 30 + MultiCastActionBarFrame:GetWidth() + 30, top + MultiCastActionBarFrame:GetHeight() / 2 - 16
		end
		if IsDefault(leave) then
			PlaceBase(leave, "BOTTOMLEFT", UIParent, "BOTTOM", leaveX - 512, leaveY)
		end
	end

	local aboveShapeshift = (forms > 0 or multiCast or leaveShown) and not bottomLeft and bottomRight
	local petX = 36
	if not aboveShapeshift then
		if leaveShown then
			petX = leaveX + 52
		elseif forms > 0 or multiCast then
			petX = 500
		end
	end
	local petTop = 97 + (bottomLeft and 45 or 0) + (aboveShapeshift and 45 or 0) + repOffset + maxOffset
	PlaceBar(PetActionBarFrame, 509, 43, "BOTTOMLEFT", UIParent, "BOTTOM", petX - 512, petTop - 43)
	if PetActionBarFrame:GetFrameStrata() == "MEDIUM" then
		Base(PetActionBarFrame, "SetFrameStrata", "LOW")
		Base(PetActionBarFrame, "SetFrameLevel", 2)
		for i = 1, BAR_BUTTONS.PetActionButton do
			Base(_G["PetActionButton" .. i], "SetFrameStrata", "MEDIUM")
			Base(_G["PetActionButton" .. i], "SetFrameLevel", 3)
		end
	end
	LayoutButtons("PetActionButton", PetActionBarFrame, true, 36, 2, 30)
	if self.petLeft then
		self.petLeft:SetShown(not bottomLeft and not aboveShapeshift)
		self.petRight:SetShown(not bottomLeft and not aboveShapeshift)
	end

	self:LayoutVehicleButtons()
end

local function VehicleSkin()
	if not VehicleMenuBar then
		return nil, 1
	end
	local state = VehicleMenuBar.currPitchVisible and 2 or 1
	return VEHICLE_SKINS[VehicleMenuBar.currSkin] or VEHICLE_SKINS.Mechanical, state
end

function M:LayoutVehicleButtons()
	if not VehicleMenuBar then
		return
	end
	local skin, state = VehicleSkin()
	local x, y, scale = skin.actions[1], skin.actions[2], skin.actions[3]
	local prev
	for i = 1, BAR_BUTTONS.VehicleMenuBarActionButton do
		local button = _G["VehicleMenuBarActionButton" .. i]
		Base(button, "SetScale", scale)
		Base(button, "SetSize", 60, 60)
		Base(button, "ClearAllPoints")
		if prev then
			Base(button, "SetPoint", "LEFT", prev, "RIGHT", 2, 0)
		else
			-- BOTTOM, because VehicleMenuBar_SetSkin re-anchors button 1 by this point
			Base(button, "SetPoint", "BOTTOM", VehicleMenuBar, "BOTTOM", skin.width[state] / (2 * scale) + x + 30, y)
		end
		prev = button
	end
end

local function SkinVehicleButton(button, info, file, left, right, top, bottom)
	button:SetSize(info[1], info[2])
	Place(button, info[3], vehicleArt, info[3], info[4], info[5])
	SetTex(button:GetNormalTexture(), file .. "-Up", left, right, top, bottom)
	SetTex(button:GetPushedTexture(), file .. "-Down", left, right, top, bottom)
	local highlight = button:GetHighlightTexture()
	SetTex(highlight, VEHICLE .. "Button-Highlight", 0.130625, 0.879375, 0.130625, 0.879375)
	highlight:SetBlendMode("ADD")
end

local function SkinVehicleBarTexture(tex, bar, info)
	SetTex(tex, info[4], info[5], info[6], info[7], info[8])
	tex:SetSize(info[1], info[2])
	Place(tex, "BOTTOMLEFT", bar, "BOTTOMLEFT", info[3], -9)
	local color = info.tooltip and TOOLTIP_DEFAULT_BACKGROUND_COLOR
	if color then
		tex:SetVertexColor(color.r, color.g, color.b)
	else
		tex:SetVertexColor(1, 1, 1)
	end
end

local function SkinVehicleBar(bar, info, background, overlay)
	bar:SetSize(info[1], info[2])
	Place(bar, info[3], vehicleArt, info[3], info[4], info[5])
	SkinVehicleBarTexture(_G[bar:GetName() .. "Background"], bar, background)
	SkinVehicleBarTexture(_G[bar:GetName() .. "Overlay"], bar, overlay)
end

local function SetVertexColor(tex, color)
	if color then
		tex:SetVertexColor(color[1], color[2], color[3])
	else
		tex:SetVertexColor(1, 1, 1)
	end
end

local function PlacePitchMarker(pitch)
	local slider = VehicleMenuBarPitchSlider
	if not slider or not VehicleMenuBarPitchSliderMarker then
		return
	end
	VehicleMenuBarPitchSliderMarker:SetPoint("CENTER", slider, "BOTTOM", 0, pitch * (slider:GetHeight() - 20) + 8)
end

function M:SkinVehicle()
	if not VehicleMenuBar or not vehicleArt then
		return
	end
	local skin, state = VehicleSkin()
	if not skin then
		return
	end
	vehicleArt:SetWidth(skin.width[state])
	vehicleArt:SetFrameLevel(VehicleMenuBar:GetFrameLevel())
	for _, data in pairs(VEHICLE_SKINS) do
		for i, tex in ipairs(data.textures) do
			tex:SetShown(data == skin and data.art[i][12] ~= state)
		end
	end

	SkinVehicleButton(VehicleMenuBarPitchUpButton, skin.pitchUp, VEHICLE .. "Button-Pitch", 0.21875, 0.765625, 0.234375, 0.78125)
	SkinVehicleButton(VehicleMenuBarPitchDownButton, skin.pitchDown, VEHICLE .. "Button-PitchDown", 0.21875, 0.765625, 0.234375, 0.78125)
	SkinVehicleButton(VehicleMenuBarLeaveButton, skin.leave, VEHICLE .. "Button-Exit", 0.140625, 0.859375, 0.140625, 0.859375)

	local info = skin.slider
	local slider = VehicleMenuBarPitchSlider
	slider:SetSize(info[1], info[2])
	Place(slider, "BOTTOMLEFT", vehicleArt, "BOTTOMLEFT", info[3], info[4])
	slider:SetShown(state == 2)
	SetTex(VehicleMenuBarPitchSliderBG, info[5], 0.46875, 0.50390625, 0.31640625, 0.62109375)
	VehicleMenuBarPitchSliderBG:SetVertexColor(0, 0.85, 0.99)
	SetTex(VehicleMenuBarPitchSliderOverlayThing, info[5], 0.38671875, 0.46484375, 0.31640625, 0.62109375)
	SetVertexColor(VehicleMenuBarPitchSliderOverlayThing, info.overlay)
	local marker = VehicleMenuBarPitchSliderMarker
	SetTex(marker, info[5], 0.46875, 0.50390625, 0.45, 0.55)
	SetVertexColor(marker, info.marker)
	marker:SetSize(30, 15)
	Place(marker, "CENTER", slider, "CENTER", 0, 0)

	SkinVehicleBar(VehicleMenuBarHealthBar, skin.health, skin.healthBG, skin.overlay)
	SkinVehicleBar(VehicleMenuBarPowerBar, skin.power, skin.powerBG, skin.overlay)

	self:LayoutMicroButtons()
	self:QueueUpdate()
end

function M:SetupVehicle()
	if not VehicleMenuBar then
		return
	end
	vehicleArt = CreateFrame("Frame", nil, VehicleMenuBar)
	vehicleArt:SetHeight(53)
	vehicleArt:SetPoint("BOTTOM", VehicleMenuBar, "BOTTOM", 0, 0)
	for _, skin in pairs(VEHICLE_SKINS) do
		skin.textures = {}
		for i, info in ipairs(skin.art) do
			local tex = vehicleArt:CreateTexture(nil, info[1])
			tex:SetTexture(info[7], info[13])
			tex:SetTexCoord(info[8], info[9], info[10], info[11])
			tex:SetSize(info[2], info[3])
			tex:SetPoint(info[4], vehicleArt, info[4], info[5], info[6])
			tex:Hide()
			skin.textures[i] = tex
		end
	end

	for _, key in ipairs(VEHICLE_DF_ART) do
		VehicleMenuBar[key]:Hide()
	end
	local leave = VehicleMenuBarLeaveButton
	leave:SetDisabledTexture(VEHICLE .. "Button-Exit-Up")
	local disabled = leave:GetDisabledTexture()
	disabled:SetTexCoord(0.140625, 0.859375, 0.140625, 0.859375)
	disabled:SetDesaturated(true)

	self:SecureHook("VehicleMenuBar_SetSkin", "SkinVehicle")
	self:SecureHook("VehicleMenuBarPitch_SetValue", PlacePitchMarker)
	if VehicleMenuBar.currSkin then
		self:SkinVehicle()
	end
end

function M:UpdatePossess()
	for i = 1, BAR_BUTTONS.PossessButton do
		local _, _, enabled = GetPossessInfo(i)
		local background = possessBackgrounds[i] or _G["PossessBackground" .. i]
		local button = _G["PossessButton" .. i]
		if background then
			background:SetShown(enabled)
		end
		if button then
			button:SetAlpha(enabled and 1 or 0)
		end
	end
end

local function HasTabard(button)
	return button == GuildMicroButton and button.textureName == "GuildCommunities-GuildColor"
end

local guildBanner

local function UpdateGuildTabard(button)
	local tabard = button.Tabard
	if not tabard or not guildBanner or not GetGuildEmblemInfo or not SHARED_TABARD_BACKGROUND_COLOR then
		return
	end
	local _, _, _, _, background = GetGuildEmblemInfo()
	local color = background and SHARED_TABARD_BACKGROUND_COLOR[background]
	if color then
		guildBanner:SetVertexColor(RGB255To1(unpack(color)))
	end
	local pushed = button:GetButtonState() == "PUSHED"
	local x, y = pushed and -1 or 0, pushed and -2 or 0
	Place(guildBanner, "CENTER", button, "CENTER", x, y)
	if tabard.Emblem then
		Place(tabard.Emblem, "CENTER", button, "CENTER", x, y - 9)
		tabard.Emblem:SetSize(16, 16)
	end
	tabard:SetAlpha(pushed and 0.7 or 1)
end

local function SkinMicroState(button)
	local texName = microTexture[button]
	if texName == nil then
		return
	end
	if button == GuildMicroButton then
		UpdateGuildTabard(button)
	end
	if button.Background then
		button.Background:Hide()
	end
	if button.PushedBackground then
		button.PushedBackground:Hide()
	end
	local highlight = button:GetHighlightTexture()
	if highlight then
		FillButton(highlight, button, BUTTONS .. "UI-MicroButton-Hilight", "ADD")
	end
	if button == CharacterMicroButton then
		if button.Shadow then button.Shadow:Hide() end
		if button.PushedShadow then button.PushedShadow:Hide() end
		local portrait = button.Portrait
		if portrait then
			portrait:SetDrawLayer("OVERLAY")
			Place(portrait, "TOP", button, "TOP", 0, -28)
			portrait:SetSize(18, 25)
			if button:GetButtonState() == "PUSHED" then
				portrait:SetTexCoord(0.2666, 0.8666, 0, 0.8333)
				portrait:SetAlpha(0.5)
			else
				portrait:SetTexCoord(0.2, 0.8, 0.0666, 0.9)
				portrait:SetAlpha(1)
			end
		end
	end
end

-- DF hides the normal texture on hover because its highlight art includes the icon
local function ShowMicroIcon(button)
	button:GetNormalTexture():SetAlpha(1)
end

local function SkinMicroButton(button)
	local texName = microTexture[button]
	if texName == nil then
		return
	end
	local prefix = (texName and not HasTabard(button)) and (BUTTONS .. "UI-MicroButton-" .. texName) or (BUTTONS .. "UI-MicroButtonCharacter")
	button:SetNormalTexture(prefix .. "-Up")
	button:SetPushedTexture(prefix .. "-Down")
	if texName then
		button:SetDisabledTexture(BUTTONS .. "UI-MicroButton-" .. texName .. "-Disabled")
	end
	for _, tex in ipairs({ button:GetNormalTexture(), button:GetPushedTexture(), button:GetDisabledTexture() }) do
		FillButton(tex, button, tex:GetTexture())
		tex:SetVertexColor(1, 1, 1)
	end
	local flash = button.Flash
	if flash then
		SetTex(flash, BUTTONS .. "Micro-Highlight")
		flash:SetBlendMode("ADD")
		Place(flash, "TOPLEFT", button, "TOPLEFT", -2, -18)
		flash:SetSize(64, 64)
	end
	button:SetHitRectInsets(0, 0, 18, 0)
	SkinMicroState(button)
end

function M:LayoutVehicleMicroButtons()
	if not vehicleArt then
		return
	end
	local skin = VehicleSkin()
	if not skin then
		return
	end
	local prev
	for i, name in ipairs(VEHICLE_MICRO_BUTTONS) do
		local button = _G[name]
		button:SetSize(28, 58)
		button:ClearAllPoints()
		if i == 1 then
			button:SetPoint("BOTTOMLEFT", vehicleArt, "BOTTOMRIGHT", skin.micro, 41)
		elseif i == 6 then
			button:SetPoint("TOPLEFT", CharacterMicroButton, "BOTTOMLEFT", 0, 20)
		else
			button:SetPoint("BOTTOMLEFT", prev, "BOTTOMRIGHT", -3, 0)
		end
		prev = button
	end
end

function M:LayoutMicroButtons()
	if CombatDeferred() then return end
	local parent = MicroMenu:GetParent()
	local vehicle = parent == VehicleMenuBar
	if not vehicle and parent ~= MicroMenuContainer then
		return
	end
	MicroMenu:SetScale(1)
	for _, button in ipairs({ TalentMicroButton, StoreMicroButton }) do
		if vehicle and button:IsShown() then
			hiddenMicro[button] = true
			button:Hide()
		elseif not vehicle and hiddenMicro[button] then
			hiddenMicro[button] = nil
			button:Show()
		end
	end
	if vehicle then
		return self:LayoutVehicleMicroButtons()
	end
	local prev
	for _, info in ipairs(MICRO_BUTTONS) do
		local button = _G[info[1]]
		button:SetSize(28, 58)
		button:ClearAllPoints()
		if prev then
			button:SetPoint("BOTTOMLEFT", prev, "BOTTOMRIGHT", -3, 0)
		else
			button:SetPoint("BOTTOMLEFT", MainMenuBar, "BOTTOMLEFT", 550, 2)
		end
		prev = button
	end
end

function M:SetupMicroButtons()
	local tabard = GuildMicroButton.Tabard
	if tabard then
		guildBanner = NewTexture(tabard, nil, "ARTWORK", BUTTONS .. "UI-MicroButton-Guild-Banner", 30, 60)
		if tabard.Emblem then
			tabard.Emblem:SetDrawLayer("OVERLAY")
		end
	end
	for _, info in ipairs(MICRO_BUTTONS) do
		local button = _G[info[1]]
		if button then
			microTexture[button] = info[2] or false
			SkinMicroButton(button)
			self:SecureHook(button, "SetPushed", SkinMicroState)
			self:SecureHook(button, "SetNormal", SkinMicroState)
			self:SecureHook(button, "OnEnter", ShowMicroIcon)
		end
	end
	if BattlePassMicroButton then
		BattlePassMicroButton:SetParent(hider)
	end
	self:SecureHook("LoadMicroButtonTextures", SkinMicroButton)
	self:SecureHook(MicroMenu, "Layout", "LayoutMicroButtons")
end

local function SkinBagButton(button)
	local icon = button.icon or (button.GetName and button:GetName() and _G[button:GetName() .. "IconTexture"])
	if icon then
		icon:ClearAllPoints()
		icon:SetAllPoints(button)
		icon:SetTexCoord(0, 1, 0, 1)
		if button == MainMenuBarBackpackButton then
			icon:SetTexture(BUTTONS .. "Button-Backpack-Up")
		end
	end
	local normal = button:GetNormalTexture()
	if normal then
		SetTex(normal, QUICKSLOT2)
		Place(normal, "CENTER", button, "CENTER", 0, -1)
		normal:SetSize(50, 50)
	end
	FillButton(button:GetPushedTexture(), button, DEPRESS)
	FillButton(button:GetHighlightTexture(), button, HILIGHT, "ADD")
	FillButton(button:GetCheckedTexture(), button, CHECKED, "ADD")
end

local function SetBagIcon(button, texture)
	local icon = button.icon or (button.GetName and button:GetName() and _G[button:GetName() .. "IconTexture"])
	if icon then
		icon:SetTexture(texture)
	end
end

function M:LayoutBags()
	if CombatDeferred() then return end
	local prev = MainMenuBarBackpackButton
	prev:SetSize(30, 30)
	Place(prev, "BOTTOMRIGHT", MainMenuBar, "BOTTOMRIGHT", -4, 6)
	local count = prev.Count or _G["MainMenuBarBackpackButtonCount"]
	if count then
		Place(count, "BOTTOMRIGHT", prev, "BOTTOMRIGHT", -5, 2)
	end
	for i = 0, 3 do
		local button = _G["CharacterBag" .. i .. "Slot"]
		if button then
			button:SetSize(30, 30)
			button:Show()
			Place(button, "RIGHT", prev, "LEFT", -2, 0)
			prev = button
		end
	end
end

function M:SetupBags()
	BagBarExpandToggle:SetParent(hider)
	for _, button in ipairs({ MainMenuBarBackpackButton, CharacterBag0Slot, CharacterBag1Slot, CharacterBag2Slot, CharacterBag3Slot }) do
		SkinBagButton(button)
		self:SecureHook(button, "UpdateTextures", SkinBagButton)
		if button ~= MainMenuBarBackpackButton then
			self:SecureHook(button, "SetItemButtonTexture", SetBagIcon)
		end
	end
	self:SecureHook(BagsBar, "Layout", "LayoutBags")
end

local function ColorExpBar(statusBar)
	local texture = statusBar.BarTexture or statusBar:GetStatusBarTexture()
	if not texture then
		return
	end
	texture:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
	if GetRestState() == 1 then
		texture:SetVertexColor(0, 0.39, 0.88)
	else
		texture:SetVertexColor(0.58, 0, 0.55)
	end
end

local function ColorRepBar(statusBar)
	local texture = statusBar.BarTexture or statusBar:GetStatusBarTexture()
	if not texture then
		return
	end
	texture:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
	local _, reaction = GetWatchedFactionInfo()
	local color = FACTION_BAR_COLORS[reaction]
	if color then
		texture:SetVertexColor(color.r, color.g, color.b)
	end
end

local function UpdateExhaustion(tick)
	tick:SetSize(32, 32)
	local point, relativeTo, relativePoint, x = tick:GetPoint(1)
	if point then
		tick:SetPoint(point, relativeTo, relativePoint, x, 0)
	end
	local fill = tick:GetParent().ExhaustionLevelFillBar
	fill:SetTexture(1, 1, 1)
	fill:ClearAllPoints()
	fill:SetPoint("TOPLEFT", tick:GetParent(), "TOPLEFT", 0, 0)
	fill:SetHeight(13)
	if GetRestState() == 1 then
		fill:SetVertexColor(0, 0.39, 0.88, 0.15)
		tick.Highlight:SetVertexColor(0, 0.39, 0.88)
	else
		fill:SetVertexColor(0.58, 0, 0.55, 0.15)
		tick.Highlight:SetVertexColor(0.58, 0, 0.55)
	end
end

local function SetupWatchBar(bar, frames)
	local overlay = bar.OverlayFrame
	bar.StatusBar.Background:SetTexture(0, 0, 0, 0.5)
	bar.StatusBar.Background:SetAllPoints(bar.StatusBar)
	for name, info in pairs(frames) do
		for i = 1, 4 do
			local tex = NewTexture(overlay, name .. (i - 1), "OVERLAY", info.file, 256, info.height, 0, 1, info.coords[i][1], info.coords[i][2])
			if info.anchor then
				tex:SetPoint("BOTTOM", overlay, "BOTTOM", (i - 1) * 256 - 384, 3)
			elseif i == 1 then
				tex:SetPoint("TOPLEFT", bar.StatusBar, "TOPLEFT", 0, info.y)
			else
				tex:SetPoint("LEFT", _G[name .. (i - 2)], "RIGHT", 0, 0)
			end
		end
	end
end

local function ShowTextures(name, shown)
	for i = 0, 3 do
		_G[name .. i]:SetShown(shown)
	end
end

local function StackWatchBar(bar, level)
	bar:SetFrameStrata("MEDIUM")
	bar:SetFrameLevel(level)
	bar.StatusBar:SetFrameLevel(level + 1)
	bar.OverlayFrame:SetFrameStrata("MEDIUM")
	bar.OverlayFrame:SetFrameLevel(level + 2)
end

function M:LayoutWatchBars()
	if CombatDeferred() then return end
	local xp, rep = ShownWatchBars()
	local shown = MainMenuBar:IsShown()
	local level = MainMenuBar:GetFrameLevel() + 1

	if xp then
		local bar = MainMenuExpBar
		bar:SetShown(shown)
		Place(bar, "TOP", MainMenuBar, "TOP", 0, 0)
		bar:SetSize(1024, 13)
		bar.StatusBar:ClearAllPoints()
		bar.StatusBar:SetAllPoints(bar)
		StackWatchBar(bar, level)
		bar.ExhaustionTick:SetFrameStrata("MEDIUM")
		bar.ExhaustionTick:SetFrameLevel(level + 3)
		Place(bar.OverlayFrame.Text, "CENTER", bar.OverlayFrame, "CENTER", 0, 1)
	end

	if rep then
		local bar = ReputationWatchBar
		bar:SetShown(shown)
		bar.StatusBar:ClearAllPoints()
		if xp then
			Place(bar, "BOTTOM", MainMenuBar, "TOP", 0, -3)
			bar:SetSize(1024, 11)
			bar.StatusBar:SetPoint("TOP", bar, "TOP", 0, 0)
			bar.StatusBar:SetSize(1024, 8)
			Place(bar.OverlayFrame.Text, "CENTER", bar.OverlayFrame, "CENTER", 0, 3)
		else
			Place(bar, "TOP", MainMenuBar, "TOP", 0, 0)
			bar:SetSize(1024, 13)
			bar.StatusBar:SetAllPoints(bar)
			bar.StatusBar:SetSize(1024, 13)
			Place(bar.OverlayFrame.Text, "CENTER", bar.OverlayFrame, "CENTER", 0, 1)
		end
		ShowTextures("ReputationWatchBarTexture", xp)
		ShowTextures("ReputationXPBarTexture", not xp)
		StackWatchBar(bar, xp and level + 4 or level)
	end

	MainMenuBarMaxLevelBar:SetShown(not xp and not rep)
end

function M:SetupWatchBars()
	SetupWatchBar(MainMenuExpBar, {
		MainMenuXPBarTexture = { file = DWARF, height = 10, coords = XP_COORDS, anchor = true },
	})
	SetupWatchBar(ReputationWatchBar, {
		ReputationWatchBarTexture = { file = "Interface\\PaperDollInfoFrame\\UI-ReputationWatchBar", height = 11, coords = REP_COORDS, y = 2 },
		ReputationXPBarTexture = { file = DWARF, height = 10, coords = XP_COORDS, y = 0 },
	})

	local tick = MainMenuExpBar.ExhaustionTick
	FillButton(tick.Normal, tick, MAINMENU .. "UI-ExhaustionTickNormal")
	FillButton(tick.Highlight, tick, MAINMENU .. "UI-ExhaustionTickHighlight", "ADD")
	UpdateExhaustion(tick)
	ColorExpBar(MainMenuExpBar.StatusBar)
	ColorRepBar(ReputationWatchBar.StatusBar)

	for _, container in ipairs(StatusTrackingBarManager.barContainers or {}) do
		if container.BarFrameTexture then
			container.BarFrameTexture:Hide()
		end
	end

	self:SecureHook(tick, "UpdateTickPosition", UpdateExhaustion)
	self:SecureHook(MainMenuExpBar.StatusBar, "SetBarTexture", ColorExpBar)
	self:SecureHook(ReputationWatchBar.StatusBar, "SetBarTexture", ColorRepBar)
	self:SecureHook(StatusTrackingBarManager, "UpdateBarsShown", "OnWatchBarsChanged")
end

function M:OnWatchBarsChanged()
	if CombatDeferred() then return end
	self:LayoutWatchBars()
	self:QueueUpdate()
end

function M:Update()
	if CombatDeferred() then return end
	self:UpdateArt()
	self:LayoutWatchBars()
	self:UpdateBars()
	self:LayoutMicroButtons()
	BagsBar:SetShown(MainMenuBar:IsShown())
	self:LayoutBags()
end

function M:QueueUpdate()
	if CombatDeferred() then return end
	self.driver:Show()
end

function M:OnEnable()
	self.driver = CreateFrame("Frame")
	self.driver:Hide()
	self.driver:SetScript("OnUpdate", function(frame)
		frame:Hide()
		self:Update()
	end)

	self:CreateArt()
	self:SetupVehicle()

	for prefix, count in pairs(BAR_BUTTONS) do
		for i = 1, count do
			local button = _G[prefix .. i]
			if button then
				vehicleButton[button] = prefix == "VehicleMenuBarActionButton" or nil
				normalSize[button] = (prefix == "PetActionButton" and 54) or (vehicleButton[button] and 105) or 66
				SkinActionButton(button)
				self:SecureHook(button, "UpdateButtonArt", SkinActionButton)
			end
		end
	end
	self:SecureHook("ActionButton_Update", UpdateNormalTexture)
	self:SecureHook("ActionButton_UpdateHotkeys", PlaceHotKey)

	self:SetupMicroButtons()
	self:SetupBags()
	self:SetupWatchBars()

	self:SecureHook(MainMenuBar, "UpdateEndCaps", "UpdateArt")
	self:SecureHook(MainMenuBar, "UpdateDividers", "HideDividers")
	self:HideDividers()

	self:SecureHook("UIParent_ManageFramePositions", "QueueUpdate")
	self:SecureHook(EditModeManagerFrame, "UpdateBottomActionBarPositions", "QueueUpdate")
	self:SecureHook(EditModeManagerFrame, "UpdateRightActionBarPositions", "QueueUpdate")
	for _, bar in ipairs({ MainMenuBar, MultiBarBottomLeft, MultiBarBottomRight, MultiBarRight, MultiBarLeft, StanceBar, PossessActionBar, PetActionBarFrame }) do
		if bar then
			self:SecureHook(bar, "Layout", "QueueUpdate")
			self:SecureHookScript(bar, "OnShow", "QueueUpdate")
			self:SecureHookScript(bar, "OnHide", "QueueUpdate")
		end
	end
	self:SecureHookScript(MainMenuBarVehicleLeaveButton, "OnShow", "QueueUpdate")
	self:SecureHookScript(MainMenuBarVehicleLeaveButton, "OnHide", "QueueUpdate")
	self:SecureHookScript(BagsBar, "OnShow", "QueueUpdate")
	self:SecureHook(PetActionBarFrame, "UpdateFrameStrata", "QueueUpdate")
	if PossessActionBar then
		self:SecureHook(PossessActionBar, "UpdateState", "UpdatePossess")
	end
	self:UpdatePossess()

	self:RegisterEvent("PLAYER_ENTERING_WORLD", "QueueUpdate")
	self:RegisterEvent("UPDATE_SHAPESHIFT_FORMS", "QueueUpdate")
	self:RegisterEvent("PLAYER_REGEN_ENABLED", function()
		if self.pending then
			self.pending = nil
			self:Update()
		end
	end)

	self:Update()
end
