-- Pint's BiS Journey: your class and spec's level-60 best-in-slot list (Pint's Alts' lists, from Wowhead's guides), as a
-- journey. Pick a slot on the left page; the right page walks through each choice for it:
--   quests - the whole chain, step by step (done, in your log, still to do), with who gives each step and where
--   Tier 0.5 - the set's upgrade quests, the same way
--   drops - the boss and the dungeon
--   crafted - the profession and skill, every material with its latest auction (or vendor) price, the total, and which
--             of your characters can make it
--   bind-on-equip pieces - what they go for on the auction house
-- Uses Pint's Alts (the lists), Pint's Quest Book (quests), Pint's Professions and Pint's Auctions (recipes, prices).
-- /bis opens it. (Part of Pint's Alts since 1.6.20 - it was its own add-on, Pint's BiS Journey, before.)
local ADDON, NS = ...
-- (the old separate Pint's BiS Journey still installed alongside: it does the job, this copy stays out of the way)
if _G.PintsBisJourney then return end
local BJ = {}
_G.PintsBisJourney = BJ
local db
local MYCLASS = select(2, UnitClass("player"))
local GetItemInfo = GetItemInfo or (C_Item and C_Item.GetItemInfo)
local GetItemInfoInstant = GetItemInfoInstant or (C_Item and C_Item.GetItemInfoInstant)
local function Secret(v) return type(issecretvalue) == "function" and issecretvalue(v) end
local function Print(m) print("|cffd4a017Pint's BiS Journey:|r " .. m) end

---------------------------------------------------------------- the book's look (the same as Pint's Quest Book and Dungeon Journal)
local GOLD = { 0.85, 0.66, 0.26 }
local INK, INK_SOFT, INK_FAINT = { 0.20, 0.12, 0.05 }, { 0.35, 0.25, 0.14 }, { 0.50, 0.42, 0.32 }
local RUBRIC = { 0.55, 0.08, 0.05 }
local GREEN_INK = { 0.10, 0.40, 0.10 }
local BLUE_INK = { 0.08, 0.22, 0.52 }
local function Font(name, file, size)
	local f = CreateFont(name)
	if not pcall(f.SetFont, f, file, size, "") then f:SetFontObject(GameFontNormal) end
	f:SetShadowOffset(0, 0); f:SetTextColor(INK[1], INK[2], INK[3]); f:SetJustifyH("LEFT")
	return f
end
local F_TITLE = Font("PBJ_Title", "Fonts\\MORPHEUS.TTF", 26)
local F_HEAD = Font("PBJ_Head", "Fonts\\MORPHEUS.TTF", 19)
local F_ROW = Font("PBJ_Row", "Fonts\\MORPHEUS.TTF", 15)
local F_BODY = Font("PBJ_Body", "Fonts\\FRIZQT__.TTF", 12)
local F_SMALL = Font("PBJ_Small", "Fonts\\FRIZQT__.TTF", 11)
local F_TINY = Font("PBJ_Tiny", "Fonts\\FRIZQT__.TTF", 9)
local function Hex(c) return ("|cff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255) end

---------------------------------------------------------------- the lists (Pint's Alts)
local SLOTS = { { "head", "Head" }, { "neck", "Neck" }, { "shoulder", "Shoulders" }, { "back", "Back" }, { "chest", "Chest" },
	{ "wrist", "Wrists" }, { "hands", "Hands" }, { "waist", "Waist" }, { "legs", "Legs" }, { "feet", "Feet" },
	{ "finger1", "Ring 1", "finger" }, { "finger2", "Ring 2", "finger" }, { "trinket1", "Trinket 1", "trinket" },
	{ "trinket2", "Trinket 2", "trinket" }, { "twohand", "Two-hand" }, { "mainhand", "One-hand" },
	{ "offhand", "Off hand" }, { "ranged", "Ranged / relic" } }
local function Data() return _G.PintsBisData end
-- a slot's list on Pint's Alts' BiS lists: both rings share the ring list, both trinkets the trinket list
local LISTKEY = {}
for _, s in ipairs(SLOTS) do LISTKEY[s[1]] = s[3] or s[1] end
local function LK(slot) return LISTKEY[slot] or slot end
-- the class whose lists are shown: your own, or another picked from the class button (just for this session)
local VIEW = MYCLASS
-- every class that has lists, by its token ("SHAMAN"), in the game's class order
local function ClassesWithLists()
	local D, have, out = Data(), {}, {}
	for k in pairs(D and D.specs or {}) do local c = k:match("%-(%a+)$"); if c then have[c:upper()] = true end end
	for _, c in ipairs({ "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }) do
		if have[c] then out[#out + 1] = c end
	end
	return out
end
local function ClassName(c)
	local n = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[c]) or (c:sub(1, 1) .. c:sub(2):lower())
	local col = RAID_CLASS_COLORS and RAID_CLASS_COLORS[c]
	return col and ("|cff%02x%02x%02x%s|r"):format(col.r * 255, col.g * 255, col.b * 255, n) or n, n
end
local function SpecsForClass()
	local D, out = Data(), {}
	if not (D and D.specs) then return out end
	local suffix = "-" .. VIEW:lower()
	for k in pairs(D.specs) do if k:sub(-#suffix) == suffix then out[#out + 1] = k end end
	table.sort(out)
	return out
end
local function Pretty(spec)
	local s = spec:gsub("%-" .. VIEW:lower() .. "$", ""):gsub("%-", " ")
	return (s:gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end))
end
-- WoW Forever's PvP gear comes in a Horde and an Alliance version; the lists can name either, so each piece is swapped
-- for your own faction's (Faction.lua)
local A2H = PintsBisJourneyA2H or {}
local H2A = {}
for a, h in pairs(A2H) do H2A[h] = a end
local function Mine(id)
	if UnitFactionGroup("player") == "Horde" then return A2H[id] or id end
	return H2A[id] or id
end
local function Orig(id) return A2H[id] or H2A[id] end    -- (the other faction's version, for looking up the list's data)
-- which list: "Pre-raid BiS" (Pint's Alts' level-60 lists - kept as they are), then one per raid as their lists come out
-- (Tiers.lua: { key, label, specs = { [spec] = { slot = { item ids } } } })
local function TierList()
	local out = { { key = "pre", label = "Pre-raid BiS" } }
	for _, t in ipairs(_G.PintsBisJourneyTiers or {}) do if t.key ~= "pre" then out[#out + 1] = t end end
	return out
end
local function CurTier()
	local key = (UnitName("player") or "") .. "-" .. (GetRealmName() or "")
	local k = db and db.tier and db.tier[key]
	for _, t in ipairs(TierList()) do if t.key == k then return t end end
	return TierList()[1]
end
BJ.CurTier = CurTier
local listCache = {}
local function List(spec)
	local D = Data()
	local tier = CurTier()
	local t
	if tier.key == "pre" then
		t = D and D.specs and D.specs[spec]
		t = t and (t[60] or t[50])
	else t = tier.specs and tier.specs[spec] end
	if not t then return {} end
	local ck = spec .. ":" .. tier.key
	if listCache[ck] then return listCache[ck] end
	local out = {}
	for slot, ids in pairs(t) do
		local o = {}
		for k, id in ipairs(ids) do o[k] = Mine(id) end
		out[slot] = o
	end
	listCache[ck] = out
	return out
end
local function SrcOf(id)
	local D = Data()
	local it = D and D.items and (D.items[id] or (Orig(id) and D.items[Orig(id)]))
	local src = it and it[1] and D.sources[it[1]] or ""
	if it and not D.items[id] then src = src:gsub(" %((Alliance)%)$", ""):gsub(" %((Horde)%)$", "") end   -- (swapped to your faction's)
	return src
end
local function NameOf(id)
	local n = GetItemInfo(id)
	if n then return n end
	local D = Data()
	local it = D and D.items and (D.items[id] or (Orig(id) and D.items[Orig(id)]))
	if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
	return it and it[3] or ("item " .. id)
end
local function QualityHex(id)
	local q = select(3, GetItemInfo(id))
	local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	-- (on parchment the game's white and green read poorly: darker inks for those)
	if not q or q <= 1 then return Hex(INK) elseif q == 2 then return Hex(GREEN_INK) elseif q == 3 then return Hex(BLUE_INK) end
	if q == 4 then return "|cff7a2fb0" end
	return c and c.hex or Hex(INK)
end
-- (worn gear is checked slot by slot, by item id and by name: WoW Forever's IsEquippedItem doesn't always see a relic,
-- and some Forever items carry a different id than the list's)
local function Have(id)
	local isEq = (C_Item and C_Item.IsEquippedItem) or IsEquippedItem
	if isEq and isEq(id) then return "equipped" end
	local name = GetItemInfo(id)
	for slot = 1, 19 do
		local w = GetInventoryItemID("player", slot)
		if w and (w == id or (name and GetItemInfo(w) == name)) then return "equipped" end
	end
	local cnt = (C_Item and C_Item.GetItemCount) or GetItemCount
	if cnt and (cnt(id, true) or 0) > 0 then return "in your bags or bank" end
	if name and cnt then
		local ok, n = pcall(cnt, name, true)
		if ok and (n or 0) > 0 then return "in your bags or bank" end
	end
end
local function BoE(id) return select(14, GetItemInfo(id)) == 2 end

---------------------------------------------------------------- quests (Pint's Quest Book's data: Classic's, and WoW Forever's from Wowhead)
local CLASS_BIT = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024 }
local function band(a, b)
	if bit and bit.band then return bit.band(a, b) end
	local r, p = 0, 1
	while a > 0 and b > 0 do
		if a % 2 == 1 and b % 2 == 1 then r = r + p end
		a, b, p = math.floor(a / 2), math.floor(b / 2), p * 2
	end
	return r
end
local FOREVER = type(issecretvalue) == "function"
local rewardIdx, titleIdx
local function QW() return _G.PintsQuestWowhead end
local function QD() return _G.PintsQuestData end
local function BuildQuestIndex()
	if rewardIdx then return end
	rewardIdx, titleIdx = {}, {}
	local function add(item, qid)
		item = tonumber(item)
		if not item then return end
		local t = rewardIdx[item] or {}
		for _, q in ipairs(t) do if q == qid then return end end
		t[#t + 1] = qid; rewardIdx[item] = t
	end
	local W, D = QW(), QD()
	if FOREVER and W and W.rew then
		for qid, r in pairs(W.rew) do for _, f in ipairs({ r[5] or "", r[6] or "" }) do for id in f:gmatch("(%d+):") do add(id, qid) end end end
	end
	if D and D.quests then
		for qid, q in pairs(D.quests) do
			for _, f in ipairs({ q[10] or "", q[11] or "" }) do if type(f) == "string" then for id in f:gmatch("(%d+):") do add(id, qid) end end end
			if q[1] then titleIdx[q[1]] = titleIdx[q[1]] or {}; table.insert(titleIdx[q[1]], qid) end
		end
	end
	if W and W.new then
		for qid, n in pairs(W.new) do if n[1] then titleIdx[n[1]] = titleIdx[n[1]] or {}; table.insert(titleIdx[n[1]], qid) end end
	end
end
local function QInfo(qid)
	local W, D = QW(), QD()
	local n = W and W.new and W.new[qid]
	local q = D and D.quests and D.quests[qid]
	local title = (n and n[1]) or (q and q[1]) or (W and W.fix and W.fix[qid] and type(W.fix[qid][3]) == "string" and W.fix[qid][3] ~= "" and W.fix[qid][3])
	-- (a quest the lists have no name for - one WoW Forever added or renumbered: the game's own name for it, asked for once)
	if not title and C_QuestLog and C_QuestLog.GetTitleForQuestID then
		local ok, t = pcall(C_QuestLog.GetTitleForQuestID, qid)
		if ok and type(t) == "string" and t ~= "" and not Secret(t) then title = t
		elseif C_QuestLog.RequestLoadQuestByID then pcall(C_QuestLog.RequestLoadQuestByID, qid) end
	end
	title = title or ("quest " .. qid)
	local faction = (n and n[4]) or (q and q[5]) or 0
	local classes = (n and n[6]) or (q and q[6]) or 0
	local giver, zone, x, y
	local g = W and W.giv and W.giv[qid]
	if g then giver, zone, x, y = g[1], g[2], g[3], g[4] end
	if not giver and q and q[13] and D.names then giver = D.names[q[13]] end
	-- (dungeon quests checked on Wowhead: who gives it)
	local dq = W and W.dq and W.dq[qid]
	if not giver and dq and type(dq[4]) == "string" and dq[4] ~= "" then giver = dq[4] end
	-- (Classic's quests keep the giver's world spot: Pint's Quest Book turns it into the zone and map position)
	if not zone and q and q[18] and q[18] >= 0 and q[19] and _G.PintsQuestBook and PintsQuestBook.Locate then
		local ok, zn, _, mx, my = pcall(PintsQuestBook.Locate, q[18], q[19], q[20])
		if ok and zn then zone, x, y = zn, mx, my end
	end
	return title, faction, classes, giver, zone, x, y
end
local function QuestOK(qid)
	local _, faction, classes = QInfo(qid)
	local mine = UnitFactionGroup("player") == "Horde" and 1 or 2
	if faction ~= 0 and faction ~= mine then return false end
	if classes and classes ~= 0 and band(classes, CLASS_BIT[VIEW] or 0) == 0 then return false end
	return true
end
-- the step before: when the data points at the other faction's copy (shared steps lead back to the Alliance one - the
-- Tier 0.5 chain went to Deliana in Ironforge for the Horde too), use your faction's copy instead: same title (and your
-- class, if it has one), or failing that the quest of yours that follows the same step ("Return to Mokvar")
local mineCache = {}
local function MineQ(p)
	if not p or QuestOK(p) then return p end
	if mineCache[p] ~= nil then return mineCache[p] or nil end
	local D = QD()
	local qs = D and D.quests or {}
	local wrong = qs[p]
	local best
	if wrong then
		for id, q in pairs(qs) do
			if id ~= p and q[1] == wrong[1] and QuestOK(id) then best = id; break end
		end
		if not best and wrong[7] and wrong[7] > 0 then
			for id, q in pairs(qs) do
				if id ~= p and q[7] == wrong[7] and QuestOK(id) and q[2] == wrong[2] then best = id; break end
			end
		end
	end
	mineCache[p] = best or false
	return best or p
end
local function Prev(qid)
	local W, D = QW(), QD()
	local p = W and W.chain and W.chain[qid]
	if p then return MineQ(p) end
	-- (WoW Forever's dungeon quests: the step before, from each quest's Wowhead page)
	local dq = W and W.dq and W.dq[qid]
	if dq and (dq[1] or 0) > 0 then return MineQ(dq[1]) end
	local q = D and D.quests and D.quests[qid]
	if q and q[7] and q[7] > 0 then return MineQ(q[7]) end
end
-- the chain that ends in this quest, first step first
local function Chain(qid)
	local out, seen = {}, {}
	local cur = qid
	while cur and not seen[cur] and #out < 25 do
		seen[cur] = true
		table.insert(out, 1, cur)
		cur = Prev(cur)
	end
	return out
end
local function PickQuest(list)
	local best
	for _, qid in ipairs(list or {}) do
		if QuestOK(qid) then
			-- (on WoW Forever, Forever's own quest wins over Classic's copy)
			local W = QW()
			local forever = W and W.new and W.new[qid]
			if not best or (FOREVER and forever) then best = qid end
		end
	end
	return best
end
local function QuestForItem(id) BuildQuestIndex(); return PickQuest(rewardIdx[id]) end
local function QuestByTitle(title) BuildQuestIndex(); return PickQuest(titleIdx[title]) end
-- Tier 0.5 upgrades: which quest hands out each slot's piece
local T05 = { wrist = "An Earnest Proposition", hands = "Just Compensation", waist = "Just Compensation",
	legs = "Anthion's Parting Words", feet = "Anthion's Parting Words", shoulder = "Anthion's Parting Words",
	head = "Saving the Best for Last", chest = "Saving the Best for Last" }
local logState = {}
local function ReadLog()
	wipe(logState)
	if not GetNumQuestLogEntries then return end
	for i = 1, (GetNumQuestLogEntries() or 0) do
		local title, _, _, isHeader, _, isComplete, _, qid = GetQuestLogTitle(i)
		if not isHeader and qid then logState[qid] = (isComplete == 1 or isComplete == true) and "ready" or "log" end
		if not isHeader and type(title) == "string" and not Secret(title) then logState[title] = logState[qid or 0] or "log" end
	end
end
local function QStatus(qid)
	if logState[qid] then return logState[qid] end
	-- handed in comes before the match by name: two steps can share a name (Of Love and Family, parts 1 and 2), and the
	-- one in your log made the one you'd finished look "in your log" too
	local ok, done = pcall(function() return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(qid) end)
	if ok and done then return "done" end
	local title = QInfo(qid)
	if logState[title] then return logState[title] end
	return "todo"
end

---------------------------------------------------------------- PvP and battleground vendors (Warcraft Tavern's WoW Forever guide, Nov 2026)
local HORDE = UnitFactionGroup("player") == "Horde"
local PVP_HALL = HORDE and { "Hall of Legends, Orgrimmar", "40.6, 68.5", armor = "Lady Palanseer", weapon = "Sergeant Thunderhorn", acc = "Brave Stonehide" }
	or { "Champions' Hall, Stormwind", "76.0, 66.2", armor = "Captain Dirgehammer", weapon = "Captain O'Neal", acc = "Master Sergeant Biggins" }
local BG_VENDOR = HORDE and {
	["Warsong Gulch"] = { "Kelm Hargunth", "The Barrens 46.7, 8.4" }, ["Arathi Basin"] = { "Rutherford Twing", "Arathi Highlands 73.6, 29.8" },
	["Darkspear"] = { "Creeg Bothunk", "The Barrens 65.1, 34.5" }, ["Alterac Valley"] = { "Jekyll Flandring", "Alterac Mountains 62.8, 59.6" } }
	or {
	["Warsong Gulch"] = { "Illiyana Moonblaze", "Ashenvale 61.6, 83.8" }, ["Arathi Basin"] = { "Samuel Hawke", "Arathi Highlands 46.0, 45.6" },
	["Darkspear"] = { "Bryanna Embreeze", "The Barrens 63.5, 58.8" }, ["Alterac Valley"] = { "Thanthaldis Snowgleam", "Alterac Mountains 39.6, 81.6" } }
local WEAPON_SLOT = { mainhand = true, twohand = true, offhand = true, ranged = true }
local ACC_SLOT = { neck = true, finger = true, trinket = true, back = true }
-- who sells a PvP or battleground-reputation piece, and where: "name - place (x, y)"
local function VendorFor(src, slot)
	if src:find("PvP vendor") then
		local who = (WEAPON_SLOT[slot] and PVP_HALL.weapon) or (ACC_SLOT[slot] and PVP_HALL.acc) or PVP_HALL.armor
		return ("%s - %s (%s)"):format(who, PVP_HALL[1], PVP_HALL[2]), "PvP vendor: " .. PVP_HALL[1]
	end
	local bg = (src:find("Warsong") or src:find("Silverwing")) and "Warsong Gulch" or (src:find("Arathi Basin") or src:find("Defiler") or src:find("League of Arathor")) and "Arathi Basin"
		or (src:find("Darkspear") or src:find("Theramore")) and "Darkspear" or (src:find("Alterac Valley") or src:find("Stormpike") or src:find("Frostwolf")) and "Alterac Valley"
	if bg and BG_VENDOR[bg] and not src:find("Quest") then
		local v = BG_VENDOR[bg]
		return ("%s - %s"):format(v[1], v[2]), "Reputation: " .. (bg == "Darkspear" and (HORDE and "Darkspear Raiders" or "Theramore Expeditionary Force") or bg)
	end
end

-- what vendors charge (honor, marks, gold), seen when you open a vendor's window: account-wide, by item
local function ScanVendor()
	if not (db and GetMerchantNumItems) then return end
	db.cost = db.cost or {}
	for i = 1, (GetMerchantNumItems() or 0) do
		local link = GetMerchantItemLink(i)
		local id = link and not Secret(link) and tonumber(link:match("item:(%d+)"))
		if id then
			local parts = {}
			local okI, _, _, price, _, _, _, _, extended = pcall(GetMerchantItemInfo, i)
			if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
				local ok2, info = pcall(C_MerchantFrame.GetItemInfo, i)
				if ok2 and info then price, extended = info.price, info.hasExtendedCost end
			end
			if price and price > 0 then parts[#parts + 1] = (GetCoinTextureString and GetCoinTextureString(price)) or (math.floor(price / 10000) .. "g") end
			if extended and GetMerchantItemCostInfo then
				for j = 1, (GetMerchantItemCostInfo(i) or 0) do
					local ok3, _, value, clink, currency = pcall(GetMerchantItemCostItem, i, j)
					if ok3 and value and value > 0 then
						local what = currency or (clink and (clink:match("%[(.-)%]"))) or "?"
						parts[#parts + 1] = (BreakUpLargeNumbers and BreakUpLargeNumbers(value) or value) .. " " .. what
					end
				end
			end
			if #parts > 0 then db.cost[id] = table.concat(parts, " + ") end
		end
	end
	if BJ.Refresh then BJ.Refresh() end
end
BJ.ScanVendor = ScanVendor

---------------------------------------------------------------- crafting (Pint's Professions) and prices (Pint's Auctions)
local function PP() return _G.PintsProfessions end
-- auction prices from whichever auction add-on you use: Pint's Professions / Pint's Auctions, Auctionator, or TSM
local function OtherAH(id)
	local PA = _G.PintsAuctions
	if PA and PA.Price then
		local ok, m, t = pcall(PA.Price, id)
		if ok and m and m > 0 and (not t or time() - t <= 7 * 86400) then return m end
	end
	local A = _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1
	if A and A.GetAuctionPriceByItemID then
		local ok, v = pcall(A.GetAuctionPriceByItemID, "PintsAlts", id)
		if ok and type(v) == "number" and v > 0 then return v end
	end
	local T = _G.TSM_API
	if T and T.GetCustomPriceValue then
		for _, src in ipairs({ "dbminbuyout", "dbmarket" }) do
			local ok, v = pcall(T.GetCustomPriceValue, src, "i:" .. id)
			if ok and type(v) == "number" and v > 0 then return v end
		end
	end
end
-- any auction price source at all? (else the "no auction scan yet" hint)
function BJ.HasPrices()
	if PintsAuctionsDB and PintsAuctionsDB.lastAll then return true end
	local A = _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1
	return (A and A.GetAuctionPriceByItemID or (_G.TSM_API and _G.TSM_API.GetCustomPriceValue)) and true or false
end
local function Price(id)
	local P = PP()
	local p = P and P.Lowest and P.Lowest(id)
	if p and p > 0 then return p, "auction" end
	p = OtherAH(id)
	if p then return p, "auction" end
	local v = P and P.VendorBuy and P.VendorBuy(id)
	if v and v > 0 then return v, "vendor" end
end
local function Money(c)
	if not c then return "?" end
	if GetCoinTextureString then return GetCoinTextureString(math.floor(c + 0.5)) end
	return ("%dg %ds"):format(math.floor(c / 10000), math.floor(c / 100) % 100)
end
local function Recipe(id)
	local P = PP()
	local sps = P and P.MadeBy and P.MadeBy[id]
	if not sps then return end
	return sps[1], P.PROF[sps[1]]
end
local function Crafters(line, sp)
	local d = _G.PintsProfessionsDB
	local realm = GetRealmName() or ""
	local who = {}
	for key, chars in pairs(d and d.chars or {}) do
		if key:sub(1, #realm) == realm then
			for name, ch in pairs(chars) do
				local k = ch.known and ch.known[line]
				if k and k[sp] then who[#who + 1] = name end
			end
		end
	end
	table.sort(who)
	return who
end

---------------------------------------------------------------- your target in each slot (the best one you'll really get)
-- Click a choice's name (one of the top five) to make it your target for that slot; the left page then shows it, with its
-- rank noted. Click the #1 again to go back to it.
local function CharKey() return (UnitName("player") or "") .. "-" .. (GetRealmName() or "") end
local function Targets(spec)
	db.pick = db.pick or {}
	local k = CharKey() .. ":" .. spec
	local tier = CurTier()
	if tier.key ~= "pre" then k = k .. ":" .. tier.key end     -- (each list keeps its own picks; pre-raid keeps the old ones)
	db.pick[k] = db.pick[k] or {}
	return db.pick[k]
end
-- the target for a slot: id and its rank in the list
local function Target(spec, slot, ids)
	local t = Targets(spec)[slot]
	-- the second ring or trinket: never the same as the first
	local other = slot:match("2$") and Target(spec, slot:sub(1, -2) .. "1", ids) or nil
	for r, id in ipairs(ids or {}) do if id == t and id ~= other then return id, r end end
	for r, id in ipairs(ids or {}) do if id ~= other then return id, r end end
	return ids and ids[1], 1
end

---------------------------------------------------------------- the window: a book, slots on the left page, the journey on the right
local W, H, PAGE_W = 1300, 820, 590       -- (a big book)
local win, rows, lines, sel = nil, {}, {}, nil
local mode = "slot"          -- "slot", "source" or "instance" (the tabs along the bottom)
-- the talent tree you're playing now (the one with the most points, as Pint's Alts reads it): "Elemental", "Restoration"...
local function PlayedTree()
	local L = NS and NS.L
	local r, n
	if L and L.Me then r, n = L.Me() end
	local rec = r and n and L.Record and L.Record(r, n)
	local t = rec and rec.spec
	if type(t) ~= "string" or t == "" or (issecretvalue and issecretvalue(t)) then return nil end
	return t
end
-- the list for the spec you're playing: picked by hand while playing this tree, or else the one named for it
-- (a druid's Feral has two lists - tank and damage: the one you picked for Feral, else the first)
local otherSpec = {}      -- (the spec picked for another class you're looking at)
local function Spec()
	local list = SpecsForClass()
	if VIEW ~= MYCLASS then
		for _, k in ipairs(list) do if k == otherSpec[VIEW] then return k end end
		return list[1]
	end
	local key = (UnitName("player") or "") .. "-" .. (GetRealmName() or "")
	local pick = db.spec and db.spec[key]
	local s, at = pick, nil
	if type(pick) == "table" then s, at = pick.spec, pick.tree end
	local tree = PlayedTree()
	local function Valid(k) for _, x in ipairs(list) do if x == k then return true end end end
	if tree then
		local pre = tree:lower():gsub("%s+", "-")
		-- (picked while playing this same tree: keep it)
		if s and Valid(s) and at == tree then return s end
		if s and Valid(s) and s:sub(1, #pre) == pre then return s end
		for _, k in ipairs(list) do if k:sub(1, #pre) == pre then return k end end
	end
	if s and Valid(s) then return s end
	return list[1]
end
local function SetSpec(s)
	if VIEW ~= MYCLASS then otherSpec[VIEW] = s; BJ.Refresh(); return end
	db.spec = db.spec or {}
	db.spec[(UnitName("player") or "") .. "-" .. (GetRealmName() or "")] = { spec = s, tree = PlayedTree() }
	BJ.Refresh()
end
local function Page(left)
	local p = CreateFrame("Frame", nil, win)
	p:SetSize(PAGE_W, H - 130)
	if left then p:SetPoint("TOPLEFT", 48, -78) else p:SetPoint("TOPRIGHT", -48, -78) end
	local base = p:CreateTexture(nil, "BACKGROUND", nil, -2); base:SetAllPoints(); base:SetColorTexture(0.88, 0.80, 0.62, 1)
	local tex = p:CreateTexture(nil, "BACKGROUND", nil, -1); tex:SetAllPoints(); tex:SetTexture("Interface\\QuestFrame\\QuestBG")
	tex:SetTexCoord(0.03, 0.56, 0.03, 0.58); tex:SetAlpha(0.6)
	local sh = p:CreateTexture(nil, "BACKGROUND", nil, 0); sh:SetWidth(40)
	if left then sh:SetPoint("TOPRIGHT"); sh:SetPoint("BOTTOMRIGHT") else sh:SetPoint("TOPLEFT"); sh:SetPoint("BOTTOMLEFT") end
	sh:SetColorTexture(1, 1, 1, 1)
	if not (sh.SetGradient and CreateColor and pcall(sh.SetGradient, sh, "HORIZONTAL", CreateColor(0.25, 0.15, 0.05, left and 0 or 0.4), CreateColor(0.25, 0.15, 0.05, left and 0.4 or 0))) then
		sh:SetColorTexture(0, 0, 0, 0)
	end
	return p
end
local function Build()
	win = CreateFrame("Frame", "PintsBisJourneyFrame", UIParent, "BackdropTemplate")
	win:SetSize(W, H); win:SetPoint("CENTER"); win:SetFrameStrata("HIGH"); win:SetToplevel(true); win:SetClampedToScreen(true)
	win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
		tile = false, edgeSize = 26, insets = { left = 7, right = 7, top = 7, bottom = 7 } })
	win:SetBackdropColor(0.30, 0.13, 0.06, 1)
	local grain = win:CreateTexture(nil, "BACKGROUND", nil, 2); grain:SetPoint("TOPLEFT", 8, -8); grain:SetPoint("BOTTOMRIGHT", -8, 8)
	grain:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Background", true, true); grain:SetHorizTile(true); grain:SetVertTile(true); grain:SetAlpha(0.28)
	win:EnableMouse(true); win:SetMovable(true); win:RegisterForDrag("LeftButton")
	win:SetScript("OnDragStart", function(self) if not BJ.embedded then self:StartMoving() end end); win:SetScript("OnDragStop", win.StopMovingOrSizing)
	tinsert(UISpecialFrames, "PintsBisJourneyFrame")
	win.title = win:CreateFontString(nil, "OVERLAY"); win.title:SetFontObject(F_TITLE); win.title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	win.title:SetPoint("TOP", 0, -26); win.title:SetText("Pint's BiS Journey")
	local close = CreateFrame("Button", nil, win, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", -8, -8); win.closeBtn = close
	-- the spec, top right of the cover
	win.spec = CreateFrame("Button", nil, win, "UIPanelButtonTemplate"); win.spec:SetSize(190, 24); win.spec:SetPoint("TOPRIGHT", -52, -30)
	win.spec:SetScript("OnClick", function(self)
		local m = BJ.menu
		if not m then
			m = CreateFrame("Frame", nil, win, "BackdropTemplate"); BJ.menu = m
			m:SetFrameStrata("DIALOG")
			m:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
			m:SetBackdropColor(0.08, 0.06, 0.04, 0.97); m:SetBackdropBorderColor(0.8, 0.65, 0.3, 1); m.b = {}
		end
		if m:IsShown() then m:Hide(); return end
		local list = SpecsForClass()
		for i, s in ipairs(list) do
			local b = m.b[i]
			if not b then
				b = CreateFrame("Button", nil, m); b:SetSize(180, 20)
				b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); b.t:SetPoint("LEFT", 8, 0)
				local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 0.82, 0, 0.18)
				m.b[i] = b
			end
			b:SetPoint("TOPLEFT", 5, -5 - (i - 1) * 20); b.t:SetText(Pretty(s))
			b:SetScript("OnClick", function() m:Hide(); SetSpec(s) end); b:Show()
		end
		for i = #list + 1, #m.b do m.b[i]:Hide() end
		m:SetSize(190, 10 + #list * 20); m:ClearAllPoints(); m:SetPoint("TOPRIGHT", self, "BOTTOMRIGHT", 0, -2); m:Show()
	end)
	-- the class, left of the spec: look at another class's lists (back to your own after a /reload)
	win.class = CreateFrame("Button", nil, win, "UIPanelButtonTemplate"); win.class:SetSize(150, 24); win.class:SetPoint("RIGHT", win.spec, "LEFT", -8, 0)
	win.class:SetScript("OnClick", function(self)
		local m = BJ.cmenu
		if not m then
			m = CreateFrame("Frame", nil, win, "BackdropTemplate"); BJ.cmenu = m
			m:SetFrameStrata("DIALOG")
			m:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
			m:SetBackdropColor(0.08, 0.06, 0.04, 0.97); m:SetBackdropBorderColor(0.8, 0.65, 0.3, 1); m.b = {}
		end
		if m:IsShown() then m:Hide(); return end
		if BJ.menu then BJ.menu:Hide() end
		local list = ClassesWithLists()
		for i, c in ipairs(list) do
			local b = m.b[i]
			if not b then
				b = CreateFrame("Button", nil, m); b:SetSize(140, 20)
				b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); b.t:SetPoint("LEFT", 8, 0)
				local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 0.82, 0, 0.18)
				m.b[i] = b
			end
			b:SetPoint("TOPLEFT", 5, -5 - (i - 1) * 20); b.t:SetText((ClassName(c)) .. (c == MYCLASS and "  |cff909090(you)|r" or ""))
			b:SetScript("OnClick", function() m:Hide(); VIEW = c; sel = nil; BJ.Refresh() end); b:Show()
		end
		for i = #list + 1, #m.b do m.b[i]:Hide() end
		m:SetSize(150, 10 + #list * 20); m:ClearAllPoints(); m:SetPoint("TOPRIGHT", self, "BOTTOMRIGHT", 0, -2); m:Show()
	end)
	-- the list: Pre-raid BiS, then each raid's as they're added (top left, opposite the spec)
	win.tier = CreateFrame("Button", nil, win, "UIPanelButtonTemplate"); win.tier:SetSize(190, 24); win.tier:SetPoint("TOPLEFT", 52, -30)
	win.tier:SetScript("OnClick", function(self)
		local m = BJ.tmenu
		if not m then
			m = CreateFrame("Frame", nil, win, "BackdropTemplate"); BJ.tmenu = m
			m:SetFrameStrata("DIALOG")
			m:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
			m:SetBackdropColor(0.08, 0.06, 0.04, 0.97); m:SetBackdropBorderColor(0.8, 0.65, 0.3, 1); m.b = {}
		end
		if m:IsShown() then m:Hide(); return end
		local list = TierList()
		for i, t in ipairs(list) do
			local b = m.b[i]
			if not b then
				b = CreateFrame("Button", nil, m); b:SetSize(180, 20)
				b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); b.t:SetPoint("LEFT", 8, 0)
				local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 0.82, 0, 0.18)
				m.b[i] = b
			end
			b:SetPoint("TOPLEFT", 5, -5 - (i - 1) * 20); b.t:SetText(t.label)
			b:SetScript("OnClick", function()
				m:Hide()
				db.tier = db.tier or {}
				db.tier[(UnitName("player") or "") .. "-" .. (GetRealmName() or "")] = t.key
				BJ.Refresh()
			end)
			b:Show()
		end
		for i = #list + 1, #m.b do m.b[i]:Hide() end
		m:SetSize(190, 10 + #list * 20); m:ClearAllPoints(); m:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2); m:Show()
	end)
	win.tier:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM"); GameTooltip:AddLine("Which best-in-slot list")
		GameTooltip:AddLine("Pre-raid BiS: the best you can get from dungeons, quests, crafting, reputation and PvP. Each raid adds its own list here as its guides come out.", 1, 1, 1, true)
		GameTooltip:Show() end)
	win.tier:SetScript("OnLeave", function() GameTooltip:Hide() end)
	win.left, win.right = Page(true), Page(false)
	-- tabs along the bottom of the cover: by slot, or grouped by where the pieces come from
	win.tabs = {}
	for i, t in ipairs({ { "slot", "By slot", 110 }, { "source", "By source - dungeons, reputation, quests", 280 },
		{ "instance", "By instance - what drops in each dungeon", 280 }, { "rep", "By reputation - standing you need", 240 } }) do
		local b = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
		b:SetSize(t[3], 24); b:SetText(t[2]); b.mode = t[1]
		if i == 1 then b:SetPoint("BOTTOMLEFT", 52, 18) else b:SetPoint("LEFT", win.tabs[i - 1], "RIGHT", 8, 0) end
		b:SetScript("OnClick", function(self) mode = self.mode; BJ.Refresh() end)
		win.tabs[i] = b
	end
	-- left page: the spec's name, how much of it you have, and the slots
	win.head = win.left:CreateFontString(nil, "OVERLAY"); win.head:SetFontObject(F_HEAD); win.head:SetPoint("TOPLEFT", 22, -16)
	win.swap = win.left:CreateFontString(nil, "OVERLAY"); win.swap:SetFontObject(F_SMALL); win.swap:SetPoint("LEFT", win.head, "RIGHT", 16, 0)
	win.swap:SetTextColor(0.75, 0.12, 0.05)
	win.prog = win.left:CreateFontString(nil, "OVERLAY"); win.prog:SetFontObject(F_SMALL); win.prog:SetPoint("TOPLEFT", win.head, "BOTTOMLEFT", 0, -4)
	win.prog:SetTextColor(INK_SOFT[1], INK_SOFT[2], INK_SOFT[3])
	-- the two counts, shaded like the slot rows (green: best in slot owned; yellow: a top-five piece owned)
	local function Tag(anchor, r, g, b, a)
		local f = win.left:CreateFontString(nil, "OVERLAY"); f:SetFontObject(F_SMALL); f:SetTextColor(INK[1], INK[2], INK[3])
		f:SetPoint("LEFT", anchor, "RIGHT", 10, 0)
		f.bg = win.left:CreateTexture(nil, "BACKGROUND", nil, 1); f.bg:SetColorTexture(r, g, b, a)
		f.bg:SetPoint("TOPLEFT", f, "TOPLEFT", -4, 2); f.bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 4, -2)
		return f
	end
	win.progG = Tag(win.prog, 0.35, 0.75, 0.25, 0.35)
	win.progY = Tag(win.progG, 1.0, 0.82, 0.15, 0.38)
	win.progS = win.left:CreateFontString(nil, "OVERLAY"); win.progS:SetFontObject(F_SMALL); win.progS:SetPoint("LEFT", win.progY, "RIGHT", 10, 0)
	win.progS:SetTextColor(INK_SOFT[1], INK_SOFT[2], INK_SOFT[3])
	for i, s in ipairs(SLOTS) do
		local r = CreateFrame("Button", nil, win.left)
		r:SetSize(PAGE_W - 40, 34); r:SetPoint("TOPLEFT", 20, -56 - (i - 1) * 35)
		r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(24, 24); r.icon:SetPoint("LEFT", 2, 0)
		r.slot = r:CreateFontString(nil, "OVERLAY"); r.slot:SetFontObject(F_SMALL); r.slot:SetPoint("LEFT", r.icon, "RIGHT", 8, 0); r.slot:SetWidth(90)
		r.slot:SetTextColor(INK_FAINT[1], INK_FAINT[2], INK_FAINT[3])
		r.name = r:CreateFontString(nil, "OVERLAY"); r.name:SetFontObject(F_ROW); r.name:SetPoint("LEFT", r.slot, "RIGHT", 4, 0)
		r.name:SetPoint("RIGHT", -24, 0); r.name:SetWordWrap(false)
		r.mark = r:CreateFontString(nil, "OVERLAY"); r.mark:SetFontObject(F_ROW); r.mark:SetPoint("RIGHT", -4, 0)
		-- the enchant on the item you're wearing there, in a column on the right (shaded green / yellow / red)
		r.ench = r:CreateFontString(nil, "OVERLAY"); r.ench:SetFontObject(F_SMALL); r.ench:SetPoint("RIGHT", -20, 0)
		r.ench:SetWidth(75); r.ench:SetJustifyH("RIGHT"); r.ench:SetWordWrap(true); r.ench:SetMaxLines(2)
		r.ench:SetTextColor(INK[1], INK[2], INK[3])
		r.enchBg = r:CreateTexture(nil, "BACKGROUND", nil, 2)
		r.enchBg:SetPoint("TOPRIGHT", r, "TOPRIGHT", -16, -2); r.enchBg:SetPoint("BOTTOMLEFT", r, "BOTTOMRIGHT", -99, 2)
		r.enchBg:Hide()
		-- a tiny note under the name when your target isn't the #1 ("rank 2 of the list")
		r.note = r:CreateFontString(nil, "OVERLAY"); r.note:SetFontObject(F_TINY); r.note:SetTextColor(INK_FAINT[1], INK_FAINT[2], INK_FAINT[3])
		r.note:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, 0)
		-- where it comes from, in brackets after the name
		r.src = r:CreateFontString(nil, "OVERLAY"); r.src:SetFontObject(F_SMALL); r.src:SetTextColor(INK_SOFT[1], INK_SOFT[2], INK_SOFT[3])
		r.src:SetWordWrap(false); r.src:SetJustifyH("LEFT")
		-- what you own for this slot: light green (best in slot), light yellow (one of the top five), light red (none yet)
		r.state = r:CreateTexture(nil, "BACKGROUND", nil, 0); r.state:SetAllPoints(); r.state:Hide()
		r.sel = r:CreateTexture(nil, "BACKGROUND", nil, 1); r.sel:SetAllPoints(); r.sel:SetColorTexture(0.55, 0.35, 0.10, 0.18); r.sel:Hide()
		local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(0.55, 0.35, 0.10, 0.12)
		r.key = s[1]
		r:SetScript("OnClick", function(self) sel = self.key; BJ.Refresh() end)
		r:SetScript("OnEnter", function(self)
			if not self.id then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetItemByID(self.id); GameTooltip:Show()
		end)
		r:SetScript("OnLeave", function() GameTooltip:Hide() end)
		rows[i] = r
	end
	-- right page: the journey, scrolling
	win.scroll = CreateFrame("ScrollFrame", nil, win.right, "UIPanelScrollFrameTemplate")
	win.scroll:SetPoint("TOPLEFT", 18, -14); win.scroll:SetPoint("BOTTOMRIGHT", -32, 14)
	win.body = CreateFrame("Frame", nil, win.scroll); win.body:SetSize(PAGE_W - 56, 10)
	win.scroll:SetScrollChild(win.body)
	win:Hide()
end

-- one line on the right page (a button, so an item name can show its tooltip)
local used
local function Line(text, font, indent, item, color, onClick)
	used = used + 1
	local l = lines[used]
	if not l then
		l = CreateFrame("Button", nil, win.body)
		l.fs = l:CreateFontString(nil, "OVERLAY"); l.fs:SetPoint("TOPLEFT"); l.fs:SetJustifyH("LEFT"); l.fs:SetSpacing(1)
		l:SetScript("OnEnter", function(self)
			if self.qid then BJ.QuestTip(self, self.qid) return end
			if not self.item then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if self.item < 0 then GameTooltip:SetSpellByID(-self.item) else GameTooltip:SetItemByID(self.item) end     -- (negative: a spell)
			GameTooltip:Show()
		end)
		l:SetScript("OnLeave", function() GameTooltip:Hide() end)
		lines[used] = l
	end
	l.fs:SetFontObject(font or F_BODY)
	local c = color or INK
	l.fs:SetTextColor(c[1], c[2], c[3])
	l.fs:SetWidth(win.body:GetWidth() - (indent or 0))
	l.fs:SetText(text)
	l.item = item; l.qid = nil
	if l.bg then l.bg:Hide() end
	l:SetScript("OnClick", onClick)
	l:ClearAllPoints(); l:SetPoint("TOPLEFT", win.body, "TOPLEFT", indent or 0, -win.body.y)
	local h = l.fs:GetStringHeight() + 3
	l:SetSize(win.body:GetWidth() - (indent or 0), h)
	l:Show()
	win.body.y = win.body.y + h
	return l
end
local function Gap(h) win.body.y = win.body.y + (h or 8) end

-- the best enchant for a slot (PintsBisJourneyEnchants, from Wowhead's WoW Forever enchant guides), where the recipe comes
-- from and which of your characters can put it on
local ENCH_SLOT = { finger1 = false, finger2 = false, trinket1 = false, trinket2 = false }
local function EnchantFor(spec, slot)
	local E = _G.PintsBisJourneyEnchants
	local t = E and E.specs and E.specs[spec]
	if not t or ENCH_SLOT[slot] == false then return end
	return t[slot]
end
-- what's on the item you're wearing in that slot now (read from its tooltip), and whether it's the recommended one
local INV = { head = 1, neck = 2, shoulder = 3, back = 15, chest = 5, wrist = 9, hands = 10, waist = 6, legs = 7, feet = 8,
	twohand = 16, mainhand = 16, offhand = 17, ranged = 18 }
local scanTip
local function TipLines(invSlot)
	local out = {}
	if C_TooltipInfo and C_TooltipInfo.GetInventoryItem then
		local d = C_TooltipInfo.GetInventoryItem("player", invSlot)
		for _, l in ipairs(d and d.lines or {}) do
			if l.leftText and not (issecretvalue and issecretvalue(l.leftText)) then
				local c = l.leftColor
				out[#out + 1] = { l.leftText, c and c.r or 1, c and c.g or 1, c and c.b or 1 }
			end
		end
		return out
	end
	scanTip = scanTip or CreateFrame("GameTooltip", "PintsBisJourneyScanTip", nil, "GameTooltipTemplate")
	scanTip:SetOwner(UIParent, "ANCHOR_NONE"); scanTip:ClearLines(); scanTip:SetInventoryItem("player", invSlot)
	for i = 1, scanTip:NumLines() do
		local fs = _G["PintsBisJourneyScanTipTextLeft" .. i]
		if fs and fs:GetText() then local r, g, b = fs:GetTextColor(); out[#out + 1] = { fs:GetText(), r, g, b } end
	end
	scanTip:Hide()
	return out
end
local function CurrentEnchant(slot)
	local inv = INV[slot]
	local link = inv and GetInventoryItemLink("player", inv)
	if not link then return nil, "none worn" end
	local ench = tonumber(link:match("item:%d+:(%d*)") or "") or 0
	if ench == 0 then return false end
	for _, t in ipairs(TipLines(inv)) do
		local e = t[1]:match("^Enchanted: (.+)$")
		if e then return e end
	end
	-- (Classic Era: no "Enchanted:" label - the enchant is the green line that isn't an Equip/Use/set line)
	for i, t in ipairs(TipLines(inv)) do
		if i > 2 and t[3] > 0.9 and t[2] < 0.2 and t[4] < 0.2 and not t[1]:find("^Equip") and not t[1]:find("^Use") and not t[1]:find("^Chance")
			and not t[1]:find("^%(") and not t[1]:find("%(%d+/%d+%)") then return t[1] end
	end
	return "enchanted"
end
-- does the worn enchant's text ("Healing Spells +24", "+40 Armor, +6 Spell Power") look like this recommended enchant?
local KEYS = { "heal", "spell", "intellect", "stamina", "spirit", "agility", "strength", "armor", "defense", "speed", "haste", "mana",
	"attack", "crit", "hit", "dodge", "resist", "shadow", "fire", "frost", "nature", "arcane", "holy", "health", "stats", "damage", "parry", "block" }
-- a crafted enchant item (an armor kit's recipe is listed as the crafting spell): the item it makes
local function MadeItem(e)
	if e[1] ~= "s" then return nil end
	local mk = RecipeSourcesData and RecipeSourcesData.make and RecipeSourcesData.make[e[2]]
	return mk and mk[1] and mk[1] > 0 and mk[1] or nil
end
local function Desc(e)
	local made = MadeItem(e)
	if made then return Desc({ "i", made }) end
	if e[1] == "s" then
		return (C_Spell and C_Spell.GetSpellDescription and C_Spell.GetSpellDescription(e[2])) or (GetSpellDescription and GetSpellDescription(e[2])) or ""
	end
	local _, sp = GetItemSpell and GetItemSpell(e[2])
	sp = sp or (C_Item and C_Item.GetItemSpell and select(2, C_Item.GetItemSpell(e[2])))
	local d = sp and ((C_Spell and C_Spell.GetSpellDescription and C_Spell.GetSpellDescription(sp)) or (GetSpellDescription and GetSpellDescription(sp))) or ""
	-- (an armor kit or the like whose spell text isn't loaded: its own "Use:" line says the same)
	if d == "" and C_TooltipInfo and C_TooltipInfo.GetItemByID then
		local t = C_TooltipInfo.GetItemByID(e[2])
		for _, l in ipairs(t and t.lines or {}) do
			local txt = l.leftText
			if txt and not (issecretvalue and issecretvalue(txt)) and txt:find("^Use:") then d = txt; break end
		end
	end
	return d
end
local function Matches(cur, e)
	local a, b = cur:lower(), (Desc(e) or ""):lower()
	if b == "" then return false end
	local nums = {}
	for n in b:gmatch("%d+") do nums[n] = true end
	for n in a:gmatch("%d+") do if not nums[n] then return false end end
	for _, k in ipairs(KEYS) do if a:find(k, 1, true) and b:find(k, 1, true) then return true end end
	return false
end
function BJ.EnchantCell(r, spec, slot)
	local list = EnchantFor(spec, slot)
	r.ench:SetText(""); r.enchBg:Hide()
	if not list or #list == 0 then return end           -- (no enchant for this slot: left blank)
	local cur, why = CurrentEnchant(slot)
	if why == "none worn" then return end
	local col, txt
	if cur == false then col, txt = { 0.85, 0.25, 0.20, 0.30 }, "no enchant"
	elseif cur == "enchanted" then col, txt = { 1.0, 0.82, 0.15, 0.38 }, "enchanted"
	else
		-- the best one: green. (Its text matched against the worn enchant's - numbers and what they raise; a kit whose words
		-- differ is also caught by its name in the worn text.)
		local best = Matches(cur, list[1])
		-- (an enchant whose text has no numbers to match - WoW Forever's "Insight": the worn text is its name, the part
		-- after "Enchant Weapon - ")
		if not best and list[1][1] == "s" then
			local n = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(list[1][2])) or (GetSpellInfo and GetSpellInfo(list[1][2]))
			local short = n and n:gsub("^Enchant [^%-]-%s*%-%s*", "")
			if short and short ~= "" and cur:lower():find(short:lower(), 1, true) then best = true end
		end
		local bestItem = (list[1][1] == "i" and list[1][2]) or MadeItem(list[1])
		if not best and bestItem then
			local n = GetItemInfo(bestItem)
			if n and cur:lower():find(n:lower():gsub("^mystic ", ""):gsub(" kit$", ""), 1, true) then best = true end
		end
		col, txt = (best and { 0.35, 0.75, 0.25, 0.38 } or { 1.0, 0.82, 0.15, 0.38 }), cur
	end
	-- (long names: wrap, and shrink to the tiny print if two lines still aren't enough)
	r.ench:SetFontObject(F_SMALL); r.ench:SetMaxLines(2); r.ench:SetText(txt)
	if r.ench:IsTruncated() then r.ench:SetFontObject(F_TINY); r.ench:SetMaxLines(3); r.ench:SetText(txt) end
	r.enchBg:SetColorTexture(col[1], col[2], col[3], col[4]); r.enchBg:Show()
end
function BJ.EnchantLines(spec, slot)
	local list = EnchantFor(spec, slot)
	if not list or #list == 0 then return end
	Gap(4)

	for k, e in ipairs(list) do
		if k > 3 then break end
		local kind, id = e[1], e[2]
		local name
		if kind == "s" then
			name = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)) or (GetSpellInfo and GetSpellInfo(id))
		else
			name = GetItemInfo(id)
			if not name and C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
		end
		name = name or ("(loading " .. (kind == "s" and "spell " or "item ") .. id .. ")")
		local label = (k == 1) and "Best enchant:" or "  or:"
		-- click: Pint's Profession Book at that recipe (where to get it, and whether you can buy it now)
		local open = RecipeSourcesAPI and RecipeSourcesAPI.OpenBook and function()
			if not RecipeSourcesAPI.OpenBook(id, kind ~= "s") then print("|cff66ccffBiS Journey:|r no recipe for that in Pint's Profession Book.") end
		end
		Line(("%s%s|r  %s"):format(Hex(RUBRIC), label, name), k == 1 and F_ROW or F_SMALL, 0, kind == "s" and -id or id, nil, open)
		if k == 1 then
			if kind == "s" then
				local RS = RecipeSourcesAPI
				local where = RS and RS.Where and RS.Where(id)
				if where and where[1] then Line(Hex(INK_SOFT) .. "Recipe: |r" .. where[1].text:gsub("|cff40ff40seen|r", "(seen)"), F_SMALL, 18) end
				for _, line in ipairs({ 333, 165 }) do       -- (Enchanting, or Leatherworking for the armor kits)
					local who = Crafters(line, id)
					if #who > 0 then Line("|cff1a661aYour crafters:|r " .. table.concat(who, ", "), F_SMALL, 18) break end
				end
			else
				local p, how = Price(id)
				if p then Line(Hex(INK_SOFT) .. "Auction house: |r" .. Money(p) .. " " .. (how or ""), F_SMALL, 18) end
			end
		end
	end
	local note = _G.PintsBisJourneyEnchants and _G.PintsBisJourneyEnchants.note and _G.PintsBisJourneyEnchants.note[spec]
	if note then Line(Hex(INK_FAINT) .. note .. "|r", F_TINY, 0) end
	Gap(6)
end

-- a quest step's line: tick, title, who gives it. Steps done have a check mark on green; the step you're on (the first
-- not done yet) is on yellow; the rest are left plain
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12|t"
local MARK = { done = CHECK, ready = "|cffb08000!|r", log = "|cff8c1a0d>|r", todo = "|cff8a7a60o|r" }
local function Shade(l, r, g, b, a)
	if not l.bg then
		l.bg = l:CreateTexture(nil, "BACKGROUND")
		l.bg:SetPoint("TOPLEFT", -4, 1); l.bg:SetPoint("BOTTOMRIGHT", 0, -1)
	end
	l.bg:SetColorTexture(r, g, b, a); l.bg:Show()
end
-- hovering a step: what the quest is (Pint's Quest Book's own quest tooltip when it's on; else what's known here)
function BJ.QuestTip(owner, qid)
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	local QB = _G.PintsQuestBook
	if not (QB and QB.QuestTooltip and QB.QuestTooltip(GameTooltip, qid)) then
		local title, _, _, giver, zone, x, y = QInfo(qid)
		GameTooltip:AddLine(title, 1, 0.82, 0)
		if giver then GameTooltip:AddLine("From " .. giver .. (zone and (", " .. zone) or "") .. ((x and y) and (" (%.1f, %.1f)"):format(x, y) or ""), 1, 1, 1, true) end
		-- in your quest log: its objectives from the game
		local idx = C_QuestLog and C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(qid)
		if idx and C_QuestLog.GetQuestObjectives then
			for _, o in ipairs(C_QuestLog.GetQuestObjectives(qid) or {}) do
				if o.text and o.text ~= "" then GameTooltip:AddLine("  " .. o.text, o.finished and 0.5 or 0.9, o.finished and 0.5 or 0.9, o.finished and 0.5 or 0.9, true) end
			end
		end
		GameTooltip:AddLine("Turn on Pint's Quest Book for the full quest: what it asks and its rewards.", 0.5, 0.5, 0.5, true)
	end
	GameTooltip:Show()
end
local function QuestSteps(qid, indent)
	local steps = Chain(qid)
	local sts, lastDone = {}, 0
	for i, q in ipairs(steps) do sts[i] = QStatus(q); if sts[i] == "done" then lastDone = i end end
	-- (a later step handed in means the ones before it were too, even if the game doesn't say so)
	for i = 1, lastDone do sts[i] = "done" end
	local current = lastDone < #steps and lastDone + 1 or nil
	for i, q in ipairs(steps) do
		local title, _, _, giver, zone, x, y = QInfo(q)
		local st = sts[i]
		local spot = (x and y) and (" (%.1f, %.1f)"):format(x, y) or ""
		local where = giver and ("  " .. Hex(INK_FAINT) .. "- " .. giver .. (zone and (", " .. zone .. spot) or "") .. "|r") or ""
		local tag = (st == "ready" and (Hex(RUBRIC) .. " (ready to hand in)|r")) or (st == "log" and (Hex(RUBRIC) .. " (in your log)|r")) or ""
		local l = Line(("%s %d. %s%s%s"):format(MARK[st] or MARK.todo, i, title, tag, where), F_BODY, indent)
		l.qid = q
		if st == "done" then Shade(l, 0.35, 0.75, 0.25, 0.35)
		elseif i == current then Shade(l, 1, 0.82, 0.1, 0.45) end
	end
	return #steps
end
-- everything about one choice for the slot
local function Card(rank, id, slot, spec, isTarget, otherSlot)
	local name = NameOf(id)
	local src = SrcOf(id)
	local have = Have(id)
	local pick
	if spec and rank <= 5 then
		pick = function()
			Targets(spec)[slot] = id
			BJ.Refresh()
		end
	end
	Line(("%s%d.|r  %s%s|r%s%s"):format(Hex(RUBRIC), rank, QualityHex(id), name, BoE(id) and (Hex(BLUE_INK) .. " (BoE)|r") or "",
		isTarget and (Hex(GREEN_INK) .. "  - your target|r") or (otherSlot and (Hex(INK_FAINT) .. "  - your " .. otherSlot .. "|r")) or ""), F_ROW, 0, id, nil, pick)
	if have then Line("|cff1a661av You have it|r - " .. have, F_SMALL, 18) end
	if src ~= "" then Line(Hex(INK_SOFT) .. src .. "|r", F_SMALL, 18) end
	local vend = VendorFor(src, LK(slot))
	if vend then Line(Hex(RUBRIC) .. "Vendor|r - " .. vend, F_SMALL, 18) end
	if vend or (db.cost and db.cost[id]) then
		Line(Hex(RUBRIC) .. "Cost|r - " .. ((db.cost and db.cost[id]) or (Hex(INK_FAINT) .. "open the vendor once and it's noted here|r")), F_SMALL, 18)
	end
	local shown = false
	-- a quest reward: the whole chain
	local qid = QuestForItem(id)
	-- (a WoW Forever quest the book only knows by number: the chain by the set's quest name instead)
	if qid and (QInfo(qid)):find("^quest %d") then qid = nil end
	if not qid and (src:find("Tier 0.5") or src:find("Deliana") or src:find("Mokvar") or T05[slot] and src:find(T05[slot], 1, true)) and T05[slot] then qid = QuestByTitle(T05[slot]) end
	if not qid then
		local qtitle = src:match("^(.-) %- Quest")
		if qtitle then qid = QuestByTitle(qtitle) end
	end
	if qid then
		Line(Hex(RUBRIC) .. "Quest journey|r", F_SMALL, 18)
		QuestSteps(qid, 28)
		shown = true
	elseif src:find("Tier 0.5") then
		Line(Hex(INK_SOFT) .. "Tier 0.5 set: from Deliana (Ironforge) or Mokvar (Orgrimmar) - trade the Tier 0 piece and the materials they ask for.|r", F_SMALL, 18)
		shown = true
	end
	-- crafted: profession, skill, materials and prices
	local sp, r = Recipe(id)
	if r then
		local P = PP()
		local prof = P.NAMES and P.NAMES[r[1]] or "a profession"
		local need = P.T and P.T(sp)[4] or r[4]
		Line(("%sCrafted|r - %s, skill %d%s"):format(Hex(RUBRIC), prof:gsub(" %(smelting%)", ""), need or 0,
			(r[8] == "v" and " (vendor recipe)") or (r[8] == "o" and " (recipe from a drop or quest)") or " (trainer)"), F_SMALL, 18)
		-- where the recipe comes from (Recipe Sources), and the reputation it asks for
		local RS = RecipeSourcesAPI
		if RS and RS.Where and r[8] ~= nil and r[8] ~= "t" then
			local where, ritem = RS.Where(sp)
			local n = 0
			for _, w in ipairs(where or {}) do
				if w.kind ~= "trainer" and n < 3 then
					n = n + 1
					Line(Hex(INK_SOFT) .. "Recipe: |r" .. w.text:gsub("|cff40ff40seen|r", "(seen)"), F_SMALL, 30)
				end
			end
			if (where and #where - n > 0) and n >= 3 then Line(Hex(INK_FAINT) .. "(and more - see Learnable Recipes)|r", F_SMALL, 30) end
			local rep = ritem and RS.RepNeeded and RS.RepNeeded(ritem)
			if rep then Line(Hex(RUBRIC) .. "Reputation needed:|r " .. rep, F_SMALL, 30) end
		end
		local total, missing = 0, false
		local regs = r[7] or {}
		for i = 1, #regs, 2 do
			local rid, n = regs[i], regs[i + 1]
			local p, how = Price(rid)
			if p then total = total + p * n else missing = true end
			Line(("%d x %s  %s%s|r"):format(n, NameOf(rid), Hex(INK_FAINT), p and (Money(p * n) .. " " .. how) or "no price yet"), F_SMALL, 30, rid)
		end
		local t = BJ.HasPrices() and "" or " - no auction scan yet (Pint's Auctions, Auctionator or TSM)"
		Line(("Materials: %s%s%s"):format(Money(total), missing and " + the unpriced ones" or "", t), F_SMALL, 30, nil, INK_SOFT)
		local who = Crafters(r[1], sp)
		if #who > 0 then Line("|cff1a661aYour crafters:|r " .. table.concat(who, ", "), F_SMALL, 30) end
		shown = true
	end
	-- a drop: the boss and the dungeon
	local boss, inst = src:match("^(.-) %- (.+)$")
	if boss and not src:find("Quest") and not src:find("Crafted") and not src:find("[Vv]endor") and not src:find("Tarnished")
		and not src:find("Exalted") and not src:find("Revered") and not src:find("Tier") and not shown then
		if boss:find("drop") then Line(("%sDrop|r - anywhere in %s"):format(Hex(RUBRIC), inst), F_SMALL, 18)
		else Line(("%sDrop|r - %s, in %s"):format(Hex(RUBRIC), boss, (BJ.Wing or function(_, i) return i end)(boss, inst)), F_SMALL, 18) end
	elseif src:find("Tarnished Undermine Real") or src:find("Pix Xizzix") then
		Line(Hex(RUBRIC) .. "Vendor|r - Pix Xizzix (Stranglethorn Vale), for Tarnished Undermine Reals", F_SMALL, 18)
	end
	-- bought and sold: what it goes for
	if BoE(id) then
		local p = Price(id)
		Line(("%sAuction house|r - %s"):format(Hex(RUBRIC), p and ("about " .. Money(p)) or "no price in your latest scan"), F_SMALL, 18)
	end
	Gap(10)
end

-- the wing of a dungeon a boss is in: Stratholme's living (Scarlet) and dead (Undead) sides, Dire Maul's three wings
local WING = {}
for _, b in ipairs({ "Timmy the Cruel", "Malor the Zealous", "Cannon Master Willey", "Archivist Galford", "Balnazzar",
	"Grand Crusader Dathrohan", "Hearthsinger Forresten", "The Unforgiven", "Crimson Hammersmith", "Postmaster Malown",
	"Sothos and Jarien", "Skul", "Stratholme Courier" }) do WING[b] = "Stratholme Live" end
for _, b in ipairs({ "Magistrate Barthilas", "Ramstein the Gorger", "Baroness Anastari", "Nerub'enkan", "Maleki the Pallid",
	"Baron Rivendare", "Stonespine", "Black Guard Swordsmith" }) do WING[b] = "Stratholme Dead" end
for _, b in ipairs({ "Lethtendris", "Pusillin", "Zevrim Thornhoof", "Hydrospawn", "Alzzin the Wildshaper", "Isalien", "Pimgib" }) do
	WING[b] = "Dire Maul East" end
for _, b in ipairs({ "Tendris Warpwood", "Illyanna Ravenoak", "Magister Kalendris", "Immol'thar", "Prince Tortheldrin", "Tsu'zee",
	"Lord Hel'nurath" }) do WING[b] = "Dire Maul West" end
for _, b in ipairs({ "Guard Mol'dar", "Guard Slip'kik", "Guard Fengus", "Stomper Kreeg", "Captain Kromcrush", "Cho'Rush the Observer",
	"King Gordok", "Mizzle the Crafty", "Tribute Cache", "Gordok Tribute" }) do WING[b] = "Dire Maul North" end
-- Blackrock Spire: the lower and upper halves (run as two separate dungeons)
for _, b in ipairs({ "Highlord Omokk", "Shadow Hunter Vosh'gajin", "War Master Voone", "Mother Smolderweb", "Urok Doomhowl",
	"Quartermaster Zigris", "Gizrul the Slavener", "Halycon", "Overlord Wyrmthalak", "Spirestone Butcher", "Spirestone Battle Lord",
	"Spirestone Lord Magus", "Crystal Fang", "Ghok Bashguud", "Bannok Grimaxe", "Burning Felguard" }) do WING[b] = "Lower Blackrock Spire" end
for _, b in ipairs({ "Pyroguard Emberseer", "Solakar Flamewreath", "Goraluk Anvilcrack", "Jed Runewatcher", "Gyth",
	"Warchief Rend Blackhand", "The Beast", "General Drakkisath", "Lord Valthalak", "Mor Grayhoof" }) do WING[b] = "Upper Blackrock Spire" end
local function Wing(boss, inst)
	if inst == "Blackrock Spire: Upper" then return "Upper Blackrock Spire" end
	if inst == "Blackrock Spire: Lower" then return "Lower Blackrock Spire" end
	for name, w in pairs(WING) do if boss and boss:find(name, 1, true) and w:find(inst, 1, true) then return w end end
	if inst == "Blackrock Spire" then return "Blackrock Spire (either half)" end
	if inst == "Stratholme" or inst == "Dire Maul" then
		-- (trash and zone drops, and quests named for a wing)
		if boss and (boss:find("East") or boss:find("West") or boss:find("North")) then return inst .. " " .. boss:match("(%a+)$") end
		return inst .. " (any wing)"
	end
	return inst
end
BJ.Wing = Wing

-- battleground reputation quartermasters (their pieces come from reputation, not a boss)
local QUARTERMASTER = { ["Kelm Hargunth"] = "Warsong Outriders", ["Illiyana Moonblaze"] = "Silverwing Sentinels",
	["Grunnda Wolfheart"] = "Frostwolf Clan", ["Thanthaldis Snowgleam"] = "Stormpike Guard" }
-- zones out in the world: a name before one of these is a rare or named mob, not a dungeon boss
local OPEN_WORLD = {}
for _, z in ipairs({ "Alterac Mountains", "Arathi Highlands", "Ashenvale", "Azshara", "Darkshore", "Duskwood", "Durotar", "Feralas",
	"Hillsbrad Foothills", "Loch Modan", "Mulgore", "Redridge Mountains", "Silithus", "Silverpine Forest", "Stonetalon Mountains",
	"Stranglethorn Vale", "Swamp of Sorrows", "Tanaris", "The Barrens", "The Hinterlands", "Un'Goro Crater", "Western Plaguelands",
	"Westfall", "Wetlands", "Winterspring", "Badlands", "Burning Steppes", "Searing Gorge", "Eastern Plaguelands", "Felwood",
	"Dustwallow Marsh", "Desolace", "Thousand Needles", "Moonglade", "Blasted Lands", "Deadwind Pass", "Elwynn Forest",
	"Dun Morogh", "Teldrassil", "Tirisfal Glades", "Mount Hyjal", "Rare Spawn", "Rare Spawn (Horde)", "Rare Spawn (Alliance)" }) do OPEN_WORLD[z] = true end
-- which group a piece falls in on the "By source" tab: a dungeon, a reputation, a questing zone, a profession...
local function GroupOf(id, slot)
	local src = SrcOf(id)
	if src:find("Tier 0.5") or src:find("Deliana") or src:find("Mokvar") then return "Tier 0.5 quests" end
	if src:find("Tarnished Undermine Real") or src:find("Pix Xizzix") then return "Vendor: Pix Xizzix (Undermine Reals)" end
	if src:find("Stormpike") or src:find("Frostwolf") or src:find("Alterac Valley vendor") then return "Reputation: Alterac Valley" end
	if src:find("Reputation") or src:find("Exalted with") or src:find("Revered with") then
		return "Reputation: " .. (src:match("with ([%a' ]+)") or src:match("^([%a' ]+) %-") or "factions")
	end
	local prof = src:match("^(%a+) %- Crafted")
	if prof or Recipe(id) then return "Crafted: " .. (prof or "profession") end
	local _, vgroup = VendorFor(src, LK(slot))
	if vgroup then return vgroup end
	local rep = src:match("^(.-) vendor %- %a+$") or src:match("^(.-) %- Exalted") or src:match("^(.-) %- Revered") or src:match("^(.-) %- Honored")
		or src:match("^(.-) vendor %(")
	if rep then return "Reputation: " .. rep:gsub(" vendor$", "") end
	if src:find("Quest") then
		local qid = QuestForItem(id)
		if qid and (QInfo(qid)):find("^quest %d") then qid = nil end
		local qtitle = src:match("^(.-) %- Quest")
		if not qid and qtitle then qid = QuestByTitle(qtitle) end
		local zone = qid and select(5, QInfo(qid))
		local inst = src:match("Quest %- (.+)$")
		return "Questing: " .. (zone or inst or "other quests")
	end
	if src:find("World drop") then return "World drop / auction house" end
	local boss, inst = src:match("^(.-) %- (.+)$")
	if inst then
		-- not every "who - where" is a dungeon: battleground quartermasters, honor and other vendors, and named mobs
		-- out in the world (the Barrens' Kelm Hargunth is the Warsong Outriders' quartermaster, not a dungeon boss)
		if QUARTERMASTER[boss] then return "Reputation: " .. QUARTERMASTER[boss] end
		if inst == "Honor vendor" or boss == "PvP" then return "Vendor: honor (PvP)" end
		local vz = inst:match("^Vendor,? ?(.*)$")
		if vz then return "Vendor: " .. ((vz ~= "" and vz) or (boss ~= "Multiple Vendors" and boss) or "various") end
		local zone = inst:gsub(" %(.-%)$", "")
		if OPEN_WORLD[zone] then return "Out in the world: " .. zone end
		return "Dungeon: " .. Wing(boss, inst)
	end
	return "Other"
end

local grows = {}
local function GroupRow(i)
	local r = grows[i]
	if r then return r end
	r = CreateFrame("Button", nil, win.left)
	r:SetSize(PAGE_W - 40, 26)
	r.name = r:CreateFontString(nil, "OVERLAY"); r.name:SetFontObject(F_ROW); r.name:SetPoint("LEFT", 6, 0); r.name:SetPoint("RIGHT", -40, 0)
	r.name:SetWordWrap(false)
	r.n = r:CreateFontString(nil, "OVERLAY"); r.n:SetFontObject(F_SMALL); r.n:SetPoint("RIGHT", -6, 0); r.n:SetTextColor(INK_FAINT[1], INK_FAINT[2], INK_FAINT[3])
	r.sel = r:CreateTexture(nil, "BACKGROUND"); r.sel:SetAllPoints(); r.sel:SetColorTexture(0.55, 0.35, 0.10, 0.18); r.sel:Hide()
	local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(0.55, 0.35, 0.10, 0.12)
	r:SetScript("OnClick", function(self) if mode == "instance" then BJ.inst = self.key elseif mode == "rep" then BJ.repSel = self.key else BJ.group = self.key end; BJ.Refresh() end)
	grows[i] = r
	return r
end
-- a short "where from" for the left page: the boss and dungeon, the profession, the quest, the vendor...
function BJ.ShortSource(id, slot)
	local src = SrcOf(id)
	if src == "" then return "?" end
	local g = GroupOf(id, slot)
	local boss = src:match("^(.-) %- ")
	if g:find("^Dungeon: ") then
		local where = g:gsub("^Dungeon: ", "")
		if boss and not boss:find("drop") then return boss .. ", " .. where end
		return "drop, " .. where
	end
	if g:find("^Crafted: ") then return g:gsub("^Crafted: ", "") end
	if g:find("^Out in the world: ") then return (boss and (boss .. ", ") or "") .. g:gsub("^Out in the world: ", "") end
	if g:find("^Vendor: ") then return (boss and not boss:find("^Multiple") and boss ~= "PvP" and (boss .. ", ") or "") .. "vendor" end
	if g == "Tier 0.5 quests" then return "Tier 0.5 quests" end
	if g:find("^Questing: ") then return "quest, " .. g:gsub("^Questing: ", "") end
	if g:find("^Vendor: Pix") then return "Pix Xizzix, Undermine Reals" end
	if g:find("^PvP vendor") then return "PvP vendor" end
	if g:find("^Reputation: ") then return g:gsub("^Reputation: ", "") .. " rep" end
	if g:find("World drop") then return "world drop" end
	return src
end
local function SlotLabel(key) for _, s in ipairs(SLOTS) do if s[1] == key then return s[2] end end return key end

function BJ.Refresh()
	if not (win and win:IsShown()) then return end
	local spec = Spec()
	for _, t in ipairs(win.tabs or {}) do t:SetEnabled(t.mode ~= mode) end
	if not spec then
		win.head:SetText("No list"); win.prog:SetText("Pint's Alts' BiS lists aren't loaded - turn on Pint's Alts."); win.progG:SetText(""); win.progY:SetText(""); win.progS:SetText(""); win.progG.bg:Hide(); win.progY.bg:Hide()
		for _, r in ipairs(rows) do r:Hide() end
		return
	end
	ReadLog()
	local L = List(spec)
	win.spec:SetText(Pretty(spec) .. "  v")
	if win.class then win.class:SetText(select(2, ClassName(VIEW)) .. "  v") end
	win.tier:SetText(CurTier().label .. "  v")
	local cname = select(2, ClassName(VIEW))
	win.head:SetText(Pretty(spec) .. " " .. (cname or ""))
	-- (a raid list that doesn't have this spec yet)
	if next(L) == nil then
		win.prog:SetText(CurTier().label .. ": no list for this spec yet."); win.progG:SetText(""); win.progY:SetText(""); win.progS:SetText("")
		win.progG.bg:Hide(); win.progY.bg:Hide()
		for _, r in ipairs(rows) do r:Hide() end
		for _, g in ipairs(grows or {}) do g:Hide() end
		for _, l in ipairs(lines) do l:Hide() end
		return
	end
	-- the weapon set you're not using: a two-hander worn - the one-hand and off-hand rows; a one-hander or off-hand worn -
	-- the two-hand row. Those rows are greyed out and left out of the counts (your own class only; nothing worn: both count)
	local idle = {}
	if VIEW == MYCLASS then
		local mh, oh = GetInventoryItemID("player", 16), GetInventoryItemID("player", 17)
		local loc = mh and select(9, GetItemInfo(mh))
		if loc == "INVTYPE_2HWEAPON" then idle.mainhand, idle.offhand = true, true
		elseif mh or oh then idle.twohand = true end
	end
	-- your target in each slot (the #1 unless you've picked another of the top five)
	local have, total, firstSlot = 0, 0, nil
	local targets = {}
	for _, s in ipairs(SLOTS) do
		local ids = L[LK(s[1])]
		if ids and #ids > 0 then
			local id, rank = Target(spec, s[1], ids)
			targets[#targets + 1] = { slot = s[1], id = id, rank = rank, ids = ids, idle = idle[s[1]] }
			if not idle[s[1]] then total = total + 1 end
			firstSlot = firstSlot or s[1]
		end
	end
	-- how many slots are green (best in slot owned) and yellow (a top-five piece owned) - the same test as the rows
	local nG, nY, pairUsed = 0, 0, {}
	for _, t in ipairs(targets) do
		local own = {}
		for rk = 1, math.min(5, #t.ids) do if Have(t.ids[rk]) then own[#own + 1] = rk end end
		local paired = LK(t.slot) ~= t.slot
		local mine = own[(paired and t.slot:match("2$")) and 2 or 1]
		local bestN = paired and 2 or 1
		t.state = mine and ((mine <= bestN or mine == t.rank) and "g" or "y") or "r"
		t.mine = mine
		if t.idle then -- (not counted)
		elseif t.state == "g" then nG = nG + 1 elseif t.state == "y" then nY = nY + 1 end
	end
	win.prog:SetText("Targets owned:")
	pcall(CheckSwaps)
	win.progG:SetText(("%d of %d BiS slots"):format(nG, total)); win.progG.bg:Show()
	win.progY:SetText(("%d of %d top 5 BiS slots"):format(nG + nY, total))     -- (best in slot counts as top five too); win.progY.bg:Show()
	local tierNow = CurTier()
	win.progS:SetText(("-  list from %s"):format(tierNow.source or ((Data().wowhead and Data().wowhead[spec]) and "Wowhead" or "wowtbc.gg")))
	for _, l in ipairs(lines) do l:Hide() end
	used = 0
	win.body:SetWidth(win.scroll:GetWidth()); win.body.y = 4

	if mode == "slot" then
		for _, g in ipairs(grows) do g:Hide() end
		local shown = {}
		for _, t in ipairs(targets) do shown[t.slot] = t end
		local y = 0
		-- the best rank you own in each slot's top five (rings and trinkets: the best owned for slot 1, the next for slot 2)
		local function ownedRanks(ids)
			local out = {}
			for rk = 1, math.min(5, #ids) do if Have(ids[rk]) then out[#out + 1] = rk end end
			return out
		end
		for i, s in ipairs(SLOTS) do
			local r, t = rows[i], shown[s[1]]
			if t then
				if t.state == "g" then r.state:SetColorTexture(0.35, 0.75, 0.25, 0.28)
				elseif t.state == "y" then r.state:SetColorTexture(1.0, 0.82, 0.15, 0.30)
				else r.state:SetColorTexture(0.85, 0.25, 0.20, 0.20) end
				r.state:Show()
				r.id = t.id
				r.icon:SetTexture(select(5, GetItemInfoInstant(t.id)) or "Interface\\Icons\\INV_Misc_QuestionMark")
				r.slot:SetText(s[2])
				r.name:SetText(QualityHex(t.id) .. NameOf(t.id) .. "|r")
				-- the name, and under it where it comes from (and the rank, when it isn't the #1)
				local avail = r:GetWidth() - 24 - 34 - 98 - 85
				r.name:ClearAllPoints(); r.name:SetPoint("LEFT", r.slot, "RIGHT", 4, 6); r.name:SetWidth(avail)
				r.src:ClearAllPoints(); r.src:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -1); r.src:SetWidth(avail)
				-- (rings and trinkets: you wear two, so the list's top two are both best in slot)
				local best = s[3] and 2 or 1
				r.src:SetText("(" .. BJ.ShortSource(t.id, s[1]) .. ")" .. (t.rank > best and ("  - your target, rank " .. t.rank) or ""))
				r.note:SetText("")
				-- (the rank on the list of the best piece you own for this slot: green for best in slot, amber for the rest of
				-- the top five)
				r.mark:SetText(t.mine and ((t.state == "g" and "|cff1a661a" or "|cff8a6000") .. t.mine .. "|r") or "")
				BJ.EnchantCell(r, spec, s[1])
				-- (the weapon set you aren't using: greyed out)
				r:SetAlpha(t.idle and 0.35 or 1)
				if r.icon.SetDesaturated then r.icon:SetDesaturated(t.idle and true or false) end
				if t.idle then r.state:SetColorTexture(0.5, 0.5, 0.5, 0.15); r.src:SetText("(" .. BJ.ShortSource(t.id, s[1]) .. ")  |cff707070- not your weapon set right now|r") end
				r:SetPoint("TOPLEFT", 20, -56 - y * 35); y = y + 1
				r:Show()
			else r:Hide() end
		end
		if not sel or not L[LK(sel)] then sel = firstSlot end
		for _, r in ipairs(rows) do r.sel:SetShown(r.key == sel) end
		Line(SlotLabel(sel), F_HEAD, 0, nil, INK)
		Line("Click a name in the top five to make it your target for this slot.", F_SMALL, 0, nil, INK_FAINT)
		BJ.EnchantLines(spec, sel)
		Gap(6)
		local tid = Target(spec, sel, L[LK(sel)])
		-- (the other ring or trinket, so it's clear which one this slot isn't)
		local twin = sel:match("[12]$") and (sel:sub(1, -2) .. (sel:sub(-1) == "1" and "2" or "1"))
		local tother = twin and Target(spec, twin, L[LK(sel)])
		for rank, id in ipairs(L[LK(sel)] or {}) do Card(rank, id, sel, spec, id == tid, id == tother and SlotLabel(twin)) end
	elseif mode == "instance" then
		-- by instance: every top-five piece of every slot that drops in a dungeon, grouped by dungeon (a piece from "any
		-- wing" or "either half" shows under each of them)
		for _, r in ipairs(rows) do r:Hide() end
		local SPLIT = { ["Stratholme (any wing)"] = { "Stratholme Live", "Stratholme Dead" },
			["Dire Maul (any wing)"] = { "Dire Maul East", "Dire Maul West", "Dire Maul North" },
			["Blackrock Spire (either half)"] = { "Lower Blackrock Spire", "Upper Blackrock Spire" } }
		local groups, order, seenKey = {}, {}, {}
		for _, s in ipairs(SLOTS) do
			local key = LK(s[1])
			local ids = L[key]
			if ids and not seenKey[key] then
				seenKey[key] = true
				local label = (key == "finger" and "Rings") or (key == "trinket" and "Trinkets") or s[2]
				for rk = 1, math.min(5, #ids) do
					local id = ids[rk]
					local g = GroupOf(id, s[1])
					local inst = g:match("^Dungeon: (.+)$")
					if inst then
						for _, where in ipairs(SPLIT[inst] or { inst }) do
							if not groups[where] then groups[where] = {}; order[#order + 1] = where end
							table.insert(groups[where], { id = id, slot = s[1], label = label, rank = rk, key = key, anyWing = SPLIT[inst] and inst })
						end
					end
				end
			end
		end
		table.sort(order)
		if not BJ.inst or not groups[BJ.inst] then BJ.inst = order[1] end
		for i, g in ipairs(order) do
			local r = GroupRow(i)
			local nOwn = 0
			for _, e in ipairs(groups[g]) do if Have(e.id) then nOwn = nOwn + 1 end end
			r.key = g; r.name:SetText(g)
			r.n:SetText(#groups[g] .. (nOwn > 0 and (" (" .. nOwn .. " owned)") or ""))
			r:ClearAllPoints(); r:SetPoint("TOPLEFT", 20, -58 - (i - 1) * 27); r.sel:SetShown(g == BJ.inst); r:Show()
		end
		for i = #order + 1, #grows do grows[i]:Hide() end
		if not BJ.inst then
			Line("None of this list's top five pieces drop in a dungeon.", F_SMALL, 0, nil, INK_FAINT)
		else
			Line(BJ.inst, F_HEAD, 0, nil, INK)
			Line("Every top-five piece of your list that drops here, slot by slot - the number is its rank in that slot's list.", F_SMALL, 0, nil, INK_FAINT)
			Gap(6)
			local lastLabel
			for _, e in ipairs(groups[BJ.inst]) do
				if e.label ~= lastLabel then
					lastLabel = e.label
					Gap(4)
					Line(Hex(RUBRIC) .. e.label .. "|r", F_SMALL, 0)
				end
				-- yours already / your target for the slot (either ring or trinket)
				local tgt = false
				for _, s2 in ipairs(SLOTS) do if LK(s2[1]) == e.key and Target(spec, s2[1], L[e.key]) == e.id then tgt = true end end
				local src = SrcOf(e.id)
				local boss = src:match("^(.-) %- ") or src
				local notes = {}
				if Have(e.id) then notes[#notes + 1] = "|cff1a661ayou have it|r" end
				if tgt then notes[#notes + 1] = Hex(GREEN_INK) .. "your target|r" end
				if e.anyWing then notes[#notes + 1] = Hex(INK_FAINT) .. "(" .. e.anyWing:gsub(" %(.-%)$", "") .. ", " .. e.anyWing:match("%((.-)%)") .. ")|r" end
				local l = Line(("%d. %s%s|r  %s- %s|r%s"):format(e.rank, QualityHex(e.id), NameOf(e.id), Hex(INK_FAINT), boss,
					#notes > 0 and ("  " .. table.concat(notes, "  ")) or ""), F_BODY, 14, e.id)
				if Have(e.id) then Shade(l, 0.35, 0.75, 0.25, 0.30) elseif tgt then Shade(l, 1, 0.82, 0.1, 0.35) end
			end
		end
	elseif mode == "rep" then
		-- by reputation: every top-five piece (and every slot's best enchant) that a reputation buys - by faction, with the
		-- standing each one asks for and where you stand now
		for _, r in ipairs(rows) do r:Hide() end
		local STAND = { Neutral = 4, Friendly = 5, Honored = 6, Revered = 7, Exalted = 8 }
		local RS = RecipeSourcesAPI
		local groups, order, seenKey = {}, {}, {}
		local function put(fac, entry)
			if not groups[fac] then groups[fac] = { list = {}, need = 0 }; order[#order + 1] = fac end
			local g = groups[fac]
			g.list[#g.list + 1] = entry
			if entry.st and (STAND[entry.st] or 0) > g.need then g.need = STAND[entry.st] end
		end
		-- (the item's own "Requires <faction> - <standing>" line, or the list's source for it)
		local function RepOf(id, slot)
			local r = RS and RS.RepNeeded and RS.RepNeeded(id)
			if r then local f, st = r:match("^(.-) %- (%a+)$"); if f then return f, st end end
			local g = GroupOf(id, slot)
			local f = g:match("^Reputation: (.+)$")
			if f then
				local src = SrcOf(id)
				return f, src:match("(Exalted)") or src:match("(Revered)") or src:match("(Honored)") or src:match("(Friendly)")
			end
		end
		for _, s in ipairs(SLOTS) do
			local key = LK(s[1])
			local ids = L[key]
			if ids and not seenKey[key] then
				seenKey[key] = true
				local label = (key == "finger" and "Rings") or (key == "trinket" and "Trinkets") or s[2]
				for rk = 1, math.min(5, #ids) do
					local f, st = RepOf(ids[rk], s[1])
					if f then put(f, { id = ids[rk], label = label, rank = rk, st = st }) end
				end
			end
			-- the slot's best enchant, when its recipe is a reputation reward
			local el = EnchantFor(spec, s[1])
			local best = el and el[1]
			if best and RS and not seenKey["ench:" .. s[1]] then
				seenKey["ench:" .. s[1]] = true
				local item = (best[1] == "i") and best[2] or (RS.Where and select(2, RS.Where(best[2])))
				local r = item and RS.RepNeeded and RS.RepNeeded(item)
				local f, st = r and r:match("^(.-) %- (%a+)$")
				if f then put(f, { id = item, label = s[2] .. " enchant", rank = 1, st = st, ench = true }) end
			end
		end
		-- where you stand with each now
		local mine = {}
		if C_Reputation and C_Reputation.GetNumFactions and C_Reputation.GetFactionDataByIndex then
			for i = 1, C_Reputation.GetNumFactions() do local d = C_Reputation.GetFactionDataByIndex(i); if d and d.name then mine[d.name] = d.reaction end end
		elseif GetNumFactions and GetFactionInfo then
			for i = 1, GetNumFactions() do local n, _, st = GetFactionInfo(i); if n then mine[n] = st end end
		end
		local LABEL = {}; for k, v in pairs(STAND) do LABEL[v] = k end
		table.sort(order, function(a, b) local na, nb = #groups[a].list, #groups[b].list; if na ~= nb then return na > nb end; return a < b end)
		if not BJ.repSel or not groups[BJ.repSel] then BJ.repSel = order[1] end
		for i, g in ipairs(order) do
			local r = GroupRow(i)
			local need, now = groups[g].need, mine[g]
			local ok = now and need > 0 and now >= need
			r.key = g; r.name:SetText(g .. (need > 0 and ("  " .. Hex(INK_FAINT) .. LABEL[need] .. "|r") or ""))
			r.n:SetText((ok and "|cff1a661adone|r" or (now and (_G["FACTION_STANDING_LABEL" .. now] or "") or "not met")))
			r:ClearAllPoints(); r:SetPoint("TOPLEFT", 20, -58 - (i - 1) * 27); r.sel:SetShown(g == BJ.repSel); r:Show()
		end
		for i = #order + 1, #grows do grows[i]:Hide() end
		if not BJ.repSel then
			Line("None of this list's top five pieces or best enchants come from a reputation.", F_SMALL, 0, nil, INK_FAINT)
		else
			local g = groups[BJ.repSel]
			local now = mine[BJ.repSel]
			Line(BJ.repSel, F_HEAD, 0, nil, INK)
			Line(("You're %s - the highest any of these asks is %s."):format(now and (_G["FACTION_STANDING_LABEL" .. now] or "?") or "not met yet", g.need > 0 and LABEL[g.need] or "not known"), F_SMALL, 0, nil, INK_FAINT)
			Gap(6)
			table.sort(g.list, function(a, b) return (STAND[a.st or ""] or 0) < (STAND[b.st or ""] or 0) end)
			for _, e in ipairs(g.list) do
				local ok = now and e.st and STAND[e.st] and now >= STAND[e.st]
				local l = Line(("%s%s|r  %s- %s%s|r  %s%s|r%s"):format(QualityHex(e.id), NameOf(e.id), Hex(INK_FAINT), e.label,
					(not e.ench and e.rank > 1) and (", rank " .. e.rank) or "", ok and "|cff1a661a" or Hex(RUBRIC), e.st or "standing ?",
					Have(e.id) and "  |cff1a661ayou have it|r" or ""), F_BODY, 6, e.id)
				if Have(e.id) then Shade(l, 0.35, 0.75, 0.25, 0.30) elseif ok then Shade(l, 1, 0.82, 0.1, 0.25) end
			end
		end
	else
		-- by source: your targets (and the second ring and trinket) grouped by where they come from
		for _, r in ipairs(rows) do r:Hide() end
		local groups, order = {}, {}
		local function put(id, slot, rank)
			local g = GroupOf(id, slot)
			if not groups[g] then groups[g] = {}; order[#order + 1] = g end
			table.insert(groups[g], { id = id, slot = slot, rank = rank })
		end
		for _, t in ipairs(targets) do
			put(t.id, t.slot, t.rank)
		end
		table.sort(order, function(a, b)
			local na, nb = #groups[a], #groups[b]
			if na ~= nb then return na > nb end
			return a < b
		end)
		if not BJ.group or not groups[BJ.group] then BJ.group = order[1] end
		for i, g in ipairs(order) do
			local r = GroupRow(i)
			r.key = g; r.name:SetText(g); r.n:SetText(#groups[g] .. (#groups[g] == 1 and " piece" or " pieces"))
			r:ClearAllPoints(); r:SetPoint("TOPLEFT", 20, -58 - (i - 1) * 27); r.sel:SetShown(g == BJ.group); r:Show()
		end
		for i = #order + 1, #grows do grows[i]:Hide() end
		Line(BJ.group or "", F_HEAD, 0, nil, INK)
		Gap(6)
		for _, e in ipairs(groups[BJ.group] or {}) do
			Line(Hex(INK_FAINT) .. SlotLabel(e.slot) .. (e.rank > (LK(e.slot) ~= e.slot and 2 or 1) and ("  (rank " .. e.rank .. ")") or "") .. "|r", F_SMALL, 0)
			Card(e.rank, e.id, e.slot, nil, false)
		end
	end
	win.body:SetHeight(math.max(10, win.body.y))
end
function BJ.Toggle()
	if not win then Build() end
	if BJ.embedded then BJ.Unembed() end
	if win:IsShown() then win:Hide() else win:Show(); BJ.Refresh() end
end
-- open it (Pint's Alts' "My Journey" button): on top of everything, in its own spot
function BJ.Open()
	if not win then Build() end
	if BJ.embedded then BJ.Unembed() end
	win:SetFrameStrata("DIALOG"); win:Show(); win:Raise(); BJ.Refresh()
end
-- inside Pint's Alts (its BiS tab, "My Journey"): the book fills the given frame, scaled to fit
function BJ.Embed(parent)
	if not win then Build() end
	BJ.embedded = parent
	win:SetParent(parent); win:ClearAllPoints()
	local pw, ph = parent:GetWidth() or W, parent:GetHeight() or H
	local sc = math.min(pw / W, ph / H, 1)
	if sc <= 0 then sc = 1 end
	win:SetScale(sc); win:SetPoint("TOP", parent, "TOP", 0, 0)
	win:SetMovable(false); win:SetFrameStrata(parent:GetFrameStrata()); win:SetFrameLevel(parent:GetFrameLevel() + 2)
	if win.closeBtn then win.closeBtn:Hide() end
	win:Show(); BJ.Refresh()
end
function BJ.Unembed()
	if not (win and BJ.embedded) then return end
	BJ.embedded = nil
	win:Hide()
	win:SetParent(UIParent); win:ClearAllPoints(); win:SetPoint("CENTER"); win:SetScale(1)
	win:SetFrameStrata("HIGH"); win:SetMovable(true)
	if win.closeBtn then win.closeBtn:Show() end
end

---------------------------------------------------------------- better gear sitting in your bags
-- A piece in your bags that ranks higher on this spec's list (the one the window shows) than what you're wearing in that
-- slot: "wear it". Something you wear that isn't on the list counts as worse only when the bag piece's item level is
-- higher too (raid gear past the pre-raid list mustn't be swapped out). Rings and trinkets: against the weaker of the
-- two you wear. A two-hander against a two-hander, one-handers against one-handers.
local INVPAIR = { finger = { 11, 12 }, trinket = { 13, 14 } }
local function ILvl(id) return id and select(4, GetItemInfo(id)) or 0 end
local function RankIn(ids, id)
	if not id then return nil end
	local name = GetItemInfo(id)
	for r = 1, math.min(5, #ids) do
		if ids[r] == id or (name and GetItemInfo(ids[r]) == name) then return r end
	end
end
local function InBags(id)
	local cnt = (C_Item and C_Item.GetItemCount) or GetItemCount
	local n = cnt and cnt(id, false) or 0
	for slot = 1, 19 do if GetInventoryItemID("player", slot) == id then n = n - 1 end end   -- (worn copies don't count)
	return n > 0
end
function BJ.BetterInBags()
	local out = {}
	if not db or not Data() then return out end
	local spec = Spec()
	if not spec then return out end
	local L = List(spec)
	local lvl = UnitLevel("player") or 60
	local mh = GetInventoryItemID("player", 16)
	local twoH = mh and select(9, GetItemInfo(mh)) == "INVTYPE_2HWEAPON"
	local done = {}
	for _, s in ipairs(SLOTS) do
		local key = LK(s[1])
		local ids = L[key]
		if ids and #ids > 0 and not done[key] then
			done[key] = true
			-- what you wear for this list, and its rank (99: not on it)
			local worn = {}
			if INVPAIR[key] then for _, inv in ipairs(INVPAIR[key]) do worn[#worn + 1] = GetInventoryItemID("player", inv) or false end
			elseif s[1] == "twohand" then if twoH or not mh then worn[1] = mh or false else worn = nil end
			elseif s[1] == "mainhand" or s[1] == "offhand" then if twoH then worn = nil else worn[1] = GetInventoryItemID("player", INV[s[1]]) or false end
			else worn[1] = GetInventoryItemID("player", INV[s[1]] or 0) or false end
			if worn then
				-- the weakest of what you wear here
				local weakRank, weakId = 0, nil
				for _, w in ipairs(worn) do
					local r = w and RankIn(ids, w) or 99
					if r >= weakRank then weakRank, weakId = r, w or nil end
				end
				local wornIds = {}
				for _, w in ipairs(worn) do if w then wornIds[#wornIds + 1] = w end end
				for r = 1, math.min(5, #ids) do
					local id = ids[r]
					local minLvl = select(5, GetItemInfo(id)) or 0
					if r < weakRank and InBags(id) and minLvl <= lvl and not RankIn(wornIds, id)
						and (weakRank < 99 or not weakId or ILvl(id) > ILvl(weakId)) then
						out[#out + 1] = { slot = INVPAIR[key] and (key == "finger" and "Ring" or "Trinket") or s[2], id = id, rank = r, worn = weakId }
						break
					end
				end
			end
		end
	end
	return out
end
-- in chat, once for each new find (out of a fight), and on the window
local lastSwap = ""
local function CheckSwaps()
	if InCombatLockdown() then return end
	local list = BJ.BetterInBags()
	local sig = {}
	for _, x in ipairs(list) do sig[#sig + 1] = x.slot .. x.id end
	sig = table.concat(sig, ",")
	if sig ~= lastSwap and sig ~= "" then
		for _, x in ipairs(list) do
			local _, link = GetItemInfo(x.id)
			local _, wl = GetItemInfo(x.worn or 0)
			Print(("|cffff6040gear to change|r - %s: wear %s (BiS #%d) from your bags%s."):format(x.slot, link or NameOf(x.id), x.rank,
				x.worn and (" instead of " .. (wl or NameOf(x.worn))) or ""))
		end
	end
	lastSwap = sig
	if win and win.swap then
		local slots = {}
		for _, x in ipairs(list) do slots[#slots + 1] = x.slot end
		win.swap:SetText(#slots > 0 and ("Better gear in your bags - change: " .. table.concat(slots, ", ")) or "")
	end
end
BJ.CheckSwaps = CheckSwaps

---------------------------------------------------------------- events
local ev = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "GET_ITEM_INFO_RECEIVED", "QUEST_DATA_LOAD_RESULT", "QUEST_LOG_UPDATE", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "MERCHANT_SHOW",
	"PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do
	pcall(ev.RegisterEvent, ev, e)
end
local queued
ev:SetScript("OnEvent", function(_, e, a1)
	if e == "ADDON_LOADED" then
		if a1 == ADDON then PintsBisJourneyDB = PintsBisJourneyDB or {}; db = PintsBisJourneyDB end
		return
	end
	if e == "MERCHANT_SHOW" then C_Timer.After(0.3, ScanVendor); return end
	if (e == "BAG_UPDATE_DELAYED" or e == "PLAYER_EQUIPMENT_CHANGED" or e == "PLAYER_REGEN_ENABLED" or e == "PLAYER_ENTERING_WORLD") and not BJ.swapQueued then
		BJ.swapQueued = true
		C_Timer.After(2, function() BJ.swapQueued = nil; pcall(CheckSwaps) end)
	end
	if win and win:IsShown() and not queued then
		queued = true
		C_Timer.After(0.4, function() queued = nil; BJ.Refresh() end)
	end
end)
SLASH_PINTSBISJOURNEY1 = "/bis"
SLASH_PINTSBISJOURNEY2 = "/bisjourney"
SlashCmdList.PINTSBISJOURNEY = function() BJ.Toggle() end
