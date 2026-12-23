# Secure IDE installation via flatpak

As a base flatpak provides ways of setting up desktop software in a secure way.
However, many packages undermine that by granting overly wide privileges,
such as full home directory access, unrestricted access to credential manager and so on.

In this setup an IDE can be used pretty much as usual in all local projects using supported SDKs, as well as in remote development over SSH.

Git operations in local projects (commits, pulls, etc.) must be performed from the outside of the sandbox, however.
A good option for that is `lazygit`, which coincidentally is much more advanced than Zed's build it git integration anyway.

## Adding SDKs

Flatpak offers various SDK packages that can be added to an IDE by first installing respective packages followed by updating `FLATPAK_ENABLE_SDK_EXT` environment variable to include a comma-separated list of said package names.

```sh
flatpak install org.freedesktop.Sdk.Extension.golang
flatpak install org.freedesktop.Sdk.Extension.node26
flatpak install org.freedesktop.Sdk.Extension.rust-stable

flatpak override --user --env=FLATPAK_ENABLE_SDK_EXT="golang,node26,rust-stable" dev.zed.Zed
```

## Zed tweaks

### Disable editor file trashing

By default when deleting file Zed will try to put it in trash instead of deleting it permanently. This however does not work as intended in a sandboxed environment. To mitigate this the following keybinding could be added to `keymap.json`:

```json
{
  "context": "ProjectPanel",
  "bindings": {
    "delete": ["project_panel::Delete", { "skip_prompt": false }],
    "backspace": ["project_panel::Delete", { "skip_prompt": false }],
  },
}
```

Specifically what it does is remaps `Delete` and `Backspace` key presses to delete files immediately instead of trying to place them in a trash.
