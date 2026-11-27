{ config, osConfig, pkgs, ... }:

let
  font = config.stylix.fonts.monospace.name;
  c = config.lib.stylix.colors;

  # Battery for the lock screen (finds the battery automatically)
  lockBattery = pkgs.writeShellScript "lock-battery" ''
    for b in /sys/class/power_supply/BAT*; do
      cap=$(cat "$b/capacity")
      if [ "$(cat "$b/status")" = "Charging" ]; then icon="󰂄"; else icon="󰁹"; fi
      echo "$icon  $cap%"
      exit
    done
  '';

  # Now playing (prints nothing when no music is playing)
  lockMedia = pkgs.writeShellScript "lock-media" ''
    ${pkgs.playerctl}/bin/playerctl metadata --format '󰎆  {{artist}} — {{title}}' 2>/dev/null
  '';
in
{
  # Hyprland config (shared) + generated Stylix colours
  xdg.configFile."hypr/hyprland.lua".source = ./hypr/hyprland.lua;
  xdg.configFile."hypr/colors.lua".text = with c; ''
    colors = {
      bg = "${base00}", surface = "${base02}", fg = "${base05}",
      accent = "${base0D}", accent2 = "${base0E}", urgent = "${base08}"
    }
  '';

  services.hyprpaper.enable = true;

  # Lock screen
  programs.hyprlock = {
    enable = true;
    settings = {
      general = {
        immediate_render = true;
        hide_cursor = true;
      };
      auth."fingerprint:enabled" = true;

      animations.enabled = true;
      animation = [
        "fadeIn, 1, 5, linear"
        "fadeOut, 0"
      ];

      # Stylix sets the wallpaper; this blurs and dims it
      background = {
        blur_passes = 2;
        blur_size = 4;
        brightness = 0.75;
      };

      input-field = {
        size = "580, 94";
        position = "0, -240";
        halign = "center";
        valign = "center";
        rounding = -1;              # fully rounded pill
        outline_thickness = 5;
        dots_size = 0.25;
        dots_spacing = 0.3;
        dots_center = true;
        fade_on_empty = false;
        shadow_passes = 2;
        font_size = 24;
        placeholder_text = "<i>Touch fingerprint or type password</i>";
        fail_text = "<i>$FAIL ($ATTEMPTS)</i>";
      };

      label = [
        # Clock
        {
          text = "cmd[update:1000] date +'%-I:%M'";
          font_size = 204;
          font_family = "${font} Bold";
          color = "rgb(${c.base06})";
          shadow_passes = 2;
          shadow_size = 6;
          position = "0, 375";
          halign = "center";
          valign = "center";
        }
        # Date
        {
          text = "cmd[update:60000] date +'%A, %B %-d'";
          font_size = 37;
          font_family = font;
          color = "rgb(${c.base04})";
          shadow_passes = 2;
          position = "0, 170";
          halign = "center";
          valign = "center";
        }
        # Greeting
        {
          text = "Hi, ${osConfig.main-user.fullName}";
          font_size = 27;
          font_family = font;
          color = "rgb(${c.base0D})";
          shadow_passes = 2;
          position = "0, -120";
          halign = "center";
          valign = "center";
        }
        # Battery (bottom right)
        {
          text = "cmd[update:30000] ${lockBattery}";
          font_size = 24;
          font_family = font;
          color = "rgb(${c.base0B})";
          position = "-50, 50";
          halign = "right";
          valign = "bottom";
        }
        # Now playing (bottom center)
        {
          text = "cmd[update:2000] ${lockMedia}";
          font_size = 24;
          font_family = font;
          color = "rgb(${c.base0C})";
          position = "0, 50";
          halign = "center";
          valign = "bottom";
        }
      ];
    };
  };

  # Idle: lock after 5 min, suspend after 15
  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "pidof hyprlock || hyprlock";
        before_sleep_cmd = "loginctl lock-session";
      };
      listener = [
        { timeout = 300; on-timeout = "loginctl lock-session"; }
        { timeout = 900; on-timeout = "systemctl suspend"; }
      ];
    };
  };

  programs.fuzzel.enable = true;
}