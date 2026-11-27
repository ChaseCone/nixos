{ pkgs, ... }:

{
  services.mako.enable = true;

  home.packages = [ pkgs.libnotify ]; 
}
