local L = LibStub("AceLocale-3.0"):GetLocale("ClassicUI")
local M = ClassicUI:NewModule("Windows")
M.displayName = L["Interface windows"]

local defaults = {
	profile = {
		panels = true,
		bags = true,
	},
}

local PORTRAIT_PANELS = {
	"AuctionHouseFrame", "BankFrame", "ClassTrainerFrame", "CollectionsJournal", "EncounterJournal",
	"HardcoreFrame", "HeadHuntingFrame", "InspectRecipeFrame", "ItemBrowser", "ItemUpgradeFrame",
	"LFDParentFrame", "LadderFrame", "LookingForGuildFrame", "PVPUIFrame", "QuestLogFrame",
	"SpellBookFrame", "TradeSkillFrame", "WardrobeFrame",
}

local BUTTON_PANELS = {
	"AlliedRacesFrame", "CharacterFrame", "DressUpFrame", "FriendsFrame", "GuildFrame",
	"InspectFrame", "ItemTextFrame", "LootCasePreviewFrame", "LootFrame", "MacroFrame",
	"MerchantFrame", "PetStableFrame", "PlayerTalentFrame", "QuestLogDetailFrame",
	"TabardFrame", "TimeManagerFrame", "TradeFrame",
}

local NINESLICE_PANELS = { "MailFrame", "OpenMailFrame" }

local CLOSE_TEXTURE = "Interface\\Buttons\\UI-Panel-MinimizeButton-"
local BAG_WIDTH = 192
local BACKPACK_HEIGHT = 255
local BAG_COLUMNS = 4
local BAG_ROW_HEIGHT = 41
local BAG_ROWS_IN_TEXTURE = 6
local BAG_TEXTURE_HEIGHT = 512
local BAG_TEXTURE_COUNT = 2

local skinned = {}

local function NewTexture(parent, layer, template, point, ...)
	local texture = parent:CreateTexture(nil, layer, template)
	texture:ClearAllPoints()
	texture:SetPoint(point, ...)
	return texture
end

local function SkinCloseButton(button)
	button:SetSize(32, 32)
	button:SetNormalTexture(CLOSE_TEXTURE .. "Up")
	button:SetPushedTexture(CLOSE_TEXTURE .. "Down")
	button:SetDisabledTexture(CLOSE_TEXTURE .. "Disabled")
	button:SetHighlightTexture(CLOSE_TEXTURE .. "Highlight", "ADD")
	button:GetNormalTexture():SetTexCoord(0, 1, 0, 1)
	button:GetPushedTexture():SetTexCoord(0, 1, 0, 1)
	button:GetDisabledTexture():SetTexCoord(0, 1, 0, 1)
	button:GetHighlightTexture():SetTexCoord(0, 1, 0, 1)
end

local function GetInsetBottomOffset(inset)
	for i = 1, inset:GetNumPoints() do
		local point, _, _, _, y = inset:GetPoint(i)
		if point == "BOTTOMRIGHT" then
			return y
		end
	end
end

local function UpdatePortraitState(frame)
	if not skinned[frame] or not frame.topLeftCorner then
		return
	end
	local shown = frame.portrait and frame.portrait:IsShown()
	frame.portraitFrame:SetShown(shown)
	frame.topLeftCorner:SetShown(not shown)
	if shown then
		frame.topBorderBar:SetPoint("TOPLEFT", frame.portraitFrame, "TOPRIGHT", 0, -10)
		frame.leftBorderBar:SetPoint("TOPLEFT", frame.portraitFrame, "BOTTOMLEFT", 8, 0)
	else
		frame.topBorderBar:SetPoint("TOPLEFT", frame.topLeftCorner, "TOPRIGHT", 0, 0)
		frame.leftBorderBar:SetPoint("TOPLEFT", frame.topLeftCorner, "BOTTOMLEFT", 0, 0)
	end
	frame.TopTileStreaks:ClearAllPoints()
	frame.TopTileStreaks:SetPoint("TOPLEFT", shown and 50 or 0, -21)
	frame.TopTileStreaks:SetPoint("TOPRIGHT", -2, -21)
end

