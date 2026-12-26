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

local SCROLL_FILE = "Interface\\Buttons\\UI-ScrollBar-"
local SCROLL_TRACK_FILE = "Interface\\PaperDollInfoFrame\\UI-Character-ScrollBar"
local KNOB_HEIGHT = 24

local SCROLL_BARS = {
	ReputationListScrollFrameScrollBar = { 6, -16, 16 },
	WhoListScrollFrameScrollBar = { 6, -16, 16 },
	TokenFrameContainerScrollBar = { 0, -12, 11, hybrid = true, track = true },
	QuestLogScrollFrameScrollBar = { 0, -13, 14, hybrid = true },
	QuestLogDetailScrollFrameScrollBar = { 6, -13, 16 },
	GossipGreetingScrollFrameScrollBar = { 6, -16, 16 },
	QuestGreetingScrollFrameScrollBar = { 6, -16, 16 },
	QuestDetailScrollFrameScrollBar = { 6, -16, 16 },
	QuestProgressScrollFrameScrollBar = { 6, -16, 16 },
	QuestRewardScrollFrameScrollBar = { 6, -16, 16 },
}

local function SkinScrollButton(button, direction)
	local file = SCROLL_FILE .. "Scroll" .. direction .. "Button-"
	button:SetSize(18, 16)
	button:SetNormalTexture(file .. "Up")
	button:SetPushedTexture(file .. "Down")
	button:SetDisabledTexture(file .. "Disabled")
	button:SetHighlightTexture(file .. "Highlight", "ADD")
	for _, texture in ipairs({ button:GetNormalTexture(), button:GetPushedTexture(), button:GetDisabledTexture(), button:GetHighlightTexture() }) do
		texture:SetTexCoord(0.2, 0.8, 0.25, 0.75)
		texture:ClearAllPoints()
		texture:SetAllPoints()
	end
	if button.Texture then
		button.Texture:SetAlpha(0)
	end
end

local function SetKnob(texture)
	texture:SetTexture(SCROLL_FILE .. "Knob")
	texture:SetTexCoord(0.2, 0.8, 0.125, 0.875)
	texture:SetSize(18, KNOB_HEIGHT)
end

local function SetTrackPiece(texture, left, right, top, bottom)
	texture:SetTexture(SCROLL_TRACK_FILE)
	texture:SetTexCoord(left, right, top, bottom)
	texture:SetHorizTile(false)
	texture:SetVertTile(false)
end

local function SkinSliderScrollBar(bar, layout)
	for _, key in ipairs({ "ThumbTextureTop", "ThumbTextureMiddle", "ThumbTextureBottom" }) do
		bar[key]:SetAlpha(0)
	end
	if layout.track then
		SetTrackPiece(bar.Top, 0, 0.484375, 0, 0.2)
		bar.Top:SetSize(27, 48)
		bar.Top:SetPoint("TOPLEFT", -4, 17)
		SetTrackPiece(bar.Bottom, 0.515625, 1, 0.1440625, 0.4140625)
		bar.Bottom:SetSize(27, 64)
		bar.Bottom:SetPoint("BOTTOMLEFT", -4, -15)
		SetTrackPiece(bar.Middle, 0, 0.484375, 0.1640625, 1)
	else
		bar.Top:SetAlpha(0)
		bar.Middle:SetAlpha(0)
		bar.Bottom:SetAlpha(0)
	end
	local thumb = bar:GetThumbTexture()
	SetKnob(thumb)
	M:SecureHook(bar, "UpdateThumbSize", function() thumb:SetHeight(KNOB_HEIGHT) end)

	local offset = layout.hybrid and 2 or 0
	SkinScrollButton(bar.ScrollUpButton, "Up")
	bar.ScrollUpButton:ClearAllPoints()
	bar.ScrollUpButton:SetPoint("BOTTOM", bar, "TOP", 0, -offset)
	SkinScrollButton(bar.ScrollDownButton, "Down")
	bar.ScrollDownButton:ClearAllPoints()
	bar.ScrollDownButton:SetPoint("TOP", bar, "BOTTOM", 0, offset)
	bar:SetWidth(layout.hybrid and 20 or 16)
end

