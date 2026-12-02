-- ------------------------------------------------------------ --
-- Addon: ClassicUI                                             --
--                                                              --
-- Author: Millán - C'Thun                                      --
--                                                              --
-- License: GNU GENERAL PUBLIC LICENSE, Version 3, 29 June 2007 --
-- ------------------------------------------------------------ --

ClassicUI = LibStub("AceAddon-3.0"):NewAddon("ClassicUI", "AceConsole-3.0", "AceEvent-3.0")

local AceConfig = LibStub("AceConfig-3.0")
local AceConfigDialog = LibStub("AceConfigDialog-3.0")
local AceDB = LibStub("AceDB-3.0")
local AceDBOptions = LibStub("AceDBOptions-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale("ClassicUI")

ClassicUI.VERSION = GetAddOnMetadata("ClassicUI", "Version")

ClassicUI:SetDefaultModuleState(false)
ClassicUI:SetDefaultModuleLibraries("AceEvent-3.0", "AceHook-3.0")

ClassicUI.defaults = {
	profile = {
		modules = {
			['*'] = true,
		},
	},
}

StaticPopupDialogs["CLASSICUI_RELOAD"] = {
	text = L["CLASSICUI_RELOAD"],
	button1 = ACCEPT,
	button2 = CANCEL,
	OnAccept = function() ReloadUI() end,
	timeout = 0,
	whileDead = 1,
	hideOnEscape = 1,
}

function ClassicUI:BuildOptions()
	local options = {
		type = "group",
		name = L["ClassicUI"],
		args = {
			general = {
				type = "group",
				name = L["ClassicUI"],
				order = 1,
				args = {
					desc = {
						type = "description",
						name = L["CLASSICUI_DESC"],
						order = 1,
					},
					modules = {
						type = "group",
						inline = true,
						name = L["Modules"],
						order = 2,
						args = {},
					},
				},
			},
		},
	}
	for name, module in self:IterateModules() do
		options.args.general.args.modules.args[name] = {
			type = "toggle",
			name = module.displayName or name,
			desc = module.description,
			width = "full",
			get = function() return self.db.profile.modules[name] end,
			set = function(_, value)
				self.db.profile.modules[name] = value
				if value then
					module:Enable()
				else
					StaticPopup_Show("CLASSICUI_RELOAD")
				end
			end,
		}
		if module.options then
			options.args[name] = module.options
		end
	end
	options.args.profiles = AceDBOptions:GetOptionsTable(self.db)
	return options
end

function ClassicUI:OnInitialize()
	self.db = AceDB:New("ClassicUI_DB", self.defaults, true)
	self.db.RegisterCallback(self, "OnProfileChanged", "RefreshConfig")
	self.db.RegisterCallback(self, "OnProfileCopied", "RefreshConfig")
	self.db.RegisterCallback(self, "OnProfileReset", "RefreshConfig")

	AceConfig:RegisterOptionsTable("ClassicUI", function() return self:BuildOptions() end)
	self.optionsFrame = AceConfigDialog:AddToBlizOptions("ClassicUI", L["ClassicUI"], nil, "general")
	for name, module in self:IterateModules() do
		if module.options then
			AceConfigDialog:AddToBlizOptions("ClassicUI", module.options.name, L["ClassicUI"], name)
		end
	end
	AceConfigDialog:AddToBlizOptions("ClassicUI", L["Profiles"], L["ClassicUI"], "profiles")

	self:RegisterChatCommand("classicui", "SlashCommand")
	self:RegisterChatCommand("cui", "SlashCommand")
end

function ClassicUI:OnEnable()
	for name, module in self:IterateModules() do
		if self.db.profile.modules[name] then
			module:Enable()
		end
	end
end

function ClassicUI:RefreshConfig()
	StaticPopup_Show("CLASSICUI_RELOAD")
end

function ClassicUI:SlashCommand()
	InterfaceOptionsFrame_OpenToCategory(self.optionsFrame)
	InterfaceOptionsFrame_OpenToCategory(self.optionsFrame)
end
