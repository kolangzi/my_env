vim.g.mapleader = " " -- global leader
vim.g.maplocalleader = " " -- local leader
vim.opt.ttimeoutlen = 10 -- Terminal key code timeout to 10ms
vim.opt.timeoutlen = 500  -- General mapping timeout to 500ms
vim.opt.redrawtime = 1500 -- Redraw time for complex syntax highlighting
-- if vim.fn.has('nvim-0.10') == 1 then
-- 	vim.g.clipboard = {
-- 		name = 'OSC 52',
-- 		copy = {
-- 			['+'] = require('vim.ui.clipboard.osc52').copy('+'),
-- 			['*'] = require('vim.ui.clipboard.osc52').copy('*'),
-- 		},
-- 		paste = {
-- 			['+'] = require('vim.ui.clipboard.osc52').paste('+'),
-- 			['*'] = require('vim.ui.clipboard.osc52').paste('*'),
-- 		},
-- 	}
-- end

local osc52 = require("vim.ui.clipboard.osc52")

-- Whether the terminal answers OSC 52 read queries, per register ("+" asks
-- for "c", "*" for "p"); nil = not probed yet. Multiplexers such as herdr
-- forward OSC 52 writes but never answer reads (tmux answers only with
-- set-clipboard on, from its own paste buffer), and the built-in paste then
-- blocks ~10s before timing out. Probe on the first paste instead of guessing
-- from environment variables; probing at startup would trigger clipboard-read
-- prompts in some terminals.
local read_ok = {}
local OSC52_PROBE_MS = 500

-- What this nvim last copied to each register, pasted back when the terminal
-- can't be read. 0 tells nvim to use its last-used register instead.
local last_copy = {}

local function copy(reg)
	local send = osc52.copy(reg)
	return function(lines, regtype)
		last_copy[reg] = { vim.deepcopy(lines), regtype }
		send(lines)
	end
end

local function ui_send(seq)
	if vim.api.nvim_ui_send then
		vim.api.nvim_ui_send(seq) -- newer nvim
	else
		vim.api.nvim_chan_send(2, seq)
	end
end

local function probe_paste(reg)
	local contents = nil
	local timed_out = false
	vim.api.nvim_create_autocmd("TermResponse", {
		callback = function(ev)
			-- ev.data is a string on older nvim, a table on newer
			local seq = type(ev.data) == "table" and ev.data.sequence or ev.data
			local encoded = type(seq) == "string" and seq:match("\027%]52;%w?;([A-Za-z0-9+/=]*)")
			if encoded then
				contents = vim.base64.decode(encoded)
				-- Also fires on a reply that arrives after the timeout, e.g.
				-- once the user answers a clipboard-read prompt.
				read_ok[reg] = true
				if timed_out then
					vim.notify("Clipboard reply arrived late; paste again to use it")
				end
				return true
			end
		end,
	})
	ui_send(string.format("\027]52;%s;?\027\\", reg == "+" and "c" or "p"))
	vim.wait(OSC52_PROBE_MS, function()
		return contents ~= nil
	end)
	if contents ~= nil then
		return vim.split(contents, "\n")
	end
	timed_out = true
	read_ok[reg] = false
	return last_copy[reg] or 0
end

local function paste(reg)
	local builtin = osc52.paste(reg)
	return function()
		if read_ok[reg] == nil then
			return probe_paste(reg)
		elseif read_ok[reg] then
			return builtin()
		end
		return last_copy[reg] or 0
	end
end

vim.g.clipboard = {
	name = "OSC 52",
	copy = {
		["+"] = copy("+"),
		["*"] = copy("*"),
	},
	paste = {
		["+"] = paste("+"),
		["*"] = paste("*"),
	},
}
