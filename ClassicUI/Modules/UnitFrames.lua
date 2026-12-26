local L = LibStub("AceLocale-3.0"):GetLocale("ClassicUI")
local M = ClassicUI:NewModule("UnitFrames")
M.displayName = L["Unit frames"]

local _G = _G
local pairs, ipairs, select, abs = pairs, ipairs, select, math.abs
local hooksecurefunc = hooksecurefunc
local InCombatLockdown = InCombatLockdown

local TF = [[Interface\TargetingFrame\]]
local CB = [[Interface\CastingBar\]]
local CF = [[Interface\CharacterFrame\]]
local GF = [[Interface\GroupFrame\]]
local VF = [[Interface\Vehicles\]]
local ROLES = [[Interface\LFGFrame\UI-LFG-ICON-PORTRAITROLES]]
local STATUSBAR = TF.."UI-StatusBar"
local GROUP_INDICATOR = CF.."UI-CharacterFrame-GroupIndicator"

local CUSTOM_TEXTURES = {
	["UI-TARGETINGFRAME-EMERALD"] = true,
	["UI-TARGETINGFRAME-RUBY"] = true,
	["UI-TARGETINGFRAME-SAPPHIRE"] = true,
}
local VIP_OFFSET = { 4, 23, 34 }

local queued = {}
local barTextures = {}
local nativeTextures = {}
local categoryBorders = {}
local nameBackgrounds = {}
local skinnedTargets = {}
local skinnedBosses = {}

-- Current client unit frames use nested parentKeys instead of the old global frames.
local PlayerContainer = PlayerFrame and PlayerFrame.PlayerFrameContainer
local PlayerContent = PlayerFrame and PlayerFrame.PlayerFrameContent
local PlayerMain = PlayerContent and PlayerContent.PlayerFrameContentMain
local PlayerContext = PlayerContent and PlayerContent.PlayerFrameContentContextual
local PlayerHealthBars = PlayerMain and PlayerMain.HealthBarsContainer
local PlayerManaArea = PlayerMain and PlayerMain.ManaBarArea
local PlayerManaBarObj = PlayerManaArea and PlayerManaArea.ManaBar

local PlayerFrameTexture = _G.PlayerFrameTexture or (PlayerContainer and PlayerContainer.FrameTexture)
local PlayerFrameFlash = _G.PlayerFrameFlash or (PlayerContainer and PlayerContainer.FrameFlash)
local PlayerFrameBackground = _G.PlayerFrameBackground or (PlayerContainer and PlayerContainer.Background)
local PlayerFrameAlternatePowerFrameTexture = _G.PlayerFrameAlternatePowerFrameTexture or (PlayerContainer and PlayerContainer.AlternatePowerFrameTexture)
local PlayerFrameVehicleTexture = _G.PlayerFrameVehicleTexture or (PlayerContainer and PlayerContainer.VehicleFrameTexture)
local PlayerPortrait = _G.PlayerPortrait or (PlayerContainer and PlayerContainer.PlayerPortrait)
local PlayerPortraitBackground = _G.PlayerPortraitBackground or (PlayerContainer and PlayerContainer.PortraitBackground)
local PlayerFrameBossPortraitFrameTexture = _G.PlayerFrameBossPortraitFrameTexture or (PlayerContainer and PlayerContainer.BossPortraitFrameTexture)
local PlayerStatusTexture = _G.PlayerStatusTexture or (PlayerMain and PlayerMain.StatusTexture)
local PlayerHitIndicator = _G.PlayerHitIndicator or (PlayerMain and PlayerMain.HitIndicator)
local PlayerFrameHealthBar = _G.PlayerFrameHealthBar or (PlayerHealthBars and PlayerHealthBars.HealthBar)
local PlayerFrameHealthBarText = _G.PlayerFrameHealthBarText or (PlayerHealthBars and PlayerHealthBars.HealthBarText)
local PlayerFrameHealthBarTextLeft = _G.PlayerFrameHealthBarTextLeft or (PlayerHealthBars and PlayerHealthBars.LeftText)
local PlayerFrameHealthBarTextRight = _G.PlayerFrameHealthBarTextRight or (PlayerHealthBars and PlayerHealthBars.RightText)
local PlayerFrameManaBar = _G.PlayerFrameManaBar or PlayerManaBarObj
local PlayerFrameManaBarText = _G.PlayerFrameManaBarText or (PlayerManaBarObj and PlayerManaBarObj.ManaBarText)
local PlayerFrameManaBarTextLeft = _G.PlayerFrameManaBarTextLeft or (PlayerManaBarObj and PlayerManaBarObj.LeftText)
local PlayerFrameManaBarTextRight = _G.PlayerFrameManaBarTextRight or (PlayerManaBarObj and PlayerManaBarObj.RightText)
local PlayerLeaderIcon = _G.PlayerLeaderIcon or (PlayerContext and PlayerContext.LeaderIcon)
local PlayerGuideIcon = _G.PlayerGuideIcon or (PlayerContext and PlayerContext.GuideIcon)
local PlayerMasterIcon = _G.PlayerMasterIcon or (PlayerContext and PlayerContext.MasterIcon)
local PlayerFrameRoleIcon = _G.PlayerFrameRoleIcon or (PlayerContext and PlayerContext.RoleIcon)
local PlayerPVPIcon = _G.PlayerPVPIcon or (PlayerContext and PlayerContext.PVPIcon)
local PlayerRenegadeIcon = _G.PlayerRenegadeIcon or (PlayerContext and PlayerContext.RenegadeIcon)
local PlayerRaidTargetIcon = _G.PlayerRaidTargetIcon or (PlayerContext and PlayerContext.RaidTargetIcon)
local PlayerPortraitCornerIcon = _G.PlayerPortraitCornerIcon or (PlayerContext and PlayerContext.PlayerPortraitCornerIcon)
local PlayerAttackIcon = _G.PlayerAttackIcon or (PlayerContext and PlayerContext.AttackIcon)
local PlayerRestLoop = PlayerContext and PlayerContext.PlayerRestLoop
local PlayerRestIcon

local function GetTargetParts(frame)
	local container = frame.TargetFrameContainer or frame.TextureFrame
	local content = frame.TargetFrameContent
	local main = content and content.TargetFrameContentMain
	local contextual = content and content.TargetFrameContentContextual
	local healthBars = main and main.HealthBarsContainer
	local healthBar = (healthBars and healthBars.HealthBar) or frame.HealthBar
	local manaBar = (main and main.ManaBar) or frame.ManaBar
	return container or frame, main, contextual, healthBar, healthBars, manaBar
end

local function BarText(bar)
	return bar and (bar.TextString or bar.Text or bar.CenterText)
end

local function Unmask(texture, mask)
	if texture and mask and texture.RemoveMaskTexture then
		pcall(texture.RemoveMaskTexture, texture, mask)
	end
end

local function Point(region, point, relativeTo, relativePoint, x, y)
	x, y = x or 0, y or 0
	if region:GetNumPoints() == 1 then
		local oldPoint, oldRelativeTo, oldRelativePoint, oldX, oldY = region:GetPoint(1)
		if oldPoint == point and oldRelativeTo == relativeTo and oldRelativePoint == relativePoint and abs(oldX - x) < 0.01 and abs(oldY - y) < 0.01 then
			return
		end
	end
	local clearAllPoints = region.ClearAllPointsBase or region.ClearAllPoints
	local setPoint = region.SetPointBase or region.SetPoint
	clearAllPoints(region)
	setPoint(region, point, relativeTo, relativePoint, x, y)
end

local function Art(texture, file, width, height, ...)
	texture:SetTexture(file)
	if select("#", ...) > 0 then
		texture:SetTexCoord(...)
	else
		texture:SetTexCoord(0, 1, 0, 1)
	end
	if width then
		texture:SetSize(width, height)
	end
end

local function Hide(region)
	if region then
		region:SetAlpha(0)
	end
end

local function Protected(func)
	if InCombatLockdown() then
		queued[func] = true
	else
		func()
	end
end

local function IsDefault(frame)
	return not frame.IsInDefaultPosition or frame:IsInDefaultPosition()
end

local function VipOffset()
	local info = C_Unit and C_Unit.GetVipCategoryInfo
	if not info then
		return 0
	end
	local ok, category = pcall(info, "player")
	return VIP_OFFSET[(ok and category) or 0] or 0
