---@meta
-- The addon's own types, for the language server only: not in the .toc.

---@class Addon: AceAddon, AceConsole-3.0, AceEvent-3.0
---@field L table<string, string> the texts in the client's language
---@field NAME string the folder's name
---@field SLASH_ALIAS string the slash command's short name
---@field isEra boolean Classic Era rather than WoW: Forever
---@field DEFAULTS { profile: AddonProfile, global: AddonGlobal }
---@field AREAS string[]
---@field AREA_NAMES table<string, string>
---@field MOTIONS table<string, string>
---@field SCHOOL_NAMES table<number, string> of one school of magic each
---@field schools LibOldSchoolColors
---@field SWEEP_SPELLS table<number, number>
---@field UNSURE table<string, string>
---@field OUTLINES table<string, string>
---@field db AddonDB
---@field areas table<string, AddonArea>
---@field places table<string, LibPutItTherePlace>
---@field DevOptions? fun(self: Addon): table only in a copy straight from the repository

---@class AddonDB: AceDBObject-3.0
---@field profile AddonProfile
---@field global AddonGlobal

---@class AddonProfile
---@field mover? LibPutItThereWay
---@field others boolean
---@field unsure "dim"|"show"|"hide"
---@field misses boolean
---@field power boolean
---@field least number
---@field merge number
---@field icons boolean
---@field shortFrom number
---@field debuffs boolean
---@field fades boolean
---@field font? string
---@field fonts table<string, string> kind of hit or school -> LibSharedMedia's name
---@field outline string
---@field schools boolean
---@field colors table<string, number[]>
---@field critSize number
---@field critMove string
---@field wallops boolean
---@field wallop number
---@field wallopMove string
---@field ko boolean
---@field reactions boolean
---@field healers boolean
---@field sounds table<string, string>
---@field buffs table<number, boolean>
---@field areas table<string, AddonAreaSettings>
---@field places table<string, table<string, LibPutItThereSpot>>

---@class AddonAreaSettings
---@field on boolean
---@field motion "up"|"down"|"fountain"|"still"
---@field size number
---@field seconds number
---@field distance number
---@field plates? boolean over nameplates; only for what happens to others, as are these two
---@field overX? number
---@field overY? number

---What the game gives an addon: it may be hidden.
---@alias AddonValue string|number|boolean|nil

---A hit on somebody else, while it is looked at.
---@class AddonRow
---@field mine boolean
---@field shown boolean
---@field foreign boolean certainly somebody else's
---@field spent boolean its magic was in a reaction
---@field unit string
---@field waits? boolean for a cast that explains it
---@field plate boolean told by a nameplate rather than as your target
---@field over? Frame the nameplate to show it over
---@field guid? string whom it hit; nil: hidden
---@field at number
---@field action string
---@field flag string "" when hidden
---@field amount number may be hidden
---@field school? number nil: hidden

---A heal on you that waits for its name.
---@class AddonHeal
---@field flag string "" when hidden
---@field amount number may be hidden
---@field school? number nil: hidden

---Who a heal on you was from.
---@class AddonHealer
---@field name? string may be hidden
---@field flag string of the heal
---@field at number

---What an area is to show.
---@class AddonShown
---@field action? string
---@field school? number
---@field icon? string|number
---@field amount? number may be hidden; nil for a word
---@field word? string
---@field format string of the number or the word
---@field scale number beside a normal hit
---@field r number
---@field g number
---@field b number
---@field crit boolean
---@field dim boolean
---@field wallop boolean
---@field reacts boolean
---@field plate? Frame the nameplate it goes over
---@field healer? string who healed you; may be hidden

---@class AddonLine
---@field frame Frame goes its way
---@field body Frame in it: bounces and shakes
---@field text FontString
---@field icon Texture
---@field edge Texture
---@field iconFile? string|number
---@field plate? Frame the nameplate it hangs from
---@field group AnimationGroup
---@field side Translation
---@field rise Translation
---@field drop Translation
---@field fade Alpha
---@field moves table<string, AnimationGroup> by LibAnimate's name
---@field entered? AnimationGroup the one it came in with
---@field number number the how manieth of the area
---@field at number when something was last added
---@field leaves number until when something can be added
---@field count number
---@field from "TOP"|"BOTTOM" the edge it starts at
---@field y number how far from that edge
---@field bottom number where it stands still; -1 when it does not
---@field height number
---@field format string
---@field action? string
---@field school? number
---@field amount? number nil: nothing can be added
---@field crit boolean
---@field dim boolean
---@field wallop boolean

