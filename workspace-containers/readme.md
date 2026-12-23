# Containerized workspaces

This is proof of concept of having a workspace mounted to a container with IDE and tooling preinstalled.

This subdirectory contains container image build files as well as a sample workspace script.

## Running containers

These containers require more host mounts, which are listed below:

Explicitly set user namespace mapping. This ensures that shared resources can be accessed without too much trouble:

```bash
--userns=keep-id \
```

Allow editor utilize hosts GPU if available. For Intel/AMD it's `renderD128`:

```bash
--device /dev/dri/renderD128 \
```

Mount Wayland display if the host is somewhat modern and supports it:

```bash
-e XDG_RUNTIME_DIR \
-e WAYLAND_DISPLAY \
-v $XDG_RUNTIME_DIR/$WAYLAND_DISPLAY:$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY:ro \
```

Otherwise, use X11/XWayland. It's worth using X11 in a case when using Wayland results in choppy scrolling:

```bash
-e DISPLAY \
-e XAUTHORITY \
-v /tmp/.X11-unix:/tmp/.X11-unix:ro \
-v $XAUTHORITY:$XAUTHORITY:ro \
```

To allow some host interaction DBUS can be mounted too if desired. Keep in mind that DBUS has a huge attack surface. You should NOT mount it unless necessary:

```bash
-e XDG_RUNTIME_DIR \
-e DBUS_SESSION_BUS_ADDRESS \
-v $XDG_RUNTIME_DIR/bus:$XDG_RUNTIME_DIR/bus:ro \
```

Finally, mount a volume to persist IDE users home directory (includes configs and tooling binaries):

```bash
-v ide_workspace-$WORKSPACE:/home/$IDE_USER \
```
