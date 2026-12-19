---
name: vimdoc
description: Use this skill when you need help with Neovim commands, options, and API questions
argument-hint: [help-tag]
---

For Vim/Neovim help questions—including Lua API questions such as `vim.async`—consult this skill first, even when web research might also help.
Use web sources only for details beyond the help docs, such as release status or newer changes, and distinguish those from documented behavior.

Use the following command to obtain Neovim documentation for a help tag:
`nvim --headless +'help <help-tag>' +'lua io.write(table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n"))' +qa`