local function SkinPanel(frame, hasButtonBar)
	if not frame or skinned[frame] or not frame.NineSlice or not frame.PortraitOverlay then
		return
	end
	skinned[frame] = true

	frame.NineSlice:SetAlpha(0)
	if frame.portraitFrame then
		frame.portraitFrame:SetAlpha(0)
	end

	NewTexture(frame, "BACKGROUND", "_UI-Frame-TitleTileBg", "TOPLEFT", 2, -3):SetPoint("TOPRIGHT", -25, -3)
	local topRight = NewTexture(frame, "OVERLAY", "UI-Frame-TopCornerRight", "TOPRIGHT", 0, 1)
	local topLeft = NewTexture(frame, "OVERLAY", "UI-Frame-TopLeftCorner", "TOPLEFT", -6, 1)
	local botLeft = NewTexture(frame, "OVERLAY", "UI-Frame-BotCornerLeft", "BOTTOMLEFT", -6, -5)
	local botRight = NewTexture(frame, "OVERLAY", "UI-Frame-BotCornerRight", "BOTTOMRIGHT", 0, -5)
	local top = NewTexture(frame, "OVERLAY", "_UI-Frame-TitleTile", "TOPRIGHT", topRight, "TOPLEFT")
	NewTexture(frame, "OVERLAY", "_UI-Frame-Bot", "BOTTOMLEFT", botLeft, "BOTTOMRIGHT"):SetPoint("BOTTOMRIGHT", botRight, "BOTTOMLEFT")
	local left = NewTexture(frame, "OVERLAY", "!UI-Frame-LeftTile", "BOTTOMLEFT", botLeft, "TOPLEFT")
	NewTexture(frame, "OVERLAY", "!UI-Frame-RightTile", "TOPRIGHT", topRight, "BOTTOMRIGHT", 1, 0):SetPoint("BOTTOMRIGHT", botRight, "TOPRIGHT")
	local ring = NewTexture(frame.PortraitOverlay, "ARTWORK", "UI-Frame-Portrait", "TOPLEFT", 0, 0)
	local streaks = frame:CreateTexture(nil, "BORDER", "_UI-Frame-TopTileStreaks")
	if frame.TopTileStreaks then
		streaks:SetShown(frame.TopTileStreaks:IsShown())
		frame.TopTileStreaks:SetAlpha(0)
	end

	frame.portraitFrame = ring
	frame.topLeftCorner = topLeft
	frame.topBorderBar = top
	frame.leftBorderBar = left
	frame.TopTileStreaks = streaks

	if hasButtonBar then
		local btnLeft = NewTexture(frame, "OVERLAY", "UI-Frame-BtnCornerLeft", "BOTTOMLEFT", -2, -1)
		local btnRight = NewTexture(frame, "OVERLAY", "UI-Frame-BtnCornerRight", "BOTTOMRIGHT", 0, -1)
		local btnBottom = NewTexture(frame, "OVERLAY", "_UI-Frame-BtnBotTile", "BOTTOMLEFT", btnLeft, "BOTTOMRIGHT", 0, 3)
		btnBottom:SetPoint("BOTTOMRIGHT", btnRight, "BOTTOMLEFT")
		frame.BtnCornerLeft = btnLeft
		frame.BtnCornerRight = btnRight
		frame.ButtonBottomBorder = btnBottom
		local offset = frame.Inset and GetInsetBottomOffset(frame.Inset)
		if offset and abs(offset - PANEL_INSET_BOTTOM_OFFSET) < 0.5 then
			btnLeft:Hide()
			btnRight:Hide()
			btnBottom:Hide()
		end
	end

	if frame.CloseButton then
		SkinCloseButton(frame.CloseButton)
		local point, relativeTo, relativePoint, x, y = frame.CloseButton:GetPoint(1)
		if frame.CloseButton:GetNumPoints() == 1 and point == "TOPRIGHT" and relativeTo == frame and relativePoint == "TOPRIGHT" then
			frame.CloseButton:SetPoint(point, relativeTo, relativePoint, x + 3, y + 5)
		end
	end

	UpdatePortraitState(frame)
end

local TAB_FILE = "Interface\\PaperDollInfoFrame\\UI-Character-"
local tabSkinned = {}

local function SetTabPiece(texture, file, left, right, bottom, width, height)
	texture:SetTexture(file)
	texture:SetTexCoord(left, right, 0, bottom)
	texture:SetHorizTile(false)
	if width then
		texture:SetWidth(width)
	end
	texture:SetHeight(height)
end

