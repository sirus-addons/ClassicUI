local L = LibStub("AceLocale-3.0"):GetLocale("ClassicUI")
local M = ClassicUI:NewModule("Minimap")
M.displayName = L["Minimap"]

local MINIMAP = "Interface\\Minimap\\"
local HIGHLIGHT = MINIMAP .. "UI-Minimap-ZoomButton-Highlight"
local TRACKING_BORDER = MINIMAP .. "MiniMap-TrackingBorder"

local function SetTex(tex, file, left, right, top, bottom)
	tex:SetTexture(file)
	tex:SetTexCoord(left or 0, right or 1, top or 0, bottom or 1)
	tex:SetDesaturated(false)
end

local function Place(frame, point, relativeTo, relativePoint, x, y)
	frame:ClearAllPoints()
	frame:SetPoint(point, relativeTo, relativePoint, x, y)
end

local function SetHighlight(button)
	button:SetHighlightTexture(HIGHLIGHT)
	local tex = button:GetHighlightTexture()
	tex:SetTexCoord(0, 1, 0, 1)
	tex:SetBlendMode("ADD")
end

local function NewTexture(parent, name, layer, file, width, height, x, y)
	local tex = (name and _G[name]) or parent:CreateTexture(name, layer)
	tex:SetTexture(file)
	tex:SetSize(width, height)
	Place(tex, "TOPLEFT", parent, "TOPLEFT", x or 0, y or 0)
	return tex
end

function M:ApplyLayout()
	MinimapCluster:SetSize(192, 192)
	MinimapCluster.MinimapContainer:SetScale(1)

	Place(MinimapBorderTop, "TOPRIGHT", MinimapCluster, "TOPRIGHT", 0, 0)
	MinimapBorderTop:SetSize(192, 32)

	Place(MinimapZoneTextButton, "CENTER", MinimapCluster, "CENTER", 7, 83)

	Place(Minimap, "CENTER", MinimapCluster, "TOP", 9, -92)
	Place(MinimapBackdrop, "CENTER", MinimapCluster, "CENTER", 0, -20)

	Place(MiniMapMailFrame, "TOPRIGHT", Minimap, "TOPRIGHT", 21, -53)
	MiniMapMailFrame:SetFrameLevel(Minimap:GetFrameLevel() + 2)

	Place(MiniMapInstanceDifficulty, "TOPLEFT", MinimapCluster, "TOPLEFT", 22, -17)

	self:UpdateRightContainer()
end

function M:SetupCluster()
	for _, region in ipairs({ MinimapBorderTop:GetRegions() }) do
		region:Hide()
	end
	local top = MinimapBorderTop:CreateTexture(nil, "ARTWORK")
	top:SetAllPoints()
	SetTex(top, MINIMAP .. "UI-Minimap-Border", 0.25, 1, 0, 0.125)

	MinimapZoneTextButton:SetSize(150, 12)
	MinimapZoneText:SetSize(150, 12)
	MinimapZoneText:SetJustifyH("CENTER")
	Place(MinimapZoneText, "CENTER", MinimapZoneTextButton, "TOP", 0, -5)

	Minimap:SetSize(140, 140)
	if SetMinimapPOIArrowScale and GetMinimapPOIArrowScaleDefault then
		SetMinimapPOIArrowScale(GetMinimapPOIArrowScaleDefault())
	end

	MinimapBackdrop:SetSize(192, 192)
	MinimapBorder:SetParent(MinimapBackdrop)
	MinimapBorder:SetDrawLayer("ARTWORK")
	MinimapBorder:ClearAllPoints()
	MinimapBorder:SetAllPoints(MinimapBackdrop)
	SetTex(MinimapBorder, MINIMAP .. "UI-Minimap-Border", 0.25, 1, 0.125, 0.875)
	MinimapBorder:Show()

	SetTex(MinimapNorthTag, MINIMAP .. "CompassNorthTag")
	MinimapNorthTag:SetSize(16, 16)
	Place(MinimapNorthTag, "CENTER", Minimap, "CENTER", 0, 67)

	SetTex(MinimapCompassTexture, MINIMAP .. "CompassRing")
	MinimapCompassTexture:SetDrawLayer("OVERLAY")
	MinimapCompassTexture:SetSize(365, 365)
	Place(MinimapCompassTexture, "CENTER", Minimap, "CENTER", -2, 0)
end

function M:UpdateRotation()
	local rotate = GetCVar("rotateMinimap") == "1"
	MinimapCompassTexture:SetShown(rotate)
	MinimapNorthTag:SetShown(not rotate)
end

