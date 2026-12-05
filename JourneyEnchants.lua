-- Pint's Alts - BiS Journey: the recommended enchant for each slot, per spec, from Wowhead's WoW Forever "Enchants & Consumables"
-- guides (pulled November 29, 2026; the specs updated for level 60 since then re-pulled December 5, 2026). "slot:s<spell>,i<item>,...;..." best first (s = an enchant spell, i = an item:
-- armor kit, arcanum, scope...). Names come from the game.
local RAW = {
["affliction-warlock"]="chest:i252487,i252462,i252452,i252436;feet:i252487,i252462,i252452,i252436;hands:s25073,i252487,i252462,i252452;head:s22844;legs:s22844,i252487,i252462,i252452;mainhand:s1248805;neck:s1249057;twohand:s1248607,s1219580,s7793,s1248805;wrist:s1220624,s1248498,s1248459,s1248458",
["arcane-mage"]="chest:s20028,i252487;feet:s1328948,i252487;hands:s1213626,s13948,i252487;head:s22844;legs:s22844,i252487;mainhand:s1248805;neck:s1249057;offhand:s1219579;twohand:s1219580,s1248805;wrist:s1220624,s1248661",
["arms-warrior"]="chest:i252488,i252463,i252453,i252437;feet:i252488,i252463,i252453,i252437;hands:i252488,i252463,i252453,i252437;legs:i252488,i252463,i252453,i252437;mainhand:s1248760;neck:s1249019;twohand:s1248511,s1248760;wrist:s20010,s13939,s13661,s7782",
["assassination-rogue"]="mainhand:s20034,s23800;head:i11647,i18329;neck:s1249059;back:s1219587;chest:s20025,s1254965;wrist:s1248599;hands:s20012;legs:i11647,i18329;feet:s1328948,s20023",
["balance-druid"]="chest:i252487,i252436,i252452,i252462;feet:i252487,i252436,i252452,i252462;hands:s1213626,s1248645,i252436,i252452;head:s22844;legs:s22844,i252436,i252452,i252462;mainhand:s22749,s1248805;neck:s1249057;twohand:s1219580,s1248607,s1248805;wrist:s1220624,s1248459,s1248498",
["beast-mastery-hunter"]="back:s1219587;chest:s20025;feet:s20023;hands:s20012;head:i18329;legs:i18329;neck:s1249059;ranged:i279272;twohand:s27837;wrist:s1248599",
["combat-rogue"]="mainhand:s20034,s23800;head:i11647,i18329;neck:s1249059;back:s1219587;chest:s20025,s1254965;wrist:s1248599;hands:s20012;legs:i11647,i18329;feet:s1328948,s20023",
["demonology-warlock"]="chest:i252487,i252462,i252452,i252436;feet:i252487,i252462,i252452,i252436;hands:s25073,s25078,i252487,i252462;head:s22844;legs:s22844,i252487,i252462,i252452;mainhand:s1248805;neck:s1249057;twohand:s1248607,s1219580,s7793,s1248805;wrist:s1220624,s1248498,s1248459,s1248458",
["destruction-warlock"]="chest:i252487,i252462,i252452,i252436;feet:i252487,i252462,i252452,i252436;hands:s25078,s25073,i252487,i252462;head:s22844;legs:s22844,i252487,i252462,i252452;mainhand:s1248805;neck:s1249057;twohand:s1248607,s1219580,s7793,s1248805;wrist:s1220624,s1248498,s1248459,s1248458",
["discipline-priest"]="back:s13746;chest:s13663;feet:s13687;mainhand:s1248805,s1248757;twohand:s1248805,s1248757;wrist:s13642",
["elemental-shaman"]="back:i20735;chest:s1254966;feet:s1254966;hands:s1248645;head:i18330;legs:i18330;mainhand:s1248805;neck:s1249057;twohand:s1219580,s1248805;wrist:s1220624",
["enhancement-shaman"]="back:i273604;chest:i16253;feet:i16245;hands:i273623;head:i18329;legs:i18329;mainhand:s20034;neck:i249496;twohand:s20034;wrist:i16246",
["feral-dps-druid"]="twohand:s20030;mainhand:s20030;head:i11647,i18329,i11646;neck:s1249059,s1249019;shoulder:i18182,i18172;back:s1219587,s13882,s20015;chest:s20025,s13941,i15564;wrist:s1248599,s1248500,s20011;hands:s20012,s13815,i15564;legs:i11647,i252488,i15564;feet:s20023,s13935,s1328948",
["feral-tank-druid"]="back:s20015,s1219587;chest:i15564,s20026,s20025,i252488;feet:i15564,i252488,s1328948;hands:i15564,i252488,s1248640,s25080;head:i11646,i11645;legs:i15564,i11645,i252488;mainhand:s1248760,s20034,i6043,i5421;neck:s1249060,s1249019;shoulder:i18182;twohand:s1248760,s27837,s20034,s20030;wrist:s1248665,s20011,s20010,s1248599",
["fire-mage"]="chest:i252487;feet:s1328948,i252487;hands:i252487,s13948;head:s22844;legs:s22844,i252487;mainhand:s1248805;neck:s1249057;offhand:s1219579;twohand:s1219580,s1248805;wrist:s1220624",
["frost-mage"]="chest:i252487,i252462,i252452,i252436;feet:i252487,i252462,i252452,i252436;hands:i252487,i252462,i252452,i252436;head:s22844;legs:s22844,i252487,i252462,i252452;mainhand:s22749,s1248805;neck:s1249057;twohand:s1248607,s7793,s22749,s1248805;wrist:s1248498,s1248459,s1248458",
["fury-warrior"]="mainhand:s20034;twohand:s20034;head:i18329;shoulder:i18182;back:s1219587;chest:s20025;legs:i18329;hands:s20013;wrist:s20010;feet:s1328948",
["holy-paladin"]="chest:s13607;feet:s13890;legs:i252452;mainhand:s1248805;neck:s1249057;twohand:s1248805",
["holy-priest"]="head:i18330,i11649;neck:s1249058;back:s20015,s13746;chest:s20025,s20028;wrist:s23802,s20008;hands:s25079,i252487;legs:i18330,i11649;feet:i252487,s20024;mainhand:s1248757,s22750;offhand:s1219579",
["marksmanship-hunter"]="twohand:s27837;mainhand:s27837;ranged:i10548;head:i11647;neck:s1249059;back:s1219587;chest:s20025;wrist:s1248599;hands:s20012;legs:i11647;feet:s20023",
["protection-paladin"]="head:i11646;shoulder:i18182,i18172;neck:s1249060,s1249059;chest:s20026,i15564;wrist:s1248665,s20011;hands:i15564,s20012;legs:i11646,i15564;feet:s20020,s19057;mainhand:s23800,s1248760;offhand:s20017,s13689",
["protection-warrior"]="head:i11646;shoulder:i18182,i18172;neck:s1249060,s1249059;chest:s20026,i15564;wrist:s20011,s1248665;hands:i15564,s20012;legs:i11646,i15564;feet:s20020,s19057;mainhand:s23800,s1248760;offhand:s20017,s13817,s13689",
["restoration-druid"]="back:s20014;chest:s20025;feet:s1328948;hands:s1254770;head:s15406;legs:s15406;mainhand:s1248757;neck:s1249058;offhand:s1219579;twohand:s1248757",
["restoration-shaman"]="twohand:s1248636;mainhand:s1248757,s22750;offhand:s1219579;head:s22844;neck:s1249058,s1249057;back:s20014,s20015;chest:s20025,s1254770;wrist:s23802,s1248498;hands:s1254770,s25079;legs:s22844;feet:s1328948",
["retribution-paladin"]="mainhand:s20034,s1219580,i6043;twohand:s20034,s1219580,i6043;head:i18329;neck:s1249057,s1249019;back:s1219587;chest:s20025;wrist:s1220624,s20010;hands:s1213622,s13948,s20013;legs:i18329,i11645;feet:s20023",
["shadow-priest"]="twohand:s1219580;mainhand:s1248757;offhand:s1219579;head:i18330;neck:s1249057;shoulder:i18173;back:s20014,s13522;chest:i252487;wrist:s1220624;hands:i252487;legs:i18330,i252487;feet:i252487,s1328948",
["subtlety-rogue"]="mainhand:s20034,s23800;head:i11647,i18329;neck:s1249059;back:s1219587;chest:s20025,s1254965;wrist:s1248599;hands:s20012;legs:i11647,i18329;feet:s1328948,s20023",
}
-- specs whose Wowhead page is still the leveling list (their page says it will be updated for level 60)
-- (December 5, 2026: twelve of these were updated for level 60 and their lists replaced; these four still say they will be)
local LEVELING = { "arms-warrior", "discipline-priest", "elemental-shaman", "holy-paladin" }
local specs, note = {}, {}
for spec, s in pairs(RAW) do
	local t = {}
	for slot, list in s:gmatch("(%w+):([^;]+)") do
		t[slot] = {}
		for k, id in list:gmatch("([si])(%d+)") do t[slot][#t[slot] + 1] = { k, tonumber(id) } end
	end
	specs[spec] = t
end
for _, s in ipairs(LEVELING) do note[s] = "Wowhead's enchant list for this spec is still its leveling one; their page says it will be updated for level 60." end
PintsBisJourneyEnchants = { specs = specs, note = note }

-- Librams (Mathredis Firestar turns them into an arcanum for head or legs) and the arcanums themselves: their tooltip
-- says which specs have that arcanum on their BiS enchant list, and for which slot
local LIBRAM = { [11732] = { 11622 }, [11733] = { 11642 }, [11734] = { 11643 }, [11736] = { 11644 },
	[11737] = { 11645, 11646, 11647, 11648, 11649 }, [18332] = { 18329 }, [18333] = { 18330 }, [18334] = { 18331 } }
local SLOTNAME = { head = "Head", legs = "Legs" }
local function SpecName(slug)
	return (slug:gsub("%-dps%-", " (DPS) "):gsub("%-tank%-", " (tank) "):gsub("%-", " "):gsub("(%a)(%w*)", function(a, b) return a:upper() .. b end):gsub("%(Dps%)", "(DPS)"):gsub("%(Tank%)", "(tank)"))
end
-- (some lists name the arcanum by the enchant it casts - Arcanum of Focus is spell 22844 - so that counts too)
local ARC_SPELL = { [18330] = 22844 }
local function UseSpell(item)
	if ARC_SPELL[item] then return ARC_SPELL[item] end
	local f = (C_Item and C_Item.GetItemSpell) or GetItemSpell
	local ok, _, sp = pcall(f, item)
	return ok and sp or nil
end
local function Users(item)
	local by = {}
	local sp = UseSpell(item)
	for spec, slots in pairs(specs) do
		for slot, list in pairs(slots) do
			for rank, e in ipairs(list) do
				if (e[1] == "i" and e[2] == item) or (sp and e[1] == "s" and e[2] == sp) then
					local b = by[spec] or { best = false, slots = {} }; by[spec] = b
					if rank == 1 then b.best = true end
					b.slots[#b.slots + 1] = SLOTNAME[slot] or slot
				end
			end
		end
	end
	local out = {}
	for spec, b in pairs(by) do out[#out + 1] = { name = SpecName(spec), best = b.best, slots = table.concat(b.slots, ", "), leveling = note[spec] } end
	table.sort(out, function(a, b) if a.best ~= b.best then return a.best end return a.name < b.name end)
	return out
end
local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local function OnItem(tt)
	local _, link = tt:GetItem()
	local id = link and tonumber(link:match("item:(%d+)"))
	if not id then return end
	local arcs = LIBRAM[id] or nil
	if not arcs then
		for _, list in pairs(LIBRAM) do for _, a in ipairs(list) do if a == id then arcs = { id } end end end
	end
	if not arcs then return end
	local any = false
	for _, a in ipairs(arcs) do
		local users = Users(a)
		if #users > 0 then
			if not any then tt:AddLine(" "); any = true end
			local n = GII(a)
			if #arcs > 1 or LIBRAM[id] then tt:AddLine("|cffd4a017BiS enchant|r - " .. (n or ("item " .. a)) .. ":", 1, 1, 1) else tt:AddLine("|cffd4a017On these BiS enchant lists:|r", 1, 1, 1) end
			for _, u in ipairs(users) do
				tt:AddLine("  " .. u.name .. " |cff909090- " .. u.slots .. (u.best and "|r |cff40ff40best|r" or " (a choice)|r") .. (u.leveling and " |cff909090leveling list|r" or ""), 1, 1, 1)
			end
		end
	end
	if any then tt:Show() end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt) if tt == GameTooltip or tt == ItemRefTooltip then pcall(OnItem, tt) end end)
else
	GameTooltip:HookScript("OnTooltipSetItem", function(tt) pcall(OnItem, tt) end)
	if ItemRefTooltip then ItemRefTooltip:HookScript("OnTooltipSetItem", function(tt) pcall(OnItem, tt) end) end
end
