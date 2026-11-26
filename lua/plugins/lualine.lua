return {
  "nvim-lualine/lualine.nvim",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  config = function()
    local function get_colors()
      local colors = {
        base         = '#1e1e2e',
        overlay0     = '#6c7086',
        text         = '#cdd6f4',
        mauve        = '#cba6f7', -- Mocha Purple
        lavender     = '#b4befe', -- Mocha Lavender
        peach        = '#fab387',
        green        = '#a6e3a1',
        red          = '#f38ba8',
        on_primary   = '#1e1e2e',
        on_secondary = '#1e1e2e',
        on_tertiary  = '#1e1e2e',
        on_error     = '#1e1e2e',
      }
      local ok, jc = pcall(dofile, vim.fn.stdpath("config") .. "/lua/jalpari_colors.lua")
      if ok and jc then
        colors = {
          base         = jc.bg,
          overlay0     = jc.bg_mid,
          text         = jc.fg,
          mauve        = jc.primary,
          lavender     = jc.secondary,
          peach        = jc.tertiary,
          green        = jc.secondary_fixed or jc.secondary,
          red          = jc.error,
          on_primary   = jc.on_primary,
          on_secondary = jc.on_secondary,
          on_tertiary  = jc.on_tertiary,
          on_error     = jc.on_error,
        }
      end
      return colors
    end

    local empty = require('lualine.component'):extend()
    function empty:draw(default_highlight)
      self.status = ''
      self.applied_separator = ''
      self:apply_highlights(default_highlight)
      self:apply_section_separators()
      return self.status
    end

    local function search_result()
      if vim.v.hlsearch == 0 then
        return ''
      end
      local last_search = vim.fn.getreg('/')
      if not last_search or last_search == '' then
        return ''
      end
      local searchcount = vim.fn.searchcount { maxcount = 9999 }
      return last_search .. '(' .. searchcount.current .. '/' .. searchcount.total .. ')'
    end

    local function modified()
      if vim.bo.modified then
        return '+'
      elseif vim.bo.modifiable == false or vim.bo.readonly == true then
        return '-'
      end
      return ''
    end

    local function setup_lualine()
      local colors = get_colors()

      local theme = {
        normal = {
          a = { fg = colors.on_primary, bg = colors.mauve },
          b = { fg = colors.text, bg = colors.overlay0 },
          c = { fg = colors.text, bg = colors.base },
          z = { fg = colors.on_primary, bg = colors.mauve },
        },
        insert  = { a = { fg = colors.on_secondary, bg = colors.lavender } },
        visual  = { a = { fg = colors.on_tertiary, bg = colors.peach } },
        replace = { a = { fg = colors.on_error, bg = colors.red } },
      }

      local function process_sections(sections)
        for name, section in pairs(sections) do
          local left = name:sub(9, 10) < 'x'
          for pos = 1, name ~= 'lualine_z' and #section or #section - 1 do
            table.insert(section, pos * 2, { empty, color = { fg = colors.base, bg = colors.base } })
          end
          for id, comp in ipairs(section) do
            if type(comp) ~= 'table' then
              comp = { comp }
              section[id] = comp
            end
            comp.separator = left and { right = '' } or { left = '' }
          end
        end
        return sections
      end

      require('lualine').setup {
        options = {
          theme = theme,
          component_separators = '',
          section_separators = { left = '', right = '' },
        },
        sections = process_sections {
          lualine_a = { 'mode' },
          lualine_b = {
            'branch',
            'diff',
            {
              'diagnostics',
              source = { 'nvim' },
              sections = { 'error' },
              diagnostics_color = { error = { bg = colors.red, fg = colors.on_error } },
            },
            {
              'diagnostics',
              source = { 'nvim' },
              sections = { 'warn' },
              diagnostics_color = { warn = { bg = colors.peach, fg = colors.on_tertiary } },
            },
            { 'filename', file_status = false, path = 1 },
            { modified, color = { bg = colors.red, fg = colors.on_error } },
            {
              '%w',
              cond = function() return vim.wo.previewwindow end,
            },
            {
              '%r',
              cond = function() return vim.bo.readonly end,
            },
            {
              '%q',
              cond = function() return vim.bo.buftype == 'quickfix' end,
            },
          },
          lualine_c = {},
          lualine_x = {
            {
              '%S',
              color = { fg = colors.peach, bg = colors.base },
            },
          },
          lualine_y = { search_result, 'filetype' },
          lualine_z = { '%l:%c', '%p%%/%L' },
        },
        inactive_sections = {
          lualine_c = { '%f %y %m' },
          lualine_x = {},
        },
      }
    end

    setup_lualine()

    vim.api.nvim_create_autocmd("ColorScheme", {
      group = vim.api.nvim_create_augroup("lualine_matugen_reload", { clear = true }),
      callback = function()
        setup_lualine()
      end,
    })
  end
}
