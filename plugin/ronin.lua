vim.api.nvim_create_user_command("Ronin", function()
  require("ronin").home()
end, { desc = "Open the ronin-code home" })
