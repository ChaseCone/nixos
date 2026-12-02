{ config, pkgs, ... }:

let
  c = config.lib.stylix.colors;
  font = config.stylix.fonts.monospace.name;

  # ---------- Popups ----------
  # Clicking a module opens a floating terminal; clicking again closes it
  popupToggle = pkgs.writeShellScript "waybar-popup" ''
    name="$1"; shift
    class="waybar-popup-$name"
    if pgrep -f -- "--class $class" >/dev/null; then
      pkill -f -- "--class $class"
    else
      pkill -f -- "--class waybar-popup-"
      exec alacritty --class "$class" -e "$@"
    fi
  '';
  popup = name: cmd: "${popupToggle} ${name} ${cmd}";

  swayncClient = "${pkgs.swaynotificationcenter}/bin/swaync-client";

  # ---------- NVIDIA GPU (icon only while awake) ----------
  gpuStatus = pkgs.writeShellScript "gpu-status" ''
    status=suspended
    for d in /sys/bus/pci/devices/*; do
      if [ "$(cat "$d/vendor")" = "0x10de" ] && grep -q '^0x03' "$d/class"; then
        status=$(cat "$d/power/runtime_status"); break
      fi
    done
    if [ "$status" = "active" ]; then
      echo '{"text":"󰢮","tooltip":"NVIDIA GPU active","class":"active"}'
    else
      echo '{"text":"","tooltip":"NVIDIA GPU sleeping","class":"suspended"}'
    fi
  '';

  # ---------- VPN (hidden when none connected) ----------
  vpnStatus = pkgs.writeShellScript "vpn-status" ''
    up() { ip -4 addr show "$1" 2>/dev/null | grep -q inet; }
    t=""
    up tailscale0 && t="$t󰖂 Tailscale\n"
    up wt0 && t="$t󰖂 NetBird\n"
    up wg0-mullvad && t="$t󰖂 Mullvad: $(mullvad status 2>/dev/null | head -1)\n"
    if [ -n "$t" ]; then
      printf '{"text":"󰦝","tooltip":"%s","class":"connected"}\n' "''${t%\\n}"
    else
      echo '{"text":""}'
    fi
  '';

  vpnInfo = pkgs.writeShellScript "vpn-info" ''
    echo "== Tailscale =="; tailscale status 2>&1 | head -20; echo
    echo "== NetBird =="; netbird status 2>&1 | head -20; echo
    echo "== Mullvad =="; mullvad status -v 2>&1; echo
    read -rsn1 -p "Press any key to close"
  '';

  # ---------- Typing speed (hidden when idle) ----------
  wpmCounter = pkgs.writeShellScript "wpm-counter" ''
    log="''${XDG_RUNTIME_DIR:-/tmp}/wpm.log"
    : > "$log"
    ${pkgs.libinput}/bin/libinput debug-events 2>/dev/null \
      | ${pkgs.gawk}/bin/awk '/KEYBOARD_KEY/ && /pressed/ { print systime(); fflush() }' >> "$log" &
    trap 'kill $!' EXIT
    while sleep 1; do
      now=$(date +%s)
      count=$(${pkgs.gawk}/bin/awk -v n="$now" '$1 > n - 10' "$log" | wc -l)
      wpm=$(( count * 6 / 5 ))
      if [ "$wpm" -gt 0 ]; then
        printf '{"text":"󰌌 %s wpm"}\n' "$wpm"
      else
        echo '{"text":""}'
      fi
    done
  '';

  # ---------- Music visualizer ----------
  cavaConfig = pkgs.writeText "cava-waybar.conf" ''
    [general]
    bars = 16
    framerate = 30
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

  cavaAwk = pkgs.writeText "cava.awk" ''
    BEGIN { split("▁ ▂ ▃ ▄ ▅ ▆ ▇ █", b, " "); FS = ";" }
    {
      n = 0
      for (i = 1; i <= NF; i++) if ($i != "") n++
      out = ""; nonzero = 0
      for (i = 1; i <= n; i++) {
        v = $i + 0
        if (v > 0) nonzero = 1
        col = (i <= n / 3) ? c1 : ((i <= 2 * n / 3) ? c2 : c3)
        out = out "<span color='#" col "'>" b[v + 1] "</span>"
      }
      print (nonzero ? out : "")
      fflush()
    }
  '';

  visualizer = pkgs.writeShellScript "waybar-cava" ''
    ${pkgs.cava}/bin/cava -p ${cavaConfig} \
      | ${pkgs.gawk}/bin/awk -v c1=${c.base0C} -v c2=${c.base0D} -v c3=${c.base0E} -f ${cavaAwk}
  '';

  # ---------- Media controller popup ----------
  mediaControl = pkgs.writeShellScript "media-control" ''
    pc=${pkgs.playerctl}/bin/playerctl
    rgb() { printf '\033[38;2;%s;%s;%sm' "$1" "$2" "$3"; }
    blue=$(rgb ${c.base0D-rgb-r} ${c.base0D-rgb-g} ${c.base0D-rgb-b})
    cyan=$(rgb ${c.base0C-rgb-r} ${c.base0C-rgb-g} ${c.base0C-rgb-b})
    purple=$(rgb ${c.base0E-rgb-r} ${c.base0E-rgb-g} ${c.base0E-rgb-b})
    grey=$(rgb ${c.base03-rgb-r} ${c.base03-rgb-g} ${c.base03-rgb-b})
    white=$(rgb ${c.base06-rgb-r} ${c.base06-rgb-g} ${c.base06-rgb-b})
    bold=$'\033[1m'; reset=$'\033[0m'
    fmt() { printf '%d:%02d' $(($1 / 60)) $(($1 % 60)); }

    printf '\033[?25l'
    trap 'printf "\033[?25h"' EXIT

        while true; do
      status=$($pc status 2>/dev/null)
      frame=$'\n'
      if [ -z "$status" ]; then
        frame+="   ''${grey}Nothing playing''${reset}"$'\n'
      else
        title=$($pc metadata title 2>/dev/null)
        artist=$($pc metadata artist 2>/dev/null)
        album=$($pc metadata album 2>/dev/null)
        pos=$($pc position 2>/dev/null | cut -d. -f1); pos=''${pos:-0}
        len=$($pc metadata mpris:length 2>/dev/null); len=$(( ''${len:-0} / 1000000 ))
        vol=$($pc volume 2>/dev/null | awk '{printf "%d", $1 * 100}')
        [ "$status" = "Playing" ] && icon="󰏤" || icon="󰐊"

        width=40; filled=0
        [ "$len" -gt 0 ] && filled=$(( pos * width / len ))
        bar="''${cyan}$(printf '%*s' "$filled" "" | sed 's/ /━/g')''${grey}$(printf '%*s' $((width - filled)) "" | sed 's/ /─/g')''${reset}"

        frame+="   ''${bold}''${white}''${title}''${reset}"$'\n'
        frame+="   ''${blue}''${artist}''${reset}"$'\n'
        frame+="   ''${grey}''${album}''${reset}"$'\n\n'
        frame+="   $(fmt "$pos") $bar $(fmt "$len")"$'\n\n'
        frame+="   ''${purple}󰒮   $icon   󰒭''${reset}      ''${grey}󰕾 ''${vol:-?}%''${reset}"$'\n'
      fi
      frame+=$'\n'"   ''${grey}space pause · n/p skip · +/- vol · q quit''${reset}"

      # Jump to the top-left, overwrite each line, then clear anything left below
      printf '\033[H%s\033[J' "''${frame//$'\n'/$'\033[K\n'}"

      read -rsn1 -t 1 key
      case "$key" in
        " ") $pc play-pause ;;
        n) $pc next ;;
        p) $pc previous ;;
        +|=) $pc volume 0.05+ ;;
        -) $pc volume 0.05- ;;
        q) exit 0 ;;
      esac
    done
  '';

  # ---------- Wi-Fi manager in Nord colours ----------
  nmtuiThemed = pkgs.writeShellScript "nmtui-themed" ''
    export NEWT_COLORS='root=white,black window=white,black border=blue,black title=cyan,black button=black,blue actbutton=black,cyan listbox=white,black actlistbox=black,blue actsellistbox=black,cyan entry=white,black checkbox=white,black actcheckbox=black,cyan textbox=white,black'
    exec nmtui
  '';

  # ---------- Power menu ----------
  powerMenu = pkgs.writeShellScript "power-menu" ''
    pkill -x fuzzel && exit 0
    pkill -f -- "--class waybar-popup-"
    choice=$(printf '%s\n' "󰌾  Lock" "󰍃  Log out" "󰤄  Suspend" "󰜉  Restart" "󰐥  Shut down" \
      | fuzzel --dmenu --prompt "" --placeholder "Power" \
          --anchor top-right --x-margin 10 --y-margin 50 --width 18 --lines 5)
    case "$choice" in
      *Lock) hyprlock ;;
      *"Log out") hyprctl dispatch 'hl.dsp.exit()' ;;
      *Suspend) systemctl suspend ;;
      *Restart) systemctl reboot ;;
      *"Shut down") systemctl poweroff ;;
    esac
  '';
in
{
  home.packages = with pkgs; [ wiremix batmon nvtopPackages.full playerctl cava ];

  programs.btop.enable = true;

  programs.waybar = {
    enable = true;

    settings.mainBar = {
      layer = "top";
      position = "top";
      height = 24;
      margin-top = 6;
      margin-left = 10;
      margin-right = 10;

      modules-left = [ "hyprland/workspaces" ];
      modules-center = [ "custom/cava" "pulseaudio" "clock" "battery" "custom/wpm" ];
      modules-right = [
        "custom/gpu" "memory" "power-profiles-daemon" "custom/vpn"
        "network" "tray" "custom/notification" "custom/power"
      ];

      "hyprland/workspaces" = {
        format = "{id} {windows}";
        persistent-workspaces."*" = 5;
        show-special = true;
        window-rewrite-default = "";
        window-rewrite = {
          "class<Alacritty>" = "󰆍";
          "class<zen.*>" = "󰖟";
          "class<firefox>" = "󰈹";
          "class<codium|VSCodium>" = "󰨞";
          "class<steam>" = "󰓓";
          "class<steam_app_.*>" = "󰊴";
          "class<[Ss]potify>" = "󰓇";
          "class<discord|vesktop>" = "󰙯";
          "class<thunar|Thunar>" = "󰉋";
          "class<org.prismlauncher.PrismLauncher>" = "󰍳";
          "class<Bitwarden>" = "󰞀";
          "class<Mullvad VPN>" = "󰦝";
          "class<org.kde.kdeconnect.*>" = "󰄜";
          "class<chromium.*|google-messages>" = "󰍡";
          "class<nvim>" = "";
          "class<waybar-popup-.*>" = "";
          "class<screensaver>" = "";
        };
      };

      "custom/cava" = {
        exec = "${visualizer}";
        format = "{}";
        tooltip = false;
        on-click = popup "media" "${mediaControl}";
      };

      pulseaudio = {
        format = "{icon} {volume}%";
        format-muted = "󰝟 {volume}%";
        format-icons.default = [ "󰕿" "󰖀" "󰕾" ];
        on-click = popup "audio" "${pkgs.wiremix}/bin/wiremix";
        on-click-right = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
      };

      clock = {
        format = "{:%a %b %d  %I:%M %p}";
        tooltip-format = "<tt>{calendar}</tt>";
        calendar = {
          mode = "month";
          format = {
            months = "<span color='#${c.base0D}'><b>{}</b></span>";
            weekdays = "<span color='#${c.base0C}'><b>{}</b></span>";
            today = "<span color='#${c.base08}'><b><u>{}</u></b></span>";
          };
        };
        actions = {
          on-click-right = "mode";
          on-scroll-up = "shift_up";
          on-scroll-down = "shift_down";
        };
      };

      battery = {
        states = { warning = 30; critical = 15; };
        format = "{icon} {capacity}%";
        format-charging = "󰂄 {capacity}%";
        format-plugged = "󰚥 {capacity}%";
        format-icons = [ "󰁺" "󰁼" "󰁾" "󰂀" "󰂂" "󰁹" ];
        tooltip-format = "{timeTo}\n{power}W draw";
        on-click = popup "battery" "${pkgs.batmon}/bin/batmon";
      };

      "custom/wpm" = {
        exec = "${wpmCounter}";
        return-type = "json";
        tooltip = false;
      };

      "custom/gpu" = {
        exec = "${gpuStatus}";
        return-type = "json";
        interval = 5;
        on-click = popup "gpu" "${pkgs.nvtopPackages.full}/bin/nvtop";
      };

      memory = {
        format = "󰍛 {percentage}%";
        interval = 5;
        tooltip-format = "{used:0.1f} GiB / {total:0.1f} GiB used";
        on-click = popup "memory" "btop";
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

      "custom/vpn" = {
        exec = "${vpnStatus}";
        return-type = "json";
        interval = 5;
        on-click = popup "vpn" "${vpnInfo}";
      };

      network = {
        interval = 2;
        format-wifi = "󰖩 {essid}";
        format-ethernet = "󰈀 Wired";
        format-disconnected = "󰖪";
        tooltip-format-wifi = "{essid} ({signalStrength}%)\n󰇚 {bandwidthDownBytes}  󰕒 {bandwidthUpBytes}";
        tooltip-format-ethernet = "{ifname}\n󰇚 {bandwidthDownBytes}  󰕒 {bandwidthUpBytes}";
        on-click = popup "network" "${nmtuiThemed}";
      };

      tray.spacing = 8;

      "custom/notification" = {
        tooltip = false;
        format = "{icon}";
        format-icons = {
          notification = "󰂚<span foreground='#${c.base08}'><sup></sup></span>";
          none = "󰂚";
          dnd-notification = "󰂛<span foreground='#${c.base08}'><sup></sup></span>";
          dnd-none = "󰂛";
          inhibited-notification = "󰂚<span foreground='#${c.base08}'><sup></sup></span>";
          inhibited-none = "󰂚";
          dnd-inhibited-notification = "󰂛<span foreground='#${c.base08}'><sup></sup></span>";
          dnd-inhibited-none = "󰂛";
        };
        return-type = "json";
        exec = "${swayncClient} -swb";
        on-click = "${swayncClient} -t -sw";
        on-click-right = "${swayncClient} -d -sw";
        escape = true;
        restart-interval = 1;
      };

      "custom/power" = {
        format = "󰐥";
        tooltip = false;
        on-click = "${powerMenu}";
      };
    };

    style = ''
      * {
        font-family: "${font}";
        font-size: 14px;
        border: none;
        min-height: 0;
      }

      window#waybar {
        background: alpha(#${c.base00}, 0.8);
        border-radius: 12px;
        color: #${c.base05};
      }

      #workspaces button {
        color: #${c.base04};
        padding: 0 8px;
        border-radius: 8px;
        background: transparent;
      }
      #workspaces button.active { color: #${c.base00}; background: #${c.base0D}; }
      #workspaces button:hover { background: #${c.base02}; color: #${c.base06}; }

      #custom-cava, #pulseaudio, #clock, #battery, #custom-wpm,
      #custom-gpu, #memory, #power-profiles-daemon, #custom-vpn,
      #network, #tray, #custom-notification, #custom-power {
        padding: 0 10px;
      }

      #custom-cava         { letter-spacing: 1px; }
      #pulseaudio          { color: #${c.base0C}; }
      #clock               { color: #${c.base06}; font-weight: bold; }
      #battery             { color: #${c.base0B}; }
      #battery.warning     { color: #${c.base0A}; }
      #battery.critical    { color: #${c.base08}; }
      #custom-wpm          { color: #${c.base0A}; }
      #custom-gpu          { color: #${c.base09}; }
      #memory              { color: #${c.base0E}; }
      #custom-vpn          { color: #${c.base0B}; }
      #network             { color: #${c.base0D}; }
      #custom-notification { color: #${c.base0C}; }
      #custom-power        { color: #${c.base08}; }

      #power-profiles-daemon.performance { color: #${c.base08}; }
      #power-profiles-daemon.balanced    { color: #${c.base0D}; }
      #power-profiles-daemon.power-saver { color: #${c.base0B}; }

      tooltip {
        background: alpha(#${c.base00}, 0.95);
        border: 1px solid #${c.base0D};
        border-radius: 10px;
      }
      tooltip label { color: #${c.base05}; }
    '';
  };

  stylix.targets.waybar.addCss = false;
}