function M:SetupZoom()
	for button, info in pairs({ [MinimapZoomIn] = { "ZoomIn", 71, -20 }, [MinimapZoomOut] = { "ZoomOut", 51, -39 } }) do
		button:SetParent(MinimapBackdrop)
		button:SetSize(32, 32)
		Place(button, "CENTER", MinimapBackdrop, "CENTER", info[2], info[3])
		button:SetHitRectInsets(4, 4, 2, 6)
		SetTex(button:GetNormalTexture(), MINIMAP .. "UI-Minimap-" .. info[1] .. "Button-Up")
		SetTex(button:GetPushedTexture(), MINIMAP .. "UI-Minimap-" .. info[1] .. "Button-Down")
		SetTex(button:GetDisabledTexture(), MINIMAP .. "UI-Minimap-" .. info[1] .. "Button-Disabled")
		SetHighlight(button)
		button:Show()
	end
	self:SecureHookScript(Minimap, "OnLeave", function()
		MinimapZoomIn:Show()
		MinimapZoomOut:Show()
	end)
end

local worldMapTooltip

local function WorldMapButtonTooltip()
	worldMapTooltip = MicroButtonTooltipText(WORLDMAP_BUTTON, "TOGGLEWORLDMAP")
end

function M:SetupWorldMapButton()
	local button = MiniMapWorldMapButton
	button:SetSize(33, 33)
	Place(button, "TOPRIGHT", MinimapBackdrop, "TOPRIGHT", -21, -1)
	local icon = NewTexture(button, "MiniMapWorldMapButtonIcon", "BORDER", "Interface\\WorldMap\\UI-World-Icon", 20, 20)
	Place(icon, "CENTER", button, "CENTER", -2, 2)
	NewTexture(button, "MiniMapWorldBorder", "OVERLAY", TRACKING_BORDER, 52, 52)
	SetHighlight(button)

	WorldMapButtonTooltip()
	button:RegisterEvent("UPDATE_BINDINGS")
	button:SetScript("OnEvent", WorldMapButtonTooltip)
	button:SetScript("OnEnter", function(self)
		GameTooltip_AddNewbieTip(self, worldMapTooltip, 1.0, 1.0, 1.0, NEWBIE_TOOLTIP_WORLDMAP)
	end)
	button:SetScript("OnLeave", GameTooltip_Hide)
	button:SetScript("OnClick", function()
		-- The map window is protected: an addon cannot toggle it in combat.
		if InCombatLockdown() then
			UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.1, 0.1)
			return
		end
		ToggleFrame(WorldMapFrame)
	end)
	button:SetScript("OnMouseDown", MinimapButton_OnMouseDown)
	button:SetScript("OnMouseUp", MinimapButton_OnMouseUp)
	button:SetScript("OnHide", function(self)
		if self.isDown then
			MinimapButton_OnMouseUp(self)
		end
	end)
	button:Show()
end

function M:SetupTracking()
	MiniMapTracking:SetParent(MinimapBackdrop)
	MiniMapTracking:SetSize(32, 32)
	Place(MiniMapTracking, "TOPLEFT", MinimapBackdrop, "TOPLEFT", 13, -40)

	if MiniMapTrackingBackground then
		SetTex(MiniMapTrackingBackground, MINIMAP .. "UI-Minimap-Background")
		MiniMapTrackingBackground:SetSize(25, 25)
		Place(MiniMapTrackingBackground, "TOPLEFT", MiniMapTracking, "TOPLEFT", 2, -4)
		MiniMapTrackingBackground:SetVertexColor(1, 1, 1, 0.6)
	end

	if MiniMapTrackingIcon then
		MiniMapTrackingIcon:SetSize(20, 20)
		Place(MiniMapTrackingIcon, "TOPLEFT", MiniMapTracking, "TOPLEFT", 6, -6)
		local overlay = MiniMapTrackingIconOverlay or MiniMapTracking:CreateTexture("MiniMapTrackingIconOverlay", "OVERLAY")
		overlay:SetAllPoints(MiniMapTrackingIcon)
		overlay:SetTexture(0, 0, 0, 0.5)
		overlay:Hide()
	end

	local button = MiniMapTrackingButton
	if button then
		button:SetSize(32, 32)
		Place(button, "TOPLEFT", MiniMapTracking, "TOPLEFT", 0, 0)
		NewTexture(button, "MiniMapTrackingButtonBorder", "BORDER", TRACKING_BORDER, 54, 54)
		if MiniMapTrackingButtonShine then
			MiniMapTrackingButtonShine:SetSize(27, 27)
			Place(MiniMapTrackingButtonShine, "TOPLEFT", button, "TOPLEFT", 2, -2)
		end
		SetHighlight(button)
		if MiniMapTrackingIcon then
			self:SecureHookScript(button, "OnMouseDown", function()
				MiniMapTrackingIcon:SetPoint("TOPLEFT", MiniMapTracking, "TOPLEFT", 8, -8)
				if MiniMapTrackingIconOverlay then MiniMapTrackingIconOverlay:Show() end
			end)
			self:SecureHookScript(button, "OnMouseUp", function()
				MiniMapTrackingIcon:SetPoint("TOPLEFT", MiniMapTracking, "TOPLEFT", 6, -6)
				if MiniMapTrackingIconOverlay then MiniMapTrackingIconOverlay:Hide() end
			end)
		end
	end
