return {
	"yuukiflow/Arduino-Nvim",
	ft = "arduino",
	cmd = {
		"InoCheck",
		"InoUpload",
		"InoSelectBoard",
		"InoSelectPort",
		"InoStatus",
		"InoMonitor",
		"InoGUI",
		"InoList",
		"InoLib",
		"InoLibInstall",
		"InoSetBaud",
		"InoUno",
		"InoNano",
		"InoNanoOld",
	},
	dependencies = {
		"nvim-telescope/telescope.nvim",
		"neovim/nvim-lspconfig",
	},
	opts = {
		board = "arduino:avr:uno",
		port = "/dev/ttyUSB0",
		baudrate = 115200,
		use_default_keymaps = false,
		keymaps = {
			{ mode = "n", key = "<leader>ab", func = ":InoCheck<CR>", opts = { silent = true, desc = "Arduino: Compile code" } },
			{ mode = "n", key = "<leader>au", func = ":InoUpload<CR>", opts = { silent = true, desc = "Arduino: Upload code" } },
			{ mode = "n", key = "<leader>aB", func = ":InoSelectBoard<CR>", opts = { silent = true, desc = "Arduino: Select board (Telescope)" } },
			{ mode = "n", key = "<leader>ap", func = ":InoSelectPort<CR>", opts = { silent = true, desc = "Arduino: Select port" } },
			{ mode = "n", key = "<leader>am", func = ":InoMonitor<CR>", opts = { silent = true, desc = "Arduino: Serial monitor" } },
			{ mode = "n", key = "<leader>as", func = ":InoStatus<CR>", opts = { silent = true, desc = "Arduino: Board status" } },
			{ mode = "n", key = "<leader>ag", func = ":InoGUI<CR>", opts = { silent = true, desc = "Arduino: Board & port GUI" } },
			{ mode = "n", key = "<leader>al", func = ":InoLib<CR>", opts = { silent = true, desc = "Arduino: Library manager" } },
			{ mode = "n", key = "<leader>aL", func = ":InoLibInstall<CR>", opts = { silent = true, desc = "Arduino: Install library" } },
		},
	},
	config = function(_, opts)
		local defaults = {
			board = opts.board or "arduino:avr:uno",
			port = opts.port or "/dev/ttyUSB0",
			baudrate = tostring(opts.baudrate or 115200),
		}

		-- Fix upstream bug: InoSelectBoard passes cmd opts table as callback
		local p_telescope = require("Arduino-Nvim.pickers.telescope")
		local orig_select_board = p_telescope.select_board
		p_telescope.select_board = function(cb)
			if type(cb) ~= "function" then
				cb = nil
			end
			return orig_select_board(cb)
		end

		local function sketch_dir_for(bufnr)
			local fname = vim.api.nvim_buf_get_name(bufnr or 0)
			if fname == "" or vim.bo[bufnr or 0].buftype ~= "" then
				return nil
			end
			return vim.fs.dirname(fname)
		end

		local function is_valid_sketch_dir(dir)
			if not dir or dir == "" then
				return false
			end
			local name = vim.fs.basename(dir)
			return vim.fn.filereadable(dir .. "/" .. name .. ".ino") == 1
		end

		local init_dir = sketch_dir_for(0)
		opts.config_file = (init_dir or vim.fn.getcwd()) .. "/.arduino_config.lua"

		require("Arduino-Nvim").setup(opts)

		-- Safeguard root_dir to prevent nil rootUri crash
		if vim.lsp.config["arduino-language-server"] then
			local util = require("lspconfig.util")
			vim.lsp.config["arduino-language-server"].root_dir = function(bufnr, on_dir)
				local fname = vim.api.nvim_buf_get_name(bufnr)
				local root = util.root_pattern("sketch.yaml", ".arduino_config.lua", "*.ino")(fname)
				if not root or root == "" then
					root = (fname ~= "" and vim.fs.dirname(fname)) or vim.fn.getcwd()
				end
				on_dir(root)
			end
		end

		local function sync_lsp_fqbn(fqbn, force_restart)
			local cfg = vim.lsp.config["arduino-language-server"]
			local changed = false
			if cfg and cfg.cmd then
				local cmd = vim.deepcopy(cfg.cmd)
				for i = 1, #cmd - 1 do
					if cmd[i] == "-fqbn" then
						if cmd[i + 1] ~= fqbn then
							cmd[i + 1] = fqbn
							changed = true
						end
						break
					end
				end
				if changed then
					vim.lsp.config("arduino-language-server", { cmd = cmd })
				end
			end

			if not changed and not force_restart then
				return
			end
			local clients = vim.lsp.get_clients({ name = "arduino-language-server" })
			if #clients > 0 then
				for _, client in ipairs(clients) do
					client:stop(true)
				end
				vim.defer_fn(function()
					vim.lsp.enable("arduino-language-server")
				end, 150)
			end
		end

		local function read_sketch_yaml(dir)
			local yaml_path = dir .. "/sketch.yaml"
			if vim.fn.filereadable(yaml_path) == 0 then
				return nil
			end
			local data = {}
			for line in io.lines(yaml_path) do
				local k, v = line:match("^%s*([%w_]+):%s*(%S+)")
				if k == "default_fqbn" or k == "fqbn" then
					data.board = v
				elseif k == "default_port" or k == "port" then
					data.port = v
				end
			end
			return data
		end

		local function write_sketch_yaml(dir, fqbn, port)
			if not is_valid_sketch_dir(dir) then
				return
			end
			local yaml_path = dir .. "/sketch.yaml"
			local lines = {}
			local wrote_fqbn, wrote_port = false, false

			if vim.fn.filereadable(yaml_path) == 1 then
				for line in io.lines(yaml_path) do
					if line:match("^default_fqbn:") or line:match("^fqbn:") then
						table.insert(lines, "default_fqbn: " .. fqbn)
						wrote_fqbn = true
					elseif line:match("^default_port:") or line:match("^port:") then
						table.insert(lines, "default_port: " .. port)
						wrote_port = true
					else
						table.insert(lines, line)
					end
				end
			end

			if not wrote_fqbn then
				table.insert(lines, "default_fqbn: " .. fqbn)
			end
			if not wrote_port then
				table.insert(lines, "default_port: " .. port)
			end

			local f = io.open(yaml_path, "w")
			if f then
				f:write(table.concat(lines, "\n") .. "\n")
				f:close()
			end
		end

		local function load_sketch_config(dir)
			if not dir or dir == "" then
				return
			end
			local cfg_path = dir .. "/.arduino_config.lua"
			_ArduinoConfigValues.config_file = cfg_path

			local board = defaults.board
			local port = defaults.port
			local baudrate = defaults.baudrate
			local compile_options = {}

			if vim.fn.filereadable(cfg_path) == 1 then
				local loader = loadfile(cfg_path)
				if loader then
					local ok, settings = pcall(loader)
					if ok and type(settings) == "table" then
						board = settings.board or board
						port = settings.port or port
						baudrate = settings.baudrate or baudrate
						compile_options = settings.compile_options or compile_options
					end
				end
			end

			local yaml = read_sketch_yaml(dir)
			if yaml then
				board = yaml.board or board
				port = yaml.port or port
			end

			local board_changed = _ArduinoConfigValues.board ~= board
			_ArduinoConfigValues.board = board
			_ArduinoConfigValues.port = port
			_ArduinoConfigValues.baudrate = baudrate
			_ArduinoConfigValues.compile_options = compile_options

			if board_changed then
				sync_lsp_fqbn(board, false)
			end
		end

		load_sketch_config(init_dir)

		vim.api.nvim_create_autocmd("BufEnter", {
			group = vim.api.nvim_create_augroup("ArduinoSketchConfigSync", { clear = true }),
			pattern = "*.ino",
			callback = function(args)
				load_sketch_config(sketch_dir_for(args.buf))
			end,
		})

		local b_config = require("Arduino-Nvim.board_config")
		local orig_set_board = b_config.set_board
		local orig_set_com = b_config.set_com

		b_config.set_board = function(board)
			local dir = sketch_dir_for(0)
			if dir then
				_ArduinoConfigValues.config_file = dir .. "/.arduino_config.lua"
			end
			orig_set_board(board)
			if dir then
				write_sketch_yaml(dir, _ArduinoConfigValues.board, _ArduinoConfigValues.port)
			end
			sync_lsp_fqbn(_ArduinoConfigValues.board, true)
		end

		b_config.set_com = function(port)
			local dir = sketch_dir_for(0)
			if dir then
				_ArduinoConfigValues.config_file = dir .. "/.arduino_config.lua"
			end
			orig_set_com(port)
			if dir then
				write_sketch_yaml(dir, _ArduinoConfigValues.board, _ArduinoConfigValues.port)
			end
		end

		local function save_sketch_buffers(dir)
			if vim.bo.modified and vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) ~= "" then
				vim.cmd("silent! write")
			end
			local prefix = dir .. "/"
			for _, buf in ipairs(vim.api.nvim_list_bufs()) do
				if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified and vim.bo[buf].buftype == "" then
					local name = vim.api.nvim_buf_get_name(buf)
					if name:sub(1, #prefix) == prefix then
						vim.api.nvim_buf_call(buf, function()
							vim.cmd("silent! write")
						end)
					end
				end
			end
		end

		local function validate_sketch()
			local dir = sketch_dir_for(0)
			if not dir then
				vim.notify("Open a saved .ino sketch buffer first.", vim.log.levels.ERROR)
				return nil
			end
			if not is_valid_sketch_dir(dir) then
				local name = vim.fs.basename(dir)
				vim.notify(
					string.format("Arduino sketch requires %s/%s.ino (missing in %s)", name, name, dir),
					vim.log.levels.ERROR
				)
				return nil
			end
			save_sketch_buffers(dir)
			return dir
		end

		local function resolve_port()
			local port = _ArduinoConfigValues.port
			if port and port ~= "" and vim.uv.fs_stat(port) then
				return port
			end
			local handle = io.popen("arduino-cli board list --format json 2>/dev/null")
			local raw = handle and handle:read("*a") or ""
			if handle then
				handle:close()
			end
			local ok, data = pcall(vim.json.decode, raw)
			local ports = (ok and data and data.detected_ports) or {}
			if #ports == 1 and ports[1].port and ports[1].port.address then
				local detected = ports[1].port.address
				b_config.set_com(detected)
				vim.notify("Auto-detected port: " .. detected, vim.log.levels.INFO)
				return detected
			elseif #ports > 1 then
				vim.notify("Port " .. tostring(port) .. " not found; run :InoSelectPort", vim.log.levels.WARN)
				return nil
			end
			vim.notify("No Arduino board connected (port " .. tostring(port) .. " missing)", vim.log.levels.ERROR)
			return nil
		end

		local function clean_lines(data)
			local out = {}
			for _, line in ipairs(data or {}) do
				local stripped = line:gsub("\27%[[0-9;]*m", "")
				if stripped:match("%S") then
					table.insert(out, stripped)
				end
			end
			return out
		end

		local commands = require("Arduino-Nvim.commands")
		local orig_compile = commands.compile
		local orig_upload = commands.upload

		local function run_compile(callback)
			if not validate_sketch() then
				return
			end
			orig_compile(callback)
		end

		local function run_upload()
			if not validate_sketch() then
				return
			end
			if not resolve_port() then
				return
			end
			orig_upload()
		end

		commands.compile = run_compile
		commands.upload = run_upload
		vim.api.nvim_create_user_command("InoCheck", function()
			run_compile()
		end, { force = true, desc = "Arduino: Save and compile sketch" })
		vim.api.nvim_create_user_command("InoUpload", function()
			run_upload()
		end, { force = true, desc = "Arduino: Save, compile, and upload sketch" })

		local function install_lib(lib)
			lib = vim.trim(lib or "")
			if lib == "" then
				return
			end
			local err_lines = {}
			vim.notify("Installing Arduino library: " .. lib .. "...", vim.log.levels.INFO)
			vim.fn.jobstart({ "arduino-cli", "lib", "install", "--no-color", lib }, {
				stderr_buffered = true,
				on_stderr = function(_, data)
					vim.list_extend(err_lines, clean_lines(data))
				end,
				on_exit = function(_, code)
					vim.schedule(function()
						if code == 0 then
							vim.notify("Installed library: " .. lib, vim.log.levels.INFO)
							sync_lsp_fqbn(_ArduinoConfigValues.board, true)
						else
							vim.notify("Library install failed: " .. table.concat(err_lines, "\n"), vim.log.levels.ERROR)
						end
					end)
				end,
			})
		end

		vim.api.nvim_create_user_command("InoLibInstall", function(cmd_opts)
			if cmd_opts.args ~= "" then
				install_lib(cmd_opts.args)
			else
				vim.ui.input({ prompt = "Arduino library name: " }, install_lib)
			end
		end, { nargs = "?", desc = "Arduino: Install library via arduino-cli" })

		vim.api.nvim_create_user_command("InoUno", function()
			b_config.set_board("arduino:avr:uno")
		end, { desc = "Arduino: Switch to UNO (arduino:avr:uno)" })

		vim.api.nvim_create_user_command("InoNano", function()
			b_config.set_board("arduino:avr:nano")
		end, { desc = "Arduino: Switch to Nano (arduino:avr:nano)" })

		vim.api.nvim_create_user_command("InoNanoOld", function()
			b_config.set_board("arduino:avr:nano:cpu=atmega328old")
		end, { desc = "Arduino: Switch to Nano Old Bootloader" })
	end,
}