local function SkinTab(tab)
	if tabSkinned[tab] or not tab.LeftActive then
		return
	end
	tabSkinned[tab] = true

	SetTabPiece(tab.Left, TAB_FILE .. "InActiveTab", 0, 0.15625, 1, 20, 32)
	SetTabPiece(tab.Middle, TAB_FILE .. "InActiveTab", 0.15625, 0.84375, 1, nil, 32)
	SetTabPiece(tab.Right, TAB_FILE .. "InActiveTab", 0.84375, 1, 1, 20, 32)
	SetTabPiece(tab.LeftActive, TAB_FILE .. "ActiveTab", 0, 0.15625, 0.546875, 20, 35)
	SetTabPiece(tab.MiddleActive, TAB_FILE .. "ActiveTab", 0.15625, 0.84375, 0.546875, nil, 35)
	SetTabPiece(tab.RightActive, TAB_FILE .. "ActiveTab", 0.84375, 1, 0.546875, 20, 35)
	SetTabPiece(tab.LeftHighlight, TAB_FILE .. "Tab-RealHighlight", 0, 0.203125, 1, 26, 37)
	SetTabPiece(tab.MiddleHighlight, TAB_FILE .. "Tab-RealHighlight", 0.203125, 0.796875, 1, nil, 37)
	SetTabPiece(tab.RightHighlight, TAB_FILE .. "Tab-RealHighlight", 0.796875, 1, 1, 26, 37)

	tab.Left:ClearAllPoints()
	tab.Left:SetPoint("TOPLEFT", 0, -1)
	tab.Right:ClearAllPoints()
	tab.Right:SetPoint("TOPRIGHT", 0, -1)
	tab.LeftActive:ClearAllPoints()
	tab.LeftActive:SetPoint("TOPLEFT", 0, 0)
	tab.RightActive:ClearAllPoints()
	tab.RightActive:SetPoint("TOPRIGHT", 0, 0)
	tab.LeftHighlight:ClearAllPoints()
	tab.LeftHighlight:SetPoint("TOPLEFT", 0, 5)
	tab.RightHighlight:ClearAllPoints()
	tab.RightHighlight:SetPoint("TOPRIGHT", 0, 5)
	tab.MiddleHighlight:ClearAllPoints()
	tab.MiddleHighlight:SetPoint("TOPLEFT", tab.LeftHighlight, "TOPRIGHT")
	tab.MiddleHighlight:SetPoint("BOTTOMRIGHT", tab.RightHighlight, "BOTTOMLEFT")
	for _, texture in ipairs({ tab.LeftHighlight, tab.MiddleHighlight, tab.RightHighlight }) do
		texture:SetAlpha(1)
	end

	if tab:IsVisible() then
		PanelTemplates_TabResize(tab, tab:GetParent().tabPadding, nil, tab:GetParent().maxTabWidth)
	end
end