local function UpdateMinimalKnob(bar)
	local thumb, track = bar:GetThumb(), bar:GetTrack()
	thumb:SetHeight(KNOB_HEIGHT)
	thumb:SetPoint("TOP", track, "TOP", 0, -(track:GetHeight() - KNOB_HEIGHT) * bar:GetScrollPercentage())
end

local function SkinMinimalScrollBar(bar, layout)
	local track, thumb = bar:GetTrack(), bar:GetThumb()
	track.Begin:SetAlpha(0)
	track.Middle:SetAlpha(0)
	track.End:SetAlpha(0)
	thumb.Begin:SetAlpha(0)
	thumb.Middle:SetAlpha(0)
	thumb.End:SetAlpha(0)
	thumb:SetWidth(18)
	local knob = thumb:CreateTexture(nil, "ARTWORK")
	SetKnob(knob)
	knob:SetAllPoints()

	bar:SetWidth(16)
	track:SetWidth(16)
	track:ClearAllPoints()
	track:SetPoint("TOP", 0, -16)
	track:SetPoint("BOTTOM", 0, 16)
	SkinScrollButton(bar.Back, "Up")
	SkinScrollButton(bar.Forward, "Down")

	local scrollFrame = bar:GetParent()
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", layout[1], layout[2] + 16)
	bar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", layout[1], layout[3] - 16)

	M:SecureHook(bar, "Update", UpdateMinimalKnob)
	track:HookScript("OnSizeChanged", function() UpdateMinimalKnob(bar) end)
	UpdateMinimalKnob(bar)
end

local function SkinScrollBars()
	for name, layout in pairs(SCROLL_BARS) do
		local bar = _G[name]
		if bar then
			if bar.GetThumb then
				SkinMinimalScrollBar(bar, layout)
			else
				SkinSliderScrollBar(bar, layout)
				local scrollFrame = bar:GetParent()
				bar:ClearAllPoints()
				bar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", layout[1], layout[2])
				bar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", layout[1], layout[3])
			end
		end
	end
end

local function SetExpandTexture(button, collapsed)
	local file = collapsed and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up"
	button:SetNormalTexture(file)
	button:SetPushedTexture(file)
	for _, texture in ipairs({ button:GetNormalTexture(), button:GetPushedTexture(), button:GetHighlightTexture() }) do
		texture:SetTexCoord(0, 1, 0, 1)
		texture:SetSize(16, 16)
		texture:ClearAllPoints()
		texture:SetPoint("LEFT", 3, 0)
	end
end

local function GetInsetBottomOffset(inset)
	for i = 1, inset:GetNumPoints() do
		local point, _, _, _, y = inset:GetPoint(i)
		if point == "BOTTOMRIGHT" then
			return y
		end
	end
end

local panelArt = {}

local function UpdatePortraitState(frame)
	local art = panelArt[frame]
	if not art then
		return
	end
	local shown = frame.portrait and frame.portrait:IsShown()
	art.ring:SetShown(shown)
	art.topLeft:SetShown(not shown)
	if shown then
		art.top:SetPoint("TOPLEFT", art.ring, "TOPRIGHT", 0, -10)
		art.left:SetPoint("TOPLEFT", art.ring, "BOTTOMLEFT", 8, 0)
	else
		art.top:SetPoint("TOPLEFT", art.topLeft, "TOPRIGHT", 0, 0)
		art.left:SetPoint("TOPLEFT", art.topLeft, "BOTTOMLEFT", 0, 0)
	end
	art.streaks:ClearAllPoints()
	art.streaks:SetPoint("TOPLEFT", shown and 50 or 0, -21)
	art.streaks:SetPoint("TOPRIGHT", -2, -21)
end