end

local function ClassicBar(bar)
	local texture = barTextures[bar]
	if not texture then
		local native = bar:GetStatusBarTexture()
		if not native then
			bar:SetStatusBarTexture(STATUSBAR)
			native = bar:GetStatusBarTexture()
		end
		texture = bar:CreateTexture(nil, "ARTWORK")
		texture:SetTexture(STATUSBAR)
		if native then
			texture:SetPoint("TOPLEFT", native, "TOPLEFT")
			texture:SetPoint("BOTTOMRIGHT", native, "BOTTOMRIGHT")
		else
			texture:SetAllPoints(bar)
		end
		barTextures[bar] = texture
		nativeTextures[bar] = native
	end
	return texture
end

local nativeHider = CreateFrame("Frame")
nativeHider:SetScript("OnUpdate", function()
	for _, native in pairs(nativeTextures) do
		if native:GetAlpha() > 0 then
			native:SetAlpha(0)
		end
	end
end)

local function HealthColor(bar, unit)
	local texture = barTextures[bar]
	if not texture then
		return
	end
	unit = unit or bar.unit
	if not unit or not UnitExists(unit) then
		texture:SetVertexColor(0, 1, 0)
	elseif not UnitIsConnected(unit) then
		texture:SetVertexColor(0.5, 0.5, 0.5)
	elseif UnitIsPlayer(unit) and GetCVarBool("UnitFrameClassColor") then
		local color = RAID_CLASS_COLORS[select(2, UnitClass(unit))] or RAID_CLASS_COLORS.PRIEST
		texture:SetVertexColor(color.r, color.g, color.b)
	else
		texture:SetVertexColor(0, 1, 0)
	end
end

local function ManaColor(bar)
	local texture = barTextures[bar]
	if not texture then
		return
	end
	local unit = bar.unit
	if not unit then
		return
	end
	local powerType, powerToken, altR, altG, altB = UnitPowerType(unit)
	local info = PowerBarColor[powerToken]
	if select(2, UnitClass(unit)) == "DEMONHUNTER" then
		info = PowerBarColor.DEMON_RAGE
	end
	if not info and altR then
		texture:SetVertexColor(altR, altG, altB)
		return
	end
	info = info or PowerBarColor[powerType] or PowerBarColor.MANA
	texture:SetVertexColor(info.r, info.g, info.b)
end

local function SkinBars(health, mana)
	if not health then
		return
	end
	ClassicBar(health)
	HealthColor(health)
	if mana then
		ClassicBar(mana)
		ManaColor(mana)
	end
end

local function SkinCategoryBox(box, frame, mirrored)
	if not box then
		return
	end
	Hide(box.Left)
	Hide(box.Right)
	Hide(box.Mid)
	box:SetSize(115, 18)
	Point(box, "TOP", frame, "TOP", mirrored and -50 or 50, -3)
	local border = box:CreateTexture(nil, "BACKGROUND")
	border:SetTexture(GROUP_INDICATOR)
	border:SetAllPoints()
	if mirrored then
		border:SetTexCoord(0.6875, 0.0234375, 0, 1)
	else
		border:SetTexCoord(0.0234375, 0.6875, 0, 1)
	end
	local background = box:CreateTexture(nil, "BORDER")
	background:SetTexture(0, 0, 0, 0.5)
	background:SetSize(96, 13.5)
	background:SetPoint("CENTER", 0.5, -2.5)
	box.Text:SetSize(100, 12)
	Point(box.Text, "CENTER", box, "CENTER", 0, -2)
	categoryBorders[frame] = border
end

local function UpdateBorder(frame)
	if (frame ~= PlayerFrame and not skinnedTargets[frame]) or not frame.unit or not UnitExists(frame.unit) then
		return
	end
	local classification, file, color, vipCategory = C_Unit.GetClassification(frame.unit)
	if not classification then
		return
	end
	file = file or "UI-TargetingFrame"
	color = color or HIGHLIGHT_FONT_COLOR
	vipCategory = vipCategory or 0
	local custom = CUSTOM_TEXTURES[file:upper()]
	local texture = frame.borderTexture
	if not texture then
		return
	end
	texture:SetTexture(TF..file)
	texture:SetDesaturated(false)
	if frame == PlayerFrame then
		Point(texture, "TOPLEFT", PlayerFrame, "TOPLEFT", custom and -16 or 0, 0)
		texture:SetPoint("BOTTOMRIGHT", PlayerFrame, "BOTTOMRIGHT")
		texture:SetTexCoord(1, custom and 0.02734375 or 0.09375, 0, 0.78125)
	else
		Point(texture, "TOPLEFT", frame, "TOPLEFT")
		texture:SetSize(custom and 248 or 232, 100)
		texture:SetTexCoord(custom and 0.02734375 or 0.09375, 1, 0, 0.78125)
		local container = GetTargetParts(frame)
		local flash = container and container.Flash
		if flash then
			if classification ~= "normal" then
				flash:SetSize(242, 112)
				Point(flash, "TOPLEFT", frame, "TOPLEFT", -22, 9)
				flash:SetTexCoord(0, 0.9453125, 0.181640625, 0.400390625)
			else
				flash:SetSize(242, 93)
				Point(flash, "TOPLEFT", frame, "TOPLEFT", -24, 0)
				flash:SetTexCoord(0, 0.9453125, 0, 0.181640625)
			end
		end
	end
	if vipCategory == 3 then
		texture:SetVertexColor(1, 1, 1)
	else
		texture:SetVertexColor(color.r, color.g, color.b)
	end
	if categoryBorders[frame] then
		categoryBorders[frame]:SetVertexColor(color.r, color.g, color.b)
	end
	Hide(frame.bossTexture)
end

local function PlacePlayer()
	if IsDefault(PlayerFrame) then
		Point(PlayerFrame, "TOPLEFT", UIParent, "TOPLEFT", -19 + (PlayerFrame.state == "vehicle" and 0 or VipOffset()), -4)
	end
end

local function PlaceTarget()
	if IsDefault(TargetFrame) then
		Point(TargetFrame, "TOPLEFT", UIParent, "TOPLEFT", 250 + VipOffset(), TargetFrame.buffsOnTop and -20 or -4)
	end
end

local function PlaceFocus()
	if IsDefault(FocusFrame) then
		Point(FocusFrame, "TOPLEFT", UIParent, "TOPLEFT", 250, -240)
	end
end

local function PlayerArt(_, vehicleType)
	local vehicle = PlayerFrame.state == "vehicle"
	if PlayerFrameTexture then
		PlayerFrameTexture:SetShown(not vehicle)
	end
	if PlayerFrameAlternatePowerFrameTexture then
		PlayerFrameAlternatePowerFrameTexture:Hide()
	end
	if PlayerFrameFlash then
		Art(PlayerFrameFlash, TF.."UI-TargetingFrame-Flash", 242, 93, 0.9453125, 0, 0, 0.181640625)
		Point(PlayerFrameFlash, "TOPLEFT", PlayerFrame, "TOPLEFT", 13, 0)
	end
	if PlayerStatusTexture then
		Art(PlayerStatusTexture, CF.."UI-Player-Status", 190, 66, 0, 0.74609375, 0, 0.53125)
		PlayerStatusTexture:SetBlendMode("ADD")
		Point(PlayerStatusTexture, "TOPLEFT", PlayerFrame, "TOPLEFT", 35, -8)
	end
	if PlayerFrameBackground then
		PlayerFrameBackground:SetSize(vehicle and 114 or 119, 41)
	end
	local barX, barWidth = 106, 119
	if vehicle then
		local natural = (vehicleType or UnitVehicleSkin("player")) == "Natural"
		if PlayerFrameVehicleTexture then
			Art(PlayerFrameVehicleTexture, VF..(natural and "UI-Vehicle-Frame-Organic" or "UI-Vehicle-Frame"), 240, 120)
			Point(PlayerFrameVehicleTexture, "CENTER", PlayerFrame, "CENTER", 20, 0)
		end
		barX, barWidth = natural and 116 or 119, natural and 103 or 100
	end
	if PlayerFrameHealthBar then
		Point(PlayerFrameHealthBar, "TOPLEFT", PlayerFrame, "TOPLEFT", barX, -41)
		PlayerFrameHealthBar:SetSize(barWidth, 12)
	end
	if PlayerFrameManaBar then
		Point(PlayerFrameManaBar, "TOPLEFT", PlayerFrame, "TOPLEFT", barX, -52)
		PlayerFrameManaBar:SetSize(barWidth, 12)
	end
	Point(PlayerName, "CENTER", PlayerFrame, "CENTER", 50, vehicle and 23 or 19)
	PlayerLevelText:SetShown(not vehicle)
	UpdateBorder(PlayerFrame)
	Protected(PlacePlayer)