local function GetTabs(frame)
	local tabs, name = {}, frame:GetName()
	for i = 1, frame.numTabs or 0 do
		tabs[#tabs + 1] = frame.Tabs and frame.Tabs[i] or _G[name .. "Tab" .. i]
	end
	return tabs
end

local function AnchorTabs(frame)
	for _, tab in ipairs(GetTabs(frame)) do
		local point, relativeTo, relativePoint, x = tab:GetPoint(1)
		if tab:GetNumPoints() == 1 and point == "TOPLEFT" and relativePoint == "TOPRIGHT" and floor(x + 0.5) == 3 and tabSkinned[relativeTo] then
			tab:ClearAllPoints()
			tab:SetPoint("LEFT", relativeTo, "RIGHT", -15, 0)
		end
	end
end

local function SkinTabs(frame)
	local tabs = GetTabs(frame)
	for _, tab in ipairs(tabs) do
		SkinTab(tab)
	end
	if #tabs > 0 then
		AnchorTabs(frame)
		frame:HookScript("OnShow", AnchorTabs)
	end
end

local BOOK_TAB_WIDTH = 128
local bookTabs = {}

local function TabResized(tab, padding, absoluteSize)
	if bookTabs[tab] then
		tab:SetWidth(BOOK_TAB_WIDTH)
	elseif tabSkinned[tab] and not absoluteSize then
		tab:SetWidth(tab:GetWidth() + 20)
	end
end

local function SkinBookTabs()
	local previous
	for _, tab in ipairs(GetTabs(SpellBookFrame)) do
		bookTabs[tab] = true
		tabSkinned[tab] = true
		for _, texture in ipairs(tab.TabTextures) do
			texture:SetAlpha(0)
		end
		local background = tab:CreateTexture(nil, "BACKGROUND")
		background:SetTexture("Interface\\SpellBook\\UI-SpellBook-Tab-Unselected")
		background:SetAllPoints()
		tab:SetHighlightTexture("Interface\\SpellBook\\UI-SpellbookPanel-Tab-Highlight", "ADD")
		tab:SetHitRectInsets(15, 14, 13, 15)
		tab:SetSize(BOOK_TAB_WIDTH, 64)
		tab.selectedTextY = 3
		tab.deselectedTextY = 3
		tab:ClearAllPoints()
		if previous then
			tab:SetPoint("LEFT", previous, "RIGHT", -20, 0)
		else
			tab:SetPoint("TOPLEFT", SpellBookFrame, "BOTTOMLEFT", 0, 18)
		end
		previous = tab
	end
end

local function TopTabResized(tab)
	tab:SetWidth(tab.Text:GetStringWidth() + 31)
end

local function SkinTopTab(tab)
	local inactive, active = "Interface\\HelpFrame\\HelpFrameTab-Inactive", "Interface\\HelpFrame\\HelpFrameTab-Active"
	SetTabPiece(tab.Left, inactive, 0, 0.25, 1, 16, 32)
	SetTabPiece(tab.Middle, inactive, 0.25, 0.75, 1, nil, 32)
	SetTabPiece(tab.Right, inactive, 0.75, 1, 1, 16, 32)
	SetTabPiece(tab.LeftActive, active, 0, 0.25, 1, 16, 32)
	SetTabPiece(tab.MiddleActive, active, 0.25, 0.75, 1, nil, 32)
	SetTabPiece(tab.RightActive, active, 0.75, 1, 1, 16, 32)
	tab.Left:ClearAllPoints()
	tab.Left:SetPoint("BOTTOMLEFT")
	tab.Right:ClearAllPoints()
	tab.Right:SetPoint("BOTTOMRIGHT")
	tab.LeftActive:ClearAllPoints()
	tab.LeftActive:SetPoint("BOTTOMLEFT", 0, -3)
	tab.RightActive:ClearAllPoints()
	tab.RightActive:SetPoint("BOTTOMRIGHT", 0, -3)
	for _, texture in ipairs({ tab.LeftHighlight, tab.MiddleHighlight, tab.RightHighlight }) do
		texture:SetAlpha(0)
	end
	tab:SetHighlightTexture("Interface\\PaperDollInfoFrame\\UI-Character-Tab-Highlight", "ADD")
	local highlight = tab:GetHighlightTexture()
	highlight:ClearAllPoints()
	highlight:SetPoint("BOTTOMLEFT", 2, -8)
	highlight:SetPoint("BOTTOMRIGHT", 2, -8)
	highlight:SetHeight(32)
	TopTabResized(tab)
	M:SecureHook(tab, "UpdateTabWidth", TopTabResized)
end

local NPC_FRAMES = {
	QuestFrame = {
		panels = { "QuestFrameRewardPanel", "QuestFrameProgressPanel", "QuestFrameDetailPanel", "QuestFrameGreetingPanel" },
		patch = "QuestFrameGreetingPanel",
		scrolls = { "QuestRewardScrollFrame", "QuestProgressScrollFrame", "QuestDetailScrollFrame", "QuestGreetingScrollFrame" },
		buttons = {
			QuestFrameCancelButton = { "BOTTOMRIGHT", -39, 73 },
			QuestFrameCompleteQuestButton = { "BOTTOMLEFT", 22, 72 },
			QuestFrameGoodbyeButton = { "BOTTOMRIGHT", -39, 73 },
			QuestFrameCompleteButton = { "BOTTOMLEFT", 22, 72 },
			QuestFrameDeclineButton = { "BOTTOMRIGHT", -39, 72 },
			QuestFrameAcceptButton = { "BOTTOMLEFT", 23, 72 },
			QuestFrameGreetingGoodbyeButton = { "BOTTOMRIGHT", -39, 73 },
		},
		portraitHook = "QuestFrame_SetPortrait",
		unit = "questnpc",
		titleLeft = 74,
		titleRight = -75,
	},
	GossipFrame = {
		panels = { "GossipFrameGreetingPanel" },
		patch = "GossipFrameGreetingPanel",
		scrolls = { "GossipGreetingScrollFrame" },
		buttons = {
			GossipFrameGreetingGoodbyeButton = { "BOTTOMRIGHT", -39, 73 },
		},
		portraitHook = "GossipFrameUpdate",
		unit = "npc",
		titleLeft = 77,
		titleRight = -58,
	},
}

local function AddPanelArt(panel)
	local name = panel:GetName()
	local art = {
		{ "TopLeft", 256, "TOPLEFT" },
		{ "TopRight", 128, "TOPRIGHT" },
		{ "BotLeft", 256, "BOTTOMLEFT" },
		{ "BotRight", 128, "BOTTOMRIGHT" },
	}
	for _, info in ipairs(art) do
		local texture = panel:CreateTexture(info[1] == "BotRight" and name .. "BotRight" or nil, "BACKGROUND")
		texture:SetTexture("Interface\\QuestFrame\\UI-QuestGreeting-" .. info[1])
		texture:SetSize(info[2], 256)
		texture:SetPoint(info[3])
	end
	if panel.Bg then
		panel.Bg:SetAlpha(0)
	end
	local topLeft = _G[name .. "MaterialTopLeft"]
	topLeft:ClearAllPoints()
	topLeft:SetPoint("TOPLEFT", 21, -75)
	topLeft:SetSize(239, 241)
	_G[name .. "MaterialTopRight"]:SetSize(64, 241)
	_G[name .. "MaterialBotLeft"]:SetSize(239, 128)
	_G[name .. "MaterialBotRight"]:SetSize(64, 128)
end

local function SkinNPCFrame(frame, layout)
	skinned[frame] = true
	frame:SetSize(384, 512)
	frame:SetHitRectInsets(0, 30, 0, 70)
	frame.NineSlice:SetAlpha(0)
	frame.Bg:SetAlpha(0)
	frame.TopTileStreaks:SetAlpha(0)
	if frame.portraitFrame then
		frame.portraitFrame:SetAlpha(0)
	end
	if frame.Inset then
		frame.Inset:SetAlpha(0)
	end
	if frame.Background then
		frame.Background:SetAlpha(0)
	end
	frame:SetAttribute("portraitFrameLevel", 3)

	local portrait = NewTexture(frame, "ARTWORK", nil, "TOPLEFT", 7, -6)
	portrait:SetSize(60, 60)
	frame.portrait:SetAlpha(0)
	M:SecureHook(layout.portraitHook, function()
		if UnitExists(layout.unit) then
			SetPortraitTexture(portrait, layout.unit)
		else
			portrait:SetTexture("Interface\\QuestFrame\\UI-QuestLog-BookIcon")
		end
	end)

	local title = frame.TitleText
	title:ClearAllPoints()
	title:SetPoint("LEFT", frame, "TOPLEFT", layout.titleLeft, -30)
	title:SetPoint("RIGHT", frame, "TOPRIGHT", layout.titleRight, -30)
	title:SetHeight(20)
	title:SetFontObject(GameFontHighlight)

	SkinCloseButton(frame.CloseButton)
	frame.CloseButton:ClearAllPoints()
	frame.CloseButton:SetPoint("CENTER", frame, "TOPRIGHT", -42, -31)

	for _, name in ipairs(layout.panels) do
		AddPanelArt(_G[name])
	end
	local patch = _G[layout.patch]:CreateTexture(nil, "ARTWORK")
	patch:SetTexture("Interface\\QuestFrame\\UI-Quest-BotLeftPatch")
	patch:SetSize(128, 64)
	patch:SetPoint("BOTTOMLEFT", 22, 68)

	for _, name in ipairs(layout.scrolls) do
		local scroll = _G[name]
		scroll:SetSize(300, 334)
		scroll:ClearAllPoints()
		scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 23, -81)
		local child = scroll:GetScrollChild()
		if child then
			child:SetSize(300, 334)
		end
	end
	for name, anchor in pairs(layout.buttons) do
		local button = _G[name]
		button:ClearAllPoints()
		button:SetPoint(anchor[1], frame, anchor[1], anchor[2], anchor[3])
	end
