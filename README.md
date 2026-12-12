# Graphify Dotfiles

Hyprland, Waybar, Rofi, Alacritty, Mako and SwayOSD on Arch Linux.

## Requirements

- Arch Linux
- Pacman (and an AUR helper like `yay` or `paru`)
- Python 3.x (for waybar scripts)

## Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/rekcah/dotfiles.git
   cd dotfiles
   ```

2. Run the install script:
   ```bash
   ./install.sh
   ```

   The script will:
   - Install missing dependencies
   - Back up your existing configs to `~/dotfiles-backup-<timestamp>`
   - Copy configs to `~/.config`
   - Set up a virtualenv for the Waybar clock script at `~/.local/share/waybar-bs`

## Uninstall / Restore

To restore your previous configuration, copy the files back from the backup folder created during installation:

```bash
cp -r ~/dotfiles-backup-<timestamp>/* ~/.config/
```

## Machine-specific Settings

Some settings may need to be adjusted for your specific hardware:

- **Monitors**: Edit `~/.config/hypr/monitor.lua` to match your monitor names and resolutions.
- **Battery**: If your battery is not `BAT0`, update it in `~/.local/share/arch/bin/battery-notify.sh` and `~/.config/waybar/scripts/battery-tooltip.py`.
- **Wallpaper**: The default wallpaper is expected at `~/.local/share/wallpaper/wp6773888-minimalist-pc-wallpapers.jpg`.

## Screenshots

![Screenshot 1](screenshot/1.png)
![Screenshot 2](screenshot/2.png)
![Screenshot 3](screenshot/3.png)
![Screenshot 4](screenshot/4.png)
![Screenshot 5](screenshot/5.png)
![Screenshot 6](screenshot/6.png)