end

local function PlayerRole()
	PlayerLevelText:SetShown(PlayerFrame.state ~= "vehicle")
	if not PlayerFrameRoleIcon then
		return
	end
	local isTank, isHealer, isDamage = UnitGroupRolesAssigned("player")
	local role = isTank and "TANK" or isHealer and "HEALER" or isDamage and "DAMAGER"
	if role then
		Art(PlayerFrameRoleIcon, ROLES, 19, 19, GetTexCoordsForRoleSmallCircle(role))
	end
end

local function PlayerPvP()
	if not PlayerPVPIcon or not RatedBattlegroundRankFrame then
		return
	end
	local ranked = RatedBattlegroundRankFrame:IsShown()
	if ranked then
		Point(PlayerPVPIcon, "CENTER", PlayerFrame, "TOPRIGHT", 4, -28)
	else
		Point(PlayerPVPIcon, "CENTER", RatedBattlegroundRankFrame, "CENTER", 10, -10)
	end
	PlayerPVPIcon:SetSize(56, 56)
	if PlayerRenegadeIcon then
		PlayerRenegadeIcon:SetSize(26, 34)
		Point(PlayerRenegadeIcon, "CENTER", PlayerPVPIcon, "CENTER", -9, 10)
	end
	local faction = UnitFactionGroup("player")
	if UnitIsPVPFreeForAll("player") then
		Art(PlayerPVPIcon, TF.."UI-PVP-FFA", 56, 56)
	elseif faction == "Horde" or faction == "Alliance" then
		Art(PlayerPVPIcon, TF.."UI-PVP-"..faction, 56, 56)
	end
end

local statusGlow, restGlow, attackGlow, attackBackground

local function PlayerStatus()
	local vehicle = UnitHasVehicleUI("player")
	local resting = not vehicle and IsResting()
	local combat = not vehicle and not resting and PlayerFrame.inCombat
	statusGlow:SetShown(resting or combat)
	restGlow:SetShown(resting)
	attackGlow:SetShown(combat)
	attackBackground:SetShown(combat)
	if PlayerRestLoop then
		PlayerRestLoop:Hide()
	end
	if PlayerRestIcon then
		PlayerRestIcon:SetTexCoord(0, 0.5, 0, 0.421875)
	end
	Hide(PlayerPortraitCornerIcon)
end

local function SkinPlayer()
	Unmask(PlayerPortrait, PlayerContainer and PlayerContainer.PlayerPortraitMask)
	if PlayerFrameFlash then
		PlayerFrameFlash:SetParent(PlayerFrame)
		PlayerFrameFlash:SetDrawLayer("BACKGROUND")
	end
	if PlayerFrameBackground then
		Point(PlayerFrameBackground, "TOPLEFT", PlayerFrame, "TOPLEFT", 106, -22)
	end
	if PlayerPortrait then
		PlayerPortrait:SetSize(64, 64)
		Point(PlayerPortrait, "TOPLEFT", PlayerFrame, "TOPLEFT", 42, -12)
	end
	if PlayerFrameTexture then
		PlayerFrameTexture:SetDrawLayer("BORDER")
	end
	PlayerName:SetSize(100, 12)
	PlayerName:SetJustifyH("CENTER")
	Point(PlayerLevelText, "CENTER", PlayerFrame, "CENTER", -63, -16)
	Point(PlayerFrameHealthBarText, "CENTER", PlayerFrame, "CENTER", 50, 3)
	Point(PlayerFrameHealthBarTextLeft, "LEFT", PlayerFrame, "LEFT", 110, 3)
	Point(PlayerFrameHealthBarTextRight, "RIGHT", PlayerFrame, "RIGHT", -8, 3)
	Point(PlayerFrameManaBarText, "CENTER", PlayerFrame, "CENTER", 50, -8)
	Point(PlayerFrameManaBarTextLeft, "LEFT", PlayerFrame, "LEFT", 110, -8)
	Point(PlayerFrameManaBarTextRight, "RIGHT", PlayerFrame, "RIGHT", -8, -8)
	PlayerRestIcon = _G.PlayerRestIcon
	if not PlayerRestIcon then
		PlayerRestIcon = PlayerFrame:CreateTexture(nil, "OVERLAY")
	end
	Art(PlayerRestIcon, CF.."UI-StateIcon", 31, 33, 0, 0.5, 0, 0.421875)
	Point(PlayerRestIcon, "TOPLEFT", PlayerFrame, "TOPLEFT", 37, -49)
	if PlayerRestLoop then
		PlayerRestLoop:Hide()
	end
	if PlayerAttackIcon then
		Art(PlayerAttackIcon, CF.."UI-StateIcon", 32, 32, 0.5, 1, 0, 0.5)
		Point(PlayerAttackIcon, "TOPLEFT", PlayerRestIcon, "TOPLEFT", 1, 1)
	end
	if PlayerLeaderIcon then
		Art(PlayerLeaderIcon, GF.."UI-Group-LeaderIcon", 16, 16)
		Point(PlayerLeaderIcon, "TOPLEFT", PlayerFrame, "TOPLEFT", 40, -12)
	end
	if PlayerGuideIcon then
		Art(PlayerGuideIcon, ROLES, 19, 19, 0, 0.296875, 0.015625, 0.3125)
		Point(PlayerGuideIcon, "TOPLEFT", PlayerFrame, "TOPLEFT", 40, -12)
	end
	if PlayerMasterIcon then
		Art(PlayerMasterIcon, GF.."UI-Group-MasterLooter", 16, 16)
		Point(PlayerMasterIcon, "TOPLEFT", PlayerFrame, "TOPLEFT", 34, -26)
	end
	if PlayerFrameRoleIcon then
		PlayerFrameRoleIcon:SetSize(19, 19)
		Point(PlayerFrameRoleIcon, "TOPLEFT", PlayerFrame, "TOPLEFT", 96, -56)
	end
	if PlayerHitIndicator then
		Point(PlayerHitIndicator, "CENTER", PlayerFrame, "TOPLEFT", 73, -42)
	end
	if PlayerPVPTimerText then
		Point(PlayerPVPTimerText, "CENTER", PlayerFrame, "TOPLEFT", 38, -100)
	end
	if RatedBattlegroundRankFrame then
		RatedBattlegroundRankFrame:SetSize(28, 28)
		Point(RatedBattlegroundRankFrame, "TOPLEFT", PlayerFrame, "TOPLEFT", 92, -2)
		if RatedBattlegroundRankFrame.Background then
			RatedBattlegroundRankFrame.Background:SetSize(42, 42)
		end
		if RatedBattlegroundRankFrame.Icons then
			RatedBattlegroundRankFrame.Icons:SetSize(20, 20)
			Point(RatedBattlegroundRankFrame.Icons, "CENTER", RatedBattlegroundRankFrame.Background, "CENTER", -0.5, 0)
		end
	end
	Hide(PlayerPortraitBackground)
	Hide(PlayerFrameBossPortraitFrameTexture)
	Hide(PlayerPortraitCornerIcon)
	Hide(PlayerRaidTargetIcon)
	SkinCategoryBox(PlayerFrameCategoryBox, PlayerFrame)

	attackBackground = PlayerFrame:CreateTexture(nil, "BACKGROUND")
	Art(attackBackground, TF.."UI-TargetingFrame-AttackBackground", 32, 32)
	attackBackground:SetPoint("TOPLEFT", 37, -50)
	attackBackground:SetVertexColor(0.8, 0.1, 0.1)
	attackBackground:SetAlpha(0.4)
	attackBackground:Hide()
	statusGlow = CreateFrame("Frame", nil, PlayerRestIcon:GetParent())
	statusGlow:SetSize(32, 32)
	statusGlow:SetPoint("TOPLEFT", PlayerRestIcon, "TOPLEFT")
	statusGlow:SetFrameLevel(statusGlow:GetParent():GetFrameLevel() + 3)
	statusGlow:Hide()
	restGlow = statusGlow:CreateTexture(nil, "OVERLAY")
	Art(restGlow, CF.."UI-StateIcon", 32, 32, 0, 0.5, 0.5, 1)
	restGlow:SetBlendMode("ADD")
	restGlow:SetPoint("TOPLEFT")
	attackGlow = statusGlow:CreateTexture(nil, "OVERLAY")
	Art(attackGlow, CF.."UI-StateIcon", 32, 32, 0.5, 1, 0.5, 1)
	attackGlow:SetBlendMode("ADD")
	attackGlow:SetVertexColor(1, 0, 0)
	attackGlow:SetPoint("TOPLEFT", 1, 1)
	statusGlow:SetScript("OnUpdate", function(self)
		if PlayerStatusTexture then
			self:SetAlpha(PlayerStatusTexture:GetAlpha())
		end
	end)

	local manaBar = PlayerFrameAlternateManaBar
	if manaBar then
		local mana = PowerBarColor.MANA
		ClassicBar(manaBar):SetVertexColor(mana.r, mana.g, mana.b)
		manaBar:SetSize(78, 12)
		Point(manaBar, "BOTTOMLEFT", PlayerFrame, "BOTTOMLEFT", 114, 23)
		local background = _G[manaBar:GetName().."Background"]
		if background then
			background:SetSize(78, 12)
			background:SetTexture(0, 0, 0, 0.5)
			Point(background, "TOPLEFT", manaBar, "TOPLEFT")
		end
		local border = manaBar:CreateTexture(nil, "OVERLAY")
		Art(border, GROUP_INDICATOR, 97, 16, 0.0234375, 0.6875, 1, 0)
		border:SetPoint("TOPLEFT", -10, 0)
	end

	SkinBars(PlayerFrameHealthBar, PlayerFrameManaBar)
	PlayerArt()
	PlayerRole()
	PlayerPvP()
	PlayerStatus()
	UpdateBorder(PlayerFrame)

	hooksecurefunc("PlayerFrame_ToPlayerArt", PlayerArt)
	hooksecurefunc("PlayerFrame_ToVehicleArt", PlayerArt)
	hooksecurefunc("PlayerFrame_UpdatePlayerNameTextAnchor", function()
		Point(PlayerName, "CENTER", PlayerFrame, "CENTER", 50, PlayerFrame.state == "vehicle" and 23 or 19)
	end)
	hooksecurefunc("PlayerFrame_UpdateRolesAssigned", PlayerRole)
	hooksecurefunc("PlayerFrame_UpdatePvPStatus", PlayerPvP)
	hooksecurefunc("PlayerFrame_UpdateStatus", PlayerStatus)
	if PlayerFrame.ApplySystemAnchor then
		hooksecurefunc(PlayerFrame, "ApplySystemAnchor", function()
			Protected(PlacePlayer)
		end)
	end
	Protected(function()
		PlayerFrame:SetSize(232, 100)
		PlacePlayer()
	end)
