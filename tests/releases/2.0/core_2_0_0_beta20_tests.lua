-- ======== 2.0.0-beta20 (Shweep, 1 Dec) ========
-- His word on beta19: "merge off in classic looks a little rough, looks better in modern"; of the redrawn icon, "yes
-- build". The game draws these small icons point by point, with no smoothing: Merge Stacks' off icon (two boxes side by
-- side) sampled at 20 pixels, its size in Classic at his scale, matched his screenshot exactly. Its boxes were 29 wide
-- and 2 apart (of 64), so at 20 the gap closed and the two inner sides became one thick bar. They are 25 wide and 7
-- apart now, with the same line, which keeps the gap and even sides at 20 and at 23 (Modern at his scale), and at the
-- other sizes a window's scale can give.
--
-- This set reads the picture itself (a 64 by 64 RLE TGA, as BagSmith's others) and draws it the way the game does.
local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
-- Decode a 32-bit RLE TGA (type 10) into its alpha, rows top to bottom.
local function alphaOf(path)
	local d = slurp(path)
	local idLen, kind = d:byte(1), d:byte(3)
	local w, h = d:byte(13) + 256 * d:byte(14), d:byte(15) + 256 * d:byte(16)
	local bpp, desc = d:byte(17), d:byte(18)
	assert(kind == 10 and bpp == 32, "an RLE 32-bit TGA")
	local px, i = {}, 19 + idLen
	while #px < w * h do
		local head = d:byte(i); i = i + 1
		if head >= 128 then
			local a = d:byte(i + 3); i = i + 4
			for _ = 1, head - 127 do px[#px + 1] = a end
		else
			for _ = 1, head + 1 do px[#px + 1] = d:byte(i + 3); i = i + 4 end
		end
	end
	local topDown = math.floor(desc / 32) % 2 == 1
	local rows = {}
	for y = 0, h - 1 do
		local src = topDown and y or (h - 1 - y)
		local r = {}
		for x = 0, w - 1 do r[x] = px[src * w + x + 1] end
		rows[y] = r
	end
	return rows, w, h
end
-- The game's drawing at `size` pixels: each screen pixel shows the texel under its centre (offset by a fraction).
local function draw(a, size, fx, fy)
	local g = {}
	for y = 0, size - 1 do
		g[y] = {}
		for x = 0, size - 1 do
			local u, v = math.floor((x + 0.5 - fx) * 64 / size), math.floor((y + 0.5 - fy) * 64 / size)
			g[y][x] = (u >= 0 and u < 64 and v >= 0 and v < 64 and a[v][u] > 127) and 1 or 0
		end
	end
	return g
end
local function runs(line, n)
	local out, s = {}, nil
	for i = 0, n do
		local v = i < n and line[i] or 0
		if v == 1 and not s then s = i end
		if v == 0 and s then out[#out + 1] = i - s; s = nil end
	end
	return out
end
local function row(g, y, size) local t = {}; for x = 0, size - 1 do t[x] = g[y][x] end; return t end
local function col(g, x, size) local t = {}; for y = 0, size - 1 do t[y] = g[y][x] end; return t end
local function spread(t) local lo, hi = math.huge, -math.huge; for _, v in ipairs(t) do lo = math.min(lo, v); hi = math.max(hi, v) end; return hi - lo end

local a, w, h = alphaOf("BagSmith/Media/ui-merge-off.tga")
check(w == 64 and h == 64, "ui-merge-off.tga is 64 by 64")
-- the drawing: two boxes, the same size, side by side, a clear gap between them
local mid = {}
for x = 0, 63 do mid[x] = a[32][x] > 127 and 1 or 0 end
local r = runs(mid, 64)
local cols = {}
do local s; for x = 0, 64 do local v = x < 64 and mid[x] or 0; if v == 1 and not s then s = x end; if v == 0 and s then cols[#cols + 1] = { s, x - 1 }; s = nil end end end
check(#r == 4, "across its middle: four sides, two boxes (" .. #r .. ")")
local gap = #cols == 4 and (cols[3][1] - cols[2][2] - 1) or 0
check(gap >= 6, "a clear gap between the boxes, 7 of 64 (" .. gap .. "; it was 2)")
check(#cols == 4 and (cols[2][2] - cols[1][1]) == (cols[4][2] - cols[3][1]), "the two boxes the same width")
check(#r == 4 and spread(r) == 0, "all four sides the same width at full size (" .. table.concat(r, ",") .. ")")
-- as the game draws it: at 20 (Classic at his scale) and 23 (Modern), and at sizes other scales give, at four offsets
for _, size in ipairs({ 20, 23, 16, 18, 22, 24, 26 }) do
	local ok, even, why = true, true, ""
	for _, fx in ipairs({ 0, 0.25, 0.5, 0.75 }) do
		for _, fy in ipairs({ 0, 0.5 }) do
			local g = draw(a, size, fx, fy)
			local cy = math.floor(size / 2)
			local h4 = runs(row(g, cy, size), size)
			local v1 = runs(col(g, math.floor(size * 0.27), size), size)
			local v2 = runs(col(g, math.floor(size * 0.73), size), size)
			if #h4 ~= 4 or #v1 ~= 2 or #v2 ~= 2 then ok = false; why = why .. (" %g,%g: %d/%d/%d"):format(fx, fy, #h4, #v1, #v2) end
			if #h4 == 4 and spread(h4) > ((size == 20 or size == 23) and 0 or 1) then even = false; why = why .. (" %g,%g: sides %s"):format(fx, fy, table.concat(h4, ",")) end
		end
	end
	check(ok, size .. " pixels: two boxes with their gap and their holes, at every offset" .. why)
	if size == 20 or size == 23 then
		check(even, size .. " pixels: the four sides the same width" .. why)
	else
		check(even, size .. " pixels: the sides within a pixel of each other" .. why)
	end
end
-- the beta19 drawing, as a check that this set tells them apart: at 20 its gap closes
do
	local old = {}
	for y = 0, 63 do old[y] = {}; for x = 0, 63 do old[y][x] = 0 end end
	local function boxAt(x0, y0, n, s) for y = y0, y0 + n - 1 do for x = x0, x0 + n - 1 do if x < x0 + s or x >= x0 + n - s or y < y0 + s or y >= y0 + n - s then old[y][x] = 255 end end end end
	boxAt(2, 18, 29, 5); boxAt(33, 18, 29, 5)
	local g = draw(old, 20, 0, 0)
	check(#runs(row(g, 10, 20), 20) ~= 4, "(the old drawing, 29 wide and 2 apart, loses its gap at 20, as in his screenshot)")
end
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("## Version: ([^\r\n]+)")
local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
check((beta and beta >= 20) or final, "the TOC is at 2.0.0-beta20 or later (the exact version is pinned in tests/run.lua)")