local function SetButtonBarShown(frame, shown)
	local art = panelArt[frame]
	if art and art.btnLeft then
		art.btnLeft:SetShown(shown)
		art.btnRight:SetShown(shown)
		art.btnBottom:SetShown(shown)
	end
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

	local art = { ring = ring, topLeft = topLeft, top = top, left = left, streaks = streaks }
	panelArt[frame] = art

	if hasButtonBar then
		local btnLeft = NewTexture(frame, "OVERLAY", "UI-Frame-BtnCornerLeft", "BOTTOMLEFT", -2, -1)
		local btnRight = NewTexture(frame, "OVERLAY", "UI-Frame-BtnCornerRight", "BOTTOMRIGHT", 0, -1)
		local btnBottom = NewTexture(frame, "OVERLAY", "_UI-Frame-BtnBotTile", "BOTTOMLEFT", btnLeft, "BOTTOMRIGHT", 0, 3)
		btnBottom:SetPoint("BOTTOMRIGHT", btnRight, "BOTTOMLEFT")
		art.btnLeft, art.btnRight, art.btnBottom = btnLeft, btnRight, btnBottom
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

local function PlaceBookTabText(tab)
	if bookTabs[tab] then
		tab.Text:SetPoint("CENTER", tab, "CENTER", 0, 3)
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
		PlaceBookTabText(tab)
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
	if not panel then
		return
	end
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
	if topLeft then
		topLeft:ClearAllPoints()
		topLeft:SetPoint("TOPLEFT", 21, -75)
		topLeft:SetSize(239, 241)
	end
	local topRight = _G[name .. "MaterialTopRight"]
	if topRight then topRight:SetSize(64, 241) end
	local botLeft = _G[name .. "MaterialBotLeft"]
	if botLeft then botLeft:SetSize(239, 128) end
	local botRight = _G[name .. "MaterialBotRight"]
	if botRight then botRight:SetSize(64, 128) end
end

local function SkinNPCFrame(frame, layout)
	if not frame or skinned[frame] then
		return
	end
	skinned[frame] = true
	frame:SetSize(384, 512)
	frame:SetHitRectInsets(0, 30, 0, 70)
	if frame.NineSlice then frame.NineSlice:SetAlpha(0) end
	if frame.Bg then frame.Bg:SetAlpha(0) end
	if frame.TopTileStreaks then frame.TopTileStreaks:SetAlpha(0) end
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
	if frame.portrait then
		frame.portrait:SetAlpha(0)
	end
	M:SecureHook(layout.portraitHook, function()
		if UnitExists(layout.unit) then
			SetPortraitTexture(portrait, layout.unit)
		else
			portrait:SetTexture("Interface\\QuestFrame\\UI-QuestLog-BookIcon")
		end
	end)

	local title = frame.TitleText
	if title then
		title:ClearAllPoints()
		title:SetPoint("LEFT", frame, "TOPLEFT", layout.titleLeft, -30)
		title:SetPoint("RIGHT", frame, "TOPRIGHT", layout.titleRight, -30)
		title:SetHeight(20)
		title:SetFontObject(GameFontHighlight)
	end

	if frame.CloseButton then
		SkinCloseButton(frame.CloseButton)
		frame.CloseButton:ClearAllPoints()
		frame.CloseButton:SetPoint("CENTER", frame, "TOPRIGHT", -42, -31)
	end

	for _, name in ipairs(layout.panels) do
		AddPanelArt(_G[name])
	end
	local patchFrame = _G[layout.patch]
	if patchFrame then
		local patch = patchFrame:CreateTexture(nil, "ARTWORK")
		patch:SetTexture("Interface\\QuestFrame\\UI-Quest-BotLeftPatch")
		patch:SetSize(128, 64)
		patch:SetPoint("BOTTOMLEFT", 22, 68)
	end

	for _, name in ipairs(layout.scrolls) do
		local scroll = _G[name]
		if scroll then
			scroll:SetSize(300, 334)
			scroll:ClearAllPoints()
			scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 23, -81)
			local child = scroll:GetScrollChild()
			if child then
				child:SetSize(300, 334)
			end
		end
	end
	for name, anchor in pairs(layout.buttons) do
		local button = _G[name]
		if button then
			button:ClearAllPoints()
			button:SetPoint(anchor[1], frame, anchor[1], anchor[2], anchor[3])
		end
	end
end

local aligning

local function AlignNPCFrame(frame, point, relativeTo, relativePoint, x, y)
	local layout = UIPanelWindows[frame:GetName()]
	if aligning or not layout or point ~= "TOPLEFT" or relativePoint ~= "TOPLEFT" or (relativeTo ~= "UIParent" and relativeTo ~= UIParent) then
		return
	end
	aligning = true
	frame:SetPoint(point, relativeTo, relativePoint, x - (tonumber(layout.xOffset) or 0), y - (tonumber(layout.yOffset) or 0))
	aligning = nil
