vim.keymap.set(
	"n",
	"x",
	'"_x',
	{ desc = "Delete character without storing it in register" }
)

-- vim.keymap.set("i", "jj", "<Esc>", { desc = "Exit insert mode" })

-- Paste without overwriting the default register
vim.keymap.set("v", "p", '"_dP')

vim.keymap.set("v", "<C-a>", ":SendToMaki ", { desc = "Send selection to Pi" })

vim.keymap.set("n", "<leader>aa", function()
	Snacks.terminal({ "maki" }, {
		cwd = vim.fn.getcwd(),
		auto_close = true,
		win = { position = "right" },
	})
end, { desc = "Open Pi" })

vim.keymap.set("n", "<leader>ac", function()
	Snacks.terminal({ "maki", "-c" }, {
		cwd = vim.fn.getcwd(),
		auto_close = true,
		win = { position = "right" },
	})
end, { desc = "Continue last pi session" })

-- TODO
-- vim.keymap.set("n", "<leader>ar", function()
-- 	Snacks.terminal({ "pi", "-r" }, {
-- 		cwd = vim.fn.getcwd(),
-- 		auto_close = true,
-- 		win = { position = "right" },
-- 	})
-- end, { desc = "Resume pi session" })

vim.keymap.set(
	{ "i", "n" },
	",,",
	"<Esc>A,",
	{ desc = "Insert comma at the end of a row" }
)

vim.keymap.set(
	{ "i", "n" },
	",,,",
	"<Esc>A,<CR>",
	{ desc = "Insert comma at the end of a row and add a newline" }
)

vim.keymap.set(
	"n",
	"<M-o>",
	":SwitchIMSFileType<CR>",
	{ silent = true, desc = "Switch IMS page files" }
)

vim.keymap.set(
	"i",
	"<C-v>",
	"<C-r>+",
	{ desc = "Paste from clipboard in insert mode" }
)

vim.keymap.set("n", "<leader>fi", function()
	local ims_root =
		vim.fn.expand("~/develop/repos/mis/sw/ims/ims4/Web/src/main/webapp")

	Snacks.picker.files({
		cwd = ims_root,
	})
end, { silent = true, desc = "Find webapp file" })

vim.keymap.set("n", "<leader>fI", function()
	local ims_root = vim.fn.expand("~/develop/repos/mis/sw/ims/ims4")

	Snacks.picker.files({
		cwd = ims_root,
	})
end, { silent = true, desc = "Find IMS file" })

vim.keymap.set(
	"n",
	"<leader>oi",
	":OpenBranchTask<CR>",
	{ silent = true, desc = "Open branch task in browser" }
)

vim.keymap.set(
	"n",
	"<leader>ot",
	":OpenBranchTask<CR>",
	{ silent = true, desc = "Open branch task in browser" }
)

vim.keymap.set(
	"n",
	"<leader>fc",
	":PickChezmoi<CR>",
	{ silent = true, desc = "Find chezmoi file" }
)