end

local function TargetFaction(frame)
	local unit = frame.unit
	if not unit or not UnitExists(unit) then
		return
	end
	local background = nameBackgrounds[frame]
	if background then
		if not UnitPlayerControlled(unit) and UnitIsTapped(unit) and not UnitIsTappedByPlayer(unit) and not UnitIsTappedByAllThreatList(unit) then
			background:SetVertexColor(0.5, 0.5, 0.5)
		else
			background:SetVertexColor(UnitSelectionColor(unit))
		end
	end
	local container, _, contextual = GetTargetParts(frame)
	local rankFrame = contextual and contextual.RankFrame
	if rankFrame and rankFrame:IsShown() then
		Point(frame.pvpIcon, "TOPLEFT", container, "TOPLEFT", -13, -1)
		Point(frame.renegadeIcon, "TOPLEFT", container, "TOPLEFT", -7, -2)
	elseif rankFrame then
		Point(frame.pvpIcon, "CENTER", rankFrame, "CENTER", 9, -11)
		Point(frame.renegadeIcon, "CENTER", rankFrame, "CENTER", 0, 0)
	end
	if frame.pvpIcon:IsShown() then
		local faction = UnitFactionGroup(unit)
		if UnitIsPVPFreeForAll(unit) then
			Art(frame.pvpIcon, TF.."UI-PVP-FFA", 56, 56)
		elseif faction == "Horde" or faction == "Alliance" then
			Art(frame.pvpIcon, TF.."UI-PVP-"..faction, 56, 56)
		end
	end
end

local function TargetLeader(frame)
	local icon = frame.leaderIcon
	if icon:IsShown() and HasLFGRestrictions() then
		Art(icon, ROLES, 16, 16, 0, 0.296875, 0.015625, 0.3125)
	end
end

local function FocusSize()
	local container, main, _, healthBar, healthBars = GetTargetParts(FocusFrame)
	local name = main and main.Name
	local text = BarText(healthBar) or (healthBars and healthBars.HealthBarText)
	if not name or not text then
		return
	end
	if FocusFrame.smallSize then
		name:SetFontObject(FocusFontSmall)
		name:SetWidth(120)
		text:SetFontObject(TextStatusBarTextLarge)
		Point(text, "CENTER", container, "CENTER", -50, 4)
	else
		name:SetFontObject(GameFontNormalSmall)
		name:SetWidth(100)
		text:SetFontObject(TextStatusBarText)
		Point(text, "CENTER", container, "CENTER", -50, 3)
	end
end

local function TargetArt(frame)
	local container, main, contextual, healthBar, healthBars, manaBar = GetTargetParts(frame)
	if not container or not main then
		return
	end
	local flash = container.Flash
	if flash then
		flash:SetParent(frame)
		flash:SetDrawLayer("BACKGROUND")
	end
	if container.Background then
		container.Background:SetSize(119, 41)
		Point(container.Background, "TOPRIGHT", frame, "TOPRIGHT", -106, -22)
	end
	local nameBackground = frame:CreateTexture(nil, "BORDER")
	Art(nameBackground, TF.."UI-TargetingFrame-LevelBackground", 119, 19)
	nameBackground:SetPoint("TOPRIGHT", -106, -22)
	nameBackgrounds[frame] = nameBackground
	if main.ReputationColor then
		main.ReputationColor:Hide()
	end
	Hide(container.PortraitBackground)
	if container.Portrait then
		Unmask(container.Portrait, container.PortraitMask)
		container.Portrait:SetSize(64, 64)
		Point(container.Portrait, "TOPRIGHT", frame, "TOPRIGHT", -42, -12)
	end
	if frame.borderTexture then
		frame.borderTexture:SetDrawLayer("BORDER")
	end
	if main.Name then
		main.Name:SetSize(100, 10)
		main.Name:SetJustifyH("CENTER")
		Point(main.Name, "CENTER", frame, "CENTER", -50, 19)
	end
	if frame.levelText then
		Point(frame.levelText, "CENTER", frame, "CENTER", 63, -16)
	end
	if frame.deadText then
		Point(frame.deadText, "CENTER", container, "CENTER", -50, 3)
	end
	local healthText = healthBars and healthBars.HealthBarText or (healthBar and BarText(healthBar))
	local healthLeft = healthBars and healthBars.LeftText or (healthBar and healthBar.LeftText)
	local healthRight = healthBars and healthBars.RightText or (healthBar and healthBar.RightText)
	local manaText = manaBar and (manaBar.ManaBarText or BarText(manaBar))
	local manaLeft = manaBar and manaBar.LeftText
	local manaRight = manaBar and manaBar.RightText
	for _, info in ipairs({ { healthText, healthLeft, healthRight, 3 }, { manaText, manaLeft, manaRight, -8 } }) do
		local text, left, right, y = info[1], info[2], info[3], info[4]
		if text then Point(text, "CENTER", container, "CENTER", -50, y) end
		if left then Point(left, "LEFT", container, "LEFT", 8, y) end
		if right then Point(right, "RIGHT", container, "RIGHT", -110, y) end
	end
	if frame.highLevelTexture then
		Art(frame.highLevelTexture, TF.."UI-TargetingFrame-Skull", 16, 16)
		Point(frame.highLevelTexture, "CENTER", frame.levelText, "CENTER")
	end
	if frame.leaderIcon then
		Point(frame.leaderIcon, "TOPRIGHT", frame, "TOPRIGHT", -44, -10)
	end
	if frame.raidTargetIcon then
		Point(frame.raidTargetIcon, "CENTER", frame, "TOPRIGHT", -73, -14)
	end
	local rankFrame = contextual and contextual.RankFrame
	if rankFrame then
		rankFrame:SetSize(28, 28)
		Point(rankFrame, "TOPRIGHT", container, "TOPRIGHT", -92, -2)
		if rankFrame.Background then rankFrame.Background:SetSize(42, 42) end
		if rankFrame.Icons then
			rankFrame.Icons:SetSize(20, 20)
			Point(rankFrame.Icons, "CENTER", rankFrame.Background, "CENTER", -0.5, 0)
		end
	end
	if frame.renegadeIcon then
		frame.renegadeIcon:SetSize(26, 34)
	end
	if healthBar then
		healthBar:SetSize(119, 12)
		Point(healthBar, "TOPRIGHT", frame, "TOPRIGHT", -106, -41)
	end
	if manaBar then
		manaBar:SetSize(119, 12)
		Point(manaBar, "TOPRIGHT", frame, "TOPRIGHT", -106, -52)
	end
	Hide(frame.bossTexture)
	SkinBars(healthBar, manaBar)