end

local bagSkinned = {}

local function SkinBag(frame)
	if bagSkinned[frame] then
		return
	end
	bagSkinned[frame] = true
	local name = frame:GetName()

	frame.NineSlice:SetAlpha(0)
	frame.Bg:SetAlpha(0)
	frame.portrait:SetAlpha(0)
	if frame.portraitFrame then
		frame.portraitFrame:SetAlpha(0)
	end

	local portrait = NewTexture(frame, "BACKGROUND", nil, "TOPLEFT", 7, -5)
	portrait:SetSize(40, 40)
	local top = frame:CreateTexture(name .. "BackgroundTop", "ARTWORK")
	top:SetSize(256, 512)
	top:SetPoint("TOPRIGHT")
	local middle1 = frame:CreateTexture(name .. "BackgroundMiddle1", "ARTWORK")
	middle1:SetSize(256, 512)
	middle1:SetPoint("TOP", top, "BOTTOM")
	local middle2 = frame:CreateTexture(name .. "BackgroundMiddle2", "ARTWORK")
	middle2:SetSize(256, 256)
	middle2:SetPoint("TOP", middle1, "BOTTOM")
	middle2:Hide()
	local bottom = frame:CreateTexture(name .. "BackgroundBottom", "ARTWORK")
	bottom:SetSize(256, 10)
	bottom:SetPoint("TOP", middle1, "BOTTOM")
	frame.ClassicUI = { portrait = portrait, top = top, bottom = bottom, middle = { middle1, middle2 } }

	frame.PortraitButton:SetSize(40, 40)
	frame.PortraitButton:ClearAllPoints()
	frame.PortraitButton:SetPoint("TOPLEFT", 7, -5)

	local title = frame:GetTitleText()
	title:ClearAllPoints()
	title:SetPoint("TOPLEFT", frame, "TOPLEFT", 47, -10)
	title:SetSize(112, 12)
	title:SetFontObject(GameFontHighlight)

	SkinCloseButton(frame.CloseButton)
	frame.CloseButton:ClearAllPoints()
	frame.CloseButton:SetPoint("TOPRIGHT", 0, -1)

	if frame.MoneyFrame and frame.MoneyFrame.Border then
		frame.MoneyFrame.Border:SetAlpha(0)
	end
