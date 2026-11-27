{ config, pkgs, ... }:
let
  c = config.lib.stylix.colors;
  font = config.stylix.fonts.sansSerif.name;
  rgb = n: "${c."${n}-rgb-r"}, ${c."${n}-rgb-g"}, ${c."${n}-rgb-b"}";
  card = ".notification-row .notification-background .notification";
  noti = "${card} .notification-default-action .notification-content";
in
{
  services.swaync = {
    enable = true;
    settings = {
      positionX = "right";
      positionY = "top";
      control-center-margin-top = 10;
      control-center-margin-right = 10;
      control-center-margin-bottom = 10;
      control-center-width = 420;
      notification-window-width = 400;
      fit-to-screen = false;
      control-center-height = 600;
      widgets = [ "title" "dnd" "mpris" "notifications" ];
      widget-config = {
        title = { text = "Notifications"; clear-all-button = true; button-text = "Clear"; };
        dnd.text = "Do Not Disturb";
        mpris.image-size = 64;
        notifications = { };
      };
    };

    style = ''
      :root {
        --cc-bg: rgba(${rgb "base00"}, 0.85);
        --noti-border-color: #${c.base02};
        --noti-bg: ${rgb "base01"};
        --noti-bg-alpha: 0.95;
        --noti-bg-darker: #${c.base00};
        --noti-bg-hover: #${c.base02};
        --noti-bg-focus: transparent;
        --noti-close-bg: #${c.base08};
        --noti-close-bg-hover: #${c.base0A};
        --text-color: #${c.base05};
        --text-color-disabled: #${c.base03};
        --bg-selected: #${c.base0D};
        --border-radius: 12px;
        --font-size-summary: 15px;
        --font-size-body: 13px;
      }

      * { font-family: "${font}"; }

      /* Panel: blue-to-purple outline */
      .control-center {
        border: 2px solid alpha(#${c.base0E}, 0.6);
        border-radius: 16px;
      }

      .notification-group,
      .notification-row,
      .notification-row:focus,
      .notification-row:hover { background: transparent; }

      /* Cards: subtle blue/purple tint + coloured accent stripe */
      ${card} {
        margin: 4px 0;
        background-color: #${c.base01};
        background-image: linear-gradient(135deg, alpha(#${c.base0D}, 0.22), alpha(#${c.base0E}, 0.10));
        border: 1px solid alpha(#${c.base0D}, 0.35);
        border-left: 4px solid #${c.base0D};
      }
      ${card}.low {
        border-left-color: #${c.base0C};
        background-image: linear-gradient(135deg, alpha(#${c.base0C}, 0.18), alpha(#${c.base0B}, 0.08));
      }
      ${card}.critical {
        border-color: alpha(#${c.base08}, 0.5);
        border-left-color: #${c.base08};
        background-image: linear-gradient(135deg, alpha(#${c.base08}, 0.25), alpha(#${c.base09}, 0.10));
      }

      ${noti} { padding: 12px 16px; }

      ${noti} .summary { color: #${c.base0D}; font-weight: bold; }
      ${card}.critical .notification-default-action .notification-content .summary { color: #${c.base08}; }
      ${noti} .time    { color: #${c.base0C}; font-weight: normal; font-size: 12px; }
      ${noti} .body    { color: #${c.base05}; }

      .close-button { color: #${c.base00}; }

      /* Header */
      .widget-title > label { color: #${c.base0E}; font-size: 22px; font-weight: bold; }
      .widget-title > button {
        background: #${c.base0D}; color: #${c.base00};
        border: none; border-radius: 8px; padding: 4px 14px; font-weight: bold;
      }
      .widget-title > button:hover { background: #${c.base0C}; }

      .widget-dnd > label { color: #${c.base05}; }
      .widget-dnd > switch { background: #${c.base02}; border: none; }
      .widget-dnd > switch:checked { background: #${c.base0E}; }

      /* Media player */
      .widget-mpris-player {
        border-radius: 12px;
        background-color: #${c.base01};
        background-image: linear-gradient(135deg, alpha(#${c.base0E}, 0.25), alpha(#${c.base0D}, 0.10));
      }
    '';
  };

  stylix.targets.swaync.enable = false;
  home.packages = [ pkgs.libnotify ];
}