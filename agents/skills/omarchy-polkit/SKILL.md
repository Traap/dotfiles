---
name: omarchy-polkit
description: Use for privileged system changes on an Omarchy desktop when the user should authorize the action through Omarchy's graphical polkit prompt.
---

# Omarchy polkit prompt

For privileged system changes on Omarchy, request authorization through the
Omarchy graphical polkit prompt. Do not modify files under `/usr/share/omarchy/`.

Prepare the exact command as an argument array, register a short reason with
Omarchy, then run it with `pkexec`:

```bash
cmd=(install -D -m 0644 /path/to/source /etc/example.conf)
omarchy-shell -q omarchy.polkit expect "${cmd[*]}" \
  "Codex needs to install the requested system configuration"
pkexec "${cmd[@]}"
```

Register a fresh reason for each command and run the matching `pkexec` command
within a minute. Keep the command array identical in both calls.

If the Omarchy prompt cannot start or `pkexec` is unavailable, stop and tell
the user what blocked it. Do not fall back to a non-interactive `sudo` call.
When a user-visible terminal with a PTY is available, `sudo` may be used there
if the user prefers a terminal password prompt.