end

function M:SetupMail()
	MiniMapMailFrame:SetSize(33, 33)
	SetTex(MiniMapMailIcon, "Interface\\Icons\\INV_Letter_15")
	MiniMapMailIcon:SetSize(18, 18)
	Place(MiniMapMailIcon, "TOPLEFT", MiniMapMailFrame, "TOPLEFT", 7, -6)
	SetTex(MiniMapMailBorder, TRACKING_BORDER)
	MiniMapMailBorder:SetSize(52, 52)
	Place(MiniMapMailBorder, "TOPLEFT", MiniMapMailFrame, "TOPLEFT", 0, 0)
	MiniMapMailFrame.NewMailFlipbook:Hide()
	MiniMapMailFrame.MailReminderFlipbook:Hide()
end

function M:SetupGameTime()
	GameTimeFrame:SetParent(Minimap)
	GameTimeFrame:SetSize(40, 40)
	Place(GameTimeFrame, "TOPRIGHT", Minimap, "TOPRIGHT", 20, -17)
	GameTimeFrame:SetHitRectInsets(6, 0, 5, 10)
	GameTimeFrame:SetFrameLevel(Minimap:GetFrameLevel() + 2)
	GameTimeFrame:SetNormalFontObject(GameFontBlack)
	self:UpdateGameTime()
end

function M:UpdateGameTime()
	SetTex(GameTimeFrame:GetNormalTexture(), "Interface\\Calendar\\UI-Calendar-Button", 0, 0.390625, 0, 0.78125)
	SetTex(GameTimeFrame:GetPushedTexture(), "Interface\\Calendar\\UI-Calendar-Button", 0.5, 0.890625, 0, 0.78125)
	SetHighlight(GameTimeFrame)
	local _, _, day = CalendarGetDate()
	GameTimeFrame:SetText(day)
	local text = GameTimeFrame:GetFontString()
	if text then
		text:SetDrawLayer("BORDER")
		Place(text, "CENTER", GameTimeFrame, "CENTER", -1, -1)
	end
end

function M:SetupClock()
	local button = TimeManagerClockButton
	button:SetParent(Minimap)
	button:SetSize(60, 28)
	Place(button, "CENTER", Minimap, "CENTER", 0, -68)
	button:SetHitRectInsets(0, 0, 0, 0)
	button:SetFrameLevel(Minimap:GetFrameLevel() + 2)
	local bg = button:CreateTexture(nil, "BORDER")
	bg:SetAllPoints()
	SetTex(bg, "Interface\\TimeManager\\ClockBackground", 0.015625, 0.8125, 0.015625, 0.390625)
	TimeManagerClockTicker:SetFontObject(GameFontHighlightSmall)
end

function M:SetupInstanceDifficulty()
	local frame = MiniMapInstanceDifficulty
	if not frame or not MiniMapInstanceDifficultyTexture or not MiniMapInstanceDifficultyText then
		return
	end
	frame:SetSize(38, 46)
	if frame.Background then frame.Background:Hide() end
	if frame.Border then frame.Border:Hide() end
	self:SecureHook(frame, "OnEvent", "UpdateInstanceDifficulty")
	self:UpdateInstanceDifficulty()
end

function M:UpdateInstanceDifficulty()
	local frame = MiniMapInstanceDifficulty
	local tex = MiniMapInstanceDifficultyTexture
	local text = MiniMapInstanceDifficultyText
	if not frame or not tex or not text then
		return
	end
	local _, instanceType, difficulty, _, maxPlayers, playerDifficulty, isDynamicInstance = GetInstanceInfo()
	SetTex(tex, MINIMAP .. "UI-DungeonDifficulty-Button")
	tex:SetSize(64, 46)
	Place(tex, "CENTER", frame, "CENTER", 0, 0)
	text:ClearAllPoints()
	if not frame:IsShown() then
		return
	end
	local isMythic = instanceType == "party" and difficulty == 3
	local isHeroic = instanceType == "party" and difficulty == 2
	if instanceType == "raid" then
		if isDynamicInstance then
			isHeroic = playerDifficulty == 1
		else
			isHeroic = difficulty > 2
		end
	end
	local xOffset = (maxPlayers >= 10 and maxPlayers <= 19) and -1 or 0
	if isMythic then
		tex:SetTexCoord(0.25, 0.5, 0.0703125, 0.4296875)
		text:SetPoint("CENTER", xOffset, -9)
	elseif isHeroic then
		tex:SetTexCoord(0, 0.25, 0.0703125, 0.4140625)
		text:SetPoint("CENTER", xOffset, -9)
	else
		tex:SetTexCoord(0, 0.25, 0.5703125, 0.9140625)
		text:SetPoint("CENTER", xOffset, 5)
	end
