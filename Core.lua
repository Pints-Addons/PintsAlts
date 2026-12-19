-- Pints Ledger: account-wide character ledger (data collection).
-- Every character you log into records its own snapshot; the window shows all of them.
local ADDON, NS = ...
-- Compatibility: WoW Forever runs on the modern game client, where these older functions moved or were renamed.
local GetItemInfo = GetItemInfo or (C_Item and C_Item.GetItemInfo)
local GetDetailedItemLevelInfo = GetDetailedItemLevelInfo or (C_Item and C_Item.GetDetailedItemLevelInfo)
local GetNumSkillLines, GetSkillLineInfo = GetNumSkillLines, GetSkillLineInfo
local NO_SKILL_LIST = not GetNumSkillLines   -- (WoW Forever: the skill list only has professions - weapons are added below)
if not GetNumSkillLines and GetProfessions then
	local lines = {}
	GetNumSkillLines = function()
		wipe(lines)
		local p = { GetProfessions() }
		for k = 1, 6 do
			if p[k] then
				local name, _, rank, maxRank = GetProfessionInfo(p[k])
				if name then lines[#lines + 1] = { name, rank, maxRank } end
			end
		end
		return #lines
	end
	GetSkillLineInfo = function(i)
		local l = lines[i]
		if l then return l[1], false, false, l[2], 0, 0, l[3] end
	end
end

local L = {}
_G.PintsLedger = L
NS.L = L

local realm, name, me, rec
local ev = CreateFrame("Frame")

---------------------------------------------------------------- helpers
local function now() return time() end
L.PROF_ICON = {
  Alchemy = "Interface\\Icons\\Trade_Alchemy", Blacksmithing = "Interface\\Icons\\Trade_BlackSmithing",
  Enchanting = "Interface\\Icons\\Trade_Engraving", Engineering = "Interface\\Icons\\Trade_Engineering",
  Herbalism = "Interface\\Icons\\Trade_Herbalism", Leatherworking = "Interface\\Icons\\Trade_LeatherWorking",
  Mining = "Interface\\Icons\\Trade_Mining", Skinning = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01",
  Tailoring = "Interface\\Icons\\Trade_Tailoring", Cooking = "Interface\\Icons\\INV_Misc_Food_15",
  ["First Aid"] = "Interface\\Icons\\Spell_Holy_SealOfSacrifice", Fishing = "Interface\\Icons\\Trade_Fishing",
}
local SECONDARY = { Cooking = true, ["First Aid"] = true, Fishing = true }

---------------------------------------------------------------- snapshots
local function ScanBasics()
  local _, classFile = UnitClass("player")
  rec.class, rec.classFile = UnitClass("player"), classFile
  local raceName, raceFile, raceID = UnitRace("player")
  rec.race, rec.raceFile, rec.raceID = raceName, raceFile, raceID
  rec.sex = UnitSex("player")
  rec.faction = UnitFactionGroup("player")
  rec.level = UnitLevel("player")
  local xp, xpMax = UnitXP("player"), UnitXPMax("player")
  -- the client reports 0 XP-to-level while the world is loading/unloading; keep the last good values then
  if (xpMax or 0) > 0 or (rec.level or 0) >= 60 then
    rec.xp, rec.xpMax = xp, xpMax
    rec.rested = GetXPExhaustion() or 0
    rec.resting = IsResting() and true or false
    -- (WoW Forever's Legacy talent Well Rested, this character's own: more rested than the usual cap of 150% of a level
    -- shows it's taken - its rank is worked out from how far over; /alts wellrested <0-5> sets it by hand)
    if xpMax and xpMax > 0 and rec.rested > xpMax * 1.5 + 1 then
      local rank = math.min(5, math.ceil(((rec.rested / (xpMax * 1.5)) - 1) / 0.04 - 0.001))
      if rank > (rec.wellRested or 0) then rec.wellRested = rank; rec.wellRestedHow = "seen from rested XP" end
    end
  end
  rec.money = GetMoney()
  rec.guild = (IsInGuild() and GetGuildInfo("player")) or nil
  rec.bind = GetBindLocation()
  rec.zone = GetRealZoneText()
  rec.lastOnline = now()
  rec.hardcore = C_GameRules and C_GameRules.IsHardcoreActive and C_GameRules.IsHardcoreActive() or nil
end

-- WoW Forever currencies (Merchant's Favor, Honor Points...): rec.cur[name] = amount. Their ids and icons are kept
-- account-wide in PintsLedgerDB.currencies, so an amount still reads when its group is folded in the Currency tab.
local function ScanCurrencies()
  local C = C_CurrencyInfo
  if not (C and C.GetCurrencyInfo and C.GetCurrencyListSize) then return end
  local known = PintsLedgerDB.currencies
  for i = 1, (C.GetCurrencyListSize() or 0) do
    local info = C.GetCurrencyListInfo(i)
    if info and not info.isHeader and info.name then
      local link = C.GetCurrencyListLink and C.GetCurrencyListLink(i)
      local id = link and tonumber(link:match("currency:(%d+)"))
      if id then known[info.name] = { id = id, icon = info.iconFileID } end
    end
  end
  rec.cur = rec.cur or {}
  for n, k in pairs(known) do
    local info = C.GetCurrencyInfo(k.id)
    if info and info.quantity then rec.cur[n] = info.quantity; k.icon = k.icon or info.iconFileID end
  end
end
L.ScanCurrencies = ScanCurrencies

local ScanSpecs
local function ScanTalents()
  pcall(ScanSpecs)
  -- the talent tree with the most points (trees 1-3, read the way Pint's Tips does: WoW Forever has no GetNumTalentTabs)
  local best, bestPts = nil, 0
  rec.specIndex = 0
  for i = 1, math.max(3, (GetNumTalentTabs and GetNumTalentTabs()) or 0) do
    local ok, a, b, c, d, e = pcall(GetTalentTabInfo, i)
    if ok and a then
      local tabName, pts
      if type(a) == "number" then tabName, pts = b, e else tabName, pts = a, c end   -- old vs new return order
      if type(pts) == "number" and pts > bestPts then best, bestPts, rec.specIndex = tabName, pts, i end
    end
  end
  rec.spec = best
  -- WoW Forever: the old talent functions say nothing there; Pint's Tips reads the trees the modern way
  if not best and _G.PintsTips and _G.PintsTips.ReadGrid then
    local ok, g = pcall(_G.PintsTips.ReadGrid, false)
    if ok and g then
      for i = 1, 3 do
        local t = g[i]
        if t and type(t.points) == "number" and t.points > bestPts then best, bestPts, rec.specIndex = t.name, t.points, i end
      end
      rec.spec = best
    end
  end
  -- no talent points to go on: the specialization the game says you chose, if it has one
  if not best then
    local get = (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization) or GetSpecialization
    local ok, i = pcall(function() return get and get() end)
    if ok and type(i) == "number" and i > 0 and i <= 3 then
      rec.specIndex = i
      local info = GetSpecializationInfo and { pcall(GetSpecializationInfo, i) }
      if info and info[1] and type(info[3]) == "string" then rec.spec = info[3] end
    end
  end
  -- (the tree you're playing now joins the specs this character has been seen playing)
  if type(rec.spec) == "string" and rec.spec ~= "" then rec.specsSeen = rec.specsSeen or {}; rec.specsSeen[rec.spec] = time() end
end

-- every spec the character plays: each talent group's main tree where the game says (dual specs), and every tree it has
-- been seen playing - for item tooltips' BiS lines (one per spec). rec.specsSeen[tree] = time last seen.
function ScanSpecs()
  rec.specsSeen = rec.specsSeen or {}
  local groups = (GetNumTalentGroups and GetNumTalentGroups()) or 1
  for g = 1, math.max(1, groups) do
    local best, bestPts = nil, 0
    for i = 1, 3 do
      local ok, a, b, c, d, e = pcall(GetTalentTabInfo, i, false, false, g)
      if ok and a then
        local tabName, pts
        if type(a) == "number" then tabName, pts = b, e else tabName, pts = a, c end
        if type(pts) == "number" and pts > bestPts and type(tabName) == "string" then best, bestPts = tabName, pts end
      end
    end
    if best then rec.specsSeen[best] = time() end
  end
  if rec.spec and type(rec.spec) == "string" then rec.specsSeen[rec.spec] = time() end
end
L.ScanSpecs = function() if rec then pcall(ScanSpecs) end end

local SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }
local function ScanGear()
  local sum, n = 0, 0
  for _, s in ipairs(SLOTS) do
    local link = GetInventoryItemLink("player", s)
    if link then
      local ilvl = (GetDetailedItemLevelInfo and GetDetailedItemLevelInfo(link)) or select(4, GetItemInfo(link))
      if ilvl then sum, n = sum + ilvl, n + 1 end
    end
  end
  rec.ilvl = n > 0 and (sum / n) or 0
  -- the gear itself, for the Characters tab
  rec.gear = {}
  for s = 1, 19 do rec.gear[s] = GetInventoryItemLink("player", s) end
  -- character sheet stats
  local st = {}
  for i = 1, 5 do local _, eff = UnitStat("player", i); st[i] = eff end
  local _, armor = UnitArmor("player")
  local apBase, apPos, apNeg = UnitAttackPower("player")
  local rapBase, rapPos, rapNeg = UnitRangedAttackPower("player")
  local res = {}
  for i = 2, 6 do local _, total = UnitResistance("player", i); res[i] = total end
  rec.stats = { str = st[1], agi = st[2], sta = st[3], int = st[4], spi = st[5], armor = armor,
    health = UnitHealthMax("player"), power = UnitPowerMax("player"), powerType = UnitPowerType("player"),
    ap = (apBase or 0) + (apPos or 0) + (apNeg or 0), rap = (rapBase or 0) + (rapPos or 0) + (rapNeg or 0), res = res,
    crit = GetCritChance and GetCritChance() or nil, dodge = GetDodgeChance and GetDodgeChance() or nil }
  -- GearScore from TacoTip when it's installed (optional)
  if TT_GS and TT_GS.GetScore then
    local ok, gs = pcall(TT_GS.GetScore, TT_GS, "player")
    if ok and gs and gs > 0 then
      rec.gs = gs
      local ok2, r, g, b = pcall(TT_GS.GetQuality, TT_GS, gs)
      if ok2 and r then rec.gsColor = { r, g, b } end
    end
  end
end

---------------------------------------------------------------- the next profession rank
-- Classic ranks: Apprentice 75, Journeyman 150, Expert 225, Artisan 300. The next rank can be learned once the skill
-- reaches the "skill" figure (and the character the "level"). Where: [faction] or a text for both.
local RANKS = {
  [75]  = { name = "Journeyman", cap = 150, skill = 50,  level = 10 },
  [150] = { name = "Expert",     cap = 225, skill = 125, level = 20 },
  [225] = { name = "Artisan",    cap = 300, skill = 200, level = 35 },
}
local CAPITAL = "any %s trainer in a capital city"
-- who and where: what (book/quest), who, town, cost (copper), and a position - world (cont, wx, wy, from the Classic
-- world database) or a zone map position (map = uiMapID, x, y) - turned into map coordinates by Pint's Quest Book
local G = 10000
local WHERE = {
  -- secondary skills: Expert from a book, Artisan from a quest
  Fishing = {
    Expert = { what = "Book \"Expert Fishing - The Bass and You\"", who = "Old Man Heming", town = "Booty Bay", cost = G,
               map = 1434, x = 27.4, y = 77.0 },   -- (Wowhead WoW Forever)
    Artisan = { what = "Quest \"Nat Pagle, Angler Extreme\"", who = "Nat Pagle", town = "Tidefury Cove, Dustwallow Marsh",
                cont = 1, wx = -4135.3, wy = -4052.0, note = "level 35" } },
  Cooking = {
    Expert = { Horde = { what = "\"Expert Cookbook\"", who = "Wulan", town = "Shadowprey Village, Desolace", cost = G, cont = 1, wx = -1635.9, wy = 3056.9 },
               Alliance = { what = "\"Expert Cookbook\"", who = "Shandrina", town = "Ashenvale", cost = G, cont = 1, wx = 2094.2, wy = -1153.4 } },
    Artisan = { what = "Quest \"Clamlette Surprise\"", who = "Dirge Quikcleave", town = "Gadgetzan", cont = 1, wx = -7168.3, wy = -3850.3,
                note = "level 35; 12 Giant Egg, 10 Zesty Clam Meat, 20 Alterac Swiss" } },
  ["First Aid"] = {
    Expert = { Horde = { what = "Book \"Expert First Aid - Under Wraps\"", who = "Balai Lok'Wein", town = "Brackenwall Village", cost = G, cont = 1, wx = -3095.8, wy = -2890.5 },
               Alliance = { what = "Book \"Expert First Aid - Under Wraps\"", who = "Deneb Walker", town = "Stromgarde Keep", cost = G, cont = 0, wx = -1545.4, wy = -1837.4 } },
    Artisan = { Horde = { what = "Quest \"Triage\"", who = "Doctor Gregory Victor", town = "Hammerfall", cont = 0, wx = -1018.8, wy = -3509.5, note = "level 35" },
                Alliance = { what = "Quest \"Triage\"", who = "Doctor Gustaf VanHowzen", town = "Theramore", cont = 1, wx = -3747.3, wy = -4532.2, note = "level 35" } } },
  -- primary professions: Journeyman from any city trainer; Expert and Artisan only from these trainers (Classic world
  -- database, via Pint's Recipe Sources). Mining is taught in full by every city mining trainer.
  Alchemy = {
    Expert = { Horde = { list = { { who = "Doctor Herbert Halsey", town = "the Apothecarium, Undercity", cont = 0, wx = 1408.5, wy = 414.9 } } },
                 Alliance = { list = { { who = "Ainethil", town = "Darnassus", cont = 1, wx = 10068.8, wy = 2357.6 } } } },
    Artisan = { Horde = { list = { { who = "Rogvar", town = "Stonard", cont = 0, wx = -10474.8, wy = -3336.0 } } },
                 Alliance = { list = { { who = "Kylanna Windwhisper", town = "Feathermoon Stronghold", cont = 1, wx = -4395.1, wy = 3174.2 } } } } },
  Blacksmithing = {
    Expert = { Horde = { list = { { who = "Saru Steelfury", town = "Orgrimmar", cont = 1, wx = 2059.0, wy = -4835.6 } } },
                 Alliance = { list = { { who = "Bengus Deepforge", town = "Ironforge", cont = 0, wx = -4788.0, wy = -1129.0 } } } },
    Artisan = { Horde = { list = { { who = "Brikk Keencraft", town = "Booty Bay", cont = 0, wx = -14383.0, wy = 370.8 } } },
                 Alliance = { list = { { who = "Brikk Keencraft", town = "Booty Bay", cont = 0, wx = -14383.0, wy = 370.8 } } } } },
  Enchanting = {
    Expert = { Horde = { list = { { who = "Hgarth", town = "Sun Rock Retreat, Stonetalon Mountains", cont = 1, wx = 1054.6, wy = 844.3 } } },
                 Alliance = { list = { { who = "Kitta Firewind", town = "Tower of Azora, Elwynn Forest", cont = 0, wx = -9576.3, wy = -718.1 } } } },
    Artisan = { Horde = { list = { { who = "Annora", town = "inside Uldaman, Badlands", note = "inside the dungeon" } } },
                 Alliance = { list = { { who = "Annora", town = "inside Uldaman, Badlands", note = "inside the dungeon" } } } } },
  Engineering = {
    Expert = { Horde = { list = { { who = "Roxxik", town = "Orgrimmar", cont = 1, wx = 2038.4, wy = -4749.0 } } },
                 Alliance = { list = { { who = "Springspindle Fizzlegear", town = "Ironforge", cont = 0, wx = -4799.0, wy = -1254.8 } } } },
    Artisan = { Horde = { list = { { who = "Buzzek Bracketswing", town = "Gadgetzan", cont = 1, wx = -7150.3, wy = -3830.2 } } },
                 Alliance = { list = { { who = "Buzzek Bracketswing", town = "Gadgetzan", cont = 1, wx = -7150.3, wy = -3830.2 } } } } },
  Leatherworking = {
    Expert = { Horde = { list = { { who = "Una", town = "Thunder Bluff", cont = 1, wx = -1146.2, wy = 83.5 } } },
                 Alliance = { list = { { who = "Telonis", town = "Darnassus", cont = 1, wx = 10086.3, wy = 2256.5 } } } },
    Artisan = { Horde = { list = { { who = "Hahrana Ironhide", town = "Camp Mojache", cont = 1, wx = -4364.5, wy = 273.5 } } },
                 Alliance = { list = { { who = "Drakk Stonehand", town = "Aerie Peak", cont = 0, wx = 350.4, wy = -2090.4 , note = "not yet seen on WoW Forever" }, { who = "Caryssia Moonhunter", town = "Feathermoon Stronghold", cont = 1, wx = -4523.6, wy = -772.9 , note = "not yet seen on WoW Forever" } } } } },
  Tailoring = {
    Expert = { Horde = { list = { { who = "Josef Gregorian", town = "Magic Quarter, Undercity", cont = 0, wx = 1681.5, wy = 194.4 } } },
                 Alliance = { list = { { who = "Georgio Bolero", town = "Mage Quarter, Stormwind", cont = 0, wx = -8938.1, wy = 800.7 } } } },
    Artisan = { Horde = { list = { { who = "Daryl Stack", town = "Tarren Mill", cont = 0, wx = -43.4, wy = -973.3 }, { who = "Meilosh", town = "Timbermaw Hold, Felwood", cont = 1, wx = 7025.6, wy = -2135.7, note = "needs Friendly with Timbermaw Hold - not yet seen on WoW Forever" } } },
                 Alliance = { list = { { who = "Timothy Worthington", town = "Theramore", cont = 1, wx = -3846.7, wy = -4449.2 }, { who = "Meilosh", town = "Timbermaw Hold, Felwood", cont = 1, wx = 7025.6, wy = -2135.7, note = "needs Friendly with Timbermaw Hold - not yet seen on WoW Forever" } } } } },
}
-- a place's world position (asks Pint's Quest Book to turn a zone map position into one)
local function PlaceWorld(pl)
  if pl.cont then return pl.cont, pl.wx, pl.wy end
  local QB = _G.PintsQuestBook
  if pl.map and QB and QB.MapToWorld then return QB.MapToWorld(pl.map, pl.x, pl.y) end
end
-- "Old Man Heming, Booty Bay (Stranglethorn Vale 27.4, 77.2)  1g"
function L.PlaceText(pl, short)
  if type(pl) == "string" then return pl end
  -- several trainers: "Daryl Stack (Tarren Mill) or Josef Gregorian (Magic Quarter, Undercity)"
  if pl.list then
    local parts = {}
    for _, one in ipairs(pl.list) do
      if short then parts[#parts + 1] = one.who .. " (" .. one.town .. ")"
      else parts[#parts + 1] = L.PlaceText(one) end
    end
    return table.concat(parts, short and "  or  " or "\n")
  end
  local zone, x, y
  local QB = _G.PintsQuestBook
  if pl.cont and QB and QB.Locate then
    local ok, zn, _, mx, my = pcall(QB.Locate, pl.cont, pl.wx, pl.wy)
    if ok and zn then zone, x, y = zn, mx, my end
  elseif pl.map then
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(pl.map)
    zone, x, y = info and info.name, pl.x, pl.y
  end
  local t = ((not short and pl.what) and (pl.what .. " - ") or "") .. pl.who .. ", " .. pl.town
  if zone and x then t = t .. ("  |cffffffff(%s %.1f, %.1f%s)|r"):format(zone, x, y, (pl.approx and not short) and " approx." or "")
  elseif zone then t = t .. "  |cffffffff(" .. zone .. ")|r" end
  if pl.cost then t = t .. "  " .. ((NS.Money and NS.Money(pl.cost)) or (math.floor(pl.cost / G) .. "g")) end
  if pl.note and not short then t = t .. "  |cffaaaaaa(" .. pl.note .. ")|r" end
  return t
end
-- point Pint's Quest Book's arrow at a place (true when it could)
function L.PlaceArrow(pl)
  if type(pl) ~= "table" then return false end
  if pl.list then
    -- the first one on the continent you're on (else the first)
    local here = select(4, UnitPosition and UnitPosition("player"))
    local pick = pl.list[1]
    for _, one in ipairs(pl.list) do if one.cont and one.cont == here then pick = one; break end end
    return L.PlaceArrow(pick)
  end
  local QB = _G.PintsQuestBook
  local c, x, y = PlaceWorld(pl)
  if c and QB and QB.ArrowTo then QB.ArrowTo(c, x, y, pl.who, pl.what or pl.town); return true end
  return false
end
local SECONDARY_SKILL = { Fishing = true, Cooking = true, ["First Aid"] = true }
-- for a profession at rank/max: { rank = "Expert", cap = 225, where = "...", ready = bool, need = "..." } or nil
function L.ProfNext(prof, rank, max, level, faction)
  local r = RANKS[max or 0]
  if not r or not L.PROF_ICON[prof] then return nil end
  local need = (SECONDARY_SKILL[prof] and r.name == "Artisan") and 225 or r.skill
  local w = WHERE[prof] and WHERE[prof][r.name]
  if type(w) == "table" and not w.who then w = w[faction or ""] or w.Horde or w.Alliance end
  w = w or CAPITAL:format(prof)
  local lvlOK = SECONDARY_SKILL[prof] or (level or 0) >= r.level
  local ready = (rank or 0) >= need and lvlOK
  local why = (rank or 0) < need and ("at skill " .. need) or (not lvlOK and ("at level " .. r.level)) or nil
  return { rank = r.name, cap = r.cap, where = w, ready = ready, need = why }
end

-- tell you once (per character and rank) when a profession can go up a rank
local function NextRankNotice()
  rec.rankNoticed = rec.rankNoticed or {}
  local list = {}
  for _, p in ipairs(rec.profs or {}) do list[#list + 1] = p end
  for _, p in pairs(rec.secondary or {}) do list[#list + 1] = p end
  for _, p in ipairs(list) do
    local nx = L.ProfNext(p.name, p.rank, p.max, rec.level, rec.faction)
    local key = p.name .. ":" .. (p.max or 0)
    if nx and nx.ready and not rec.rankNoticed[key] then
      rec.rankNoticed[key] = true
      print(("|cffd4a017Pint's Alts|r: %s can go up to |cffffd100%s %s|r (%d) - %s."):format(p.name, nx.rank, p.name, nx.cap, L.PlaceText(nx.where)))
    end
  end
end

-- WoW Forever has its own Skills window (weapon skills, Defense, Riding with their levels): find the functions behind it -
-- any C_ table with a skill-line count and a by-index reader - so the whole list can be read the way Classic reads it
local function FindSkillAPI()
  for k, t in pairs(_G) do
    if type(k) == "string" and k:find("^C_") and type(t) == "table" then
      local num = rawget(t, "GetNumSkillLines")
      local info = rawget(t, "GetSkillLineInfo") or rawget(t, "GetSkillLineInfoByIndex") or rawget(t, "GetSkillLineDataByIndex")
      if type(num) == "function" and type(info) == "function" then return num, info, k end
    end
  end
end
L.FindSkillAPI = FindSkillAPI
-- one line, whether the game hands back a table or a list of values (Classic's order: name, header, expanded, rank, temp, mod, max)
local function SkillLine(info, i)
  local r = { pcall(info, i) }
  if not r[1] then return end
  local a = r[2]
  if type(a) == "table" then
    return a.skillName or a.name, a.isHeader, a.skillRank or a.rank or a.skillLevel or a.currentRank,
      a.skillMaxRank or a.maxRank or a.maxSkillLevel or a.skillMax
  end
  return r[2], r[3], r[5], r[8]
end
local function ScanSkills()
  local profs, sec, all = {}, {}, {}
  -- (WoW Forever's own skill list, when it can be found: everything with its level - for the Skills tab. The two
  -- professions still come from the professions list below: this one can name the same profession twice)
  local full
  if NO_SKILL_LIST then
    local num, info = FindSkillAPI()
    if num then
      local ok, n = pcall(num)
      full = {}
      for i = 1, (ok and tonumber(n) or 0) do
        local skillName, isHeader, rank, maxRank = SkillLine(info, i)
        if type(skillName) == "string" and not (issecretvalue and issecretvalue(skillName)) then
          full[#full + 1] = { skillName, isHeader and 1 or 0, tonumber(rank) or 0, tonumber(maxRank) or 0 }
        end
      end
      if #full == 0 then full = nil end
    end
  end
  for i = 1, (GetNumSkillLines() or 0) do
    local skillName, isHeader, _, rank, _, _, maxRank = GetSkillLineInfo(i)
    if skillName then all[#all + 1] = { skillName, isHeader and 1 or 0, rank or 0, maxRank or 0 } end
    if not isHeader and L.PROF_ICON[skillName] then
      local t = { name = skillName, rank = rank, max = maxRank }
      if SECONDARY[skillName] then sec[skillName] = t else profs[#profs + 1] = t end
    end
  end
  -- WoW Forever: weapon skills aren't in the skill list; whether you know each one comes from its spell
  if NO_SKILL_LIST then
    local known = (IsPlayerSpell and function(id) return IsPlayerSpell(id) end) or IsSpellKnown
    -- { name, spell that teaches it, its skill line }
    local WEAPONS = { { "Axes", 196, 44 }, { "Two-Handed Axes", 197, 172 }, { "Maces", 198, 54 }, { "Two-Handed Maces", 199, 160 },
      { "Polearms", 200, 229 }, { "Swords", 201, 43 }, { "Two-Handed Swords", 202, 55 }, { "Staves", 227, 136 }, { "Bows", 264, 45 },
      { "Guns", 266, 46 }, { "Daggers", 1180, 173 }, { "Thrown", 2567, 176 }, { "Wands", 5009, 228 }, { "Crossbows", 5011, 226 },
      { "Fist Weapons", 15590, 473 } }
    -- (the level in each, if the game will say: asked by skill line - the way it answers for professions)
    local function level(line)
      local T = C_TradeSkillUI
      if not (T and T.GetProfessionInfoBySkillLineID) then return end
      local ok, info = pcall(T.GetProfessionInfoBySkillLineID, line)
      if ok and type(info) == "table" and type(info.skillLevel) == "number" and info.skillLevel > 0 and not (issecretvalue and issecretvalue(info.skillLevel)) then
        return info.skillLevel, info.maxSkillLevel
      end
    end
    local got = {}
    for _, w in ipairs(WEAPONS) do
      local ok, k = pcall(known, w[2])
      if ok and k and not (issecretvalue and issecretvalue(k)) then
        local r, m = level(w[3])
        got[#got + 1] = { w[1], 0, r or 0, m or 0, (not r) and 1 or nil }
      end
    end
    if known and #got > 0 then
      all[#all + 1] = { "Weapon Skills", 1, 0, 0 }
      for _, g in ipairs(got) do all[#all + 1] = g end
    end
  end
  rec.profs, rec.secondary, rec.skillList = profs, sec, full or all
  pcall(NextRankNotice)
end

-- remember item names so search works without the game's item cache
local function Remember(link)
  if not link then return end
  local id, nm = link:match("item:(%d+)"), link:match("%[(.-)%]")
  if id and nm then PintsLedgerDB.names[tonumber(id)] = nm end
end
L.Remember = Remember

-- counts into `into`; returns size, free and the slot contents { [slot] = { link, count } }
local function CountContainer(bag, into)
  local size = C_Container.GetContainerNumSlots(bag) or 0
  local free = C_Container.GetContainerNumFreeSlots(bag) or 0
  local slots = {}
  for slot = 1, size do
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if info and info.itemID then
      into[info.itemID] = (into[info.itemID] or 0) + (info.stackCount or 1)
      slots[slot] = { info.hyperlink, info.stackCount or 1, info.isBound and 1 or nil }
      Remember(info.hyperlink)
    end
  end
  return size, free, slots
end
local function BagItemLink(bag)
  if bag == 0 or bag == (BANK_CONTAINER or -1) then return nil end
  local ok, inv = pcall(function() return C_Container.ContainerIDToInventoryID and C_Container.ContainerIDToInventoryID(bag) end)
  if not ok then return nil end
  return inv and GetInventoryItemLink("player", inv)
end

local function ScanBags()
  rec.bags, rec.items = {}, rec.items or {}
  local items = {}
  rec.bagSlots = {}
  for bag = 0, 4 do
    local size, free, slots = CountContainer(bag, items)
    rec.bags[bag] = { size, free }
    rec.bagSlots[bag] = { size = size, bag = BagItemLink(bag), slots = slots }
  end
  rec.items.bags = items
end

local bankTries = 0
local ScanBank
function ScanBank()
  -- only while you're at the bank: away from it the game reports every bank tab as empty (size 0), and that used to
  -- overwrite the bank you'd saved
  if not L.bankOpen then return end
  local items = {}
  local bags = { BANK_CONTAINER or -1 }
  for b = (NUM_BAG_SLOTS or 4) + 1, (NUM_BAG_SLOTS or 4) + (NUM_BANKBAGSLOTS or 6) do bags[#bags + 1] = b end
  -- WoW Forever: the bank is the tabs you bought at the banker (no old bank slots or bank bags)
  local BI = Enum and Enum.BagIndex
  if BI and BI.CharacterBankTab_1 then
    bags = {}
    for t = 1, 9 do local id = BI["CharacterBankTab_" .. t]; if id then bags[#bags + 1] = id end end
  end
  local bank, bankSlots, total = {}, {}, 0
  for i, bag in ipairs(bags) do
    local size, free, slots = CountContainer(bag, items)
    bank[i] = { size, free }
    total = total + (size or 0)
    -- (id: which container it was, so Pint's Bags puts each one in the right place)
    bankSlots[i] = { id = bag, size = size, bag = BagItemLink(bag), slots = slots }
  end
  -- WoW Forever: the tabs can take a moment to arrive after the banker opens. All empty but you own tabs (or had a
  -- bank saved)? Look again shortly instead of saving an empty bank.
  if total == 0 then
    local owned = 0
    if C_Bank and C_Bank.FetchNumPurchasedBankTabs then
      local ok, n = pcall(C_Bank.FetchNumPurchasedBankTabs, (Enum and Enum.BankType and Enum.BankType.Character) or 0)
      owned = ok and n or 0
    end
    local had = false
    for _, b in ipairs(rec.bankSlots or {}) do if (b.size or 0) > 0 then had = true end end
    if (owned > 0 or had) and bankTries < 8 then
      bankTries = bankTries + 1
      C_Timer.After(1, function() pcall(ScanBank); if L.OnChanged then L.OnChanged() end end)
      return
    end
    -- still all empty after that: the game isn't giving the bank (away from the banker, or the tabs never arrived) -
    -- keep the bank you'd saved rather than wiping it
    if owned > 0 or had then bankTries = 0; return end
  end
  bankTries = 0
  rec.bank, rec.bankSlots, rec.items = bank, bankSlots, rec.items or {}
  rec.items.bank = items
  rec.bankSeen = now()
end

local function ScanMail()
  local n = tonumber(GetInboxNumItems()) or 0
  n = n > 0 and math.floor(n) or 0           -- (WoW Forever can say -0 for an empty mailbox)
  local items = {}
  for i = 1, n do
    for a = 1, (ATTACHMENTS_MAX_RECEIVE or 12) do
      local link = GetInboxItemLink(i, a)
      if link then
        local id = tonumber(link:match("item:(%d+)"))
        local _, _, _, count = GetInboxItem(i, a)
        if id then items[id] = (items[id] or 0) + (count or 1) end
        Remember(link)
      end
    end
  end
  rec.mail, rec.mailSeen = n, now()
  rec.items = rec.items or {}
  rec.items.mail = items
end

local function ScanAuctions()
  local AH = C_AuctionHouse
  if GetNumAuctionItems then
    rec.auctions = select(1, GetNumAuctionItems("owner")) or 0
    rec.bids = select(1, GetNumAuctionItems("bidder")) or 0
  elseif AH and AH.GetNumOwnedAuctions then
    -- (WoW Forever: the modern auction house - your auctions and bids as the game last listed them)
    local ok, a = pcall(AH.GetNumOwnedAuctions)
    if ok and type(a) == "number" then rec.auctions = a end
    if AH.GetNumBids then local okB, b = pcall(AH.GetNumBids); if okB and type(b) == "number" then rec.bids = b end end
  end
  rec.ahSeen = now()
end
-- (WoW Forever: opening the auction house asks it for your auctions and bids, so the counts are right without visiting
-- the Auctions tab)
local function AskAuctions()
  local AH = C_AuctionHouse
  if not (AH and AH.QueryOwnedAuctions) or GetNumAuctionItems then return end
  pcall(AH.QueryOwnedAuctions, {})
  if AH.QueryBids then pcall(AH.QueryBids, {}, {}) end
end

-- Every recipe this character knows, per profession (for the recipe book): { name, link, section }
-- Only saved when the window shows the full list - a search or filter in the profession window would hide some
function L.SaveBook(prof, book)
  if not prof or #book == 0 then return end
  rec.recipes = rec.recipes or {}
  local old = rec.recipes[prof]
  if old and #book < #old.list then
    -- fewer than last time: probably a filter is on; keep the longer list but add anything new
    local have = {}
    for i, e in ipairs(old.list) do have[e[1]] = i end
    for _, e in ipairs(book) do
      if have[e[1]] then old.list[have[e[1]]] = e else old.list[#old.list + 1] = e end   -- newer colours / reagents
    end
    old.seen = now()
    return
  end
  rec.recipes[prof] = { list = book, seen = now() }
end

-- Recipes this character knows that make an item, with reagents (used by Craft Upgrades)
-- WoW Forever: one profession window with its own functions (C_TradeSkillUI) - read every learned recipe from it
local DIFF = { [0] = "optimal", [1] = "medium", [2] = "easy", [3] = "trivial" }
local function ScanTradeSkillModern()
  local T = C_TradeSkillUI
  if not (T and T.GetAllRecipeIDs and T.GetRecipeInfo) then return end
  local info = (T.GetChildProfessionInfo and T.GetChildProfessionInfo()) or (T.GetBaseProfessionInfo and T.GetBaseProfessionInfo())
  local prof = info and (info.parentProfessionName or info.professionName)
  if (not prof or prof == "") and T.GetBaseProfessionInfo then local b = T.GetBaseProfessionInfo(); prof = b and b.professionName end
  if not prof or prof == "" then return end
  if T.IsTradeSkillLinked and T.IsTradeSkillLinked() then return end          -- (someone else's, linked in chat)
  rec.crafts = rec.crafts or {}
  local list = rec.crafts[prof] or {}
  local book = {}
  local catName = {}
  for _, id in ipairs(T.GetAllRecipeIDs() or {}) do
    local r = T.GetRecipeInfo(id)
    if r and r.learned and r.name then
      local section
      if r.categoryID and T.GetCategoryInfo then
        if catName[r.categoryID] == nil then local c = T.GetCategoryInfo(r.categoryID); catName[r.categoryID] = c and c.name or false end
        section = catName[r.categoryID] or nil
      end
      local item, link
      if T.GetRecipeOutputItemData then
        local ok, o = pcall(T.GetRecipeOutputItemData, id)
        if ok and o then item = o.itemID; link = o.hyperlink end
      end
      local reag = {}
      if T.GetRecipeSchematic then
        local ok, sc = pcall(T.GetRecipeSchematic, id, false)
        for _, slot in ipairs(ok and sc and sc.reagentSlotSchematics or {}) do
          local rg = slot.reagents and slot.reagents[1]
          if rg and rg.itemID then reag[#reag + 1] = { rg.itemID, slot.quantityRequired or 1 } end
        end
      end
      local rlink = T.GetRecipeLink and T.GetRecipeLink(id)
      book[#book + 1] = { r.name, rlink or link, section, DIFF[r.relativeDifficulty] or "trivial", item, reag }
      if item then list[item] = { name = r.name, reagents = reag } end
    end
  end
  rec.crafts[prof] = list
  L.SaveBook(prof, book)
end
local function ScanTradeSkill()
  if not GetTradeSkillLine then return ScanTradeSkillModern() end
  local prof = GetTradeSkillLine()
  if not prof or prof == "UNKNOWN" then return end
  rec.crafts = rec.crafts or {}
  local list = rec.crafts[prof] or {}
  local book, section = {}, nil
  for i = 1, (GetNumTradeSkills() or 0) do
    local skillName, kind = GetTradeSkillInfo(i)
    if skillName and kind == "header" then section = skillName end
    if skillName and kind ~= "header" then
      local link = GetTradeSkillItemLink(i)
      local item = link and tonumber(link:match("item:(%d+)"))
      local reag = {}
      for r = 1, (GetTradeSkillNumReagents(i) or 0) do
        local rl = GetTradeSkillReagentItemLink(i, r)
        local _, _, count = GetTradeSkillReagentInfo(i, r)
        local rid = rl and tonumber(rl:match("item:(%d+)"))
        if rid then reag[#reag + 1] = { rid, count or 1 } end
      end
      local rlink = GetTradeSkillRecipeLink and GetTradeSkillRecipeLink(i)
      -- book entry: name, link, section, skill-up colour, item it makes, reagents
      book[#book + 1] = { skillName, rlink or link, section, kind, item, reag }
      if item then list[item] = { name = skillName, reagents = reag } end
    end
  end
  rec.crafts[prof] = list
  L.SaveBook(prof, book)
end

-- Reputation as shown in the Reputation tab (collapsed headers keep their last known contents)
-- (WoW Forever's client has no GetNumFactions / GetFactionInfo: it reads them through C_Reputation instead)
local function ScanReps()
  local list = {}
  local CR = C_Reputation
  if CR and CR.GetNumFactions and CR.GetFactionDataByIndex then
    for i = 1, (CR.GetNumFactions() or 0) do
      local d = CR.GetFactionDataByIndex(i)
      if d and d.name then
        list[#list + 1] = { d.name, d.isHeader and 1 or 0, d.reaction or 0, d.currentReactionThreshold or 0,
          d.nextReactionThreshold or 0, d.currentStanding or 0, d.isHeaderWithRep and 1 or 0 }
      end
    end
  elseif GetNumFactions then
    for i = 1, (GetNumFactions() or 0) do
      local fname, _, standing, barMin, barMax, value, _, _, isHeader, isCollapsed, hasRep = GetFactionInfo(i)
      if fname then list[#list + 1] = { fname, isHeader and 1 or 0, standing or 0, barMin or 0, barMax or 0, value or 0, hasRep and 1 or 0 } end
    end
  end
  if #list > 0 then rec.reps = list end
end

-- Guild bank: Classic Era has none, but clients with one (and the API) get scanned when it's opened.
local function ScanGuildBank()
  if not (GetNumGuildBankTabs and GetGuildBankItemLink) or not IsInGuild() then return end
  local guild = GetGuildInfo("player")
  if not guild then return end
  PintsLedgerDB.guilds[realm] = PintsLedgerDB.guilds[realm] or {}
  local g = PintsLedgerDB.guilds[realm][guild] or { tabs = {} }
  for tab = 1, (GetNumGuildBankTabs() or 0) do
    local tname, icon, viewable = GetGuildBankTabInfo(tab)
    if viewable then
      local slots = {}
      for slot = 1, (MAX_GUILDBANK_SLOTS_PER_TAB or 98) do
        local link = GetGuildBankItemLink(tab, slot)
        if link then
          local _, count = GetGuildBankItemInfo(tab, slot)
          slots[slot] = { link, count or 1 }
          Remember(link)
        end
      end
      g.tabs[tab] = { name = tname, icon = icon, slots = slots }
    end
  end
  g.seen = now()
  PintsLedgerDB.guilds[realm][guild] = g
end
L.HasGuildBankAPI = function() return GetNumGuildBankTabs ~= nil end

---------------------------------------------------------------- played time (quietly)
local playedAsked
local function OnTimePlayed(total)
  rec.played = total
  rec.playedAt = now()
end

-- Enchanting uses the separate "craft" window in Classic; only its item-making recipes (wands, rods, oils) matter here
local function ScanCraft()
  if not GetNumCrafts or not GetCraftDisplaySkillLine then return end
  local prof = GetCraftDisplaySkillLine()
  if not prof then return end
  rec.crafts = rec.crafts or {}
  local list = rec.crafts[prof] or {}
  local book, section = {}, nil
  for i = 1, (GetNumCrafts() or 0) do
    local craftName, craftSub, kind = GetCraftInfo(i)
    if craftName and kind == "header" then section = craftName end
    if craftName and kind ~= "header" then
      local link = GetCraftItemLink and GetCraftItemLink(i)
      local item = link and tonumber(link:match("item:(%d+)"))
      local reag = {}
      for r = 1, (GetCraftNumReagents(i) or 0) do
        local rl = GetCraftReagentItemLink and GetCraftReagentItemLink(i, r)
        local _, _, count = GetCraftReagentInfo(i, r)
        local rid = rl and tonumber(rl:match("item:(%d+)"))
        if rid then reag[#reag + 1] = { rid, count or 1 } end
      end
      local rlink = GetCraftRecipeLink and GetCraftRecipeLink(i)
      book[#book + 1] = { craftName .. ((craftSub and craftSub ~= "") and (" (" .. craftSub .. ")") or ""), rlink or link, section, kind, item, reag }
      if item then list[item] = { name = craftName, reagents = reag } end
    end
  end
  rec.crafts[prof] = list
  L.SaveBook(prof, book)
end

---------------------------------------------------------------- public API (also used by Craft Upgrades)
-- All characters on this realm: { key = "Realm.Name", rec }
function L.Characters(allRealms)
  local out = {}
  for r, chars in pairs(PintsLedgerDB.chars) do
    if allRealms or r == realm then
      for n, c in pairs(chars) do out[#out + 1] = { realm = r, name = n, rec = c } end
    end
  end
  return out
end

-- How many of an item each character has: returns { {name, bags, bank, mail}, ... }, total
function L.ItemCounts(itemID)
  local out, total = {}, 0
  for _, ch in ipairs(L.Characters()) do
    local it = ch.rec.items or {}
    local b = it.bags and it.bags[itemID] or 0
    local k = it.bank and it.bank[itemID] or 0
    local m = it.mail and it.mail[itemID] or 0
    if b + k + m > 0 then
      out[#out + 1] = { ch.name, b, k, m }
      total = total + b + k + m
    end
  end
  return out, total
end

-- Every craftable item known on this realm: items[], crafters[item] = {"Name (Prof)"}, reagents[item]
function L.Craftables()
  local items, crafters, reagents = {}, {}, {}
  for _, ch in ipairs(L.Characters()) do
    for prof, list in pairs(ch.rec.crafts or {}) do
      for item, info in pairs(list) do
        if not crafters[item] then crafters[item] = {}; items[#items + 1] = item end
        table.insert(crafters[item], ch.name .. " (" .. prof .. ")")
        reagents[item] = reagents[item] or info.reagents
      end
    end
  end
  return items, crafters, reagents
end

-- Profession ranks on this realm: ranks[profName] = { {charName, rank}, ... }
function L.ProfessionRanks()
  local out = {}
  for _, ch in ipairs(L.Characters()) do
    local function add(p) out[p.name] = out[p.name] or {}; table.insert(out[p.name], { ch.name, p.rank }) end
    for _, p in ipairs(ch.rec.profs or {}) do add(p) end
    for _, p in pairs(ch.rec.secondary or {}) do add(p) end
  end
  return out
end

-- WoW Forever's Legacy talent Well Rested (each character's own): each rank, rested XP builds 4% faster and its cap is
-- 4% higher - at 5/5, 20% faster and up to 180% of a level instead of 150%. c: a character's record (nil: this one)
function L.WellRestedRank(c) c = c or rec; return math.max(0, math.min(5, tonumber(c and c.wellRested) or 0)) end
function L.WellRested(c) return 1 + 0.04 * L.WellRestedRank(c) end
function L.RestCap(c) return 1.5 * L.WellRested(c) end
-- reading it from the Legacy tree itself: the game's trait configs are searched for the node whose spell is Well Rested
-- (spell 1225478 on Wowhead) and its rank read. Nil when it can't be found (the game may keep that tree from add-ons);
-- then whether the spell is known at all, and the rank seen from rested XP past the old cap, still count
local WELL_RESTED = 1225478
function L.ReadWellRested()
  local T = C_Traits
  local function S(v) return type(issecretvalue) == "function" and issecretvalue(v) end
  if T and T.GetConfigInfo and T.GetTreeNodes and T.GetNodeInfo and T.GetEntryInfo and T.GetDefinitionInfo then
    local configs, seen = {}, {}
    local function add(id) if type(id) == "number" and id > 0 and not seen[id] then seen[id] = true; configs[#configs + 1] = id end end
    if T.GetConfigIDBySystemID then for sys = 1, 64 do local ok, id = pcall(T.GetConfigIDBySystemID, sys); if ok then add(id) end end end
    if C_ClassTalents and C_ClassTalents.GetActiveConfigID then local ok, id = pcall(C_ClassTalents.GetActiveConfigID); if ok then add(id) end end
    for _, cid in ipairs(configs) do
      local okC, cfg = pcall(T.GetConfigInfo, cid)
      for _, tree in ipairs(okC and cfg and cfg.treeIDs or {}) do
        local okT, nodes = pcall(T.GetTreeNodes, tree)
        for _, nid in ipairs(okT and nodes or {}) do
          local okN, n = pcall(T.GetNodeInfo, cid, nid)
          if okN and n and n.entryIDs then
            for _, eid in ipairs(n.entryIDs) do
              local okE, e = pcall(T.GetEntryInfo, cid, eid)
              local okD, d = false, nil
              if okE and e and e.definitionID then okD, d = pcall(T.GetDefinitionInfo, e.definitionID) end
              if okD and d and (d.spellID == WELL_RESTED or d.overriddenSpellID == WELL_RESTED) then
                local r = n.activeRank or n.currentRank or n.ranksPurchased
                if r ~= nil and not S(r) then return r, "Legacy tree" end
              end
            end
          end
        end
      end
    end
  end
  local known = IsPlayerSpell and IsPlayerSpell(WELL_RESTED)
  if known and not S(known) then return nil, "known (rank not readable)" end
  return nil, nil
end
function L.CheckWellRested()
  if not rec then return end
  -- (the old account-wide setting: Well Rested is learned per character, so it's no longer used)
  PintsLedgerDB.wellRested, PintsLedgerDB.wellRestedHow = nil, nil
  local ok, r, how = pcall(L.ReadWellRested)
  if not ok then return end
  if r then rec.wellRested = math.max(0, math.min(5, r)); rec.wellRestedHow = how
  elseif how then rec.wellRestedHow = how end
end
function L.SetWellRested(r) if rec then rec.wellRested = math.max(0, math.min(5, r)); rec.wellRestedHow = "set by hand" end end
-- Rested XP right now as a % of a level, counting time since the character logged out
function L.RestPercent(c)
  if not c.xpMax or c.xpMax <= 0 then return 0 end
  local rested = c.rested or 0
  if c.lastOnline and not (c.name == name and c.realm == realm) then
    local hours = (now() - c.lastOnline) / 3600
    local perHour = c.xpMax * 0.05 / 8 * (c.resting and 1 or 0.25) * L.WellRested(c)   -- 5% of a level per 8h at an inn
    rested = rested + hours * perHour
  end
  rested = math.min(rested, c.xpMax * L.RestCap(c))
  if c.level and c.level >= 60 then return 0 end
  return rested / c.xpMax * 100
end

-- Search every character's bags, bank and mail, plus recorded guild banks, by item name.
-- returns { { id, name, link?, where = "Lonehealer - Bags", count }, ... }
function L.Search(text)
  text = (text or ""):lower()
  if #text < 2 then return {} end
  local names = PintsLedgerDB.names
  local out = {}
  local function nameOf(id)
    local n = names[id]
    if not n then
      local gi = GetItemInfo(id)
      if gi then names[id] = gi; n = gi elseif C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
    end
    return n
  end
  for _, ch in ipairs(L.Characters(true)) do
    local it = ch.rec.items or {}
    for _, place in ipairs({ { "bags", "Bags" }, { "bank", "Bank" }, { "mail", "Mail" } }) do
      for id, count in pairs(it[place[1]] or {}) do
        local n = nameOf(id)
        if n and n:lower():find(text, 1, true) then
          out[#out + 1] = { id = id, name = n, who = ch.name, realm = ch.realm, where = place[2], count = count, class = ch.rec.classFile }
        end
      end
    end
  end
  for r, guilds in pairs(PintsLedgerDB.guilds or {}) do
    for gname, g in pairs(guilds) do
      local totals = {}
      for _, tab in pairs(g.tabs or {}) do
        for _, sl in pairs(tab.slots or {}) do
          local id = tonumber(sl[1]:match("item:(%d+)"))
          if id then totals[id] = (totals[id] or 0) + sl[2] end
        end
      end
      for id, count in pairs(totals) do
        local n = nameOf(id)
        if n and n:lower():find(text, 1, true) then
          out[#out + 1] = { id = id, name = n, who = "<" .. gname .. ">", guild = gname, realm = r, where = "Guild Bank", count = count }
        end
      end
    end
  end
  table.sort(out, function(a, b) if a.name ~= b.name then return a.name < b.name end return a.who < b.who end)
  return out
end

function L.Me() return realm, name end
function L.Record(r, n) return PintsLedgerDB.chars[r] and PintsLedgerDB.chars[r][n] end
function L.Forget(r, n) if PintsLedgerDB.chars[r] then PintsLedgerDB.chars[r][n] = nil end end

---------------------------------------------------------------- events
local pending = {}
local function Soon(key, fn, delay)
  if pending[key] then return end
  pending[key] = true
  C_Timer.After(delay or 0.5, function() pending[key] = nil; pcall(fn); if L.OnChanged then L.OnChanged() end end)
end

ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event, arg1, arg2)
  if event == "ADDON_LOADED" then
    if arg1 ~= ADDON then return end
    PintsLedgerDB = PintsLedgerDB or {}
    PintsLedgerDB.chars = PintsLedgerDB.chars or {}
    PintsLedgerDB.ui = PintsLedgerDB.ui or {}
    -- every session starts sorted by level, highest first (the character list and the table); a sort you pick
    -- holds for the rest of the session
    PintsLedgerDB.ui.charSort = "level"
    PintsLedgerDB.ui.sortCol, PintsLedgerDB.ui.sortAsc = 2, false
    PintsLedgerDB.minimap = PintsLedgerDB.minimap or { hide = false }
    PintsLedgerDB.names = PintsLedgerDB.names or {}
    PintsLedgerDB.guilds = PintsLedgerDB.guilds or {}
    PintsLedgerDB.currencies = PintsLedgerDB.currencies or {}
  elseif event == "PLAYER_LOGIN" then
    -- (the Legacy tree's Well Rested rank, read a few seconds in, once the game has loaded the talent data)
    C_Timer.After(5, function() if L.CheckWellRested then L.CheckWellRested() end end)
    name = (GetUnitName and GetUnitName("player", false) or UnitName("player"))
    -- the realm's name can come back empty at login (seen on WoW Forever): fall back to the last realm we knew, so the
    -- character isn't filed a second time under a blank realm
    local function Ok(r) return type(r) == "string" and r ~= "" and not (type(issecretvalue) == "function" and issecretvalue(r)) end
    realm = GetRealmName()
    if not Ok(realm) and GetNormalizedRealmName then realm = GetNormalizedRealmName() end
    if not Ok(realm) then realm = PintsLedgerDB.lastRealm end
    -- still nothing (WoW Forever can keep the realm hidden all session): the realm this character was saved under
    -- before, or else the one most of your characters are on
    if not Ok(realm) then
      local most = 0
      for r, list in pairs(PintsLedgerDB.chars) do
        if Ok(r) and r ~= "?" and type(list) == "table" then
          if list[name] then realm = r; break end
          local n = 0; for _ in pairs(list) do n = n + 1 end
          if n > most then most = n; realm = r end
        end
      end
    end
    if Ok(realm) and realm ~= "?" then
      PintsLedgerDB.lastRealm = realm
      -- characters already filed under a blank realm go back to their realm (the newer record wins)
      for _, bad in ipairs({ "", "?" }) do
        local lost = PintsLedgerDB.chars[bad]
        if lost then
          PintsLedgerDB.chars[realm] = PintsLedgerDB.chars[realm] or {}
          for n, c in pairs(lost) do
            local have = PintsLedgerDB.chars[realm][n]
            if not have or (c.lastOnline or 0) >= (have.lastOnline or 0) then c.realm = realm; PintsLedgerDB.chars[realm][n] = c end
          end
          PintsLedgerDB.chars[bad] = nil
        end
      end
    else
      realm = "?"
    end
    me = realm .. "." .. name
    PintsLedgerDB.chars[realm] = PintsLedgerDB.chars[realm] or {}
    -- WoW Forever names have a second name ("Pint Waterboy"). Characters saved before that was known went in under the
    -- first name alone, so every "Pint" shared one record: clear those once; each character saves itself again in full
    if name:find(" ") and not (PintsLedgerDB.fullNames and PintsLedgerDB.fullNames[realm]) then
      PintsLedgerDB.fullNames = PintsLedgerDB.fullNames or {}
      PintsLedgerDB.fullNames[realm] = true
      for n in pairs(PintsLedgerDB.chars[realm]) do if not n:find(" ") then PintsLedgerDB.chars[realm][n] = nil end end
    end
    PintsLedgerDB.chars[realm][name] = PintsLedgerDB.chars[realm][name] or {}
    rec = PintsLedgerDB.chars[realm][name]
    rec.name, rec.realm = name, realm
    pcall(ScanBasics); pcall(ScanTalents); pcall(ScanSkills); pcall(ScanBags); pcall(ScanReps); pcall(ScanCurrencies)
    C_Timer.After(3, function() pcall(ScanGear); pcall(ScanBasics) end)
    -- Altoholic/DataStore already asks for /played at login; only ask ourselves if nobody does
    C_Timer.After(12, function() if not rec.playedAt or now() - rec.playedAt > 60 then playedAsked = true; L.QuietPlayed() end end)
    for _, e in ipairs({ "PLAYER_MONEY", "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "UPDATE_EXHAUSTION", "PLAYER_UPDATE_RESTING",
      "PLAYER_GUILD_UPDATE", "HEARTHSTONE_BOUND", "SKILL_LINES_CHANGED", "CHARACTER_POINTS_CHANGED", "PLAYER_EQUIPMENT_CHANGED",
      "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "PLAYERBANKSLOTS_CHANGED", "PLAYERBANKBAGSLOTS_CHANGED", "MAIL_INBOX_UPDATE",
      "AUCTION_OWNED_LIST_UPDATE", "AUCTION_BIDDER_LIST_UPDATE", "AUCTION_HOUSE_SHOW", "OWNED_AUCTIONS_UPDATED", "BIDS_UPDATED", "AUCTION_HOUSE_AUCTION_CREATED", "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "CRAFT_SHOW", "CRAFT_UPDATE",
      "TIME_PLAYED_MSG", "PLAYER_LOGOUT", "ZONE_CHANGED_NEW_AREA", "UPDATE_FACTION", "UNIT_INVENTORY_CHANGED", "TRADE_SKILL_LIST_UPDATE", "CURRENCY_DISPLAY_UPDATE",
      "PLAYER_SPECIALIZATION_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "LEARNED_SPELL_IN_TAB", "SPELLS_CHANGED" }) do
      pcall(ev.RegisterEvent, ev, e)   -- events this game version lacks are skipped
    end
    if GetNumGuildBankTabs then
      for _, e in ipairs({ "GUILDBANKFRAME_OPENED", "GUILDBANKBAGSLOTS_CHANGED" }) do pcall(ev.RegisterEvent, ev, e) end
    end
    -- (the modern client, WoW Forever, says "you're at the banker / guild bank" this way)
    for _, e in ipairs({ "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" }) do pcall(ev.RegisterEvent, ev, e) end

  elseif not rec then
    return
  elseif event == "TIME_PLAYED_MSG" then
    OnTimePlayed(arg1)
  elseif event == "PLAYER_LOGOUT" then
    -- don't rescan here: at logout the client already reports 0 gold, 0 XP and "not resting",
    -- which used to overwrite the good values. Everything is kept current while playing instead.
    rec.lastOnline = now()
  elseif (event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE") and arg1 == ((Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Banker) or 8) then
    L.bankOpen = (event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
    if L.bankOpen then bankTries = 0; Soon("bank", ScanBank, 1) end
  elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
    return
  elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and (not GetNumGuildBankTabs or arg1 ~= ((Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.GuildBanker) or 10)) then
    return
  elseif event == "GUILDBANKFRAME_OPENED" or event == "GUILDBANKBAGSLOTS_CHANGED" or event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
    if event ~= "GUILDBANKBAGSLOTS_CHANGED" and QueryGuildBankTab then
      for t = 1, (GetNumGuildBankTabs() or 0) do pcall(QueryGuildBankTab, t) end
    end
    Soon("gbank", ScanGuildBank, 1)
  elseif event == "CURRENCY_DISPLAY_UPDATE" then
    Soon("cur", ScanCurrencies, 1)
  elseif event == "UPDATE_FACTION" then
    Soon("reps", ScanReps, 1)
  elseif event == "UNIT_INVENTORY_CHANGED" then
    if arg1 == "player" then Soon("gear", ScanGear, 1.5) end
  elseif event == "SKILL_LINES_CHANGED" or event == "LEARNED_SPELL_IN_TAB" or event == "SPELLS_CHANGED" then
    Soon("skills", ScanSkills)
  elseif event == "CHARACTER_POINTS_CHANGED" or event == "PLAYER_SPECIALIZATION_CHANGED" or event == "ACTIVE_TALENT_GROUP_CHANGED" then
    Soon("talents", ScanTalents)
  elseif event == "PLAYER_EQUIPMENT_CHANGED" then
    Soon("gear", ScanGear, 1.5)
  elseif event == "BAG_UPDATE_DELAYED" then
    Soon("bags", ScanBags)
    if L.bankOpen then Soon("bank", ScanBank) end
  elseif event == "BANKFRAME_OPENED" then
    L.bankOpen = true; bankTries = 0
    Soon("bank", ScanBank, 1)
  elseif event == "PLAYERBANKSLOTS_CHANGED" or event == "PLAYERBANKBAGSLOTS_CHANGED" then
    if L.bankOpen then Soon("bank", ScanBank) end
  elseif event == "MAIL_INBOX_UPDATE" then
    Soon("mail", ScanMail)
  elseif event == "AUCTION_HOUSE_SHOW" or event == "AUCTION_OWNED_LIST_UPDATE" or event == "AUCTION_BIDDER_LIST_UPDATE"
      or event == "OWNED_AUCTIONS_UPDATED" or event == "BIDS_UPDATED" or event == "AUCTION_HOUSE_AUCTION_CREATED" then
    if event == "AUCTION_HOUSE_SHOW" then C_Timer.After(0.5, AskAuctions) end
    Soon("ah", ScanAuctions, 1)
  elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_UPDATE" or event == "TRADE_SKILL_LIST_UPDATE" then
    Soon("trade", ScanTradeSkill, 0.5)
  elseif event == "CRAFT_SHOW" or event == "CRAFT_UPDATE" then
    Soon("craft", ScanCraft, 0.5)
  else
    Soon("basics", ScanBasics)
    if event == "PLAYER_LEVEL_UP" then Soon("gear", ScanGear, 2) end
  end
end)

-- leaving the bank
local bf = CreateFrame("Frame")
bf:RegisterEvent("BANKFRAME_CLOSED")
bf:SetScript("OnEvent", function() L.bankOpen = false end)

-- keep our own /played request out of chat: the chat windows stop listening for the answer until it has come (or a
-- minute has gone by) - with a slow server it used to turn up in chat seconds later, after the old way had given up
local quietBusy
function L.QuietPlayed()
  if not RequestTimePlayed then return end
  -- one question at a time: a second ask (Pint's Panel asks too) while the first is out would come back after chat was
  -- listening again - with a slow server, that answer landed in chat. Everyone listening gets the one answer.
  if quietBusy then return end
  quietBusy = true
  local frames = {}
  for i = 1, (NUM_CHAT_WINDOWS or 10) do
    local f = _G["ChatFrame" .. i]
    if f and f.IsEventRegistered and f:IsEventRegistered("TIME_PLAYED_MSG") then f:UnregisterEvent("TIME_PLAYED_MSG"); frames[#frames + 1] = f end
  end
  local w = CreateFrame("Frame")
  local function Back() quietBusy = nil; w:UnregisterAllEvents(); for _, f in ipairs(frames) do f:RegisterEvent("TIME_PLAYED_MSG") end; wipe(frames) end
  w:RegisterEvent("TIME_PLAYED_MSG")
  w:SetScript("OnEvent", function() C_Timer.After(0, Back) end)
  C_Timer.After(120, Back)
  RequestTimePlayed()
end
if ChatFrame_DisplayTimePlayed then
  local orig = ChatFrame_DisplayTimePlayed
  ChatFrame_DisplayTimePlayed = function(...)
    if playedAsked then playedAsked = nil; return end
    return orig(...)
  end
end
