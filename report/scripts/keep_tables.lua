-- report/scripts/keep_tables.lua -------------------------------------------------
-- Gives the cells of short tables the "Table Text" paragraph style. In
-- scripts/reference.docx that style keeps each paragraph with the next, so Word
-- moves a short table to the next page whole instead of splitting it. Tables
-- otherwise share pandoc's "Compact" style with tight bullet lists, which must stay
-- free to break. Tables longer than MAX_ROWS may still break: moving one whole
-- leaves most of a page empty.

local MAX_ROWS = 10

-- The Word writer gives bare Plain blocks the "Compact" style whatever wraps them,
-- so cell text is turned into paragraphs, which take the Div's custom style.
local function restyle(cell)
  local blocks = cell.contents:walk({ Plain = function(p) return pandoc.Para(p.content) end })
  cell.contents = { pandoc.Div(blocks, { ["custom-style"] = "Table Text" }) }
  return cell
end

local function restyle_rows(rows)
  for _, row in ipairs(rows) do
    for i, cell in ipairs(row.cells) do row.cells[i] = restyle(cell) end
  end
end

function Table(tbl)
  local n = 0
  for _, body in ipairs(tbl.bodies) do n = n + #body.body end
  if n > MAX_ROWS then return nil end
  restyle_rows(tbl.head.rows)
  for _, body in ipairs(tbl.bodies) do restyle_rows(body.body) end
  return tbl
end
