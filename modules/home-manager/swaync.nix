{ pkgs, ... }:

{
  services.swaync = {
    enable = true;
    settings = {
      positionX = "right";
      positionY = "top";
      control-center-margin-top = 10;
      control-center-margin-right = 10;
      control-center-width = 400;
      notification-window-width = 400;
      widgets = [ "title" "dnd" "mpris" "notifications" ];
    };
  };

  home.packages = [ pkgs.libnotify ];  # notify-send, for testing
}