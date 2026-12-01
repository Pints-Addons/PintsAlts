-- Pint's Alts - BiS Journey: the recommended enchant for each slot, per spec, from Wowhead's WoW Forever "Enchants & Consumables"
-- guides (pulled November 29, 2026). "slot:s<spell>,i<item>,...;..." best first (s = an enchant spell, i = an item:
-- armor kit, arcanum, scope...). Names come from the game.
local RAW = {
["affliction-warlock"]="chest:i252487,i252462,i252452,i252436;feet:i252487,i252462,i252452,i252436;hands:s25073,i252487,i252462,i252452;head:s22844;legs:s22844,i252487,i252462,i252452;mainhand:s1248805;neck:s1249057;twohand:s1248607,s1219580,s7793,s1248805;wrist:s1220624,s1248498,s1248459,s1248458",
["arcane-mage"]="chest:s20028,i252487;feet:s1328948,i252487;hands:s1213626,s13948,i252487;head:s22844;legs:s22844,i252487;mainhand:s1248805;neck:s1249057;offhand:s1219579;twohand:s1219580,s1248805;wrist:s1220624,s1248661",
["arms-warrior"]="chest:i252488,i252463,i252453,i252437;feet:i252488,i252463,i252453,i252437;hands:i252488,i252463,i252453,i252437;legs:i252488,i252463,i252453,i252437;mainhand:s1248760;neck:s1249019;twohand:s1248511,s1248760;wrist:s20010,s13939,s13661,s7782",
["assassination-rogue"]="back:s13882;chest:s13700;feet:s13890;hands:s13948;legs:s1255095;mainhand:s1248760;neck:s1249059;twohand:s1248760;wrist:s13939",
["balance-druid"]="chest:i252487,i252436,i252452,i252462;feet:i252487,i252436,i252452,i252462;hands:s1213626,s1248645,i252436,i252452;head:s22844;legs:s22844,i252436,i252452,i252462;mainhand:s22749,s1248805;neck:s1249057;twohand:s1219580,s1248607,s1248805;wrist:s1220624,s1248459,s1248498",
["beast-mastery-hunter"]="back:s1219587;chest:s20025;feet:s20023;hands:s20012;head:i18329;legs:i18329;neck:s1249059;ranged:i279272;twohand:s27837;wrist:s1248599",
["combat-rogue"]="back:s13882;chest:s13700;feet:s13890;hands:s13948;legs:s1255095;mainhand:s1248760;neck:s1249059;twohand:s1248760;wrist:s13939",
["demonology-warlock"]="chest:i252487,i252462,i252452,i252436;feet:i252487,i252462,i252452,i252436;hands:s25073,s25078,i252487,i252462;head:s22844;legs:s22844,i252487,i252462,i252452;mainhand:s1248805;neck:s1249057;twohand:s1248607,s1219580,s7793,s1248805;wrist:s1220624,s1248498,s1248459,s1248458",
["destruction-warlock"]="chest:i252487,i252462,i252452,i252436;feet:i252487,i252462,i252452,i252436;hands:s25078,s25073,i252487,i252462;head:s22844;legs:s22844,i252487,i252462,i252452;mainhand:s1248805;neck:s1249057;twohand:s1248607,s1219580,s7793,s1248805;wrist:s1220624,s1248498,s1248459,s1248458",
["discipline-priest"]="back:s13746;chest:s13663;feet:s13687;mainhand:s1248805,s1248757;twohand:s1248805,s1248757;wrist:s13642",
["elemental-shaman"]="back:i20735;chest:s1254966;feet:s1254966;hands:s1248645;head:i18330;legs:i18330;mainhand:s1248805;neck:s1249057;twohand:s1219580,s1248805;wrist:s1220624",
["enhancement-shaman"]="back:i273604;chest:i16253;feet:i16245;hands:i273623;head:i18329;legs:i18329;mainhand:s20034;neck:i249496;twohand:s20034;wrist:i16246",
["feral-dps-druid"]="chest:i252453;feet:i252453;hands:i252453;legs:i252453;mainhand:s1248760;twohand:s1248760",
["feral-tank-druid"]="back:s20015,s1219587;chest:i15564,s20026,s20025,i252488;feet:i15564,i252488,s1328948;hands:i15564,i252488,s1248640,s25080;head:i11646,i11645;legs:i15564,i11645,i252488;mainhand:s1248760,s20034,i6043,i5421;neck:s1249060,s1249019;shoulder:i18182;twohand:s1248760,s27837,s20034,s20030;wrist:s1248665,s20011,s20010,s1248599",
["fire-mage"]="chest:i252487;feet:s1328948,i252487;hands:i252487,s13948;head:s22844;legs:s22844,i252487;mainhand:s1248805;neck:s1249057;offhand:s1219579;twohand:s1219580,s1248805;wrist:s1220624",
["frost-mage"]="chest:i252487,i252462,i252452,i252436;feet:i252487,i252462,i252452,i252436;hands:i252487,i252462,i252452,i252436;head:s22844;legs:s22844,i252487,i252462,i252452;mainhand:s22749,s1248805;neck:s1249057;twohand:s1248607,s7793,s22749,s1248805;wrist:s1248498,s1248459,s1248458",
["fury-warrior"]="back:s13882;chest:s13700;feet:s13890;hands:i252437;legs:i252437;mainhand:s1248760;twohand:s1248760",
["holy-paladin"]="chest:s13607;feet:s13890;legs:i252452;mainhand:s1248805;neck:s1249057;twohand:s1248805",
["holy-priest"]="back:s13746;chest:s13663;feet:s13687;mainhand:s1248757;twohand:s1248757;wrist:s13642",
["marksmanship-hunter"]="back:s1219587;chest:s20025;feet:s20023;hands:s20012;head:i11647;legs:i11647;neck:s1249059;ranged:i279272;twohand:s27837;wrist:s1248599",
["protection-paladin"]="chest:i252487,i252462,i252452,i252436;feet:i252487,i252462,i252452,i252436;hands:i252487,i252462,i252452,i252436;legs:i252487,i252462,i252452,i252436;mainhand:s1248805,s1248760;neck:s1249057;offhand:i12645,i7967,i6042;twohand:s1248805,s1248760;wrist:s20010,s1248498,s13661,s7782",
["protection-warrior"]="chest:i252488,i252463,i252453,i252437;feet:i252488,i252463,i252453,i252437;hands:i252488,i252463,i252453,i252437;legs:i252488,i252463,i252453,i252437;mainhand:s13898,s1248760;neck:s1249019;offhand:i12645,i7967,i6042;twohand:s13898,s1248760;wrist:s20010,s13661,s7782",
["restoration-druid"]="back:s20014;chest:s20025;feet:s1328948;hands:s1254770;head:s15406;legs:s15406;mainhand:s1248757;neck:s1249058;offhand:s1219579;twohand:s1248757",
["restoration-shaman"]="back:i20735;chest:s1254966,s1255096,s1255124;feet:s1254966,s1255096,s1255124;hands:s25079,s1254966,s1255096,s1255124;head:i18330;legs:i18330,s1254966,s1255096,s1255124;mainhand:s22750;neck:s1249058;offhand:s1219579,s463871;twohand:s1248636;wrist:s23802,s1248459,s1248661,s20008",
["retribution-paladin"]="back:s1219587;chest:s20025;feet:s20023;hands:s1213622,s13948,s20013;head:i18329;legs:i18329,i11645;mainhand:s20034,i6043;neck:s1249057,s1249019;twohand:s1219580,s20034,i6043;wrist:s1220624,s20010",
["shadow-priest"]="back:s13746;chest:s13663;feet:s13687;mainhand:s1248805,s1248757;twohand:s1248805,s1248757;wrist:s13642",
["subtlety-rogue"]="back:s13882;chest:s13700;feet:s13890;hands:s13948;legs:s1255095;mainhand:s1248760;neck:s1249059;twohand:s1248760;wrist:s13939",
}
-- specs whose Wowhead page is still the leveling list (their page says it will be updated for level 60)
local LEVELING = { "arms-warrior", "assassination-rogue", "restoration-shaman", "combat-rogue", "discipline-priest", "elemental-shaman",
	"feral-dps-druid", "fury-warrior", "holy-paladin", "holy-priest", "marksmanship-hunter", "protection-paladin", "protection-warrior",
	"retribution-paladin", "shadow-priest", "subtlety-rogue" }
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
