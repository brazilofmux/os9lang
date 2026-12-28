-- What pandoc does not do by itself for the PDF: what a program writes gets a
-- bar at its side, what is typed a grey ground, and the explanation of a word
-- goes under the word.
if not FORMAT:match('latex') then return {} end
local function raw(s) return pandoc.RawBlock('latex', s) end
function CodeBlock(b)
  local env = b.classes:includes('output') and 'written' or 'typed'
  return { raw('\\begin{' .. env .. '}'), pandoc.CodeBlock(b.text), raw('\\end{' .. env .. '}') }
end
function DefinitionList(l)
  for _, item in ipairs(l.content) do
    for _, def in ipairs(item[2]) do
      for i, b in ipairs(def) do if b.t == 'Plain' then def[i] = pandoc.Para(b.content) end end
    end
    local first = item[2][1] and item[2][1][1]
    if first and first.t == 'Para' then first.content:insert(1, pandoc.RawInline('latex', '\\hfill\\\\*')) end
  end
  return l
end
