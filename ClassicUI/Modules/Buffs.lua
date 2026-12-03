local L = LibStub("AceLocale-3.0"):GetLocale("ClassicUI")
local M = ClassicUI:NewModule("Buffs")
M.displayName = L["Buffs and debuffs"]

local BUFFS_PER_ROW = 8
local BUTTON_SIZE = 30
local HORIZ_SPACING = 5

local function RowSpacing()
	return SHOW_BUFF_DURATIONS == "1" and 15 or 5
end

local function SetPointRaw(frame, ...)
	local clearAllPoints = frame.ClearAllPointsBase or frame.ClearAllPoints
	local setPoint = frame.SetPointBase or frame.SetPoint
	clearAllPoints(frame)
	setPoint(frame, ...)
end

local function AnchorAura(button, frame, index)
	local col = (index - 1) % BUFFS_PER_ROW
	local row = floor((index - 1) / BUFFS_PER_ROW)
	button:SetScale(1)
	button:SetSize(BUTTON_SIZE, BUTTON_SIZE + 10)
	button:ClearAllPoints()
	button:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -col * (BUTTON_SIZE + HORIZ_SPACING), -row * (BUTTON_SIZE + RowSpacing()))
	button.Icon:ClearAllPoints()
	if button == BuffFrame.ConsolidatedBuffs then
		button.Icon:SetPoint("CENTER", button, "TOP", 0, -BUTTON_SIZE / 2)
	else
		button.Icon:SetPoint("TOP")
	end
	button.Duration:ClearAllPoints()
	button.Duration:SetPoint("TOP", button.Icon, "BOTTOM")
end

local function LayoutDebuffs()
	for index, button in ipairs(DebuffFrame.auraFrames) do
		AnchorAura(button, DebuffFrame, index)
	end
end

local function PlaceDebuffs()
	local numBuffs = BuffFrame.ConsolidatedBuffs:IsShown() and 1 or 0
	for _, button in ipairs(BuffFrame.auraFrames) do
		if button:IsShown() then
			numBuffs = numBuffs + 1
		end
	end
	local rows = ceil(numBuffs / BUFFS_PER_ROW)
	local offsetY = rows < 2 and (2 * RowSpacing() + BUTTON_SIZE) or rows * (RowSpacing() + BUTTON_SIZE)
	SetPointRaw(DebuffFrame, "TOPRIGHT", BuffFrame, "TOPRIGHT", 0, -BUTTON_SIZE - offsetY)
end

local function LayoutBuffs()
	local index = 0
	if BuffFrame.ConsolidatedBuffs:IsShown() then
		index = 1
		AnchorAura(BuffFrame.ConsolidatedBuffs, BuffFrame, index)
	end
	for _, button in ipairs(BuffFrame.auraFrames) do
		index = index + 1
		AnchorAura(button, BuffFrame, index)
	end
	PlaceDebuffs()
end

local function PlaceBuffs()
	local x, y = -180, -13
	for _, status in ipairs({ TicketStatusFrame, GMChatStatusFrame }) do
		if status and status:IsShown() then
			x, y = -205, min(y, -status:GetHeight())
		end
	end
	SetPointRaw(BuffFrame, "TOPRIGHT", UIParent, "TOPRIGHT", x, y)
	PlaceDebuffs()
end

local function StyleDebuffBorder(button, info)
	if button.auraType ~= "Debuff" then
		return
	end
	local border = button.DebuffBorder
	border:SetTexture("Interface\\Buttons\\UI-Debuff-Overlays")
	border:SetTexCoord(0.296875, 0.5703125, 0, 0.515625)
	border:SetSize(33, 32)
	local color = DebuffTypeColor[info.debuffType or "none"] or DebuffTypeColor["none"]
	border:SetVertexColor(color.r, color.g, color.b)
end

function M:OnEnable()
	local consolidated = BuffFrame.ConsolidatedBuffs
	consolidated.Icon:SetTexCoord(0, 0.5, 0, 1)
	consolidated.Icon:SetSize(64, 64)
	consolidated.Count:ClearAllPoints()
	consolidated.Count:SetPoint("BOTTOMRIGHT", consolidated, "TOPRIGHT", -2, 2 - BUTTON_SIZE)
	consolidated.Tooltip:ClearAllPoints()
	consolidated.Tooltip:SetPoint("TOPLEFT", consolidated, "TOPLEFT", 0, -BUTTON_SIZE)
	consolidated.Tooltip.Auras:SetScale(0.66)

	BuffFrame.CollapseAndExpandButton:Hide()
	BuffFrame.CollapseAndExpandButton:HookScript("OnShow", BuffFrame.CollapseAndExpandButton.Hide)

	for _, button in ipairs(BuffFrame.auraFrames) do
		button:SetHitRectInsets(0, 0, 0, 10)
	end
	for _, button in ipairs(DebuffFrame.auraFrames) do
		button:SetHitRectInsets(0, 0, 0, 10)
		hooksecurefunc(button, "Update", StyleDebuffBorder)
	end

	self:SecureHook(BuffFrame, "UpdateGridLayout", LayoutBuffs)
	self:SecureHook(BuffFrame, "UpdateAuraButtons", PlaceDebuffs)
	self:SecureHook(DebuffFrame, "UpdateGridLayout", LayoutDebuffs)
	self:SecureHook(BuffFrame, "ApplySystemAnchor", PlaceBuffs)
	self:SecureHook(DebuffFrame, "ApplySystemAnchor", PlaceDebuffs)
	self:SecureHook("UIParent_UpdateTopFramePositions", PlaceBuffs)
	self:SecureHook("BuffFrame_UpdateAllBuffAnchors", PlaceBuffs)
	self:SecureHook("BuffFrame_UpdatePositions", LayoutBuffs)

	LayoutBuffs()
	LayoutDebuffs()
	PlaceBuffs()
end