end

local function SkinTokenFrame()
	local tokens = BackpackTokenFrame
	if not tokens or bagSkinned[tokens] then
		return
	end
	bagSkinned[tokens] = true
	tokens:SetSize(183, 32)
	local background = tokens:CreateTexture(nil, "BACKGROUND")
	background:SetTexture("Interface\\ContainerFrame\\UI-Backpack-TokenFrame")
	background:SetSize(256, 32)
	background:SetPoint("TOPLEFT")
	if tokens.Border then
		tokens.Border:SetAlpha(0)
	end
	for i = 1, MAX_WATCHED_TOKENS or 3 do
		local token = _G["BackpackTokenFrameToken" .. i]
		if token then
			token:ClearAllPoints()
			if i == 1 then
				token:SetPoint("LEFT", 13, 0)
			else
				token:SetPoint("LEFT", _G["BackpackTokenFrameToken" .. (i - 1)], "RIGHT", 2, 0)
			end
		end
	end
end

local function LayoutBag(frame)
	SkinBag(frame)
	local id, size = frame:GetID(), frame:GetBagSize()
	local name = frame:GetName()
	local art = frame.ClassicUI
	local top, bottom = art.top, art.bottom
	local slot1 = _G[name .. "Background1Slot"]
	local rows = ceil(size / BAG_COLUMNS)

	if frame.FilterIcon then
		frame.FilterIcon:Hide()
	end

	if size == 1 then
		slot1:Show()
		top:Hide()
		bottom:Hide()
		for i = 1, BAG_TEXTURE_COUNT do
			art.middle[i]:Hide()
		end
		frame:SetSize(99, 70)
		frame:SetTitle("")
	elseif id == 0 then
		slot1:Hide()
		top:SetTexture("Interface\\ContainerFrame\\UI-BackpackBackground")
		top:SetHeight(256)
		top:SetTexCoord(0, 1, 0, 1)
		top:Show()
		for i = 1, BAG_TEXTURE_COUNT do
			art.middle[i]:Hide()
		end
		bottom:Hide()
		local height = BACKPACK_HEIGHT
		if BackpackTokenFrame and BackpackTokenFrame:IsShown() and BackpackTokenFrame:GetParent() == frame then
			SkinTokenFrame()
			BackpackTokenFrame:ClearAllPoints()
			BackpackTokenFrame:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 9, 0)
			height = height + BACKPACK_TOKENFRAME_HEIGHT
		end
		frame:SetSize(BAG_WIDTH, height)
		if frame.MoneyFrame then
			frame.MoneyFrame:ClearAllPoints()
			frame.MoneyFrame:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -231)
		end
	else
		slot1:Hide()
		top:Show()
		local suffix = ""
		if id > NUM_BAG_SLOTS then
			suffix = "-Bank"
		elseif id == KEYRING_CONTAINER then
			suffix = "-Keyring"
		end
		local file = "Interface\\ContainerFrame\\UI-Bag-Components" .. suffix
		top:SetTexture(file)
		bottom:SetTexture(file)
		bottom:SetTexCoord(0, 1, 0.330078125, 0.349609375)
		for i = 1, BAG_TEXTURE_COUNT do
			art.middle[i]:SetTexture(file)
			art.middle[i]:Hide()
		end

		if size % BAG_COLUMNS == 2 then
			top:SetTexCoord(0, 1, 0.189453125, 0.330078125)
			top:SetHeight(72)
		elseif rows == 1 then
			top:SetTexCoord(0, 1, 0.00390625, 0.16796875)
			top:SetHeight(86)
		else
			top:SetTexCoord(0, 1, 0.00390625, 0.18359375)
			top:SetHeight(94)
		end

		local remainingRows = rows - 1
		local middleHeight = 0
		if rows == 1 then
			bottom:SetPoint("TOP", art.middle[1], "TOP")
		else
			local texCoordOffset = 0.353515625
			local middle
			for i = 1, ceil(remainingRows / BAG_ROWS_IN_TEXTURE) do
				middle = art.middle[i]
				local height
				if remainingRows > BAG_ROWS_IN_TEXTURE then
					height = BAG_ROWS_IN_TEXTURE * BAG_ROW_HEIGHT + texCoordOffset
					remainingRows = remainingRows - BAG_ROWS_IN_TEXTURE
				else
					height = remainingRows * BAG_ROW_HEIGHT - 9
				end
				middle:SetHeight(height)
				middle:SetTexCoord(0, 1, texCoordOffset, height / BAG_TEXTURE_HEIGHT + texCoordOffset)
				middle:Show()
				middleHeight = middleHeight + height
			end
			bottom:SetPoint("TOP", middle, "BOTTOM")
		end
		bottom:Show()
		frame:SetSize(BAG_WIDTH, top:GetHeight() + bottom:GetHeight() + middleHeight)
	end

	if id == KEYRING_CONTAINER then
		SetPortraitToTexture(art.portrait, "Interface\\ContainerFrame\\KeyRing-Bag-Icon")
	elseif id == 0 then
		SetPortraitToTexture(art.portrait, "Interface\\Icons\\INV_Misc_Bag_08")
	else
		SetBagPortraitTexture(art.portrait, id)
	end

	local previous
	for i, button in frame:EnumerateValidItems() do
		button.emptyBackgroundAtlas = nil
		if not button:HasItem() then
			button.icon:Hide()
		end
		button:ClearAllPoints()
		if size == 1 then
			button:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 5)
		elseif i == 1 then
			if id == 0 then
				button:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", -12, -225)
			else
				button:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 9)
			end
		elseif (i - 1) % BAG_COLUMNS == 0 then
			button:SetPoint("BOTTOMRIGHT", frame.Items[i - BAG_COLUMNS], "TOPRIGHT", 0, 4)
		else
			button:SetPoint("BOTTOMRIGHT", previous, "BOTTOMLEFT", -5, 0)
		end
		previous = button
	end