end

local REPUTATION_LINES = "Interface\\PaperDollInfoFrame\\UI-Character-ReputationLines"
local reputationLines = {}

local function GetReputationLines(row)
	local lines = reputationLines[row]
	if not lines then
		local left = row:CreateTexture(nil, "OVERLAY")
		left:SetTexture(REPUTATION_LINES)
		left:SetHeight(2)
		left:SetHorizTile(true)
		local bottom = row:CreateTexture(nil, "OVERLAY")
		bottom:SetTexture(REPUTATION_LINES)
		bottom:SetWidth(2)
		bottom:SetHorizTile(true)
		bottom:SetPoint("TOP", row.ExpandOrCollapseButton, "CENTER", 5, 0)
		lines = { left = left, bottom = bottom }
		reputationLines[row] = lines
	end
	return lines
end

local function DrawVerticalLine(texture, rows)
	if not texture then
		return
	end
	if texture == ReputationFrameTopTreeTexture or texture == ReputationFrameTopTreeTexture2 then
		if ReputationBar_DrawVerticalLine then
			ReputationBar_DrawVerticalLine(texture, rows)
		end
		return
	end
	local height = rows * REPUTATIONFRAME_ROWSPACING
	texture:SetHeight(height)
	-- Rotated coords: only horizontal wrap repeats the dots on a Lua-created texture.
	texture:SetTexCoord(0, 0, height / 2, 0, 0, 0.25, height / 2, 0.25)
	texture:Show()
end

local function UpdateReputation()
	if not ReputationBar_DrawHorizontalLine or not ReputationBar_DrawVerticalLine or not ReputationFrameTopTreeTexture or not ReputationFrameTopTreeTexture2 then
		return
	end
	local offset = FauxScrollFrame_GetOffset(ReputationListScrollFrame)
	local numFactions = GetNumFactions()
	local parent, parentRows, child, childRows = ReputationFrameTopTreeTexture, 0, ReputationFrameTopTreeTexture2, 0
	for i = 1, NUM_FACTIONS_DISPLAYED do
		local index = offset + i
		if index > numFactions then
			break
		end
		local row = _G["ReputationBar" .. i]
		local button = row.ExpandOrCollapseButton
		local lines = GetReputationLines(row)
		local _, _, _, _, _, _, _, _, isHeader, isCollapsed, _, _, isChild = GetFactionInfo(index)
		row.HeaderButton:Hide()
		lines.left:Hide()
		lines.bottom:Hide()
		if isHeader then
			button:Show()
			SetExpandTexture(button, isCollapsed)
		end
		if isHeader and not isChild then
			if parentRows == 0 then
				parent:Hide()
			end
			parent, parentRows = lines.bottom, 0
		elseif isHeader then
			ReputationBar_DrawHorizontalLine(lines.left, 11, button)
			if childRows == 0 then
				child:Hide()
			end
			child, childRows = lines.bottom, 0
			parentRows = parentRows + 1
			DrawVerticalLine(parent, parentRows)
		elseif isChild then
			ReputationBar_DrawHorizontalLine(lines.left, 11, row.Background)
			parentRows, childRows = parentRows + 1, childRows + 1
			DrawVerticalLine(child, childRows)
		else
			ReputationBar_DrawHorizontalLine(lines.left, 13, row.Background)
			parentRows = parentRows + 1
			DrawVerticalLine(parent, parentRows)
		end
	end
	for index = offset + NUM_FACTIONS_DISPLAYED + 1, numFactions do
		local _, _, _, _, _, _, _, _, isHeader, _, _, _, isChild = GetFactionInfo(index)
		if isHeader and not isChild then
			break
		elseif isHeader or not isChild then
			DrawVerticalLine(parent, parentRows + 1)
		else
			DrawVerticalLine(child, childRows + 1)
		end
		break
	end
end

