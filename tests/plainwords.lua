-- (2.8.0-beta1) BagSmith's source with its words as they were written before they could be translated: "x" for L["x"]
-- and Mark"x", and ("x"):format( for L["x"]:format(. For the sets that check a line of the source word for word.
--   local plain = dofile("tests/plainwords.lua"); local src = plain(readAll("BagSmith/Core/Junk.lua"))
return function(src)
	local out, at = {}, 1
	while true do
		local a, b, before = src:find("([%.%w_]?)L%[\"", at)
		if not a then break end
		local i = b + 1
		while true do   -- the closing quote
			local c = src:sub(i, i)
			if c == "\\" then i = i + 2 elseif c == '"' or c == "" then break else i = i + 1 end
		end
		local whole = src:sub(b, i)
		if before:find("[%w_]") or src:sub(i + 1, i + 1) ~= "]" then
			out[#out + 1] = src:sub(at, i); at = i + 1
		else
			local start = a + #before
			if before == "." then start = src:sub(1, a - 1):find("ns$") or start end   -- (ns.L["x"])
			out[#out + 1] = src:sub(at, start - 1)
			whole = whole:gsub("@%l+\"$", '"')
			out[#out + 1] = src:sub(i + 2, i + 9) == ":format(" and "(" .. whole .. ")" or whole
			at = i + 2
		end
	end
	out[#out + 1] = src:sub(at)
	return (table.concat(out):gsub("ns%.Mark(\")", "%1"):gsub("([^%w_%.])Mark(\")", "%1%2"))
end