end

local function SkinTarget(frame, place)
	skinnedTargets[frame] = true
	TargetArt(frame)
	local container = GetTargetParts(frame)
	if container and container.Flash then
		container.Flash:SetTexture(TF.."UI-TargetingFrame-Flash")
	end
	SkinCategoryBox(frame.CategoryBox, frame, true)
	UpdateBorder(frame)
	TargetFaction(frame)

	if frame.ApplySystemAnchor then
		hooksecurefunc(frame, "ApplySystemAnchor", function()
			Protected(place)
		end)
	end
	Protected(function()
		frame:SetSize(232, 100)
		place()
	end)
end

local function PlaceToT(tot)
	local targetFrame = tot.targetFrame
	if tot:GetParent() ~= targetFrame then
		return
	end
	local size = TargetofTarget_GetSize(tot)
	if targetFrame.smallSize then
		Point(tot, "BOTTOMRIGHT", targetFrame, "BOTTOMRIGHT", -13 / size, -17 / size)
	else
		Point(tot, "BOTTOMRIGHT", targetFrame, "BOTTOMRIGHT", -35 / size, -30 / size)
	end
end

local function SkinToT(tot)
	if not tot or not tot.HealthBar then
		return function() end
	end
	tot.background:SetSize(46, 15)
	Point(tot.background, "BOTTOMLEFT", tot, "BOTTOMLEFT", 42, 13)
	tot.Portrait:SetSize(35, 35)
	Point(tot.Portrait, "TOPLEFT", tot, "TOPLEFT", 5, -5)
	Unmask(tot.Portrait, tot.PortraitMask)
	local frameTexture = tot.FrameTexture or tot.TextureFrame and tot.TextureFrame.Texture
	if frameTexture then
		Art(frameTexture, TF.."UI-TargetofTargetFrame", nil, nil, 0.015625, 0.7265625, 0, 0.703125)
		frameTexture:ClearAllPoints()
		frameTexture:SetAllPoints(tot)
	end
	local name = tot.Name or (tot.TextureFrame and tot.TextureFrame.Name)
	if name then
		name:SetSize(100, 10)
		name:SetJustifyH("LEFT")
		Point(name, "BOTTOMLEFT", tot, "BOTTOMLEFT", 42, 2)
	end
	if tot.HealthBar.DeadText then
		Point(tot.HealthBar.DeadText, "CENTER", tot, "CENTER", 15, 1)
	end
	tot.HealthBar:SetSize(46, 7)
	Point(tot.HealthBar, "TOPRIGHT", tot, "TOPRIGHT", -2, -15)
	if tot.ManaBar then
		tot.ManaBar:SetSize(46, 7)
		Point(tot.ManaBar, "TOPRIGHT", tot, "TOPRIGHT", -2, -23)
	end
	Hide(tot.PortraitBackground)
	SkinBars(tot.HealthBar, tot.ManaBar)
	local place = function()
		PlaceToT(tot)
	end
	Protected(function()
		tot:SetSize(93, 45)
		place()
	end)
	return place
end

local function TargetAuraAnchor(frame, aura, mirrored)
	aura:ClearAllPoints()
	if mirrored then
		local startY = 0
		if frame.threatNumericIndicator and frame.threatNumericIndicator:IsShown() then
			startY = startY + frame.threatNumericIndicator:GetHeight()
		end
		aura:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 5, startY)
	else
		aura:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 5, 32)
	end
end

local function SpellbarPosition(bar)
	local parent = bar:GetParent()
	if bar.boss then
		if skinnedBosses[parent] then
			Point(bar, "TOPLEFT", parent, "BOTTOMLEFT", 25, 10)
		end
		return
	end
	if not skinnedTargets[parent] then
		return
	end
	local unit = parent.unit
	local classification = unit and UnitExists(unit) and C_Unit.GetClassification(unit)
	local elite = classification and classification ~= "normal"
	local rows = parent.auraRows or 0
	local anchor = parent.spellbarAnchor or parent
	bar:ClearAllPoints()
	if parent.haveToT then
		if parent.buffsOnTop or rows <= 1 then
			bar:SetPoint("TOPLEFT", parent, "BOTTOMLEFT", 25, parent.smallSize and -21 or -35)
		else
			bar:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 20, -35)
		end
	elseif elite then
		if parent.buffsOnTop or rows <= 1 then
			bar:SetPoint("TOPLEFT", parent, "BOTTOMLEFT", 25, -5)
		else
			bar:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 20, -15)
		end
	elseif not parent.buffsOnTop and rows > 0 then
		bar:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 20, -15)
	else
		bar:SetPoint("TOPLEFT", parent, "BOTTOMLEFT", 25, 7)
	end
end

local function SkinTargets()
	SkinTarget(TargetFrame, PlaceTarget)
	SkinTarget(FocusFrame, PlaceFocus)
	FocusSize()
	local placeTargetToT = SkinToT(TargetFrameToT)
	local placeFocusToT = SkinToT(FocusFrameToT)
	if ComboFrame then
		Point(ComboFrame, "TOPRIGHT", TargetFrame, "TOPRIGHT", -44, -9)
	end

	hooksecurefunc("UnitFrameVip_Update", UpdateBorder)
	hooksecurefunc("TargetFrame_CheckClassification", UpdateBorder)
	hooksecurefunc("TargetFrame_CheckFaction", function(frame)
		if skinnedTargets[frame] or skinnedBosses[frame] then
			TargetFaction(frame)
		end
	end)
	hooksecurefunc("TargetFrame_Update", function(frame)
		if skinnedTargets[frame] then
			TargetLeader(frame)
		end
	end)
	hooksecurefunc("TargetFrame_UpdateBuffAnchor", function(frame, buffName, index, numDebuffs, _, _, _, _, mirrored)
		local aura = _G[buffName..index]
		if index == 1 and aura and skinnedTargets[frame] and (UnitIsFriend("player", frame.unit) or numDebuffs == 0) then
			TargetAuraAnchor(frame, aura, mirrored)
		end
	end)
	hooksecurefunc("TargetFrame_UpdateDebuffAnchor", function(frame, debuffName, index, numBuffs, _, _, _, _, mirrored)
		local aura = _G[debuffName..index]
		if index == 1 and aura and skinnedTargets[frame] and not (UnitIsFriend("player", frame.unit) and numBuffs > 0) then
			TargetAuraAnchor(frame, aura, mirrored)
		end
	end)
	hooksecurefunc("Target_Spellbar_AdjustPosition", SpellbarPosition)
	hooksecurefunc("FocusFrame_SetSmallSize", FocusSize)
	hooksecurefunc("TargetofTarget_AttachToTargetFrame", function(tot)
		Protected(tot == FocusFrameToT and placeFocusToT or placeTargetToT)
	end)
	hooksecurefunc("UnitFrameVip_Update", function(frame)
		if frame == PlayerFrame then
			Protected(PlacePlayer)
			Protected(PlaceTarget)
		end
	end)
end

