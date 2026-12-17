# Cyber-Ops Theme

Customize your **Ubuntu (GNOME)** or **Kali Linux (XFCE)** desktop and terminal in one command.

| Blue Team (`--team blue`) | Red Team (`--team red`) | Purple Team (`--team purple`) |
| :---: | :---: | :---: |
| ![Blue Team](assets/wallpapers/blue-01.png) | ![Red Team](assets/wallpapers/red-01.png) | ![Purple Team](assets/wallpapers/purple-01.png) |

---

## Install

```bash
git clone https://github.com/Gh0st-f4c3-byte/cyber-ops-theme.git
cd cyber-ops-theme
./install.sh --alias predator --team blue
sudo reboot
```

Choose your own `--alias` and `--team` (`blue`, `red`, or `purple`):

```bash
./install.sh --alias operator --team red
./install.sh --alias analyst --team purple
```

### Installer Options

| Flag | Description |
| :--- | :--- |
| `--alias <name>` | Sets your handle in the prompt, tmux bar, top panel, and evidence widget (default: `operator`). |
| `--team <blue\|red\|purple>` | Selects the color profile across terminal, windows, explorer, browser, dock, and boot screen (default: `purple`). |
| `--wallpaper <file>` | Uses your own image instead of the built-in rotating wallpapers. |
| `--no-boot` | Skips GRUB, Plymouth boot screen, and Kali login screen changes. |
| `--terminal-only` | Installs only the terminal, shaders, prompt, Zsh hooks, and tmux. |
| `--no-deps` | Applies configuration files without installing packages or fonts. |
| `--uninstall` | Restores all backed-up configuration files. |

---

## What Gets Configured

- **Terminal (`Ghostty` + `Zsh` + `Oh My Posh`)**: Installs dependencies, sets Zsh as your login shell, enables a glowing neon cursor trail shader, and configures a minimalist prompt with `YYYY-MM-DD HH:MM:SS`, source IP, and active target.
- **Custom Tool Blinking (`theme-blinking`)**: Runs a `0.35s` shader pulse when launching registered security tools. You control which tools blink.
- **Floating Evidence Widget (`cyber-evidence`)**: Always-on-top draggable timestamp, IP, and target overlay for web browser and report screenshots.
- **Desktop, Explorer & Browser**: Dark minimalist GTK3/GTK4 styling, subtle team-colored lines in Files/Thunar and Firefox, compact dock, and a `rofi` window switcher on Kali.
- **Rotating Wallpapers & Clean Boot Screen**: Wallpapers rotate automatically on every reboot; GRUB, Plymouth, and Kali's login screen display the clean profile image.

---

## Commands

| Command | Description |
| :--- | :--- |
| `theme-blinking <tool>` | Add a command to the `0.35s` shader pulse (example: `theme-blinking dirbuster`). |
| `theme-blinking remove <tool>` | Remove a command from the blinking list. |
| `theme-blinking list` | Show all configured blinking tools. |
| `theme-blinking import-kali` | Automatically add installed Kali Linux menu tools to your blinking list. |
| `theme-blinking clear` | Clear the entire blinking list. |
| `cyber-evidence` | Toggle the floating timestamp & target widget over your browser. |
| `set-target <ip-or-domain>` | Display the active target in the prompt, tmux, top bar, and floating widget. |
| `clear-target` | Clear the active target. |
| `set-team <blue\|red\|purple>` | Switch your team color profile live. |
| `set-alias <name>` | Change your operator alias live. |
| `evidence-stamp [note]` | Print a formatted timestamp, source IP, and target box in the terminal. |
| `cyber-mode course` / `ops` | Increase terminal contrast (`0.94`) and enable Desktop Do-Not-Disturb for classes or demos. |
| `cyber-fx on` / `subtle` / `lite` / `off` / `test` | Control the cursor glow trail and reactive tool pulse (`lite` disables idle trail on low-RAM VMs). |

---

## Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `Ctrl + Alt + T` | Open Ghostty terminal. |
| `Ctrl + Alt + E` | Toggle the floating Evidence HUD widget (left-drag to move, right-click for menu). |
| `Alt + Tab` / `Super + Tab` | Open the Cyber-Ops HUD window switcher (native GNOME Shell theme on Ubuntu, `rofi` on Kali XFCE). |
| `Alt + Arrow Keys` | Switch panes inside `tmux`. |

---

## Uninstall

```bash
cd cyber-ops-theme
./install.sh --uninstall
sudo reboot
```

## License

[MIT](LICENSE)
