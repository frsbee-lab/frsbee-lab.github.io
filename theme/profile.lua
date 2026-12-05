-- Adds a photo + role + study areas block to the top of each person page
-- (any page whose front matter has a `role:` field, i.e. people/*.qmd).
local function esc(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;"))
end
function Pandoc(doc)
  local m = doc.meta
  if not m.role then return doc end
  local str = pandoc.utils.stringify
  local html = '<div class="frs-profile">'
  if m.image then
    html = html .. '<img class="frs-profile-photo" src="' .. esc(str(m.image)) .. '" alt="Photo of ' .. esc(str(m.title or "")) .. '">'
  end
  html = html .. '<div class="frs-profile-meta"><div class="role">' .. esc(str(m.role)) .. '</div>'
  if m["study-areas"] then
    html = html .. '<div><b>Study areas:</b> ' .. esc(str(m["study-areas"])) .. '</div>'
  end
  html = html .. '</div></div>'
  table.insert(doc.blocks, 1, pandoc.RawBlock("html", html))
  return doc
end