local function SkinReputation()
	ReputationListScrollFrame:SetWidth(310)
	ReputationBar1:SetPoint("TOPRIGHT", ReputationFrame, "TOPRIGHT", -40, -68)
	for i = 1, NUM_FACTIONS_DISPLAYED do
		local button = _G["ReputationBar" .. i].ExpandOrCollapseButton
		button:SetSize(13, 13)
		button:SetHitRectInsets(1, -4, -2, -2)
	end
	local scrollFrame = ReputationListScrollFrame
	local top = NewTexture(scrollFrame, "BACKGROUND", nil, "TOPLEFT", scrollFrame, "TOPRIGHT", -2, 5)
	SetTrackPiece(top, 0, 0.484375, 0, 1)
	top:SetSize(31, 256)
	local bottom = NewTexture(scrollFrame, "BACKGROUND", nil, "BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", -2, -4)
	SetTrackPiece(bottom, 0.515625, 1, 0, 0.421875)
	bottom:SetSize(31, 108)
	M:SecureHook("ReputationFrame_Update", UpdateReputation)
end

local tokenArt = {}

local function SkinTokenButton(button, index)
	local header = button.HeaderButton
	for _, key in ipairs({ "Left", "Middle", "Right", "HighlightLeft", "HighlightMiddle", "HighlightRight" }) do
		header[key]:SetAlpha(0)
	end
	local file = "Interface\\TokenFrame\\UI-TokenFrame-CategoryButton"
	local right = NewTexture(header, "BORDER", nil, "RIGHT")
	right:SetTexture(file)
	right:SetTexCoord(0, 0.14453125, 0.296875, 0.578125)
	right:SetSize(37, 18)
	local left = NewTexture(header, "BORDER", nil, "LEFT")
	left:SetPoint("RIGHT", right, "LEFT")
	left:SetTexture(file)
	left:SetTexCoord(0, 1, 0, 0.28125)
	left:SetHeight(18)
	local highlight = NewTexture(header, "HIGHLIGHT", nil, "TOPLEFT", 3, -2)
	highlight:SetPoint("BOTTOMRIGHT", -3, 2)
	highlight:SetTexture(file)
	highlight:SetTexCoord(0, 1, 0.609375, 0.796875)
	highlight:SetBlendMode("ADD")
	local icon = NewTexture(header, "ARTWORK", nil, "RIGHT", -8, 0)
	icon:SetTexture("Interface\\Buttons\\UI-PlusMinus-Buttons")
	icon:SetSize(7, 7)
	header.Name:ClearAllPoints()
	header.Name:SetPoint("CENTER")
	header.Name:SetJustifyH("CENTER")
	header.Name:SetFontObject(GameFontNormal)
	if index % 2 == 0 then
		local stripe = button:CreateTexture(nil, "BACKGROUND")
		stripe:SetAllPoints()
		stripe:SetTexture(1, 1, 1, 0.08)
	end
	tokenArt[button] = icon
	return icon
end

local function UpdateTokenHeaders()
	for i, button in ipairs(TokenFrameContainer.buttons) do
		local icon = tokenArt[button] or SkinTokenButton(button, i)
		if button.isExpanded then
			icon:SetTexCoord(0.5625, 1, 0, 0.4375)
		else
			icon:SetTexCoord(0, 0.4375, 0, 0.4375)
		end
	end
end

local function UpdateQuestLogHeaders()
	for _, button in ipairs(QuestLogScrollFrame.buttons) do
		local _, _, _, _, isHeader, isCollapsed = GetQuestLogTitle(button:GetID())
		if isHeader and button:IsShown() then
			SetExpandTexture(button, isCollapsed)
		end
	end
end

local function UpdateHybridLists(scrollFrame)
	if scrollFrame == TokenFrameContainer then
		UpdateTokenHeaders()
	elseif scrollFrame == QuestLogScrollFrame then
		UpdateQuestLogHeaders()
	end
end

local bagSkinned = {}

local function HideEmptyIcons(frame)
	for _, button in frame:EnumerateValidItems() do
		if not button:HasItem() and button.icon then
			button.icon:Hide()
		end
	end
end

