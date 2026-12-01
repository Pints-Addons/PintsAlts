-- Pint's Alts: Attune - your characters' raid attunements and dungeon keys, step by step. Each character records its own
-- progress when you log in on it (which steps it's handed in, which it has in its quest log); the Attune tab lays them
-- side by side. Chains and quest IDs from the CMaNGOS Classic world database (https://github.com/cmangos/classic-db, GPL).
local ADDON, NS = ...
local L = NS.L
local A = {}
NS.Attune = A

-- a step is one quest, or several that are all needed ({ ids..., all = true }) or any one of which will do ({ any = true })
-- q[id] = { title, level, who starts it, note }
local Q = {
	[7848] = { "Attunement to the Core", 60, "Lothos Riftwaker (Blackrock Mountain)", "Bring a Core Fragment from the far end of Blackrock Depths' Molten Bridge." },
	[7761] = { "Blackhand's Command", 60, "Blackhand's Command (item)", "Read the letter dropped by the Scarshield Quartermaster outside Lower Blackrock Spire." },
	[4742] = { "Seal of Ascension", 60, "Vaelan (Lower Blackrock Spire)", "Loot an Unadorned Seal of Ascension, then the three gemstones of command from the generals." },
	[4743] = { "Seal of Ascension", 60, "Vaelan (Lower Blackrock Spire)", "Have the seal forged with the blood of a black dragon champion." },
	[3801] = { "Dark Iron Legacy", 52, "Franclorn Forgewright (Blackrock Mountain)", "His ghost by the Molten Bridge - you need to be dead to see him." },
	[3802] = { "Dark Iron Legacy", 52, "Franclorn Forgewright (Blackrock Mountain)", "Take Ironfel from Fineous Darkvire and lay it on the shrine - the Shadowforge Key." },
	[9121] = { "The Dread Citadel - Naxxramas (Honored)", 60, "Archmage Angela Dosantos (Light's Hope Chapel)", "Argent Dawn Honored or better; the cost falls the higher your standing." },
	[9122] = { "The Dread Citadel - Naxxramas (Revered)", 60, "Archmage Angela Dosantos (Light's Hope Chapel)", "" },
	[9123] = { "The Dread Citadel - Naxxramas (Exalted)", 60, "Archmage Angela Dosantos (Light's Hope Chapel)", "" },
	-- Onyxia: Horde
	[4903] = { "Warlord's Command", 60, "Warlord's Command (item)", "Dropped in Lower Blackrock Spire; kill Highlord Omokk, War Master Voone and Overlord Wyrmthalak." },
	[4941] = { "Eitrigg's Wisdom", 60, "Warlord Goretooth (Kargath, Badlands)", "" },
	[4974] = { "For The Horde!", 60, "Thrall (Orgrimmar)", "Bring Thrall the head of Rend Blackhand (Upper Blackrock Spire)." },
	[6566] = { "What the Wind Carries", 60, "Thrall (Orgrimmar)", "" },
	[6567] = { "The Champion of the Horde", 60, "Thrall (Orgrimmar)", "Find Rexxar, who walks the roads of Desolace." },
	[6568] = { "The Testament of Rexxar", 60, "Rexxar (Desolace)", "" },
	[6569] = { "Oculus Illusions", 60, "Myranda the Hag (Western Plaguelands)", "Black Dragonspawn Eyes from Upper Blackrock Spire." },
	[6570] = { "Emberstrife", 60, "Myranda the Hag (Western Plaguelands)", "Find Emberstrife in the Wyrmbog, Dustwallow Marsh." },
	[6582] = { "The Test of Skulls, Scryer", 60, "Emberstrife (Dustwallow Marsh)", "Scryer, in Winterspring." },
	[6583] = { "The Test of Skulls, Somnus", 60, "Emberstrife (Dustwallow Marsh)", "Somnus, in the Swamp of Sorrows." },
	[6584] = { "The Test of Skulls, Chronalis", 60, "Emberstrife (Dustwallow Marsh)", "Chronalis, in Tanaris (Caverns of Time)." },
	[6585] = { "The Test of Skulls, Axtroz", 60, "Emberstrife (Dustwallow Marsh)", "Axtroz, in the Wetlands (Grim Batol)." },
	[6601] = { "Ascension...", 60, "Emberstrife (Dustwallow Marsh)", "Kill General Drakkisath in Upper Blackrock Spire." },
	[6602] = { "Blood of the Black Dragon Champion", 60, "Rexxar (Desolace)", "Attuned: the Drakefire Amulet." },
	-- Onyxia: Alliance
	[4182] = { "Dragonkin Menace", 54, "Helendis Riverhorn (Burning Steppes)", "" },
	[4183] = { "The True Masters", 54, "Helendis Riverhorn (Burning Steppes)", "" },
	[4184] = { "The True Masters", 54, "Magistrate Solomon (Lakeshire)", "" },
	[4185] = { "The True Masters", 54, "Highlord Bolvar Fordragon (Stormwind)", "" },
	[4186] = { "The True Masters", 54, "Highlord Bolvar Fordragon (Stormwind)", "" },
	[4223] = { "The True Masters", 54, "Magistrate Solomon (Lakeshire)", "" },
	[4224] = { "The True Masters", 54, "Marshal Maxwell (Burning Steppes)", "" },
	[4241] = { "Marshal Windsor", 54, "Marshal Maxwell (Burning Steppes)", "Find Marshal Windsor on the slope outside Blackrock Mountain." },
	[4242] = { "Abandoned Hope", 54, "Marshal Windsor (Blackrock Mountain)", "" },
	[4264] = { "A Crumpled Up Note", 58, "A Crumpled Up Note (item)", "Dropped by Dark Iron dwarves in Blackrock Depths." },
	[4282] = { "A Shred of Hope", 58, "Marshal Windsor (Blackrock Depths)", "Lost information from General Angerforge and Golem Lord Argelmach." },
	[4322] = { "Jail Break!", 58, "Marshal Windsor (Blackrock Depths)", "Escort Marshal Windsor out of the Detention Block." },
	[6402] = { "Stormwind Rendezvous", 60, "Marshal Maxwell (Burning Steppes)", "" },
	-- Onyxia's Lair: Horde (the Blood of the Black Dragon Champion)
	[98325] = { "Blood and Thunder", 55, "Warlord Goretooth (Kargath, Badlands)", "WoW Forever: talk it through with Goretooth (choose \"What roles?\"). He gives you Warlord Goretooth's Command - read it in your bags to start the next step." },
	[4903] = { "Warlord's Command", 55, "Warlord Goretooth (Kargath, Badlands)", "Kill Highlord Omokk, War Master Voone and Overlord Wyrmthalak in Lower Blackrock Spire; bring the Important Blackrock Documents." },
	[4941] = { "Eitrigg's Wisdom", 55, "Warlord Goretooth (Kargath, Badlands)", "Speak with Eitrigg in Orgrimmar, then Thrall." },
	[4974] = { "For The Horde!", 60, "Thrall (Orgrimmar)", "Bring Thrall the head of Rend Blackhand (Upper Blackrock Spire)." },
	[6566] = { "What the Wind Carries", 60, "Thrall (Orgrimmar)", "Listen to Thrall's story." },
	[6567] = { "The Champion of the Horde", 60, "Thrall (Orgrimmar)", "Find Rexxar, who wanders the road through Desolace." },
	[6568] = { "The Testament of Rexxar", 60, "Rexxar (Desolace)", "Take Rexxar's testament to Myranda the Hag (Western Plaguelands)." },
	[6569] = { "Oculus Illusions", 60, "Myranda the Hag (Western Plaguelands)", "Bring her 20 Black Dragonspawn Eyes (Upper Blackrock Spire)." },
	[6570] = { "Emberstrife", 60, "Myranda the Hag (Western Plaguelands)", "Wear the Amulet of Draconic Subversion and speak with Emberstrife in the Wyrmbog (Dustwallow Marsh)." },
	[6582] = { "The Test of Skulls, Scryer", 60, "Emberstrife (Dustwallow Marsh)", "Scryer's skull - Winterspring (Mazthoril)." },
	[6583] = { "The Test of Skulls, Somnus", 60, "Emberstrife (Dustwallow Marsh)", "Somnus' skull - the Swamp of Sorrows." },
	[6584] = { "The Test of Skulls, Chronalis", 60, "Emberstrife (Dustwallow Marsh)", "Chronalis' skull - Tanaris (Caverns of Time entrance)." },
	[6585] = { "The Test of Skulls, Axtroz", 60, "Emberstrife (Dustwallow Marsh)", "Axtroz's skull - the Wetlands (Grim Batol)." },
	[6601] = { "Ascension", 60, "Emberstrife (Dustwallow Marsh)", "Back to Rexxar in Desolace." },
	[6602] = { "Blood of the Black Dragon Champion", 60, "Rexxar (Desolace)", "Kill General Drakkisath in Upper Blackrock Spire. Attuned: the Drakefire Amulet." },
	-- Onyxia's Lair: Alliance (the Great Masquerade)
	[4182] = { "Dragonkin Menace", 52, "Helendis Riverhorn (Morgan's Vigil, Burning Steppes)", "Kill black dragonkin in the Burning Steppes." },
	[4183] = { "The True Masters", 52, "Helendis Riverhorn (Burning Steppes)", "Take the report to Magistrate Solomon (Lakeshire)." },
	[4184] = { "The True Masters", 52, "Magistrate Solomon (Lakeshire)", "On to Highlord Bolvar Fordragon (Stormwind Keep)." },
	[4185] = { "The True Masters", 52, "Highlord Bolvar Fordragon (Stormwind)", "Speak with Lady Katrana Prestor beside him." },
	[4186] = { "The True Masters", 52, "Highlord Bolvar Fordragon (Stormwind)", "Back to Magistrate Solomon (Lakeshire)." },
	[4223] = { "The True Masters", 54, "Magistrate Solomon (Lakeshire)", "Find Marshal Maxwell at Morgan's Vigil (Burning Steppes)." },
	[4224] = { "The True Masters", 54, "Marshal Maxwell (Burning Steppes)", "Find Ragged John in the Burning Steppes and hear his story." },
	[4241] = { "Marshal Windsor", 54, "Marshal Maxwell (Burning Steppes)", "Look for Marshal Windsor at Thaurissan's Prison in Blackrock Depths." },
	[4242] = { "Abandoned Hope", 56, "Marshal Windsor (Blackrock Depths)", "Back to Marshal Maxwell." },
	[4264] = { "A Crumpled Up Note", 58, "A Crumpled Up Note (item, Blackrock Depths)", "Dropped by Dark Iron dwarves in Blackrock Depths - take it to Marshal Windsor." },
	[4282] = { "A Shred of Hope", 58, "Marshal Windsor (Blackrock Depths)", "Recover his lost information from General Angerforge and Golem Lord Argelmach." },
	[4322] = { "Jail Break!", 58, "Marshal Windsor (Blackrock Depths)", "Free Marshal Windsor from the prison and get him out alive." },
	[6402] = { "Stormwind Rendezvous", 60, "Marshal Maxwell (Burning Steppes)", "Meet Squire Rowe at Stormwind's gates." },
	[6403] = { "The Great Masquerade", 60, "Reginald Windsor (Stormwind)", "Follow Reginald Windsor into Stormwind Keep and unmask Lady Prestor." },
	[6501] = { "The Dragon's Eye", 60, "Highlord Bolvar Fordragon (Stormwind)", "Take the Dragon's Eye to Haleh (Mazthoril, Winterspring)." },
	[6502] = { "Drakefire Amulet", 60, "Haleh (Winterspring)", "Kill General Drakkisath in Upper Blackrock Spire. Attuned: the Drakefire Amulet." },
	-- Scholomance key: Horde
	[5098] = { "All Along the Watchtowers", 56, "High Executor Derrington (Bulwark)", "" },
	[838]  = { "Scholomance", 55, "High Executor Derrington (Bulwark)", "" },
	[964]  = { "Skeletal Fragments", 57, "Apothecary Dithers (Bulwark)", "" },
	[5514] = { "Mold Rhymes With...", 57, "Apothecary Dithers (Bulwark)", "" },
	[5802] = { "Fire Plume Forged", 57, "Krinkle Goodsteel (Tanaris)", "" },
	[5804] = { "Araj's Scarab", 60, "Apothecary Dithers (Bulwark)", "Araj the Summoner, in Andorhal." },
	[5511] = { "The Key to Scholomance", 60, "High Executor Derrington (Bulwark)", "Attuned: the Skeleton Key." },
	-- Scholomance key: Alliance
	[5097] = { "All Along the Watchtowers", 56, "Commander Ashlam Valorfist (Chillwind Camp)", "" },
	[5533] = { "Scholomance", 55, "Commander Ashlam Valorfist (Chillwind Camp)", "" },
	[5537] = { "Skeletal Fragments", 57, "Alchemist Arbington (Chillwind Camp)", "" },
	[5538] = { "Mold Rhymes With...", 57, "Alchemist Arbington (Chillwind Camp)", "" },
	[5801] = { "Fire Plume Forged", 57, "Krinkle Goodsteel (Tanaris)", "" },
	[5803] = { "Araj's Scarab", 60, "Alchemist Arbington (Chillwind Camp)", "Araj the Summoner, in Andorhal." },
	[5505] = { "The Key to Scholomance", 60, "Alchemist Arbington (Chillwind Camp)", "Attuned: the Skeleton Key." },
}
A.Q = Q
-- what to do at each step, written out (shown under the step on the Attune tab)
local DESC = {
	-- Upper Blackrock Spire: the Seal of Ascension
	[4742] = "Vaelan stands just inside Lower Blackrock Spire. Loot an Unadorned Seal of Ascension (a drop from the Spire's "
		.. "trash), then the three gemstones from the generals of Lower Blackrock Spire: Gemstone of Spirestone (Highlord Omokk), "
		.. "Gemstone of Smolderthorn (Shadow Hunter Vosh'gajin) and Gemstone of Bloodaxe (War Master Voone). Bring all four to Vaelan.",
	[4743] = "Vaelan turns them into the Unforged Seal of Ascension. Take it to Emberstrife, the black dragon in the Wyrmbog "
		.. "(Dustwallow Marsh) - bring a group: wear him down below 10% health and use the seal on him to forge it in his "
		.. "blood. Back to Vaelan for the Seal of Ascension - the key to Upper Blackrock Spire.",
	-- the Shadowforge Key (Blackrock Depths)
	[3801] = "Franclorn Forgewright's ghost lies on his tomb in the middle of Blackrock Mountain's great chain bridge. You "
		.. "can only see him as a ghost: die nearby (falling into the lava works), run back as a spirit and talk to him. "
		.. "He tells how he built the Shadowforge Key's hammer, Ironfel.",
	[3802] = "In Blackrock Depths, kill Fineous Darkvire (by the Hall of Crafting) for Ironfel, then lay it on the Shrine of "
		.. "Thaurissan nearby - out comes the Shadowforge Key, which opens the doors deeper in. Hand the quest in to "
		.. "Franclorn (as a ghost again).",
	-- the Scholomance key (Horde)
	[5098] = "High Executor Derrington, at the Bulwark (the Tirisfal side of Western Plaguelands), gives you a Beacon Torch: "
		.. "mark the four Scourge watchtowers around Andorhal by standing at each tower's base and using the torch.",
	[838] = "Derrington sends you on to his apothecary for the next part - talk to Apothecary Dithers, also at the Bulwark.",
	[964] = "Dithers wants 15 Skeletal Fragments, from the skeletal Scourge in and around Andorhal.",
	[5514] = "Dithers sends the fragments to Krinkle Goodsteel in Gadgetzan (Tanaris) to make a mold for the key: bring "
		.. "Krinkle the Imbued Skeletal Fragments, an Arcanite Bar and 15 gold for the Skeleton Key Mold.",
	[5802] = "Krinkle wants the key cast in fire: take the mold and 2 Thorium Bars to the lava lake at the top of Fire Plume "
		.. "Ridge (Un'Goro Crater) and use the mold there - out comes the Unfinished Skeleton Key. Back to Krinkle.",
	[5804] = "Back at the Bulwark, Dithers needs Araj's Scarab: Araj the Summoner stands in the middle of Andorhal among his "
		.. "guards - a group helps. Bring the scarab to Dithers.",
	[5511] = "Hand the scarab and the unfinished key to High Executor Derrington: he finishes the Skeleton Key, which "
		.. "opens Scholomance's door on Caer Darrow (the island in the lake in Western Plaguelands).",
	-- the Scholomance key (Alliance)
	[5097] = "Commander Ashlam Valorfist, at Chillwind Camp (the south end of Western Plaguelands), gives you a Beacon Torch: "
		.. "mark the four Scourge watchtowers around Andorhal by standing at each tower's base and using the torch.",
	[5533] = "Valorfist sends you on to his alchemist for the next part - talk to Alchemist Arbington, also at Chillwind Camp.",
	[5537] = "Arbington wants 15 Skeletal Fragments, from the skeletal Scourge in and around Andorhal.",
	[5538] = "Arbington sends the fragments to Krinkle Goodsteel in Gadgetzan (Tanaris) to make a mold for the key: bring "
		.. "Krinkle the Imbued Skeletal Fragments, an Arcanite Bar and 15 gold for the Skeleton Key Mold.",
	[5801] = "Krinkle wants the key cast in fire: take the mold and 2 Thorium Bars to the lava lake at the top of Fire Plume "
		.. "Ridge (Un'Goro Crater) and use the mold there - out comes the Unfinished Skeleton Key. Back to Krinkle.",
	[5803] = "Back at Chillwind Camp, Arbington needs Araj's Scarab: Araj the Summoner stands in the middle of Andorhal among "
		.. "his guards - a group helps. Bring the scarab to Arbington.",
	[5505] = "Hand the scarab and the unfinished key to Alchemist Arbington: he finishes the Skeleton Key, which opens "
		.. "Scholomance's door on Caer Darrow (the island in the lake in Western Plaguelands).",
}
A.DESC = DESC
A.LIST = {
	{ key = "mc", name = "Molten Core", icon = "Interface\\Icons\\Spell_Fire_Incinerate", steps = { 7848 } },
	{ key = "onyh", name = "Onyxia's Lair", fac = "Horde", icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
		steps = { 4903, 4941, 4974, 6566, 6567, 6568, 6569, 6570, { 6582, 6583, 6584, all = true }, 6585, 6601, 6602 } },
	{ key = "onya", name = "Onyxia's Lair", fac = "Alliance", icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
		steps = { 4182, 4183, 4184, 4185, 4186, 4223, 4224, 4241, 4242, 4264, 4282, 4322, 6402, 6403, 6501, 6502 } },
	{ key = "bwl", name = "Blackwing Lair", icon = "Interface\\Icons\\INV_Misc_Head_Dragon_Black", steps = { 7761 } },
	{ key = "naxx", name = "Naxxramas", icon = "Interface\\Icons\\INV_Trinket_Naxxramas06", steps = { { 9121, 9122, 9123, any = true } } },
	{ key = "ubrs", name = "Upper Blackrock Spire", icon = "Interface\\Icons\\INV_Jewelry_Ring_01", steps = { 4742, 4743 } },
	{ key = "scholoh", name = "Scholomance key", fac = "Horde", icon = "Interface\\Icons\\INV_Misc_Key_11", steps = { 5098, 838, 964, 5514, 5802, 5804, 5511 } },
	{ key = "scholoa", name = "Scholomance key", fac = "Alliance", icon = "Interface\\Icons\\INV_Misc_Key_11", steps = { 5097, 5533, 5537, 5538, 5801, 5803, 5505 } },
	{ key = "brd", name = "Shadowforge Key (BRD)", icon = "Interface\\Icons\\INV_Misc_Key_08", steps = { 3801, 3802 } },
}
-- WoW Forever: the raids aren't open there yet (Molten Core, Onyxia, Blackwing Lair, Naxxramas) - their attunements stay off
-- the list until they are (/alts classic shows them)
-- (Onyxia's attunement shows there too: much of the chain is dungeon quests, worth tracking before the raid opens)
local RAIDS = { mc = true, bwl = true, naxx = true }
A.ALL = A.LIST
-- WoW Forever: Goretooth's Blood and Thunder comes first in the Horde Onyxia chain
if type(issecretvalue) == "function" then for _, c in ipairs(A.LIST) do if c.key == "onyh" then table.insert(c.steps, 1, 98325) end end end
function A.Shown()
	local out = {}
	if type(issecretvalue) ~= "function" or (PintsLedgerDB and PintsLedgerDB.showUnconfirmed) then
		-- (Classic Era: every chain, but only your own faction's)
		local fac = UnitFactionGroup("player")
		for _, c in ipairs(A.ALL) do if not c.fac or c.fac == fac then out[#out + 1] = c end end
		return out
	end
	local fac = UnitFactionGroup("player")
	for _, c in ipairs(A.ALL) do if not RAIDS[c.key] and (not c.fac or c.fac == fac) then out[#out + 1] = c end end
	return out
end

---------------------------------------------------------------- recording (the character you're logged in on)
local IsDone = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or IsQuestFlaggedCompleted
local function Rec()
	local r, n = L.Me()
	return r and n and PintsLedgerDB and PintsLedgerDB.chars and PintsLedgerDB.chars[r] and PintsLedgerDB.chars[r][n]
end
local function LogQuests()
	local out = {}
	if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
		for i = 1, (C_QuestLog.GetNumQuestLogEntries() or 0) do
			local info = C_QuestLog.GetInfo(i)
			if info and not info.isHeader and info.questID then out[info.questID] = true end
		end
	elseif GetNumQuestLogEntries and GetQuestLogTitle then
		for i = 1, (GetNumQuestLogEntries() or 0) do
			local _, _, _, isHeader, _, _, _, id = GetQuestLogTitle(i)
			if not isHeader and id then out[id] = true end
		end
	end
	return out
end
function A.Scan()
	local rec = Rec()
	if not rec or not IsDone then return end
	local done, log = {}, {}
	local inLog = LogQuests()
	for id in pairs(Q) do
		local ok, d = pcall(IsDone, id)
		if ok and d then done[id] = true end
		if inLog[id] then log[id] = true end
	end
	rec.attune = { done = done, log = log, t = time() }
	if A.Refresh then A.Refresh() end
end
do
	local f = CreateFrame("Frame")
	for _, e in ipairs({ "PLAYER_LOGIN", "QUEST_TURNED_IN", "QUEST_ACCEPTED", "QUEST_REMOVED" }) do pcall(f.RegisterEvent, f, e) end
	local pending
	f:SetScript("OnEvent", function(_, e)
		if pending then return end
		pending = true
		C_Timer.After(e == "PLAYER_LOGIN" and 6 or 1.5, function() pending = nil; pcall(A.Scan) end)
	end)
end

---------------------------------------------------------------- reading progress
local function StepIds(step) if type(step) == "table" then return step end return { step } end
-- a step's state for a character: "done", "log" (on it now), "part" (some of an all-of step), or nil
local function StepState(at, step)
	if not at then return nil end
	local ids = StepIds(step)
	local n, log = 0, false
	for _, id in ipairs(ids) do
		if at.done[id] then n = n + 1 end
		if at.log[id] then log = true end
	end
	local need = (type(step) == "table" and step.all) and #ids or 1
	if n >= need then return "done" end
	if log then return "log" end
	if n > 0 then return "part" end
end
-- how far a character has got: steps done (a later step done counts the earlier ones), attuned?
function A.Progress(c, e)
	local at = c.rec and c.rec.attune
	if not at then return nil end
	local last = 0
	for i, step in ipairs(e.steps) do if StepState(at, step) == "done" then last = i end end
	return last, last == #e.steps
end
local function FacOK(c, e) return not e.fac or not c.rec.faction or c.rec.faction == e.fac end

---------------------------------------------------------------- the page
local page, sel, nav, cells, heads, stepRows = nil, nil, {}, {}, {}, {}
local charMenu
-- the character picked in the list at the top left ("realm|name"), or nil for all your level 50+ characters
local function PickedKey() return PintsLedgerDB.ui.attuneChar end
local function Picked()
	local k = PickedKey()
	if not k then return nil end
	for _, c in ipairs(L.Characters()) do if (c.realm .. "|" .. c.name) == k then return c end end
end
local function ColName(c)
	local col = (RAID_CLASS_COLORS or {})[c.rec.classFile or ""]
	return ((col and ("|c" .. (col.colorStr or "ffffffff"))) or "|cffffffff") .. c.name .. "|r"
end
local STEPW, COLW, ROWH, NAVW = 380, 64, 20, 200    -- (steps wide enough for what each one says)
local CHECK, WAIT = "Interface\\RaidFrame\\ReadyCheck-Ready", "Interface\\RaidFrame\\ReadyCheck-Waiting"
local CLASS = RAID_CLASS_COLORS or {}
local function Chars(e)
	local out = {}
	for _, c in ipairs(L.Characters()) do
		if FacOK(c, e) then out[#out + 1] = c end
	end
	table.sort(out, function(a, b)
		local la, lb = a.rec.level or 0, b.rec.level or 0
		if la ~= lb then return la > lb end
		return a.name < b.name
	end)
	return out
end
local function StepTitle(step)
	local ids = StepIds(step)
	if #ids == 1 then return Q[ids[1]][1] end
	if step.all then return "The Test of Skulls (Scryer, Somnus, Chronalis)" end
	return (Q[ids[1]][1]:gsub(" %(.*", ""))
end

function A.Build(parent)
	page = parent
	local title = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); title:SetPoint("TOPLEFT", NAVW + 16, -4)
	page.title = title
	page.sub = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); page.sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
	page.sub:SetWidth(720); page.sub:SetJustifyH("LEFT")
	-- which character: all of them side by side, or one alt on its own (any level, either faction)
	local pick = CreateFrame("Button", nil, page, "BackdropTemplate")
	pick:SetSize(NAVW, 26); pick:SetPoint("TOPLEFT", 0, 0)
	pick:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10,
		insets = { left = 2, right = 2, top = 2, bottom = 2 } })
	pick:SetBackdropColor(0.15, 0.12, 0.05, 0.9); pick:SetBackdropBorderColor(1, 0.82, 0, 0.7)
	pick:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
	pick.text = pick:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); pick.text:SetPoint("LEFT", 8, 0); pick.text:SetPoint("RIGHT", -18, 0)
	pick.text:SetJustifyH("LEFT"); pick.text:SetWordWrap(false)
	pick.arrow = pick:CreateFontString(nil, "OVERLAY", "GameFontNormal"); pick.arrow:SetPoint("RIGHT", -6, 0); pick.arrow:SetText("v")
	pick:SetScript("OnClick", function(self)
		if not charMenu then
			charMenu = CreateFrame("Frame", "PintsLedgerAttuneMenu", self, "BackdropTemplate")
			charMenu:SetFrameStrata("FULLSCREEN_DIALOG"); charMenu:EnableMouse(true); charMenu:SetClampedToScreen(true)
			charMenu:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true,
				tileSize = 16, edgeSize = 14, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
			charMenu:SetBackdropColor(0, 0, 0, 0.95); charMenu.b = {}
			tinsert(UISpecialFrames, "PintsLedgerAttuneMenu")
		end
		if charMenu:IsShown() then charMenu:Hide(); return end
		local list = L.Characters()
		table.sort(list, function(a, b)
			local la, lb = a.rec.level or 0, b.rec.level or 0
			if la ~= lb then return la > lb end
			return a.name < b.name
		end)
		local items = { { key = false, text = "All level 50+ characters" } }
		for _, c in ipairs(list) do
			items[#items + 1] = { key = c.realm .. "|" .. c.name, text = ColName(c) .. "  |cff909090" .. (c.rec.level or "?") .. (c.rec.faction and (" " .. c.rec.faction) or "") .. "|r" }
		end
		for i, it in ipairs(items) do
			local b = charMenu.b[i]
			if not b then
				b = CreateFrame("Button", nil, charMenu); b:SetSize(NAVW + 20, 18); b:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 18)
				b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.t:SetPoint("LEFT", 4, 0)
				local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 0.82, 0, 0.18)
				charMenu.b[i] = b
			end
			local on = (it.key or nil) == PickedKey()
			b.t:SetText((on and "|cff40ff40> |r" or "   ") .. it.text)
			b:SetScript("OnClick", function() PintsLedgerDB.ui.attuneChar = it.key or nil; charMenu:Hide(); A.Refresh() end)
			b:Show()
		end
		for i = #items + 1, #charMenu.b do charMenu.b[i]:Hide() end
		charMenu:SetSize(NAVW + 32, #items * 18 + 12)
		charMenu:ClearAllPoints(); charMenu:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2); charMenu:Show()
	end)
	pick:SetScript("OnHide", function() if charMenu then charMenu:Hide() end end)
	page.pick = pick
	for i, e in ipairs(A.Shown()) do
		local b = CreateFrame("Button", nil, page, "BackdropTemplate")
		b:SetSize(NAVW, 34); b:SetPoint("TOPLEFT", 0, -32 - (i - 1) * 37)
		b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" }); b:SetBackdropColor(1, 0.82, 0, 0.06)
		b.sel = b:CreateTexture(nil, "ARTWORK"); b.sel:SetAllPoints(); b.sel:SetColorTexture(0.25, 0.55, 1, 0.3); b.sel:Hide()
		b:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
		b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetSize(28, 28); b.icon:SetPoint("LEFT", 3, 0); b.icon:SetTexture(e.icon)
		b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		b.name = b:CreateFontString(nil, "OVERLAY", "GameFontNormal"); b.name:SetPoint("TOPLEFT", 36, -4); b.name:SetText(e.name)
		b.count = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.count:SetPoint("BOTTOMLEFT", 36, 4)
		b:SetScript("OnClick", function() sel = e.key; PintsLedgerDB.ui.attune = e.key; A.Refresh() end)
		b.e = e
		nav[i] = b
	end
	-- the steps scroll (a long chain - Onyxia's - runs past the bottom of the window)
	page.scroll = CreateFrame("ScrollFrame", nil, page, "UIPanelScrollFrameTemplate")
	page.scroll:SetPoint("TOPLEFT", NAVW + 12, -46); page.scroll:SetPoint("BOTTOMRIGHT", -24, 2)
	page.grid = CreateFrame("Frame", nil, page.scroll)
	page.grid:SetSize(STEPW, 1)
	page.scroll:SetScrollChild(page.grid)
	-- (where the characters' names go, above the steps - not over the first step)
	page.none = page.grid:CreateFontString(nil, "OVERLAY", "GameFontDisable"); page.none:SetPoint("BOTTOMLEFT", page.grid, "TOPLEFT", STEPW, -28)
	page.hint = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); page.hint:SetPoint("BOTTOMLEFT", 2, 2); page.hint:SetWidth(NAVW)
	page.hint:SetJustifyH("LEFT")
	page.hint:SetText("Each character's progress is saved when you log in on it. Click a step to open it in Pint's Quest Book.")
end

local function Cell(i, j)
	cells[i] = cells[i] or {}
	local c = cells[i][j]
	if not c then
		c = page.grid:CreateTexture(nil, "OVERLAY"); c:SetSize(16, 16)
		cells[i][j] = c
	end
	return c
end
local function Head(j)
	local h = heads[j]
	if not h then
		h = page.grid:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); h:SetWidth(COLW - 2); h:SetHeight(28)
		h:SetJustifyH("CENTER"); h:SetJustifyV("BOTTOM"); h:SetWordWrap(true)
		heads[j] = h
	end
	return h
end
local function StepRow(i)
	local r = stepRows[i]
	if not r then
		r = CreateFrame("Button", nil, page.grid)
		r:SetHeight(ROWH)
		r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
		r:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
		r.num = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.num:SetPoint("LEFT", 2, 0); r.num:SetWidth(18); r.num:SetJustifyH("RIGHT")
		r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); r.text:SetPoint("LEFT", 24, 0); r.text:SetWidth(STEPW - 28)
		r.text:SetJustifyH("LEFT"); r.text:SetWordWrap(false)
		r.text:ClearAllPoints(); r.text:SetPoint("TOPLEFT", 24, -4)
		r.num:ClearAllPoints(); r.num:SetPoint("TOPLEFT", 2, -4)
		-- what to do, written out under the title
		r.desc = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); r.desc:SetPoint("TOPLEFT", r.text, "BOTTOMLEFT", 0, -2)
		r.desc:SetWidth(STEPW - 30); r.desc:SetJustifyH("LEFT"); r.desc:SetWordWrap(true); r.desc:SetTextColor(0.72, 0.68, 0.58)
		r:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			local ids = StepIds(self.step)
			for k, id in ipairs(ids) do
				local q = Q[id]
				GameTooltip:AddLine(("[%d] %s"):format(q[2], q[1]), 1, 0.82, 0)
				GameTooltip:AddLine("Starts: " .. q[3], 1, 1, 1, true)
				if q[4] ~= "" then GameTooltip:AddLine(q[4], 0.7, 0.7, 0.7, true) end
				if k < #ids then GameTooltip:AddLine(" ") end
			end
			if #ids > 1 then GameTooltip:AddLine(self.step.all and "All of these are needed." or "Any one of these will do.", 0.4, 0.8, 1) end
			GameTooltip:AddLine("Click: open in Pint's Quest Book", 0.5, 0.5, 0.5)
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		r:SetScript("OnClick", function(self)
			local QB = _G.PintsQuestBook
			local id = StepIds(self.step)[1]
			if QB and QB.OpenQuest then QB.OpenQuest(id) end
		end)
		stepRows[i] = r
	end
	return r