local function PlaceBosses()
	if not IsDefault(BossTargetFrameContainer) then
		return
	end
	Point(Boss1TargetFrame, "TOPRIGHT", BossTargetFrameContainer, "TOPRIGHT", 60, 0)
	for i = 2, MAX_BOSS_FRAMES do
		Point(_G["Boss"..i.."TargetFrame"], "TOPLEFT", _G["Boss"..(i - 1).."TargetFrame"], "BOTTOMLEFT", 0, -30)
	end
end

local function SkinBosses()
	for i = 1, MAX_BOSS_FRAMES do
		local frame = _G["Boss"..i.."TargetFrame"]
		skinnedBosses[frame] = true
		TargetArt(frame)
		Art(frame.borderTexture, TF.."UI-UnitFrame-Boss", 232, 100, 0.09375, 1, 0, 0.78125)
		Point(frame.borderTexture, "TOPLEFT", frame, "TOPLEFT")
		frame.borderTexture:SetVertexColor(1, 1, 1)
		local container = GetTargetParts(frame)
		local flash = container and container.Flash
		if flash then
			Art(flash, TF.."UI-UnitFrame-Boss-Flash", 242, 93, 0, 0.945, 0, 0.73125)
			Point(flash, "TOPLEFT", frame, "TOPLEFT", -24, 0)
		end
		if frame.levelText then
			Point(frame.levelText, "CENTER", frame, "CENTER", 12, -16)
		end
		if frame.raidTargetIcon then
			Point(frame.raidTargetIcon, "RIGHT", frame, "RIGHT", -90, 0)
		end
		if frame.threatNumericIndicator then
			Point(frame.threatNumericIndicator, "BOTTOM", frame, "TOP", -85, -22)
		end
		TargetFaction(frame)
		if frame.spellbar then
			SpellbarPosition(frame.spellbar)
		end
	end
	hooksecurefunc(BossTargetFrameContainer, "Layout", function()
		Protected(PlaceBosses)
	end)
	Protected(PlaceBosses)
end

local function PetArt()
	local unit = PetFrame.unit
	local noMana = unit and UnitExists(unit) and UnitPowerMax(unit) == 0
	Art(PetFrameTexture, TF..(noMana and "UI-SmallTargetingFrame-NoMana" or "UI-SmallTargetingFrame"), 128, 64)
	Point(PetFrameTexture, "TOPLEFT", PetFrame, "TOPLEFT", 0, -2)
end

local function SkinPet()
	PetFrameFlash:SetParent(PetFrame)
	PetFrameFlash:SetDrawLayer("BACKGROUND")
	Art(PetFrameFlash, TF.."UI-PartyFrame-Flash", 128, 64, 0, 1, 1, 0)
	Point(PetFrameFlash, "TOPLEFT", PetFrame, "TOPLEFT", -4, 11)
	PetPortrait:SetSize(37, 37)
	Point(PetPortrait, "TOPLEFT", PetFrame, "TOPLEFT", 7, -6)
	Point(PetHitIndicator, "CENTER", PetFrame, "TOPLEFT", 28, -27)
	for _, kind in ipairs({ "Health", "Mana" }) do
		local y = kind == "Health" and -26 or -35
		Point(_G["PetFrame"..kind.."BarText"], "CENTER", PetFrame, "TOPLEFT", 82, y)
		Point(_G["PetFrame"..kind.."BarTextLeft"], "LEFT", PetFrame, "TOPLEFT", 46, y)
		Point(_G["PetFrame"..kind.."BarTextRight"], "RIGHT", PetFrame, "TOPLEFT", 113, y)
	end
	PetName:SetWidth(140)
	PetName:SetJustifyH("LEFT")
	Point(PetName, "BOTTOMLEFT", PetFrame, "BOTTOMLEFT", 52, 33)
	Art(PetAttackModeTexture, TF.."UI-Player-AttackStatus", 76, 64, 0.703125, 1, 0, 1)
	Point(PetAttackModeTexture, "TOPLEFT", PetFrame, "TOPLEFT", 6, -9)
	PetFrameHealthBar:SetSize(69, 8)
	Point(PetFrameHealthBar, "TOPLEFT", PetFrame, "TOPLEFT", 47, -22)
	PetFrameManaBar:SetSize(69, 8)
	Point(PetFrameManaBar, "TOPLEFT", PetFrame, "TOPLEFT", 47, -29)
	if PetFrameHappiness then
		Point(PetFrameHappiness, "LEFT", PetFrame, "RIGHT", -7, -4)
	end
	PetFrameBackground:Hide()
	Hide(PetFrame.PortraitBackground)
	SkinBars(PetFrameHealthBar, PetFrameManaBar)
	PetArt()
	hooksecurefunc("PetFrame_Update", PetArt)
	Protected(function()
		PetFrame:SetSize(128, 53)
	end)
end

local function PartyArt(frame)
	local vehicle = frame.state == "vehicle"
	local dx = vehicle and -3 or 0
	local healthBar = frame.healthbar or frame.HealthBar
	local manaBar = frame.manabar or frame.ManaBar
	local healthContainer = frame.HealthBarContainer
	if vehicle and frame.VehicleTexture then
		local natural = UnitVehicleSkin(frame.unitToken) == "Natural"
		Art(frame.VehicleTexture, VF..(natural and "UI-Vehicles-PartyFrame-Organic" or "UI-Vehicles-PartyFrame"), 128, 64)
		Point(frame.VehicleTexture, "TOPLEFT", frame, "TOPLEFT", -6, 6)
	end
	if frame.Flash then
		Art(frame.Flash, TF.."UI-PartyFrame-Flash", 128, 64)
		Point(frame.Flash, "TOPLEFT", frame, "TOPLEFT", -3, 2)
	end
	if frame.Status then
		Art(frame.Status, [[Interface\Buttons\UI-Debuff-Overlays]], 36, 36, 0, 0.2734375, 0, 0.5625)
		frame.Status:SetBlendMode("ADD")
		Point(frame.Status, "CENTER", frame.Portrait, "CENTER")
	end
	Unmask(frame.Portrait, frame.PortraitMask)
	Point(frame.Portrait, "TOPLEFT", frame, "TOPLEFT", vehicle and 4 or 7, vehicle and -9 or -6)
	if frame.LeaderIcon then Point(frame.LeaderIcon, "TOPLEFT", frame, "TOPLEFT", dx, 0) end
	if frame.GuideIcon then Point(frame.GuideIcon, "TOPLEFT", frame, "TOPLEFT", dx, 0) end
	if frame.MasterIcon then Point(frame.MasterIcon, "TOPLEFT", frame, "TOPLEFT", 32 + dx, 0) end
	if frame.PVPIcon then Point(frame.PVPIcon, "TOPLEFT", frame, "TOPLEFT", -9 + dx, -15) end
	if frame.Disconnect then Point(frame.Disconnect, "LEFT", frame, "LEFT", -7 + dx, -1) end
	if healthContainer then
		Point(healthContainer, "TOPLEFT", frame, "TOPLEFT", 47, -12)
		healthContainer:SetSize(70, 8)
	end
	if healthBar then
		healthBar:SetSize(70, 8)
		Point(healthBar, "TOPLEFT", frame, "TOPLEFT", 47, -12)
	end
	if manaBar then
		manaBar:SetSize(70, 8)
		Point(manaBar, "TOPLEFT", frame, "TOPLEFT", 47, -21)
	end
	local healthText = (healthContainer and healthContainer.CenterText) or (healthBar and BarText(healthBar))
	local healthLeft = (healthContainer and healthContainer.LeftText) or (healthBar and healthBar.LeftText)
	local healthRight = (healthContainer and healthContainer.RightText) or (healthBar and healthBar.RightText)
	if healthText then Point(healthText, "CENTER", frame, "CENTER", 20, 12) end
	if healthLeft then Point(healthLeft, "LEFT", frame, "LEFT", 42, 12) end
	if healthRight then Point(healthRight, "RIGHT", frame, "RIGHT", -10, 12) end
	if manaBar then
		local manaText = BarText(manaBar) or manaBar.CenterText
		if manaText then Point(manaText, "CENTER", frame, "CENTER", 20, 2) end
		if manaBar.LeftText then Point(manaBar.LeftText, "LEFT", frame, "LEFT", 42, 2) end
		if manaBar.RightText then Point(manaBar.RightText, "RIGHT", frame, "RIGHT", -10, 2) end
	end
	if frame.name then
		frame.name:SetWidth(0)
		Point(frame.name, "BOTTOMLEFT", frame, "BOTTOMLEFT", 50, 43)
	end
	if healthBar then
		HealthColor(healthBar)
	end
	if manaBar then
		ManaColor(manaBar)
	end