end

local eyeTexture, eyeAnimating

local function EyeOnUpdate(eye, elapsed)
	if not eyeTexture then
		return
	end
	if eye:IsStaticMode() then
		if eyeAnimating then
			eyeAnimating = nil
			eyeTexture.frame = 1
			eyeTexture:SetTexCoord(0, 0.125, 0, 0.25)
		end
	else
		eyeAnimating = true
		AnimateTexCoords(eyeTexture, 512, 256, 64, 64, 29, elapsed, 0.089)
	end
end

function M:PlaceQueueStatus()
	local button = QueueStatusMinimapButton
	button:SetScale(1)
	Place(button, "TOPLEFT", MinimapBackdrop, "TOPLEFT", 22, -100)
	Place(QueueStatusFrame, "TOPRIGHT", button, "TOPLEFT", 0, 0)
end

function M:SetupQueueStatus()
	local button = QueueStatusMinimapButton
	if not button or not QueueStatusFrame then
		return
	end
	button:SetParent(MinimapBackdrop)
	button:SetSize(33, 33)
	NewTexture(button, "QueueStatusMinimapButtonBorder", "OVERLAY", TRACKING_BORDER, 52, 52, 1, -1)
	if button.Highlight then
		button.Highlight:SetAtlas("groupfinder-eye-highlight", true)
	end

	local eye = button.Eye
	if eye then
		eye:SetSize(30, 30)
		Place(eye, "CENTER", button, "CENTER", 0, 0)
		if eye.texture then
			eye.texture:SetAlpha(0)
		end
		for _, child in ipairs({ eye:GetChildren() }) do
			child:SetAlpha(0)
		end
		local tex = eye:CreateTexture(nil, "ARTWORK")
		tex:SetAllPoints()
		SetTex(tex, "Interface\\LFGFrame\\LFG-Eye", 0, 0.125, 0, 0.25)
		eyeTexture = tex
		eye:HookScript("OnUpdate", EyeOnUpdate)
	end

	if button.UpdatePosition then
		self:SecureHook(button, "UpdatePosition", "PlaceQueueStatus")
	end
	if QueueStatusFrame.UpdatePosition then
		self:SecureHook(QueueStatusFrame, "UpdatePosition", "PlaceQueueStatus")
	end
	self:PlaceQueueStatus()
end

function M:UpdateRightContainer()
	local container = UIParentRightManagedFrameContainer
	if not container or (MinimapCluster.IsInDefaultPosition and not MinimapCluster:IsInDefaultPosition()) then
		return
	end
	local point, relativeTo, relativePoint, x = container:GetPoint(1)
	local bottom = MinimapCluster:GetBottom()
	if point ~= "TOPRIGHT" or relativeTo ~= UIParent or not bottom then
		return
	end
	if InCombatLockdown() then
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	local y = bottom * MinimapCluster:GetEffectiveScale() / UIParent:GetEffectiveScale() - UIParent:GetTop()
	Place(container, "TOPRIGHT", UIParent, "TOPRIGHT", x, y)
end

function M:PLAYER_REGEN_ENABLED()
	self:UnregisterEvent("PLAYER_REGEN_ENABLED")
	self:UpdateRightContainer()
end

function M:OnEnable()
	if not self.built then
		self.built = true
		self:SetupCluster()
		self:SetupZoom()
		self:SetupWorldMapButton()
		self:SetupTracking()
		self:SetupMail()
		self:SetupGameTime()
		self:SetupClock()
		self:SetupInstanceDifficulty()
		self:SetupQueueStatus()
	end

	if MinimapCluster.SetHeaderUnderneath then
		self:SecureHook(MinimapCluster, "SetHeaderUnderneath", "ApplyLayout")
	end
	if MinimapCluster.Layout then
		self:SecureHook(MinimapCluster, "Layout", "ApplyLayout")
	end
	if UIParentRightManagedFrameContainer.Layout then
		self:SecureHook(UIParentRightManagedFrameContainer, "Layout", "UpdateRightContainer")
	end
	self:SecureHook("GameTimeFrame_SetDate", "UpdateGameTime")
	self:SecureHook("SetCVar", function(name)
		if name == "rotateMinimap" then
			self:UpdateRotation()
		end
	end)

	self:ApplyLayout()
	self:UpdateRotation()
end