end

function A.Refresh()
	if not page or not page:IsVisible() then return end
	sel = sel or PintsLedgerDB.ui.attune
	local myFac = select(1, UnitFactionGroup("player"))
	-- the list on the left: each attunement with how many of your characters have it
	local cur
	local one = Picked()
	if PickedKey() and not one then PintsLedgerDB.ui.attuneChar = nil end
	page.pick.text:SetText(one and ("Character: " .. ColName(one) .. "  |cff909090" .. (one.rec.level or "?") .. "|r") or "Characters: all level 50+")
	if one and one.rec.faction then myFac = one.rec.faction end
	for _, b in ipairs(nav) do
		local e = b.e
		if one then
			-- one character: how far it has got on each
			local last, att = A.Progress(one, e)
			if not FacOK(one, e) then b.count:SetText("|cff808080the " .. e.fac .. " chain|r")
			elseif not one.rec.attune then b.count:SetText("|cff808080not scanned - log in on it once|r")
			elseif att then b.count:SetText("|cff40ff40Attuned|r")
			elseif last and last > 0 then b.count:SetText(("step %d of %d done"):format(last, #e.steps))
			else b.count:SetText("|cffb0b0b0not started|r") end
		else
			local n, of = 0, 0
			for _, c in ipairs(Chars(e)) do
				if (c.rec.level or 0) >= 50 or (c.rec.attune and A.Progress(c, e) or 0) > 0 then
					of = of + 1
					local _, att = A.Progress(c, e)
					if att then n = n + 1 end
				end
			end
			b.count:SetText(("%d of %d attuned"):format(n, of))
		end
		b.name:SetText(e.name .. (e.fac and ("  |cff909090(" .. e.fac .. ")|r") or ""))
		if not sel and (not e.fac or e.fac == myFac) then sel = e.key end
		b.sel:SetShown(e.key == sel)
		if e.key == sel then cur = e end
	end
	if not cur then return end
	page.title:SetText(cur.name .. (cur.fac and (" (" .. cur.fac .. ")") or ""))
	-- the characters across the top: your level 50+ ones of that faction (and any lower one that's started it)
	local chars = {}
	if one then chars[1] = one
	else
		for _, c in ipairs(Chars(cur)) do
			local p = c.rec.attune and A.Progress(c, cur) or 0
			if (c.rec.level or 0) >= 50 or p > 0 then chars[#chars + 1] = c end
		end
	end
	local room = math.max(1, math.floor(((page.scroll:GetWidth() or 0) - STEPW) / COLW))
	local more = #chars - room
	if more > 0 then for k = #chars, room + 1, -1 do table.remove(chars, k) end end
	page.sub:SetText(#cur.steps .. (#cur.steps == 1 and " step" or " steps") .. ". |TInterface\\RaidFrame\\ReadyCheck-Ready:12|t handed in   "
		.. "|TInterface\\RaidFrame\\ReadyCheck-Waiting:12|t in their quest log now" .. (more > 0 and ("   |cffff8040(" .. more .. " more characters don't fit)|r") or ""))
	page.none:SetShown(#chars == 0)
	page.none:SetText("No level 50+ " .. (cur.fac or "") .. " characters yet.")
	if one and not FacOK(one, cur) then page.sub:SetText(page.sub:GetText() .. "   |cffff8040(" .. one.name .. " is " .. (one.rec.faction or "?") .. " - this is the " .. cur.fac .. " chain)|r") end
	for j, c in ipairs(chars) do
		local h = Head(j)
		local col = CLASS[c.rec.classFile or ""]
		h:ClearAllPoints(); h:SetPoint("BOTTOMLEFT", page.grid, "TOPLEFT", STEPW + (j - 1) * COLW, -30)
		local seen = c.rec.attune and "" or "\n|cff808080not scanned|r"
		h:SetText(((col and ("|c" .. (col.colorStr or "ffffffff"))) or "|cffffffff") .. c.name .. "|r" .. seen)
		h:Show()
	end
	for j = #chars + 1, #heads do heads[j]:Hide() end
	-- one row per step, then the "Attuned" row
	local y = -34
	local total = #cur.steps + 1
	for i = 1, total do
		local r = StepRow(i)
		local step = cur.steps[i]
		r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, y); r:SetWidth(STEPW + #chars * COLW)
		r.bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.04 or 0)
		local rowH = ROWH
		if step then
			r.step = step; r:EnableMouse(true)
			r.num:SetText(i .. "."); r.text:SetText(StepTitle(step))
			local ids = StepIds(step)
			local d = ids[1] and DESC[ids[1]]
			if not d and ids[1] and Q[ids[1]] then d = ((Q[ids[1]][3] ~= "" and ("From " .. Q[ids[1]][3] .. ". ") or "") .. (Q[ids[1]][4] or "")) end
			r.desc:SetText(d or ""); r.desc:SetShown(d and d ~= "" and true or false)
			if r.desc:IsShown() then rowH = math.max(ROWH, 4 + r.text:GetStringHeight() + 2 + r.desc:GetStringHeight() + 6) end
		else
			r.step = nil; r:EnableMouse(false)
			r.num:SetText(""); r.text:SetText("|cffffd100Attuned|r"); r.desc:Hide()
			r.bg:SetColorTexture(1, 0.82, 0, 0.08)
		end
		r:SetHeight(rowH)
		r:Show()
		for j, c in ipairs(chars) do
			local t = Cell(i, j)
			t:ClearAllPoints(); t:SetPoint("CENTER", page.grid, "TOPLEFT", STEPW + (j - 1) * COLW + COLW / 2, y - rowH / 2)
			local at = c.rec.attune
			local last, att = A.Progress(c, cur)
			local st
			if step then st = StepState(at, step); if not st and last and i < last then st = "implied" end
			else st = att and "done" or nil end
			if st == "done" then t:SetTexture(CHECK); t:SetVertexColor(1, 1, 1); t:SetAlpha(1); t:Show()
			elseif st == "implied" then t:SetTexture(CHECK); t:SetVertexColor(1, 1, 1); t:SetAlpha(0.4); t:Show()
			elseif st == "log" then t:SetTexture(WAIT); t:SetVertexColor(1, 1, 1); t:SetAlpha(1); t:Show()
			elseif st == "part" then t:SetTexture(WAIT); t:SetVertexColor(1, 1, 1); t:SetAlpha(0.5); t:Show()
			else t:Hide() end
		end
		for j = #chars + 1, #(cells[i] or {}) do cells[i][j]:Hide() end
		y = y - rowH
	end
	page.grid:SetSize(math.max(STEPW + #chars * COLW, 1), math.max(-y + 4, 1))
	-- (a different chain starts at its top)
	if page.shownKey ~= cur.key then page.shownKey = cur.key; page.scroll:SetVerticalScroll(0) end
	for i = total + 1, #stepRows do
		stepRows[i]:Hide()
		for _, t in ipairs(cells[i] or {}) do t:Hide() end
	end
end