local function SkinBag(frame)
	if bagSkinned[frame] then
		return
	end
	local name = frame:GetName()

	if frame.NineSlice then frame.NineSlice:SetAlpha(0) end
	if frame.Bg then frame.Bg:SetAlpha(0) end
	if frame.portrait then frame.portrait:SetAlpha(0) end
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
	bagSkinned[frame] = { portrait = portrait, top = top, bottom = bottom, middle = { middle1, middle2 } }
	M:SecureHook(frame, "UpdateItems", HideEmptyIcons)

	if frame.PortraitButton then
		frame.PortraitButton:SetSize(40, 40)
		frame.PortraitButton:ClearAllPoints()
		frame.PortraitButton:SetPoint("TOPLEFT", 7, -5)
	end

	local title = frame.GetTitleText and frame:GetTitleText()
	if title then
		title:ClearAllPoints()
		title:SetPoint("TOPLEFT", frame, "TOPLEFT", 47, -10)
		title:SetSize(112, 12)
		title:SetFontObject(GameFontHighlight)
	end

	if frame.CloseButton then
		SkinCloseButton(frame.CloseButton)
		frame.CloseButton:ClearAllPoints()
		frame.CloseButton:SetPoint("TOPRIGHT", 0, -1)
	end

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
	local art = bagSkinned[frame]
	local top, bottom = art.top, art.bottom
	local slot1 = _G[name .. "Background1Slot"]
	if not slot1 then
		return
	end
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

	HideEmptyIcons(frame)
	local previous
	for i, button in frame:EnumerateValidItems() do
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
	BagItemAutoSortButton:Hide()
	BagExpirationItemButton:SetPoint("RIGHT", frame.CloseButton, "LEFT", 3, 0)
	if not BagKeyRingFrame then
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
	for i = 1, NUM_CONTAINER_FRAMES do
		local frame = _G["ContainerFrame" .. i]
		if frame and frame:IsShown() then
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
		local frame = _G[name]
		if frame then
			SkinNPCFrame(frame, layout)
			self:SecureHook(frame, "SetPoint", AlignNPCFrame)
		end
	end
	SkinScrollBars()
	SkinReputation()
	self:SecureHook("HybridScrollFrame_Update", UpdateHybridLists)
	for _, name in ipairs(NINESLICE_PANELS) do
		local frame = _G[name]
		if frame and frame.CloseButton then
			skinned[frame] = true
			if frame.SetBorder then
				frame:SetBorder("PortraitFrameTemplate")
			end
			SkinCloseButton(frame.CloseButton)
			frame.CloseButton:ClearAllPoints()
			frame.CloseButton:SetPoint("TOPRIGHT", 5.6, 5)
		end
	end
	SkinBookTabs()
	for frame in pairs(skinned) do
		SkinTabs(frame)
	end
	if FriendsTabHeader and FriendsTabHeader.TabSystem and FriendsTabHeader.TabSystem.tabs then
		for _, tab in ipairs(FriendsTabHeader.TabSystem.tabs) do
			SkinTopTab(tab)
		end
	end
	self:ResizeSpellBook()
	if CharacterFrameTab1 and CharacterFrame then
		CharacterFrameTab1:ClearAllPoints()
		CharacterFrameTab1:SetPoint("BOTTOMLEFT", CharacterFrame, "BOTTOMLEFT", 0, -30)
	end
	self:SecureHook("PetPaperDollFrame_UpdateIsAvailable", function() AnchorTabs(CharacterFrame) end)
	for _, name in ipairs({ "ButtonFrameTemplate_HidePortrait", "ButtonFrameTemplate_ShowPortrait", "ButtonFrameTemplateMinimizable_HidePortrait", "ButtonFrameTemplateMinimizable_ShowPortrait" }) do
		self:SecureHook(name, UpdatePortraitState)
	end
	self:SecureHook("ButtonFrameTemplate_HideButtonBar", function(frame) SetButtonBarShown(frame, false) end)
	self:SecureHook("ButtonFrameTemplate_ShowButtonBar", function(frame) SetButtonBarShown(frame, true) end)
	for _, name in ipairs({ "PanelTemplates_SelectTab", "PanelTemplates_DeselectTab", "PanelTemplates_SetDisabledTabState" }) do
		self:SecureHook(name, PlaceBookTabText)
	end

	local inset = CharacterFrame and CharacterFrame.Inset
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
