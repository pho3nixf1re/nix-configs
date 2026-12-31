-- AstroLSP configuration – LSP server setup.
-- See https://docs.astronvim.com/recipes/advanced_lsp/
return {
	"AstroNvim/astrolsp",
	---@param opts AstroLSPOpts
	opts = function(_, opts)
		opts.servers = opts.servers or {}
		table.insert(opts.servers, "codebook")
		table.insert(opts.servers, "eslint")

		opts.config = opts.config or {}
		opts.config.codebook = {
			cmd = { "codebook-lsp", "serve" },
			-- vim.lsp.config has no "*" wildcard, and nvim-lspconfig's default list
			-- can't be unset, so list every known filetype to spell check them all.
			filetypes = vim.fn.getcompletion("", "filetype"),
			root_markers = { "codebook.toml", ".codebook.toml", ".git" },
			on_attach = function(client, _)
				local ns = vim.lsp.diagnostic.get_namespace(client.id)
				vim.diagnostic.config({ virtual_text = false, signs = false }, ns)
			end,
		}
	end,
}
