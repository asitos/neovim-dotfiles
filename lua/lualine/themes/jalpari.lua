local colors = {
  bg = "#18111a",
  bg_mid = "#29212b",
  fg = "#f8e9f7",
  primary = "#ecb1ff",
  on_primary = "#400058",
  secondary = "#e2bbdb",
  on_secondary = "#351b34",
  tertiary = "#f4b4d7",
  on_tertiary = "#3f1431",
  error = "#ffb4ab",
  on_error = "#520003",
  outline = "#a397a4",
}

return {
  normal = {
    a = { fg = colors.on_primary, bg = colors.primary, gui = "bold" },
    b = { fg = colors.fg, bg = colors.bg_mid },
    c = { fg = colors.fg, bg = colors.bg },
    z = { fg = colors.on_primary, bg = colors.primary },
  },
  insert = {
    a = { fg = colors.on_secondary, bg = colors.secondary, gui = "bold" },
    b = { fg = colors.fg, bg = colors.bg_mid },
    c = { fg = colors.fg, bg = colors.bg },
    z = { fg = colors.on_secondary, bg = colors.secondary },
  },
  visual = {
    a = { fg = colors.on_tertiary, bg = colors.tertiary, gui = "bold" },
    b = { fg = colors.fg, bg = colors.bg_mid },
    c = { fg = colors.fg, bg = colors.bg },
    z = { fg = colors.on_tertiary, bg = colors.tertiary },
  },
  replace = {
    a = { fg = colors.on_error, bg = colors.error, gui = "bold" },
    b = { fg = colors.fg, bg = colors.bg_mid },
    c = { fg = colors.fg, bg = colors.bg },
    z = { fg = colors.on_error, bg = colors.error },
  },
  command = {
    a = { fg = colors.on_tertiary, bg = colors.tertiary, gui = "bold" },
    b = { fg = colors.fg, bg = colors.bg_mid },
    c = { fg = colors.fg, bg = colors.bg },
    z = { fg = colors.on_tertiary, bg = colors.tertiary },
  },
  inactive = {
    a = { fg = colors.outline, bg = colors.bg, gui = "bold" },
    b = { fg = colors.outline, bg = colors.bg_mid },
    c = { fg = colors.outline, bg = colors.bg },
    z = { fg = colors.outline, bg = colors.bg },
  },
}