end

local function PartyPvP(frame)
	local icon = frame.PVPIcon
	if not icon or not icon:IsShown() then
		return
	end
	local unit = frame:GetUnit()
	local faction = UnitFactionGroup(unit)
	if UnitIsPVPFreeForAll(unit) then
		Art(icon, TF.."UI-PVP-FFA", 32, 32)
	elseif faction then
		Art(icon, GF.."UI-Group-PVP-"..faction, 32, 32)
	end
end

local function PartyRole(frame)
	if not frame.RoleIcon then
		return
	end
	local isTank, isHealer, isDamage = UnitGroupRolesAssigned(frame:GetUnit())
	local role = isTank and "TANK" or isHealer and "HEALER" or isDamage and "DAMAGER"
	if role then
		Art(frame.RoleIcon, ROLES, 19, 19, GetTexCoordsForRoleSmallCircle(role))
	end
end

local function SkinParty(frame)
	local prefix = frame:GetName()
	local healthBar = frame.healthbar or frame.HealthBar
	local manaBar = frame.manabar or frame.ManaBar
	if frame.Flash then
		frame.Flash:SetParent(frame)
		frame.Flash:SetDrawLayer("BACKGROUND")
	end
	local background = _G[prefix.."Background"]
	if background then
		background:SetSize(72, 20)
		Point(background, "TOPLEFT", frame, "TOPLEFT", 45, -11)
	end
	Unmask(frame.Portrait, frame.PortraitMask)
	frame.Portrait:SetSize(37, 37)
	if frame.Texture then
		Art(frame.Texture, TF.."UI-PartyFrame", 128, 64)
		Point(frame.Texture, "TOPLEFT", frame, "TOPLEFT", 0, -2)
	end
	if frame.GuideIcon then
		Art(frame.GuideIcon, ROLES, 19, 19, 0, 0.296875, 0.015625, 0.3125)
	end
	if frame.RoleIcon then
		frame.RoleIcon:SetSize(19, 19)
		Point(frame.RoleIcon, "TOPLEFT", frame, "TOPLEFT", 7, -33)
	end
	if frame.AuraFrameContainer then
		Point(frame.AuraFrameContainer, "TOPLEFT", frame, "TOPLEFT", 48, -32)
	end
	if frame.notPresentIcon then
		Point(frame.notPresentIcon, "LEFT", frame, "RIGHT", -7, 5)
	end
	if frame.ReadyCheck then
		Point(frame.ReadyCheck, "CENTER", frame.Portrait, "CENTER")
	end
	SkinBars(healthBar, manaBar)

	local pet = frame.PetFrame
	if pet then
		local petTexture = pet.Texture or (pet:GetName() and _G[pet:GetName().."Texture"])
		local petFlash = pet.Flash or (pet:GetName() and _G[pet:GetName().."Flash"])
		local petPortrait = pet.Portrait or (pet:GetName() and _G[pet:GetName().."Portrait"])
		local function PetScale()
			if petTexture and petTexture.SetScale then
				petTexture:SetScale(1)
			end
		end
		if petTexture then
			Art(petTexture, TF.."UI-PartyFrame", 64, 32)
			Point(petTexture, "TOPLEFT", pet, "TOPLEFT", 0, -1)
		end
		if petFlash then
			Art(petFlash, TF.."UI-PartyFrame-Flash", 64, 32)
			Point(petFlash, "TOPLEFT", pet, "TOPLEFT", -1, 1)
		end
		if petPortrait then
			Unmask(petPortrait, pet.PortraitMask)
			petPortrait:SetSize(18, 18)
			Point(petPortrait, "TOPLEFT", pet, "TOPLEFT", 3, -3)
		end
		if pet.HealthBar then
			pet.HealthBar:SetSize(35, 4)
			Point(pet.HealthBar, "TOPLEFT", pet, "TOPLEFT", 23, -6)
			SkinBars(pet.HealthBar)
		end
		PetScale()
		pet:HookScript("OnShow", PetScale)
	end

	PartyArt(frame)
	PartyPvP(frame)
	PartyRole(frame)
	hooksecurefunc(frame, "ToPlayerArt", PartyArt)
	hooksecurefunc(frame, "ToVehicleArt", PartyArt)
	hooksecurefunc(frame, "UpdatePvPStatus", PartyPvP)
	hooksecurefunc(frame, "UpdateAssignedRoles", PartyRole)
	Protected(function()
		frame:SetSize(128, 53)
		if pet then
			pet:SetSize(64, 26)
		end
	end)
end

local function PlaceParty()
	if IsDefault(PartyFrame) then
		Point(PartyFrame, "TOPLEFT", CompactRaidFrameManager, "TOPRIGHT", 0, -20)
	end
	for i = 2, MAX_PARTY_MEMBERS do
		Point(_G["PartyMemberFrame"..i], "TOPLEFT", _G["PartyMemberFrame"..(i - 1)].PetFrame, "BOTTOMLEFT", -23, -10)
	end
end

local function SkinPartyFrames()
	for i = 1, MAX_PARTY_MEMBERS do
		SkinParty(_G["PartyMemberFrame"..i])
	end
	hooksecurefunc(PartyFrame, "Layout", function()
		Protected(PlaceParty)
	end)
	if PartyFrame.ApplySystemAnchor then
		hooksecurefunc(PartyFrame, "ApplySystemAnchor", function()
			Protected(PlaceParty)
		end)
	end
	Protected(PlaceParty)
end

local function MenuBarTop()
	local width, height = string.match((({ GetScreenResolutions() })[GetCurrentResolution()] or ""), "(%d+).-(%d+)")
	if width and tonumber(width) / tonumber(height) > 4 / 3 then
		return 75
	end
	return 55
end

local function Shown(frame)
	return frame and frame:IsShown()
end

local function CastBarOffset()
	local y = MenuBarTop() + 40
	if Shown(_G.VehicleMenuBar) then
		return y + 40
	end
	local left, right = Shown(MultiBarBottomLeft), Shown(MultiBarBottomRight)
	if left or right then
		y = y + 45
	end
	local pet = Shown(PetActionBarFrame) or Shown(ShapeshiftBarFrame) or Shown(MultiCastActionBarFrame) or Shown(PossessBarFrame) or Shown(MainMenuBarVehicleLeaveButton)
	if pet and not (right and not left) then
		y = y + 35
	end
	if Shown(ReputationWatchBar) and Shown(MainMenuExpBar) then
		y = y + 9
	end
	if Shown(TutorialFrameAlertButton) then
		y = y + 35
	end
	return y
end

local placingCastBar
local function PlaceCastBar()
	if placingCastBar or CastingBarFrame.attachedToPlayerFrame or CastingBarFrame:GetParent() ~= UIParentBottomManagedFrameContainer then
		return
	end
	placingCastBar = true
	Point(CastingBarFrame, "BOTTOM", UIParent, "BOTTOM", 0, CastBarOffset())
	if PetCastingBarFrame then
		Point(PetCastingBarFrame, "BOTTOM", CastingBarFrame, "TOP", 0, 12)
	end
	placingCastBar = nil
end

local function AttachCastBar()
	if not CastingBarFrame.attachedToPlayerFrame then
		return
	end
	if PetFrame:IsShown() then
		Point(CastingBarFrame, "TOP", PetFrame, "BOTTOM", 0, -4)
	elseif TotemFrame and TotemFrame:IsShown() then
		Point(CastingBarFrame, "TOP", TotemFrame, "BOTTOM", 0, 2)
	else
		local _, class = UnitClass("player")
		local y = (class == "DEATHKNIGHT" or class == "DRUID") and 5 or class == "SHAMAN" and -40 or 7
		Point(CastingBarFrame, "TOP", PlayerFrame, "BOTTOM", 0, y)
	end
	if PetCastingBarFrame then
		Point(PetCastingBarFrame, "TOP", CastingBarFrame, "TOP")
	end
end

