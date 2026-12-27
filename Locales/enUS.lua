local addonName = ...

-- English, the default: a missing translation falls back to these.
local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "enUS", true)

L.GENERAL = "General"
L.HELP_OPTIONS = "opens or closes the options"
L.HELP_TEST = "starts or stops an example fight"

L.DEALT = "What you deal"
L.TAKEN = "What you take"
L.HEALS = "Heals"
L.KILLS = "Killing blows"
L.SWEEPS = "One blow on several, such as Whirlwind"
L.CRITICAL = "Critical %s" -- a spell
L.AURAS = "Buffs and debuffs in combat"
L.BUFF = "Buff"
L.DEBUFF = "Debuff"
L.DEBUFFS = "Debuffs too"
L.FADES_TOO = "Say what ends too"
L.FADES = "%s fades"
L.PLATES = "Over the nameplate of who you hit"
L.PLATES_DESC = "Without a nameplate it shows in its own place. When the nameplate goes, the text goes on there."
L.PLATES_HEALS = "Over the nameplate of who you heal"
L.PLATES_HEALS_DESC =
    "Needs friendly nameplates. Without one it shows in its own place. What heals you stays there too."

L.OVER = "Choose where it starts"
L.OVER_DESC =
    "Shows an example nameplate with text going up from it, and a handle to drag that where you want. Press again when you are done."
L.OVER_HANDLE = "Drag: text starts here"
L.OVER_TIP = "Drag this to where the text starts. The right button puts it back."
L.OVER_X = "To the side"
L.OVER_Y = "Height"
L.OVER_Y_DESC = "From the middle of the nameplate."
L.EXAMPLE_ENEMY = "Enemy"
L.EXAMPLE_FRIEND = "Friend"

L.TEST = "Example fight"
L.TEST_DESC =
    "Starts or stops an example, to see what your settings do. With text over nameplates it brings a nameplate."
L.MOVE = "Move"
L.MOVE_DESC = "Starts or stops moving this place."
L.MOVER = "Moved with"
L.MOVER_DESC = "What you move the text with."
L.MOVER_CONFIRM = "This reloads the interface."

L.WHICH = "What shows"
L.UNSURE = "Maybe yours"
L.UNSURE_DESC =
    'In a group the game does not say whose a hit is. Your swings and casts tell most of it. What flies and what ticks needs the filter "My actions" in the Combat Log window, and your pet has to be added to that.'
L.UNSURE_DIM = "Show dimmed"
L.UNSURE_SHOW = "Show as any other"
L.UNSURE_HIDE = "Leave out"
L.OTHERS = "Hits on more than your target"
L.OTHERS_DESC = "On others you fight. It takes the nameplates of enemies."
L.MISSES = "Misses, dodges and so on"
L.POWER = "Mana, rage and energy you gain"
L.LEAST = "Leave out below"
L.LEAST_DESC = "Smaller numbers do not show."
L.MERGE = "Add up within"
L.MERGE_DESC =
    "In seconds. Hits of the same kind that follow each other this fast add up in one number. At 0 each has its own."

L.GAME = "The game's own numbers"
L.GAME_ENEMIES = "Hide those over enemies"
L.GAME_YOU = "Hide those over your own head"
L.GAME_DESC =
    "A setting of the game itself, for all your characters. Switch this off again before you remove the addon, and you have back what there was."

L.LOOK = "Look"
L.TEXT = "Text"
L.FONT = "Font"
L.FONTS = "A font of its own for"
L.FONT_SAME = "The same as the rest"
L.OUTLINE = "Outline"
L.OUTLINE_NONE = "None"
L.OUTLINE_THIN = "Thin"
L.OUTLINE_THICK = "Thick"
L.SHORT = "Short numbers"
L.SHORT_DESC = "Such as 2.1K and 12K."
L.SHORT_NEVER = "Never"
L.SHORT_THOUSAND = "From 1,000"
L.SHORT_TEN_THOUSAND = "From 10,000"
L.ICONS = "Icon of the spell or weapon"
L.COLORS = "Colours"
L.SCHOOLS = "Magic in the colour of its school"
L.HEAL = "Heals"
L.POWER_COLOR = "Mana, rage and energy"
L.MISS = "Misses"
L.CRITS = "Crits and wallops"
L.CRIT_SIZE = "Size of a crit"
L.CRIT_SIZE_DESC = "Times that of a normal hit. A wallop is bigger yet."
L.CRIT_MOVE = "A crit comes in with"
L.WALLOPS = "Wallops"
L.WALLOPS_DESC = "A hit far above your average gets a size and a move of its own."
L.WALLOP = "Times your average"
L.WALLOP_MOVE = "A wallop comes in with"
L.NO_MOVE = "Nothing"
L.HEALERS = "Name who heals you"
L.HEALERS_DESC =
    "What heals over time, and your own heals, come without a name. So does a heal when it is not certain whose it is."
L.REACTIONS = "Reactions, such as Frostfire"
L.REACTIONS_DESC =
    "When your magic hits an enemy within 3 seconds of another school, yours or somebody else's, the two are named beside the number."

L.SOUNDS = "Sounds"
L.SOUNDS_DESC =
    "Several at once are one: a killing blow goes before a wallop, and that before a crit. Hits that may be somebody else's have none."
L.SOUND_CRIT = "A crit"
L.SOUND_WALLOP = "A wallop"
L.SOUND_KILL = "A killing blow"
L.SOUND_BUFF = "One of the buffs below"
L.BUFFS = "Buffs you hear"
L.BUFFS_DESC = "They sound when you gain them, in a fight or not."
L.BUFFS_ADD = "Add a buff"
L.BUFFS_ADD_DESC =
    "The number of its spell, or its name when it is a spell of your own. Each rank has a number of its own."
L.BUFFS_UNKNOWN = "There is no such spell, or you do not know it. Use its number."

L.KO = "K.O."
L.KO_TOO = "With a skull and K.O."
L.KO_DESC = "The game does not always tell the hit you kill with. The skull then shows without a number."

L.AREAS = "Places"
L.ON = "Show"
L.MOTION = "The text goes"
L.MOTION_UP = "Up"
L.MOTION_DOWN = "Down"
L.MOTION_FOUNTAIN = "Like a fountain"
L.MOTION_STILL = "Nowhere"
L.SIZE = "Size"
L.SECONDS = "Seconds"
L.DISTANCE = "How far"
