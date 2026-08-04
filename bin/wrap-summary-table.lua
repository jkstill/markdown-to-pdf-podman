
function Table(tbl)
  local ncols = #tbl.colspecs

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

