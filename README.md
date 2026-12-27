# Plugin Manager for Omarchy

A bar widget that lists every Omarchy shell plugin, the ones you installed and the built-in ones, in one popup.

![Plugin Manager](preview.png)

- Two buttons switch between the plugins you installed and the built-in ones
- Search by name or id
- Switch plugins on and off
- Remove your own plugins (the bin asks "Really remove?" first)
- The bar, menu, lock screen, tray and password prompt are marked *system* and cannot be switched off here
- English and German

## Install

```bash
omarchy plugin add https://github.com/kenji015/omarchy-plugin-manager.git --enable
omarchy restart shell
```

## What it changes

It only runs Omarchy's own commands, and only when you click:

| Action | Command |
|---|---|
| Open the popup | `omarchy-plugin-list --json` |
| Switch | `omarchy-plugin-enable <id>` / `omarchy-plugin-disable <id>` |
| Remove | `omarchy-plugin-remove <id> --yes` |

Removing a plugin installed with git deletes its folder; any other plugin is moved to `~/.config/omarchy/plugins/.<id>.bak.<timestamp>`. Switching a bar widget off takes it out of the bar; switching it back on places it in its default section, not necessarily where it was.

No network access.

## Uninstall

```bash
omarchy plugin remove io.github.kenji015.plugin-manager
```

## License

MIT