---@class AddonArea
---@field __index AddonArea
---@field key string
---@field frame Frame
---@field lines AddonLine[]
---@field number number
---@field free table<Frame, number> when the edge of the area, or a nameplate's, is free for a line
---@field left boolean the fountain's last side
---@field dots Texture[] that show the way its lines go
---@field shows? boolean whether they do
---@field DrawWay fun(self: AddonArea, first: number, side: number)
---@field ShowWay fun(self: AddonArea, on: boolean)
---@field Settings fun(self: AddonArea): AddonAreaSettings
---@field Fit fun(self: AddonArea)
---@field LetGo fun(self: AddonArea, plate: Frame)
---@field Show fun(self: AddonArea, shown: AddonShown)

---What C_UnitAuras.AddAuraSound is told: one of the two files.
---@class UnitAuraSoundInfo
---@field unitToken string
---@field spellID number
---@field soundFileName? string
---@field soundFileID? number
---@field outputChannel? string

---Something in the example fight, as Present takes it.
---@class AddonExample
---@field [1] string
---@field [2] string
---@field [3] string
---@field [4] number
---@field [5] number
---@field [6]? string
---@field [7]? boolean
---@field [8]? boolean
---@field react? number the school it meets
---@field healer? string

---Whose the example nameplate is.
---@class AddonExampleKind
---@field elv string ElvUI's name for it
---@field name string
---@field r number
---@field g number
---@field b number

---The example nameplate drawn here.
---@class AddonExamplePlate: Frame
---@field bar Texture
---@field name FontString
---@field auras Texture[]

---@class AddonElvMedia
---@field combatFont string

---A frame's place, as SetPoint takes it.
---@class AddonSpot
---@field [1] FramePoint
---@field [2] Frame
---@field [3] FramePoint
---@field [4] number
---@field [5] number

---ElvUI's example nameplate.
---@class AddonElvTestPlate: Frame
---@field frameType string
---@field __unit string
---@field Enable fun(self: AddonElvTestPlate)
---@field Disable fun(self: AddonElvTestPlate)
---@field UpdateAllElements fun(self: AddonElvTestPlate, event: string)

---@class AddonElvNamePlates
---@field Initialized? boolean
---@field TestFrame AddonElvTestPlate
---@field NAME_PLATE_UNIT_ADDED fun(plate: Frame, event: string, unit: string)
---@field DisablePlate fun(self: AddonElvNamePlates, plate: Frame)

---@class AddonElvEngine
---@field media AddonElvMedia
---@field NamePlates? AddonElvNamePlates

---ElvUI's global: its engine in [1]; nil when it is not loaded.
---@type AddonElvEngine[]?
ElvUI = nil

---What the game lays its own nameplates out by now.
---@class AddonNamePlateSetup
---@field verticalScale number
---@field insetWidth number
---@field healthBarHeight number
---@field castBarHeight number
---@field castBarFontHeight number
---@field castBarToHealthBarSpacing number
---@field unitNameAnchorStyle number of NamePlateConstants.NAME_ANCHOR_STYLES
---@field spellNameInsideCastBar boolean

---@type AddonNamePlateSetup
NamePlateSetupOptions = nil

---The game's words, by action or flag.
---@type table<string, string>
CombatFeedbackText = nil

---@class AddonGlobal
---@field game table<string, table<string, string>> the game's settings, as they were
---@field schools LibOldSchoolSaved
---@field dev? AddonDevData

---@class AddonDevData
---@field on boolean the dev screenshots are switched on
---@field shots table<string, string> when each kind was shot, which finds its screenshot

---@class AddonCommand
---@field args string what it takes, for the list
---@field help string what it does
---@field run fun(rest: string)
