local L = LibStub("AceLocale-3.0"):GetLocale("ClassicUI")
local M = ClassicUI:NewModule("ActionBars")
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
	{ "EncounterJournalMicroButton", "EJ" },
	{ "StoreMicroButton", "BStore" },
	{ "MainMenuMicroButton", "MainMenu" },
}

local BAR_BUTTONS = {
	ActionButton = 12,
	MultiBarBottomLeftButton = 12,
	MultiBarBottomRightButton = 12,
	MultiBarRightButton = 12,
	MultiBarLeftButton = 12,
	ShapeshiftButton = 10,
	PossessButton = 2,
	PetActionButton = 10,
}

local hider = CreateFrame("Frame")
hider:Hide()

local skinned = {}
local grayHotKey = {}
local normalSize = {}
local microTexture = {}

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
	if skinned[button] and hotkey then
		Place(hotkey, "TOPLEFT", button, "TOPLEFT", hotkey:GetText() == RANGE_INDICATOR and 1 or -2, -2)
	end
end

local function UpdateNormalTexture(button)
	if not skinned[button] then
		return
	end
	local normal = _G[button:GetName() .. "NormalTexture"]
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
	icon:ClearAllPoints()
	icon:SetAllPoints(button)
	icon:SetTexCoord(0, 1, 0, 1)

	local normal = _G[name .. "NormalTexture"]
	normal:SetDrawLayer("ARTWORK")
	normal:ClearAllPoints()
	normal:SetPoint("CENTER", button, "CENTER", 0, -1)
	normal:SetSize(size, size)
	normal:SetVertexColor(1, 1, 1, name:find("^MultiBar") and 0.5 or 1)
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
	hotkey:SetSize(36, 10)
	hotkey:SetFont("Fonts\\ARIALN.TTF", 12, "OUTLINE, THICKOUTLINE, MONOCHROME")
	if not grayHotKey[hotkey] then
		grayHotKey[hotkey] = true
		hooksecurefunc(hotkey, "SetVertexColor", GrayHotKey)
	end
	GrayHotKey(hotkey, hotkey:GetTextColor())
	PlaceHotKey(button)

	local count = button.Count or _G[name .. "Count"]
	Place(count, "BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)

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
	Place(cooldown, "CENTER", button, "CENTER", 0, -1)
	cooldown:SetSize(36, 36)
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
	if prefix == "ShapeshiftButton" then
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
	for _, container in ipairs(StatusTrackingBarManager.barContainers) do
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
	maxBar.ignoreInLayout = true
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

	self.shapeshiftLeft = NewTexture(ShapeshiftBarFrame, "ShapeshiftBarLeft", "BACKGROUND", SHAPESHIFT, 47, 38, 0, 0.734375, 0, 0.296875)
	self.shapeshiftLeft:SetPoint("BOTTOMLEFT", ShapeshiftBarFrame, "BOTTOMLEFT", 0, 0)
	self.shapeshiftMiddle = NewTexture(ShapeshiftBarFrame, "ShapeshiftBarMiddle", "BACKGROUND", "Interface\\ShapeshiftBar\\ShapeshiftBarMiddle", 37, 38)
	self.shapeshiftRight = NewTexture(ShapeshiftBarFrame, "ShapeshiftBarRight", "BACKGROUND", SHAPESHIFT, 43, 38, 0.328125, 1, 0.3125, 0.6015625)

	NewTexture(PossessBarFrame, "PossessBackground1", "BACKGROUND", SHAPESHIFT, 47, 38, 0, 0.734375, 0, 0.296875):SetPoint("BOTTOMLEFT", PossessBarFrame, "BOTTOMLEFT", 0, 0)
	NewTexture(PossessBarFrame, "PossessBackground2", "BORDER", SHAPESHIFT, 43, 38, 0.328125, 1, 0.3125, 0.6015625):SetPoint("LEFT", PossessBackground1, "RIGHT", 0, 0)

	self.petLeft = NewTexture(PetActionBarFrame, "SlidingActionBarTexture0", "BACKGROUND", "Interface\\PetActionBar\\UI-PetBar", 256, 44, 0, 1, 0.015625, 0.359375)
	self.petLeft:SetPoint("TOPLEFT", PetActionBarFrame, "TOPLEFT", 0, 0)
	self.petRight = NewTexture(PetActionBarFrame, "SlidingActionBarTexture1", "BACKGROUND", "Interface\\PetActionBar\\UI-PetBar", 184, 44, 0, 0.71875, 0.375, 0.71875)
	self.petRight:SetPoint("LEFT", self.petLeft, "RIGHT", 0, 0)
end

function M:UpdateArt()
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
	SetButtonSize("ShapeshiftButton", bottomLeft and 50 or 64)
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

	PlaceBar(ShapeshiftBarFrame, 29, 32, "BOTTOMLEFT", UIParent, "BOTTOM", -482, top)
	LayoutButtons("ShapeshiftButton", ShapeshiftBarFrame, true, forms == 1 and 12 or 10, 3, 30)
	PlaceBar(PossessBarFrame, 29, 32, "BOTTOMLEFT", UIParent, "BOTTOM", -482, top)
	LayoutButtons("PossessButton", PossessBarFrame, true, 10, 3, 30)
	if MultiCastActionBarFrame and IsDefault(MultiCastActionBarFrame) then
		PlaceBase(MultiCastActionBarFrame, "BOTTOMLEFT", UIParent, "BOTTOM", -482, top)
	end

	local leave = MainMenuBarVehicleLeaveButton
	local leaveShown = leave:IsShown()
	local leaveX = 40
	if leaveShown then
		local leaveY = top
		if PossessBarFrame:IsShown() then
			leaveX, leaveY = 138, top + 2
		elseif forms > 0 then
			leaveX, leaveY = 30 + ButtonX("ShapeshiftButton", forms, forms == 1 and 12 or 10, 30) + 60, top + 2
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
	LayoutButtons("PetActionButton", PetActionBarFrame, true, 36, 2, 30)
	self.petLeft:SetShown(not bottomLeft and not aboveShapeshift)
	self.petRight:SetShown(not bottomLeft and not aboveShapeshift)
end

local function HasTabard(button)
	return button == GuildMicroButton and button.textureName == "GuildCommunities-GuildColor"
end

local function UpdateGuildTabard(button)
	local tabard = button.Tabard
	local _, _, _, _, background = GetGuildEmblemInfo()
	local color = background and SHARED_TABARD_BACKGROUND_COLOR[background]
	if color then
		tabard.Background:SetVertexColor(RGB255To1(unpack(color)))
	end
	local pushed = button:GetButtonState() == "PUSHED"
	local x, y = pushed and -1 or 0, pushed and -2 or 0
	Place(tabard.Background, "CENTER", button, "CENTER", x, y)
	Place(tabard.Emblem, "CENTER", button, "CENTER", x, y - 9)
	tabard.Emblem:SetSize(16, 16)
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
		button.PushedBackground:Hide()
	end
	local highlight = button:GetHighlightTexture()
	FillButton(highlight, button, BUTTONS .. "UI-MicroButton-Hilight", "ADD")
	if button == CharacterMicroButton then
		button.Shadow:Hide()
		button.PushedShadow:Hide()
		local portrait = button.Portrait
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
	SetTex(flash, BUTTONS .. "Micro-Highlight")
	flash:SetBlendMode("ADD")
	Place(flash, "TOPLEFT", button, "TOPLEFT", -2, -18)
	flash:SetSize(64, 64)
	button:SetHitRectInsets(0, 0, 18, 0)
	SkinMicroState(button)
end

function M:LayoutMicroButtons()
	if MicroMenu:GetParent() ~= MicroMenuContainer then
		return
	end
	MicroMenu:SetScale(1)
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
	tabard.Background = NewTexture(tabard, nil, "ARTWORK", BUTTONS .. "UI-MicroButton-Guild-Banner", 30, 60)
	tabard.Emblem:SetDrawLayer("OVERLAY")
	for _, info in ipairs(MICRO_BUTTONS) do
		local button = _G[info[1]]
		microTexture[button] = info[2] or false
		SkinMicroButton(button)
		self:SecureHook(button, "SetPushed", SkinMicroState)
		self:SecureHook(button, "SetNormal", SkinMicroState)
	end
	BattlePassMicroButton:SetParent(hider)
	self:SecureHook("LoadMicroButtonTextures", SkinMicroButton)
	self:SecureHook(MicroMenu, "Layout", "LayoutMicroButtons")
end

local function SkinBagButton(button)
	local icon = button.icon
	icon:ClearAllPoints()
	icon:SetAllPoints(button)
	icon:SetTexCoord(0, 1, 0, 1)
	if button == MainMenuBarBackpackButton then
		icon:SetTexture(BUTTONS .. "Button-Backpack-Up")
	end
	local normal = button:GetNormalTexture()
	SetTex(normal, QUICKSLOT2)
	Place(normal, "CENTER", button, "CENTER", 0, -1)
	normal:SetSize(50, 50)
	FillButton(button:GetPushedTexture(), button, DEPRESS)
	FillButton(button:GetHighlightTexture(), button, HILIGHT, "ADD")
	FillButton(button:GetCheckedTexture(), button, CHECKED, "ADD")
end

local function SetBagIcon(button, texture)
	button.icon:SetTexture(texture)
end

function M:LayoutBags()
	local prev = MainMenuBarBackpackButton
	prev:SetSize(30, 30)
	Place(prev, "BOTTOMRIGHT", MainMenuBar, "BOTTOMRIGHT", -4, 6)
	Place(prev.Count, "BOTTOMRIGHT", prev, "BOTTOMRIGHT", -5, 2)
	for i = 0, 3 do
		local button = _G["CharacterBag" .. i .. "Slot"]
		button:SetSize(30, 30)
		button:Show()
		Place(button, "RIGHT", prev, "LEFT", -2, 0)
		prev = button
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
	statusBar.BarTexture:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
	if GetRestState() == 1 then
		statusBar.BarTexture:SetVertexColor(0, 0.39, 0.88)
	else
		statusBar.BarTexture:SetVertexColor(0.58, 0, 0.55)
	end
end

local function ColorRepBar(statusBar)
	statusBar.BarTexture:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
	local _, reaction = GetWatchedFactionInfo()
	local color = FACTION_BAR_COLORS[reaction]
	if color then
		statusBar.BarTexture:SetVertexColor(color.r, color.g, color.b)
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

	for _, container in ipairs(StatusTrackingBarManager.barContainers) do
		container.BarFrameTexture:Hide()
	end

	self:SecureHook(tick, "UpdateTickPosition", UpdateExhaustion)
	self:SecureHook(MainMenuExpBar.StatusBar, "SetBarTexture", ColorExpBar)
	self:SecureHook(ReputationWatchBar.StatusBar, "SetBarTexture", ColorRepBar)
	self:SecureHook(StatusTrackingBarManager, "UpdateBarsShown", "OnWatchBarsChanged")
end

function M:OnWatchBarsChanged()
	self:LayoutWatchBars()
	self:QueueUpdate()
end

function M:Update()
	self:UpdateArt()
	self:LayoutWatchBars()
	self:UpdateBars()
	self:LayoutMicroButtons()
	self:LayoutBags()
end

function M:QueueUpdate()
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

	for prefix, count in pairs(BAR_BUTTONS) do
		for i = 1, count do
			local button = _G[prefix .. i]
			if button then
				normalSize[button] = (prefix == "PetActionButton" and 54) or 66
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
	for _, bar in ipairs({ MainMenuBar, MultiBarBottomLeft, MultiBarBottomRight, MultiBarRight, MultiBarLeft, ShapeshiftBarFrame, PossessBarFrame, PetActionBarFrame }) do
		self:SecureHook(bar, "Layout", "QueueUpdate")
		self:SecureHookScript(bar, "OnShow", "QueueUpdate")
		self:SecureHookScript(bar, "OnHide", "QueueUpdate")
	end
	self:SecureHookScript(MainMenuBarVehicleLeaveButton, "OnShow", "QueueUpdate")
	self:SecureHookScript(MainMenuBarVehicleLeaveButton, "OnHide", "QueueUpdate")

	self:RegisterEvent("PLAYER_ENTERING_WORLD", "QueueUpdate")
	self:RegisterEvent("UPDATE_SHAPESHIFT_FORMS", "QueueUpdate")
	self:RegisterEvent("PLAYER_REGEN_ENABLED", function()
		if self.pending then
			self:UpdateBars()
		end
	end)

	self:Update()
end
