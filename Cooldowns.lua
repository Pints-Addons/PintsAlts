-- Pint's Alts: Cooldowns - your characters' profession cooldowns side by side: transmutes, Mooncloth, the Salt Shaker
-- and any other recipe with a cooldown of a day or more (WoW Forever's Dedicated Study too). Each character notes its
-- own when you log in on it, when a cooldown starts, and whenever its profession window is open - any recipe seen on
-- a long cooldown there is tracked from then on, so ones not listed here are picked up by themselves.
local ADDON, NS = ...
local L = NS.L
local C = {}
NS.Cooldowns = C

-- known ones: checked on every character that knows the spell (or carries the item), whether its window was opened or not
local TRANSMUTES = { 17187, 11479, 11480, 17559, 17560, 17561, 17562, 17563, 17564, 17565, 17566, 25146 }
local TRACK = {
	{ key = "Transmute", prof = "Alchemy", spells = TRANSMUTES },
	{ key = "Mooncloth", prof = "Tailoring", spells = { 18560 } },
	{ key = "Salt Shaker", prof = "Leatherworking", item = 15846 },
	{ key = "Dedicated Study", prof = "Legacy perk", spells = { 1225469 } },
}
local LONG = 20 * 3600          -- (a recipe on a cooldown longer than this counts - shorter ones are just a recharge)
-- (a cooldown that began before this login can come back with its start time wrapped around the game's 32-bit
-- millisecond clock - 2^32 ms, about 49 days 17 hours, in the future: Mooncloth showed "49d 17h". Taken back off.)
local WRAP = 2 ^ 32 / 1000

local function Rec()
	local r, n = L.Me()
	return r and n and PintsLedgerDB and PintsLedgerDB.chars and PintsLedgerDB.chars[r] and PintsLedgerDB.chars[r][n]
end
local function Secret(v) return type(issecretvalue) == "function" and issecretvalue(v) end
-- seconds left on a spell's cooldown (0 = ready), or nil if it can't be read
local function SpellLeft(id)
	local s, d
	if C_Spell and C_Spell.GetSpellCooldown then
		local ok, t = pcall(C_Spell.GetSpellCooldown, id)
		if ok and type(t) == "table" and not Secret(t) then s, d = t.startTime, t.duration end
	elseif GetSpellCooldown then
		local ok, a, b = pcall(GetSpellCooldown, id)
		if ok then s, d = a, b end
	end
	if s == nil or d == nil or Secret(s) or Secret(d) then return nil end
	if d <= 2 or s == 0 then return 0 end           -- (ready - or only the global cooldown)
	if s > GetTime() + 1 then s = s - WRAP end
	return math.max(0, s + d - GetTime())
end
local function ItemLeft(id)
	local f = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
	if not f then return nil end
	local ok, s, d = pcall(f, id)
	if not ok or s == nil or Secret(s) or Secret(d) then return nil end
	if d <= 2 or s == 0 then return 0 end
	if s > GetTime() + 1 then s = s - WRAP end
	return math.max(0, s + d - GetTime())
end
local function Known(id) return IsPlayerSpell and IsPlayerSpell(id) end
local function Note(rec, key, left, prof)
	rec.cooldowns = rec.cooldowns or {}
	local e = rec.cooldowns[key] or {}
	e.exp = (left and left > 0) and (time() + math.floor(left)) or 0
	e.prof = prof or e.prof
	e.t = time()
	rec.cooldowns[key] = e
end
local function KeyFor(name) if name and name:find("^Transmute") then return "Transmute" end return name end

-- the known list, from the spellbook and bags
function C.Scan()
	local rec = Rec()
	if not rec then return end
	for _, t in ipairs(TRACK) do
		if t.spells then
			local best
			for _, id in ipairs(t.spells) do
				if Known(id) then
					local left = SpellLeft(id)
					if left then best = math.max(best or 0, left) end
				end
			end
			if best then Note(rec, t.key, best, t.prof) end
		elseif t.item then
			local cnt = (C_Item and C_Item.GetItemCount) or GetItemCount
			if cnt and (cnt(t.item) or 0) > 0 then
				local left = ItemLeft(t.item)
				if left then Note(rec, t.key, left, t.prof) end
			end
		end
	end
	if C.Refresh then C.Refresh() end
end

-- the profession window: every recipe on a long cooldown (and the ones already known to have one)
function C.ScanTradeSkill()
	local rec = Rec()
	if not rec then return end
	rec.cooldowns = rec.cooldowns or {}
	if C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs and C_TradeSkillUI.GetRecipeCooldown then
		local info = C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
		local prof = info and info.professionName
		for _, id in ipairs(C_TradeSkillUI.GetAllRecipeIDs() or {}) do
			local r = C_TradeSkillUI.GetRecipeInfo(id)
			if r and r.learned and r.name and not Secret(r.name) then
				local ok, left = pcall(C_TradeSkillUI.GetRecipeCooldown, id)
				if ok and left and not Secret(left) then
					local key = KeyFor(r.name)
					if left > LONG or rec.cooldowns[key] then Note(rec, key, left, prof) end
				end
			end
		end
	elseif GetNumTradeSkills and GetTradeSkillCooldown then
		local prof = GetTradeSkillLine and GetTradeSkillLine()
		for i = 1, (GetNumTradeSkills() or 0) do
			local name, kind = GetTradeSkillInfo(i)
			if name and kind ~= "header" then
				local left = GetTradeSkillCooldown(i)
				local key = KeyFor(name)
				if (left and left > LONG) or rec.cooldowns[key] then Note(rec, key, left or 0, prof) end
			end
		end
	end
	if C.Refresh then C.Refresh() end
end

do
	local f = CreateFrame("Frame")
	for _, e in ipairs({ "PLAYER_LOGIN", "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN", "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE",
		"TRADE_SKILL_LIST_UPDATE", "UNIT_SPELLCAST_SUCCEEDED" }) do pcall(f.RegisterEvent, f, e) end
	local pend, pendT
	f:SetScript("OnEvent", function(_, e, unit)
		if e == "UNIT_SPELLCAST_SUCCEEDED" and unit ~= "player" then return end
		if e:find("^TRADE_SKILL") then
			if pendT then return end
			pendT = true
			C_Timer.After(0.5, function() pendT = nil; pcall(C.ScanTradeSkill) end)
			return
		end
		if pend then return end
		pend = true
		C_Timer.After(e == "PLAYER_LOGIN" and 5 or 1, function() pend = nil; pcall(C.Scan) end)
	end)
end

---------------------------------------------------------------- the Cooldowns tab
local page, rows, heads = nil, {}, {}
local NAMEW, COLW, ROWH = 180, 120, 22
local function Left(exp)
	local s = (exp or 0) - time()
	if s > 40 * 86400 then s = s - WRAP end           -- (saved before the fix above: the same wrap, taken off here)
	if s <= 0 then return nil end
	local d, h, m = math.floor(s / 86400), math.floor(s % 86400 / 3600), math.floor(s % 3600 / 60)
	if d > 0 then return ("%dd %dh"):format(d, h) end
	if h > 0 then return ("%dh %dm"):format(h, m) end
	return ("%dm"):format(math.max(1, m))
end
-- the time left, coloured along red - orange - yellow - yellow-green in 4-hour steps: 4 days or more red, the last
-- 4 hours yellow-green; only "Ready" is full green
local function TimeColour(s)
	local step = math.min(24, math.max(1, math.ceil(s / 14400)))     -- 24 four-hour steps across 4 days
	local hue = 90 * (24 - step) / 23                                  -- 0 = red ... 90 = yellow-green (green is 120)
	local r = hue <= 60 and 1 or 1 - (hue - 60) / 60
	local g = hue >= 60 and 1 or hue / 60
	return ("ff%02x%02x40"):format(math.floor((0.25 + 0.75 * r) * 255 + 0.5), math.floor((0.25 + 0.75 * g) * 255 + 0.5))
end
local function LeftText(exp)
	local l = Left(exp)
	if not l then return "|cff40ff40Ready|r" end
	local s = (exp or 0) - time()
	if s > 40 * 86400 then s = s - WRAP end
	return "|c" .. TimeColour(s) .. l .. "|r"
end
local function ColName(c)
	local col = (RAID_CLASS_COLORS or {})[c.rec.classFile or ""]
	return ((col and ("|c" .. (col.colorStr or "ffffffff"))) or "|cffffffff") .. c.name .. "|r"
end

function C.Build(parent)
	page = parent
	page.title = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); page.title:SetPoint("TOPLEFT", 4, -4)
	page.title:SetText("Profession cooldowns")
	-- (the overlay and the announcements, from here too)
	local ob = CreateFrame("Button", nil, page, "UIPanelButtonTemplate"); ob:SetSize(150, 22); ob:SetPoint("TOPRIGHT", -30, -2)
	ob:SetText("Overlay on screen"); ob:SetScript("OnClick", function() C.ToggleOverlay() end)
	local ab = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate"); ab:SetSize(22, 22); ab:SetPoint("RIGHT", ob, "LEFT", -150, 0)
	ab.label = ab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); ab.label:SetPoint("LEFT", ab, "RIGHT", 2, 0); ab.label:SetText("Announce when ready")
	ab:SetScript("OnShow", function(self) self:SetChecked(not (PintsLedgerDB and PintsLedgerDB.cdAlert == false)) end)
	ab:SetScript("OnClick", function(self) if PintsLedgerDB then PintsLedgerDB.cdAlert = self:GetChecked() and true or false end end)
	page.sub = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); page.sub:SetPoint("TOPLEFT", page.title, "BOTTOMLEFT", 0, -3)
	page.sub:SetWidth(900); page.sub:SetJustifyH("LEFT")
	page.ready = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); page.ready:SetPoint("TOPLEFT", page.sub, "BOTTOMLEFT", 0, -8)
	page.ready:SetWidth(900); page.ready:SetJustifyH("LEFT")
	local sf = CreateFrame("ScrollFrame", nil, page, "UIPanelScrollFrameTemplate")
	sf:SetPoint("TOPLEFT", 0, -78); sf:SetPoint("BOTTOMRIGHT", -26, 0)
	page.grid = CreateFrame("Frame", nil, sf); page.grid:SetSize(1, 1)
	sf:SetScrollChild(page.grid)
	page.empty = page:CreateFontString(nil, "OVERLAY", "GameFontDisable"); page.empty:SetPoint("CENTER")
	page.empty:SetText("No profession cooldowns seen yet - log in on a character with Alchemy transmutes, Mooncloth or a Salt Shaker,\nor open its profession window.")
	-- (times run down while it's open)
	local acc = 0
	page:SetScript("OnUpdate", function(_, el) acc = acc + el; if acc > 20 then acc = 0; C.Refresh() end end)
end

local function Cell(i, j)
	rows[i] = rows[i] or {}
	local c = rows[i][j]
	if c then return c end
	c = CreateFrame("Frame", nil, page.grid); c:SetSize(j == 0 and NAMEW or COLW, ROWH); c:EnableMouse(j > 0)
	c.t = c:CreateFontString(nil, "OVERLAY", j == 0 and "GameFontHighlight" or "GameFontHighlightSmall")
	c.t:SetPoint(j == 0 and "LEFT" or "CENTER", j == 0 and 4 or 0, 0)
	if i % 2 == 0 then local bg = c:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(1, 1, 1, 0.04) end
	c:SetScript("OnEnter", function(self)
		if not self.tip then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		for _, l in ipairs(self.tip) do GameTooltip:AddLine(l[1], l[2] or 1, l[3] or 1, l[4] or 1) end
		GameTooltip:Show()
	end)
	c:SetScript("OnLeave", function() GameTooltip:Hide() end)
	rows[i][j] = c
	return c
end

function C.Refresh()
	if not (page and page:IsVisible()) then return end
	-- which cooldowns, and who has any
	local keys, seenKey, chars = {}, {}, {}
	for _, t in ipairs(TRACK) do seenKey[t.key] = false end
	for _, c in ipairs(L.Characters()) do
		local cd = c.rec.cooldowns
		if cd and next(cd) then
			chars[#chars + 1] = c
			for k in pairs(cd) do seenKey[k] = true end
		end
	end
	for _, t in ipairs(TRACK) do if seenKey[t.key] then keys[#keys + 1] = t.key end end
	local extra = {}
	for k, v in pairs(seenKey) do
		local listed = false
		for _, t in ipairs(TRACK) do if t.key == k then listed = true end end
		if v and not listed then extra[#extra + 1] = k end
	end
	table.sort(extra); for _, k in ipairs(extra) do keys[#keys + 1] = k end
	table.sort(chars, function(a, b) return a.name < b.name end)
	page.empty:SetShown(#chars == 0)
	page.sub:SetText("Each character notes its own when you log in on it, when a cooldown starts, and while its profession window is open. Times count down from then.")
	-- ready now
	local ready = {}
	for _, c in ipairs(chars) do
		for _, k in ipairs(keys) do
			local e = c.rec.cooldowns[k]
			if e and not Left(e.exp) then ready[#ready + 1] = ColName(c) .. " |cffd0d0d0" .. k .. "|r" end
		end
	end
	page.ready:SetText(#ready > 0 and ("|cff40ff40Ready now:|r " .. table.concat(ready, ",  ")) or (#chars > 0 and "|cff909090Nothing ready right now.|r" or ""))
	-- header
	for j, k in ipairs(keys) do
		local h = heads[j]
		if not h then
			h = page.grid:CreateFontString(nil, "OVERLAY", "GameFontNormal"); heads[j] = h
			h:SetWidth(COLW); h:SetJustifyH("CENTER")
		end
		h:ClearAllPoints(); h:SetPoint("TOPLEFT", NAMEW + (j - 1) * COLW, 0); h:SetText(k); h:Show()
	end
	for j = #keys + 1, #heads do heads[j]:Hide() end
	-- one row per character
	for i, c in ipairs(chars) do
		local y = -20 - (i - 1) * ROWH
		local nc = Cell(i, 0)
		nc:ClearAllPoints(); nc:SetPoint("TOPLEFT", 0, y)
		nc.t:SetText(ColName(c) .. "  |cff909090" .. (c.rec.level or "?") .. "|r"); nc:Show()
		for j, k in ipairs(keys) do
			local cell = Cell(i, j)
			cell:ClearAllPoints(); cell:SetPoint("TOPLEFT", NAMEW + (j - 1) * COLW, y)
			local e = c.rec.cooldowns[k]
			if e then
				local l = Left(e.exp)
				cell.t:SetText(LeftText(e.exp))
				cell.tip = { { c.name .. " - " .. k, 1, 0.82, 0 } }
				if e.prof then cell.tip[#cell.tip + 1] = { e.prof, 0.7, 0.7, 0.7 } end
				local ex = (e.exp or 0) - time() > 40 * 86400 and math.floor(e.exp - WRAP) or e.exp
				if l then cell.tip[#cell.tip + 1] = { "Ready " .. date("%a %b %d, %I:%M %p", ex) } end
				if e.t then cell.tip[#cell.tip + 1] = { "Checked " .. date("%a %b %d, %I:%M %p", e.t), 0.6, 0.6, 0.6 } end
			else cell.t:SetText(""); cell.tip = nil end
			cell:Show()
		end
		for j = #keys + 1, #(rows[i] or {}) do if rows[i][j] then rows[i][j]:Hide() end end
	end
	for i = #chars + 1, #rows do for _, cell in pairs(rows[i] or {}) do cell:Hide() end end
	page.grid:SetSize(math.max(1, NAMEW + #keys * COLW), math.max(1, 24 + #chars * ROWH))
end

---------------------------------------------------------------- announcements: a cooldown comes off
-- Any of your characters' cooldowns running out (Rain Mon's Mooncloth, say) - big gold text across the screen, a chime
-- and a line in chat. One that ran out while you were offline is announced when you log in. /alts cdalert turns it off
-- or on.
local function Exp(e)
	local x = e and e.exp or 0
	if x - time() > 40 * 86400 then x = math.floor(x - WRAP) end
	return x
end
local splash
local function Splash(text)
	if not splash then
		splash = CreateFrame("Frame", nil, UIParent); splash:SetSize(800, 40); splash:SetPoint("TOP", 0, -230)
		splash:SetFrameStrata("HIGH"); splash:EnableMouse(false); splash:Hide()
		splash.t = splash:CreateFontString(nil, "OVERLAY"); splash.t:SetAllPoints()
		splash.t:SetFont(STANDARD_TEXT_FONT, 24, "THICKOUTLINE"); splash.t:SetTextColor(1, 0.82, 0.1)
		splash:SetScript("OnUpdate", function(self, el)
			self.age = (self.age or 0) + el
			local a = self.age
			if a < 0.3 then self:SetAlpha(a / 0.3) elseif a < 4 then self:SetAlpha(1)
			elseif a < 5.5 then self:SetAlpha(1 - (a - 4) / 1.5) else self:Hide() end
		end)
	end
	splash.t:SetText(text); splash.age = 0; splash:SetAlpha(0); splash:Show()
	pcall(PlaySound, (SOUNDKIT and SOUNDKIT.UI_PROFESSIONS_WINDOW_OPEN) or 12867, "Master")
end
local function CheckReady()
	local db = PintsLedgerDB
	if not db or db.cdAlert == false then return end
	local now, done = time(), {}
	for _, c in ipairs(L.Characters()) do
		for k, e in pairs(c.rec.cooldowns or {}) do
			local x = Exp(e)
			if x > 0 and x <= now and e.said ~= e.exp then
				e.said = e.exp
				done[#done + 1] = ColName(c) .. "'s |cffffffff" .. k .. "|r"
			end
		end
	end
	if #done == 0 then return end
	local text = table.concat(done, ", ") .. (#done == 1 and " is ready!" or " are ready!")
	Splash(text)
	print("|cffd4a017Pint's Alts:|r cooldown ready - " .. text)
	if C.Overlay then C.Overlay() end
end
C.CheckReady = CheckReady

---------------------------------------------------------------- the overlay: your cooldowns, at a glance
-- A small movable panel listing every character's profession cooldowns - the title bar folds it up to one line
-- ("Pint's CDs: 2 ready") or opens it out. /alts cds shows or hides it; drag the title to move it.
local ov
local function OvDB()
	local db = PintsLedgerDB; if not db then return {} end
	db.cdOverlay = db.cdOverlay or { shown = false, open = true }
	return db.cdOverlay
end
local function OvRows()
	local out, ready = {}, 0
	for _, c in ipairs(L.Characters()) do
		for k, e in pairs(c.rec.cooldowns or {}) do
			local x = Exp(e)
			local left = x - time()
			out[#out + 1] = { c = c, k = k, left = left > 0 and left or 0 }
			if left <= 0 then ready = ready + 1 end
		end
	end
	table.sort(out, function(a, b)
		if (a.left == 0) ~= (b.left == 0) then return a.left == 0 end
		if a.left ~= b.left then return a.left < b.left end
		return a.c.name .. a.k < b.c.name .. b.k
	end)
	return out, ready
end
local function BuildOverlay()
	ov = CreateFrame("Frame", "PintsAltsCDOverlay", UIParent, "BackdropTemplate")
	ov:SetSize(230, 22); ov:SetFrameStrata("MEDIUM"); ov:SetClampedToScreen(true)
	ov:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
	ov:SetBackdropColor(0.05, 0.05, 0.07, 0.8); ov:SetBackdropBorderColor(0.83, 0.63, 0.09, 0.8)
	local s = OvDB()
	if s.pos then ov:SetPoint(s.pos[1], UIParent, s.pos[1], s.pos[2], s.pos[3]) else ov:SetPoint("TOPRIGHT", -260, -230) end
	ov:SetMovable(true); ov:EnableMouse(true); ov:RegisterForDrag("LeftButton")
	ov:SetScript("OnDragStart", ov.StartMoving)
	ov:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); local p, _, _, x, y = self:GetPoint(); OvDB().pos = { p, x, y } end)
	ov.head = CreateFrame("Button", nil, ov); ov.head:SetPoint("TOPLEFT"); ov.head:SetPoint("TOPRIGHT"); ov.head:SetHeight(22)
	ov.head:RegisterForDrag("LeftButton")
	ov.head:SetScript("OnDragStart", function() ov:StartMoving() end)
	ov.head:SetScript("OnDragStop", function() ov:GetScript("OnDragStop")(ov) end)
	ov.head:SetScript("OnClick", function() local st = OvDB(); st.open = not st.open; C.Overlay() end)
	ov.head:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine("Pint's CDs")
		GameTooltip:AddLine("Click: open or fold up   Drag: move", 1, 1, 1); GameTooltip:AddLine("/alts cds hides it", 0.6, 0.6, 0.6); GameTooltip:Show()
	end)
	ov.head:SetScript("OnLeave", function() GameTooltip:Hide() end)
	ov.sign = ov.head:CreateFontString(nil, "OVERLAY", "GameFontNormal"); ov.sign:SetPoint("LEFT", 6, 0)
	ov.title = ov.head:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); ov.title:SetPoint("LEFT", 20, 0)
	ov.close = CreateFrame("Button", nil, ov, "UIPanelCloseButton"); ov.close:SetSize(20, 20); ov.close:SetPoint("TOPRIGHT", 1, 1)
	ov.close:SetScript("OnClick", function() OvDB().shown = false; ov:Hide() end)
	ov.lines = {}
	local acc = 0
	ov:SetScript("OnUpdate", function(_, el) acc = acc + el; if acc > 15 then acc = 0; C.Overlay() end end)
end
function C.Overlay()
	local s = OvDB()
	if not s.shown then if ov then ov:Hide() end; return end
	if not ov then BuildOverlay() end
	local list, ready = OvRows()
	ov.sign:SetText(s.open and "-" or "+")
	ov.title:SetText("Pint's CDs" .. (ready > 0 and ("  |cff40ff40" .. ready .. " ready|r") or (#list == 0 and "  |cff909090none seen|r" or "")))
	local n = s.open and #list or 0
	-- three columns - character, cooldown, time left - each as wide as its longest entry, nothing wrapping
	local wN, wK, wT = 0, 0, 0
	for i = 1, n do
		local r = list[i]
		local ln = ov.lines[i]
		if not ln then
			ln = CreateFrame("Frame", nil, ov); ln:SetHeight(16); ov.lines[i] = ln
			ln.n = ln:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); ln.n:SetPoint("LEFT", 0, 0); ln.n:SetJustifyH("LEFT")
			ln.k = ln:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); ln.k:SetJustifyH("LEFT")
			ln.r = ln:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); ln.r:SetPoint("RIGHT", 0, 0); ln.r:SetJustifyH("RIGHT")
			for _, fs in ipairs({ ln.n, ln.k, ln.r }) do fs:SetWordWrap(false) end
		end
		for _, fs in ipairs({ ln.n, ln.k, ln.r }) do fs:SetWidth(0) end
		ln.n:SetText(ColName(r.c)); ln.k:SetText("|cffd0d0d0" .. r.k .. "|r"); ln.r:SetText(LeftText(time() + r.left))
		wN = math.max(wN, ln.n:GetStringWidth()); wK = math.max(wK, ln.k:GetStringWidth()); wT = math.max(wT, ln.r:GetStringWidth())
	end
	wN, wK, wT = math.ceil(wN) + 2, math.ceil(wK) + 2, math.ceil(wT) + 2
	local GAP, PAD, ROW = 16, 10, 18
	local inner = wN + GAP + wK + GAP + wT
	local width = math.max(230, inner + PAD * 2) + 15
	ov:SetWidth(width)
	for i = 1, n do
		local ln = ov.lines[i]
		ln:SetWidth(width - PAD * 2); ln:SetHeight(ROW)
		ln:ClearAllPoints(); ln:SetPoint("TOPLEFT", PAD, -24 - (i - 1) * ROW)
		ln.n:SetWidth(wN)
		ln.k:ClearAllPoints(); ln.k:SetPoint("LEFT", ln.n, "RIGHT", GAP, 0); ln.k:SetWidth(wK)
		ln.r:SetWidth(wT)
		ln:Show()
	end
	for i = n + 1, #ov.lines do ov.lines[i]:Hide() end
	ov:SetHeight(22 + n * 18 + (n > 0 and 8 or 0))
	ov:Show()
end
function C.ToggleOverlay()
	local s = OvDB(); s.shown = not s.shown
	C.Overlay()
	print("|cffd4a017Pint's Alts:|r cooldown overlay " .. (s.shown and "shown (click its title to fold it up)." or "hidden."))
end
function C.ToggleAlert()
	local db = PintsLedgerDB; if not db then return end
	db.cdAlert = (db.cdAlert == false)
	print("|cffd4a017Pint's Alts:|r cooldown-ready announcements " .. (db.cdAlert and "on." or "off."))
end
-- checked every 30 seconds, and a little after logging in
local af = CreateFrame("Frame")
af:RegisterEvent("PLAYER_LOGIN")
af:SetScript("OnEvent", function()
	C_Timer.After(8, function() pcall(CheckReady); pcall(C.Overlay) end)
	C_Timer.NewTicker(30, function() pcall(CheckReady) end)
end)
