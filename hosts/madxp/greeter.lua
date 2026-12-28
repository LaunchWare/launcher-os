-- The login screen's own Hyprland config. The greeter appends the line that starts it.
-- Giving it a config replaces the default one, so the first two settings repeat that.
hl.env("DMS_RUN_GREETER", "1")
hl.config({ misc = { disable_hyprland_logo = true } })

-- By model and not by port: the ports are numbered differently when the card is slow to
-- appear. The same layout as the desktop session, which the dotfiles configure.
hl.monitor({
  output = "desc:LG Electronics LG ULTRAGEAR",
  mode = "5120x1440@199.99",
  position = "1440x700",
  scale = 1,
})
hl.monitor({
  output = "desc:Samsung Electric Company S27H85x",
  mode = "2560x1440@59.95",
  position = "0x0",
  scale = 1,
  transform = 1, -- Stands upright.
})
