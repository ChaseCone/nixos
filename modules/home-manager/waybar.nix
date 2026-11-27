{ config, pkgs, ... }:

let
  colors = config.lib.stylix.colors;

  # Shows an icon only while the NVIDIA GPU is awake.
  # Finds the GPU by vendor ID, so nothing is hardcoded per machine.
  gpuStatus = pkgs.writeShellScript "waybar-gpu" ''
    for d in /sys/bus/pci/devices/*; do
      if [ "$(cat $d/vendor)" = "0x10de" ] && grep -q '^0x03' $d/class; then
        if [ "$(cat $d/power/runtime_status)" = "active" ]; then
          echo '{"text":"󰢮","tooltip":"NVIDIA GPU: awake","class":"active"}'
        else
          echo '{"text":""}'
        fi
        exit
      fi
    done
    echo '{"text":""}'
  '';

  # VPN status: shown in green when Tailscale, NetBird or Mullvad is up, hidden otherwise
  vpnStatus = pkgs.writeShellScript "waybar-vpn" ''
    ip4() { ${pkgs.iproute2}/bin/ip -4 -o addr show dev "$1" 2>/dev/null | ${pkgs.gawk}/bin/awk '{print $4}' | cut -d/ -f1; }
    ts=$(ip4 tailscale0)
    nb=$(ip4 wt0)
    mv=$(ip4 wg0-mullvad)

    tip=""
    add() { tip="''${tip:+$tip\n}$1"; }
    [ -n "$ts" ] && add "Tailscale: $ts"
    [ -n "$nb" ] && add "NetBird: $nb"
    if [ -n "$mv" ]; then
      loc=$(mullvad status 2>/dev/null | head -n1)
      add "Mullvad: ''${loc:-connected}"
    fi

    if [ -n "$tip" ]; then
      echo "{\"text\":\"󰦝\",\"tooltip\":\"$tip\",\"class\":\"connected\"}"
    else
      echo '{"text":""}'
    fi
  '';

  # Full VPN status for the popup
  vpnInfo = pkgs.writeShellScript "vpn-info" ''
    echo "── Tailscale ──"
    tailscale status 2>&1
    echo
    echo "── NetBird ──"
    netbird status 2>&1
    echo
    echo "── Mullvad ──"
    mullvad status 2>&1
    echo
    read -n 1 -s -r -p "Press any key to close"
  '';

  # Live typing speed over the last 10 seconds. Hidden when idle.
  # Counts key presses only. Never reads which key.
  wpmCounter = pkgs.writeShellScript "waybar-wpm" ''
    log="''${XDG_RUNTIME_DIR:-/tmp}/waybar-wpm"
    : > "$log"
    trap 'kill 0' EXIT

    ${pkgs.libinput}/bin/libinput debug-events 2>/dev/null \
      | ${pkgs.gawk}/bin/awk '/KEYBOARD_KEY/ && /pressed/ { print systime(); fflush() }' >> "$log" &

    while true; do
      now=$(date +%s)
      count=$(${pkgs.gawk}/bin/awk -v t=$((now - 10)) '$1 >= t' "$log" | wc -l)
      if [ "$count" -eq 0 ]; then
        echo '{"text":""}'
        : > "$log"
      else
        wpm=$(( count * 6 / 5 ))   # presses per 10s → per minute, 5 chars = 1 word
        echo "{\"text\":\"󰌌 $wpm wpm\",\"class\":\"active\"}"
      fi
      sleep 1
    done
  '';

  # Audio visualizer: real cava, piped into Waybar
  cavaConfig = pkgs.writeText "waybar-cava.conf" ''
    [general]
    framerate = 60
    bars = 16
    autosens = 1
    sensitivity = 100

    [input]
    method = pipewire
    source = auto

    [output]
    method = raw
    raw_target = /dev/stdout
    data_format = ascii
    ascii_max_range = 7
    bar_delimiter = 59

    [smoothing]
    monstercat = 1
    noise_reduction = 77
  '';

  # Each level 0–7 becomes a bar, with a Nord gradient (cyan → blue → purple).
  # Silence (all zeros) prints an empty line, which hides the module.
  span = color: char: "<span color='#${color}'>${char}</span>";
  cavaAwk = pkgs.writeText "waybar-cava.awk" ''
    BEGIN {
      bar[0] = "${span colors.base0C "▁"}"
      bar[1] = "${span colors.base0C "▂"}"
      bar[2] = "${span colors.base0C "▃"}"
      bar[3] = "${span colors.base0D "▄"}"
      bar[4] = "${span colors.base0D "▅"}"
      bar[5] = "${span colors.base0E "▆"}"
      bar[6] = "${span colors.base0E "▇"}"
      bar[7] = "${span colors.base0E "█"}"
    }
    {
      gsub(/;/, "")
      if ($0 ~ /^0+$/) { print ""; fflush(); next }
      out = ""
      for (i = 1; i <= length($0); i++) out = out bar[substr($0, i, 1)]
      print out
      fflush()
    }
  '';
  visualizer = pkgs.writeShellScript "waybar-cava" ''
    ${pkgs.cava}/bin/cava -p ${cavaConfig} | ${pkgs.gawk}/bin/awk -f ${cavaAwk}
  '';

  # nmtui with Nord-matching colours (uses the terminal's Stylix palette)
  nmtuiThemed = pkgs.writeShellScript "nmtui-themed" ''
    export NEWT_COLORS='
      root=lightgray,black
      window=lightgray,black
      border=blue,black
      shadow=black,black
      title=blue,black
      textbox=lightgray,black
      label=lightgray,black
      listbox=lightgray,black
      actlistbox=black,blue
      sellistbox=blue,black
      actsellistbox=black,blue
      button=lightgray,black
      actbutton=black,blue
      compactbutton=lightgray,black
      entry=lightgray,black
      disentry=gray,black
      checkbox=lightgray,black
      actcheckbox=black,blue
      helpline=lightgray,black
      roottext=lightgray,black
      emptyscale=,black
      fullscale=,blue
    '
    exec nmtui
  '';

  # Power menu using fuzzel (themed by Stylix). Click again to close.
  powerMenu = pkgs.writeShellScript "power-menu" ''
    # Already open? Close it and stop.
    if ${pkgs.procps}/bin/pkill -x fuzzel; then
      exit 0
    fi

    # Close any other open popup
    ${pkgs.procps}/bin/pkill -f -- "--class waybar-popup-"

    choice=$(printf "󰌾  Lock\n󰍃  Log out\n󰤄  Suspend\n󰜉  Restart\n󰐥  Shut down" \
      | fuzzel --dmenu --prompt "" --lines 5 --width 16 \
          --anchor top-right --x-margin 10 --y-margin 50)

    case "$choice" in
      *Lock)        loginctl lock-session ;;
      *"Log out")   hyprctl dispatch 'hl.dsp.exit()' ;;
      *Suspend)     systemctl suspend ;;
      *Restart)     systemctl reboot ;;
      *"Shut down") systemctl poweroff ;;
    esac
  '';

  # Toggle a floating popup: click once to open, again to close.
  # Opening one closes any other popup that's open.
  popupToggle = pkgs.writeShellScript "waybar-popup" ''
    name="$1"; shift
    if ${pkgs.procps}/bin/pkill -f -- "--class waybar-popup-$name"; then
      exit 0
    fi
    ${pkgs.procps}/bin/pkill -f -- "--class waybar-popup-"
    exec alacritty --class "waybar-popup-$name" -e "$@"
  '';
  popup = name: cmd: "${popupToggle} ${name} ${cmd}";

  swayncClient = "${pkgs.swaynotificationcenter}/bin/swaync-client";
in
{
  # System monitor (Stylix themes it automatically)
  programs.btop.enable = true;

  programs.waybar = {
    enable = true;

    settings.main = {
      layer = "top";
      position = "top";

      # Float off the screen edges
      margin-top = 6;
      margin-left = 10;
      margin-right = 10;

      modules-left = [ "hyprland/workspaces" ];
      modules-center = [ "custom/cava" "pulseaudio" "clock" "battery" "custom/wpm" ];
      modules-right = [ "custom/gpu" "memory" "power-profiles-daemon" "custom/vpn" "network" "tray" "custom/notification" "custom/power" ];

      "hyprland/workspaces" = {
        persistent-workspaces = { "*" = 5; };  # always show 1–5
        format = "{id} {windows}";
        format-window-separator = " ";
        window-rewrite-default = "";       # icon for apps not listed below
        window-rewrite = {
          # Browsers
          "class<firefox>" = "󰈹";
          "class<chromium-browser|chromium|google-chrome>" = "󰊯";
          "class<brave-browser>" = "󰖟";

          # Terminals and editors
          "class<Alacritty|kitty|foot|com.mitchellh.ghostty>" = "󰆍";
          "class<codium|code|code-url-handler>" = "󰨞";
          "class<nvim|neovide>" = "";
          "class<obsidian>" = "󱓧";

          # Files and documents
          "class<thunar|org.gnome.Nautilus>" = "󰉋";
          "class<org.pwmt.zathura|evince|org.gnome.Papers>" = "󰈦";
          "class<libreoffice.*>" = "󰈙";
          "class<imv|org.gnome.Loupe>" = "󰋩";

          # Media
          "class<[Ss]potify>" = "󰓇";
          "class<mpv|vlc>" = "󰕼";
          "class<com.github.iwalton3.jellyfin-media-player|org.jellyfin.JellyfinDesktop>" = "󰎁";
          "class<com.obsproject.Studio>" = "󰑋";

          # Gaming
          "class<steam>" = "󰓓";
          "class<steam_app_.*>" = "󰊴";
          "class<net.lutris.Lutris|lutris|heroic>" = "󰊴";
          "class<org.prismlauncher.PrismLauncher|Minecraft.*>" = "󰍳";

          # Chat and mail
          "class<discord|vesktop|WebCord>" = "󰙯";
          "class<org.telegram.desktop|telegram-desktop>" = "";
          "class<signal|Signal>" = "󰭹";
          "class<Slack>" = "󰒱";
          "class<zoom>" = "󰕧";
          "class<thunderbird>" = "󰇮";

          # Creative and dev
          "class<gimp.*|Gimp.*>" = "󰏘";
          "class<blender>" = "󰂫";
          "class<[Gg]odot.*>" = "";

          # Security and system
          "class<org.wireshark.Wireshark>" = "󰛳";
          "class<org.keepassxc.KeePassXC|Bitwarden>" = "󰌋";
          "class<virt-manager|.virt-manager-wrapped>" = "󰍹";
          "class<org.qbittorrent.qBittorrent|transmission.*>" = "󰇚";
          "class<Mullvad VPN|mullvad-vpn>" = "󰦝";

          # Hide the bar's own popups
          "class<waybar-popup-.*>" = "";
        };
        show-special = true;  # shows your Super+S scratchpad when it has windows
      };

      # Audio visualizer (hidden when silent)
      "custom/cava" = {
        exec = "${visualizer}";
        format = "{}";
        tooltip = false;
      };

      # Typing speed
      "custom/wpm" = {
        exec = "${wpmCounter}";
        return-type = "json";
        tooltip = false;
      };

      # VPN: shown when connected, hover for details, click for full status
      "custom/vpn" = {
        exec = "${vpnStatus}";
        return-type = "json";
        interval = 5;
        on-click = popup "vpn" "${vpnInfo}";
      };

      "custom/gpu" = {
        exec = "${gpuStatus}";
        return-type = "json";
        interval = 5;
        on-click = popup "gpu" "${pkgs.nvtopPackages.full}/bin/nvtop";
      };

      memory = {
        interval = 5;
        format = "󰍛 {percentage}%";
        tooltip-format = "{used:0.1f} / {total:0.1f} GiB used";
        on-click = popup "system" "btop";
      };

      power-profiles-daemon = {
        format = "{icon}";
        tooltip-format = "Power profile: {profile}";
        format-icons = {
          default = "󰾅";
          performance = "󰓅";
          balanced = "󰾅";
          power-saver = "󰾆";
        };
      };

      # Hover: month calendar. Scroll: change month. Right-click: year view
      clock = {
        format = "{:%a %b %d  %I:%M %p}";
        tooltip-format = "<tt><small>{calendar}</small></tt>";
        calendar = {
          mode = "month";
          format = {
            months   = "<span color='#${colors.base0D}'><b>{}</b></span>";
            weekdays = "<span color='#${colors.base0C}'><b>{}</b></span>";
            today    = "<span color='#${colors.base0A}'><b><u>{}</u></b></span>";
          };
        };
        actions = {
          on-click-right = "mode";
          on-scroll-up = "shift_up";
          on-scroll-down = "shift_down";
        };
      };

      pulseaudio = {
        format = "{icon} {volume}%";
        format-muted = "󰝟";
        format-icons.default = [ "󰕿" "󰖀" "󰕾" ];
        on-click = popup "audio" "${pkgs.wiremix}/bin/wiremix";
        on-click-right = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
      };

      network = {
        interval = 2;
        format-wifi = "󰖩 {essid}";
        format-ethernet = "󰈀";
        format-disconnected = "󰖪";
        tooltip-format-wifi = "{essid} ({signalStrength}%)\n{ipaddr}\n⇣ {bandwidthDownBytes}  ⇡ {bandwidthUpBytes}";
        tooltip-format-ethernet = "{ifname}\n{ipaddr}\n⇣ {bandwidthDownBytes}  ⇡ {bandwidthUpBytes}";
        on-click = popup "network" "${nmtuiThemed}";
      };

      battery = {
        format = "{icon} {capacity}%";
        format-charging = "󰂄 {capacity}%";
        format-icons = [ "󰁺" "󰁼" "󰁾" "󰂀" "󰁹" ];
        states = { warning = 25; critical = 10; };
        tooltip-format = "{timeTo}\n{power}W draw";
        on-click = popup "battery" "${pkgs.batmon}/bin/batmon";
      };

      tray.spacing = 8;

      # Notification center: left-click opens panel, right-click toggles Do Not Disturb
      "custom/notification" = {
        tooltip = false;
        format = "{icon}";
        format-icons = {
          notification = "󰂚<span foreground='#${config.lib.stylix.colors.base08}'><sup></sup></span>";
          none = "󰂚";
          dnd-notification = "󰂛<span foreground='#${config.lib.stylix.colors.base08}'><sup></sup></span>";
          dnd-none = "󰂛";
          inhibited-notification = "󰂚<span foreground='#${config.lib.stylix.colors.base08}'><sup></sup></span>";
          inhibited-none = "󰂚";
          dnd-inhibited-notification = "󰂛<span foreground='#${config.lib.stylix.colors.base08}'><sup></sup></span>";
          dnd-inhibited-none = "󰂛";
        };
        return-type = "json";
        exec = "${swayncClient} -swb";
        on-click = "${swayncClient} -t -sw";
        on-click-right = "${swayncClient} -d -sw";
        escape = true;
        restart-interval = 1;
      };

      # Power menu
      "custom/power" = {
        format = "󰐥";
        tooltip = false;
        on-click = "${powerMenu}";
      };
    };

    style = ''
      window#waybar {
        background: transparent;
      }

      /* The floating pill */
      window#waybar > box {
        background: alpha(@base00, 0.8);
        border-radius: 12px;
        padding: 0 6px;
      }

      /* Workspaces */
      #workspaces button {
        color: @base04;
        background: transparent;
        border-radius: 8px;
        padding: 0 8px;
        box-shadow: none;
      }
      #workspaces button.active {
        color: @base00;
        background: @base0D;
      }
      #workspaces button:hover {
        background: alpha(@base02, 0.8);
      }

      /* Shared spacing */
      #clock, #pulseaudio, #network, #battery, #tray,
      #power-profiles-daemon, #custom-gpu, #memory,
      #custom-notification, #custom-power, #custom-cava,
      #custom-wpm, #custom-vpn {
        padding: 0 10px;
      }

      /* Middle */
      #custom-cava       { letter-spacing: 1px; }   /* thin gaps between bars */
      #pulseaudio        { color: @base0C; }   /* frost cyan */
      #pulseaudio.muted  { color: @base03; }   /* dim when muted */
      #clock             { color: @base06; font-weight: bold; }
      #battery           { color: @base0B; }   /* green */
      #battery.warning   { color: @base0A; }   /* yellow under 25% */
      #battery.critical  { color: @base08; }   /* red under 10% */
      #custom-wpm        { color: @base0A; }   /* yellow */

      /* Right */
      #custom-gpu        { color: @base09; }   /* orange */
      #memory            { color: @base0E; }   /* purple */
      #custom-vpn        { color: @base0B; }   /* green (only shown when connected) */
      #network           { color: @base0D; }   /* blue */
      #network.disconnected { color: @base08; }
      #custom-notification  { color: @base0C; }
      #custom-power      { color: @base08; }   /* red */

      /* Power profile changes colour with the mode */
      #power-profiles-daemon.performance { color: @base08; }
      #power-profiles-daemon.balanced    { color: @base0A; }
      #power-profiles-daemon.power-saver { color: @base0B; }

      /* Hover tooltips */
      tooltip {
        background: alpha(@base00, 0.95);
        border: 1px solid alpha(@base0D, 0.6);
        border-radius: 10px;
      }
      tooltip label {
        color: @base05;
        padding: 4px 6px;
      }
    '';
  };

  # Keep Stylix's colours, drop its solid default styling
  stylix.targets.waybar.addCss = false;
}