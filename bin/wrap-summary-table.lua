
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

function Table(tbl)
  local ncols = #tbl.colspecs

  tbl = tbl:walk({Code = make_code_breakable})

  if ncols == 3 then
    tbl.colspecs = {
      {tbl.colspecs[1][1], 0.20},
      {tbl.colspecs[2][1], 0.15},
      {tbl.colspecs[3][1], 0.65}
    }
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
