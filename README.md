# Plugin Manager for Omarchy

See every Omarchy shell plugin in one place: the ones you installed and the built-in ones. Switch them on and off, or remove your own, right from the bar.

![Plugin Manager showing the plugins installed by the user](preview.png)

[Features](#features) • [Install](#install) • [Using it](#using-it) • [What it changes](#what-it-changes) • [Uninstall](#uninstall)

## Features

- **Two views:** "Installed by you" and "Built-in", each with a count.
- **Search** by name or id. Both counts follow the search, so you see where the matches are.
- **On/off switch** for every plugin that is safe to switch.
- **Remove** your own plugins, after a "Really remove?" question in the same row.
- **Protected entries:** the bar, menu, lock screen, tray, password prompt and the manager itself are marked *system*, so you cannot lock yourself out from here.
- **Follows your theme**, in English or German.

## Requirements

Omarchy 4.6 (tested on 4.6.3). No extra packages: it uses only the Omarchy shell and its `omarchy-plugin-*` commands.

## Install

```bash
omarchy plugin add https://github.com/kenji015/omarchy-plugin-manager.git --enable
omarchy restart shell
```

A puzzle icon appears in the right section of the bar.

## Using it

Click the puzzle icon, then type to search. `Esc` closes the panel.

| Built-in plugins | Search | Removing |
|---|---|---|
| ![Built-in plugins](screenshots/builtin.png) | ![Search for "net"](screenshots/search.png) | ![The question before removing](screenshots/confirm.png) |

Built-in plugins belong to Omarchy, so they can be switched off but not removed.

## What it changes

It only runs Omarchy's own commands:

| When | Command |
|---|---|
| You open the panel | `omarchy-plugin-list --json` |
| You use a switch | `omarchy-plugin-enable <id>` or `omarchy-plugin-disable <id>` |
| You confirm a removal | `omarchy-plugin-remove <id> --yes` |

- Removing a plugin installed with git deletes its folder. Any other plugin is moved to `~/.config/omarchy/plugins/.<id>.bak.<timestamp>`.
- Switching a bar widget off takes it out of the bar. Switching it on again puts it in its default section, not necessarily where it was.
- No network access, no `sudo`, no background service.

## Known limits

A plugin whose folder name differs from its id cannot be removed here. The panel shows Omarchy's error instead.

## Uninstall

```bash
omarchy plugin remove io.github.kenji015.plugin-manager
```

## License

[MIT](LICENSE)