local function CastBarLook(bar, look)
	bar.classicStyleCastBar = true
	bar.playCastFX = false
	local small = look ~= "CLASSIC"
	local border, flash, shield, text = bar.Border, bar.Flash, bar.BorderShield, bar.Text
	Art(border, CB..(small and "UI-CastingBar-Border-Small" or "UI-CastingBar-Border"))
	Art(flash, CB..(small and "UI-CastingBar-Flash-Small" or "UI-CastingBar-Flash"))
	flash:SetBlendMode("ADD")
	Art(shield, CB.."UI-CastingBar-Small-Shield")
	border:ClearAllPoints()
	flash:ClearAllPoints()
	shield:ClearAllPoints()
	text:ClearAllPoints()
	if small then
		bar:SetSize(bar.boss and 120 or 150, 10)
		border:SetSize(0, 49)
		border:SetPoint("TOPLEFT", -23, 20)
		border:SetPoint("TOPRIGHT", 23, 20)
		flash:SetSize(0, 49)
		flash:SetPoint("TOPLEFT", -23, 20)
		flash:SetPoint("TOPRIGHT", 23, 20)
		shield:SetSize(0, 49)
		shield:SetPoint("TOPLEFT", -28, 20)
		shield:SetPoint("TOPRIGHT", 18, 20)
		text:SetSize(0, 16)
		text:SetPoint("TOPLEFT", 0, 4)
		text:SetPoint("TOPRIGHT", 0, 4)
		text:SetFontObject(SystemFont_Shadow_Small)
		bar.Spark:SetTexCoord(0, 1, 0, 1)
		if bar.Icon then
			bar.Icon:SetSize(16, 16)
			Point(bar.Icon, "RIGHT", bar, "LEFT", -5, 0)
		end
	else
		bar:SetSize(195, 13)
		border:SetSize(256, 64)
		border:SetPoint("TOP", 0, 28)
		flash:SetSize(256, 64)
		flash:SetPoint("TOP", 0, 28)
		shield:SetSize(256, 64)
		shield:SetPoint("TOP", 0, 28)
		text:SetSize(185, 16)
		text:SetPoint("TOP", 0, 5)
		text:SetFontObject(GameFontHighlight)
		bar.Spark:SetTexCoord(0, 1, 0.0625, 1.0625)
	end
	if bar.TextBorder then
		bar.TextBorder:SetTexture(nil)
		bar.TextBorder:SetAlpha(0)
		bar.TextBorder:Hide()
	end
end

local skinnedCastBars = {}

local function CastBarColor(bar, isFull)
	if not skinnedCastBars[bar] then
		return
	end
	local info = CastingBarFrame_GetTypeInfo(bar, bar.barType)
	local color = info and (isFull and info.classicFullColor or info.classicFillColor) or CASTBAR_CLASSIC_YELLOW
	ClassicBar(bar):SetVertexColor(color.r, color.g, color.b)
end

local function SkinCastBar(bar, look)
	if not bar then
		return
	end
	skinnedCastBars[bar] = true
	bar.classicStyleCastBar = true
	bar.playCastFX = false
	ClassicBar(bar)
	bar.Background:SetTexture("Interface\\Buttons\\WHITE8X8")
	bar.Background:SetVertexColor(0, 0, 0, 0.5)
	bar.Background:SetTexCoord(0, 1, 0, 1)
	bar.Background:SetDrawLayer("BACKGROUND")
	bar.Background:ClearAllPoints()
	bar.Background:SetAllPoints(bar)
	Art(bar.Spark, CB.."UI-CastingBar-Spark", 32, 32)
	bar.Spark:SetBlendMode("ADD")
	CastBarLook(bar, look or bar.look)
	CastBarColor(bar, false)
end

local placingChildren
local function PlacePlayerChildren()
	if placingChildren then
		return
	end
	placingChildren = true
	local _, class = UnitClass("player")
	Point(PetFrame, "TOPLEFT", PlayerFrame, "TOPLEFT", 80, -60)
	if RuneFrame and class == "DEATHKNIGHT" and PlayerFrame.state ~= "vehicle" then
		RuneFrame:SetScale(1)
		Point(RuneFrame, "TOP", PlayerFrame, "BOTTOM", 52, 34)
	end
	if TotemFrame then
		if class == "DEATHKNIGHT" then
			Point(TotemFrame, "TOPLEFT", PlayerFrame, "TOPLEFT", PetFrame:IsShown() and 28 or 65, PetFrame:IsShown() and -75 or -55)
		else
			Point(TotemFrame, "TOPLEFT", PlayerFrame, "BOTTOMLEFT", 99, 38)
		end
	end
	AttachCastBar()
	placingChildren = nil
end

local function TotemIcon(button, _, duration, icon)
	if duration > 0 then
		local texture = _G[button:GetName().."IconTexture"]
		texture:SetTexture(icon)
		texture:SetTexCoord(0, 1, 0, 1)
	end
end

local function SkinTotems()
	if not TotemFrame then
		return
	end
	for i = 1, MAX_TOTEMS or 4 do
		local button = _G["TotemFrameTotem"..i]
		if button then
			local name = button:GetName()
			local background = _G[name.."Background"]
			if background then
				background:SetSize(34, 34)
			end
			for _, child in ipairs({ button:GetChildren() }) do
				if child.Border then
					child:SetSize(38, 38)
					Point(child, "CENTER", button, "CENTER")
					Art(child.Border, CF.."TotemBorder")
				end
			end
		end
	end
	if TotemFrameTotem1 then
		Point(TotemFrameTotem1, "TOPLEFT", TotemFrame, "TOPLEFT")
	end
	hooksecurefunc("TotemButton_Update", TotemIcon)
end

local function SkinCastBars()
	SkinCastBar(CastingBarFrame)
	SkinCastBar(PetCastingBarFrame)
	SkinCastBar(TargetFrameSpellBar, "UNITFRAME")
	SkinCastBar(FocusFrameSpellBar, "UNITFRAME")
	for i = 1, MAX_BOSS_FRAMES do
		SkinCastBar(_G["Boss"..i.."TargetFrameSpellBar"], "UNITFRAME")
	end
	hooksecurefunc("CastingBarFrame_SetLook", function(bar, look)
		if skinnedCastBars[bar] then
			CastBarLook(bar, look)
		end
	end)
	hooksecurefunc("CastingBarFrame_UpdateBarFillTexture", CastBarColor)
	hooksecurefunc("CastingBarFrame_FinishSpell", function(bar)
		CastBarColor(bar, true)
	end)
	hooksecurefunc(UIParentBottomManagedFrameContainer, "Layout", PlaceCastBar)
	if UIParent_ManageFramePositions then
		hooksecurefunc("UIParent_ManageFramePositions", PlaceCastBar)
	end
	for _, name in ipairs({ "MultiBarBottomLeft", "MultiBarBottomRight", "PetActionBarFrame", "ShapeshiftBarFrame", "MultiCastActionBarFrame",
		"PossessBarFrame", "MainMenuBarVehicleLeaveButton", "ReputationWatchBar", "MainMenuExpBar", "TutorialFrameAlertButton", "VehicleMenuBar" }) do
		local frame = _G[name]
		if frame then
			frame:HookScript("OnShow", PlaceCastBar)
			frame:HookScript("OnHide", PlaceCastBar)
		end
	end
	PlaceCastBar()
end

function M:OnEnable()
	SkinPlayer()
	SkinTargets()
	SkinBosses()
	SkinPet()
	SkinPartyFrames()
	SkinTotems()
	SkinCastBars()

	hooksecurefunc("UnitFrameHealthBar_UpdateHealthColor", HealthColor)
	hooksecurefunc("UnitFrameManaBar_UpdateType", ManaColor)
	hooksecurefunc("PlayerFrame_AdjustAttachments", function()
		Protected(PlacePlayerChildren)
	end)
	local bottomContainer = PlayerFrameBottomManagedFramesContainer.BottomManagedLayoutContainer
	if bottomContainer and bottomContainer.Layout then
		hooksecurefunc(bottomContainer, "Layout", function()
			Protected(PlacePlayerChildren)
		end)
	end
	Protected(PlacePlayerChildren)

	self:RegisterEvent("PLAYER_REGEN_ENABLED", function()
		for func in pairs(queued) do
			queued[func] = nil
			func()
		end
	end)
end
