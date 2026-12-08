
local MAX_CODE_CHUNK_LENGTH = 12

local function make_code_breakable(code)
  if not FORMAT:match("latex") or #code.text <= MAX_CODE_CHUNK_LENGTH then
    return nil
  end

  local result = pandoc.Inlines({})
  local chunk = ""

  for character in code.text:gmatch(".") do
    chunk = chunk .. character

    local is_separator = character:match("[_./-]") ~= nil
    if is_separator or #chunk >= MAX_CODE_CHUNK_LENGTH then
      result:insert(pandoc.Code(chunk, code.attr))
      result:insert(pandoc.RawInline("latex", "\\allowbreak{}"))
      chunk = ""
    end
  end

  if #chunk > 0 then
    result:insert(pandoc.Code(chunk, code.attr))
  else
    result:remove(#result)
  end

  return result
end

-- Every column gets at least this share of the width, so empty columns
-- (such as answer columns in a form) keep room to be filled in.
local MIN_COL_WIDTH = 0.15

-- Longest cell text, in characters, in each column.
local function column_text_lengths(tbl, ncols)
  local lengths = {}
  for i = 1, ncols do
    lengths[i] = 0
  end

  local function measure(rows)
    for _, row in ipairs(rows) do
      for i, cell in ipairs(row.cells) do
        if i <= ncols then
          local text = pandoc.utils.stringify(cell.contents)
          lengths[i] = math.max(lengths[i], utf8.len(text) or #text)
        end
      end
    end
  end

  measure(tbl.head.rows)
  for _, body in ipairs(tbl.bodies) do
    measure(body.head)
    measure(body.body)
  end

  return lengths
end

-- Split the width: a minimum per column, the rest by longest cell text.
local function set_widths_by_content(tbl, ncols)
  local lengths = column_text_lengths(tbl, ncols)
  local total = 0
  for i = 1, ncols do
    total = total + lengths[i]
  end

  local spare = 1.0 - MIN_COL_WIDTH * ncols
  for i = 1, ncols do
    local share = total > 0 and lengths[i] / total or 1 / ncols
    tbl.colspecs[i] = {tbl.colspecs[i][1], MIN_COL_WIDTH + spare * share}
  end
end

function Table(tbl)
  local ncols = #tbl.colspecs

  tbl = tbl:walk({Code = make_code_breakable})

  if ncols == 3 then
    set_widths_by_content(tbl, ncols)
    return tbl
  end

  if ncols > 3 then
    local first_col_width = 0.16
    local remaining_width = 1.0 - first_col_width
    local other_width = remaining_width / (ncols - 1)

    tbl.colspecs[1] = {tbl.colspecs[1][1], first_col_width}

    for i = 2, ncols do
      tbl.colspecs[i] = {tbl.colspecs[i][1], other_width}
    end
  end

  return tbl
end