end

local function UpdateBackpackSearch(frame)
	if frame:GetID() ~= 0 or BagItemSearchBox.anchorBag ~= frame then
		return
	end
	BagKeyRingFrame:ClearAllPoints()
	BagKeyRingFrame:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -9, -28)
	BagItemSearchBox:ClearAllPoints()
	if HasKey() then
		BagKeyRingFrame:Show()
		BagItemSearchBox:SetSize(100, 20)
		BagItemSearchBox:SetPoint("RIGHT", BagKeyRingFrame, "LEFT")
	else
		BagKeyRingFrame:Hide()
		BagItemSearchBox:SetSize(130, 20)
		BagItemSearchBox:SetPoint("RIGHT", BagKeyRingFrame, "RIGHT", -6, 0)
	end
end

local function UsingCombinedBags()
	return ContainerFrameSettingsManager:IsUsingCombinedBags() or ContainerFrameSettingsManager:IsUsingCombinedBank()
end

function M:UpdateBags()
	if UsingCombinedBags() then
		return
	end

	local bags = {}
	for _, frame in ipairs(ContainerFrameSettingsManager:GetBagsShown()) do
		if frame ~= ContainerItemExpirationFrame then
			LayoutBag(frame)
			bags[#bags + 1] = frame
		end
	end
	if ContainerFrame1:IsShown() then
		UpdateBackpackSearch(ContainerFrame1)
	end

	local screenWidth = GetScreenWidth()
	local scale, leftLimit = 1, 0
	if BankFrame:IsShown() then
		leftLimit = BankFrame:GetRight() - 25
	end
	local screenHeight, xOffset, yOffset, freeHeight, leftMost, column
	while scale > CONTAINER_SCALE do
		screenHeight = GetScreenHeight() / scale
		xOffset = CONTAINER_OFFSET_X / scale
		yOffset = CONTAINER_OFFSET_Y / scale
		freeHeight = screenHeight - yOffset
		leftMost = screenWidth - xOffset
		column = 1
		for _, frame in ipairs(bags) do
			local height = frame:GetHeight()
			if freeHeight < height then
				column = column + 1
				leftMost = screenWidth - column * BAG_WIDTH * scale - xOffset
				freeHeight = screenHeight - yOffset
			end
			freeHeight = freeHeight - height - VISIBLE_CONTAINER_SPACING
		end
		if leftMost < leftLimit then
			scale = scale - 0.01
		else
			break
		end
	end
	if scale < CONTAINER_SCALE then
		scale = CONTAINER_SCALE
	end

	screenHeight = GetScreenHeight() / scale
	xOffset = CONTAINER_OFFSET_X / scale
	yOffset = CONTAINER_OFFSET_Y / scale
	freeHeight = screenHeight - yOffset
	column = 0
	for index, frame in ipairs(bags) do
		frame:SetScale(scale)
		frame:ClearAllPoints()
		if index == 1 then
			frame:SetPoint("BOTTOMRIGHT", frame:GetParent(), "BOTTOMRIGHT", -xOffset, yOffset)
		elseif freeHeight < frame:GetHeight() then
			column = column + 1
			freeHeight = screenHeight - yOffset
			frame:SetPoint("BOTTOMRIGHT", frame:GetParent(), "BOTTOMRIGHT", -(column * BAG_WIDTH) - xOffset, yOffset + 2)
		else
			frame:SetPoint("BOTTOMRIGHT", bags[index - 1], "TOPRIGHT", 0, 0)
		end
		freeHeight = freeHeight - frame:GetHeight() - VISIBLE_CONTAINER_SPACING
	end

	if ContainerItemExpirationFrame:IsShown() then
		ContainerItemExpirationFrame:ClearAllPoints()
		ContainerItemExpirationFrame:SetPoint("BOTTOMRIGHT", -((column + 1) * BAG_WIDTH) - xOffset, yOffset + 2)
	end
end

function M:EnableBags()
	if UsingCombinedBags() then
		ContainerFrameSettingsManager:OnCombinedBagSettingChanged(false, false)
	end
	self:SecureHook("UpdateContainerFrameAnchors", "UpdateBags")
	self:SecureHook(ContainerFrame1, "UpdateSearchBox", UpdateBackpackSearch)
	self:UpdateBags()
end

function M:ResizeSpellBook()
	if InCombatLockdown() then
		self:RegisterEvent("PLAYER_REGEN_ENABLED", "ResizeSpellBook")
		return
	end
	self:UnregisterEvent("PLAYER_REGEN_ENABLED")
	SpellBookFrame:SetSize(550, 525)
end

function M:EnablePanels()
	self:SecureHook("PanelTemplates_TabResize", TabResized)
	for _, name in ipairs(PORTRAIT_PANELS) do
		SkinPanel(_G[name], false)
	end
	for _, name in ipairs(BUTTON_PANELS) do
		SkinPanel(_G[name], true)
	end
	for name, layout in pairs(NPC_FRAMES) do
		SkinNPCFrame(_G[name], layout)
	end
	for _, name in ipairs(NINESLICE_PANELS) do
		local frame = _G[name]
		skinned[frame] = true
		frame:SetBorder("PortraitFrameTemplate")
		SkinCloseButton(frame.CloseButton)
		frame.CloseButton:ClearAllPoints()
		frame.CloseButton:SetPoint("TOPRIGHT", 5.6, 5)
	end
	SkinBookTabs()
	for frame in pairs(skinned) do
		SkinTabs(frame)
	end
	for _, tab in ipairs(FriendsTabHeader.TabSystem.tabs) do
		SkinTopTab(tab)
	end
	self:ResizeSpellBook()
	CharacterFrameTab1:ClearAllPoints()
	CharacterFrameTab1:SetPoint("BOTTOMLEFT", CharacterFrame, "BOTTOMLEFT", 0, -30)
	self:SecureHook("PetPaperDollFrame_UpdateIsAvailable", function() AnchorTabs(CharacterFrame) end)
	self:SecureHook("ButtonFrameTemplateMinimizable_HidePortrait", UpdatePortraitState)
	self:SecureHook("ButtonFrameTemplateMinimizable_ShowPortrait", UpdatePortraitState)

	local inset = CharacterFrame.Inset
	if inset and inset.Bg then
		inset.Bg:SetTexture("Interface\\FrameGeneral\\UI-Background-Marble")
		inset.Bg:SetTexCoord(0, 1, 0, 1)
		inset.Bg:SetHorizTile(true)
		inset.Bg:SetVertTile(true)
	end
end

function M:OnInitialize()
	self.db = ClassicUI.db:RegisterNamespace(self:GetName(), defaults)
end

function M:OnEnable()
	if self.db.profile.panels then
		self:EnablePanels()
	end
	if self.db.profile.bags then
		self:EnableBags()
	end
end

M.options = {
	type = "group",
	name = M.displayName,
	get = function(info) return M.db.profile[info[#info]] end,
	set = function(info, value)
		M.db.profile[info[#info]] = value
		StaticPopup_Show("CLASSICUI_RELOAD")
	end,
	args = {
		panels = {
			type = "toggle",
			name = L["Classic window frames"],
			desc = L["CLASSICUI_WINDOWS_PANELS_DESC"],
			width = "full",
			order = 1,
		},
		bags = {
			type = "toggle",
			name = L["Classic bags"],
			desc = L["CLASSICUI_WINDOWS_BAGS_DESC"],
			width = "full",
			order = 2,
		},
	},
}
