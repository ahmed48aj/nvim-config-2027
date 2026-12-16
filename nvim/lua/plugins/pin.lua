-- Pinned files: harpoon, on the keys he already presses.
local harpoon = require("harpoon")
harpoon.setup({})

local map = vim.keymap.set
map("n", "<leader>a", function()
  harpoon:list():add()
end, { desc = "Harpoon file" })
map("n", "<C-e>", function()
  harpoon.ui:toggle_quick_menu(harpoon:list())
end, { desc = "Harpoon menu" })
for i = 1, 4 do
  map("n", "<C-" .. i .. ">", function()
    harpoon:list():select(i)
  end, { desc = "Harpoon " .. i })
end

-- next/prev pinned file, for when the number keys are not enough
map("n", "<C-S-P>", function()
  harpoon:list():prev()
end, { desc = "Harpoon previous" })
map("n", "<C-S-N>", function()
  harpoon:list():next()
end, { desc = "Harpoon next" })
