{ inputs, ... }:

let
  # Zen's launcher file name (check with:
  # ls /etc/profiles/per-user/$USER/share/applications | grep -i zen)
  browser = "zen-beta.desktop";
in
{
  imports = [ inputs.zen-browser.homeModules.beta ];

  programs.zen-browser = {
    enable = true;
    profiles.default = {
      id = 0;
      isDefault = true;
    };
  };

  # Nord theming (Stylix needs to know the profile name)
  stylix.targets.zen-browser.profileNames = [ "default" ];

  # Default browser for links, web pages and downloads opened from other apps
  xdg.mimeApps.defaultApplications = {
    "text/html" = browser;
    "x-scheme-handler/http" = browser;
    "x-scheme-handler/https" = browser;
    "x-scheme-handler/about" = browser;
    "x-scheme-handler/unknown" = browser;
    "application/xhtml+xml" = browser;
    "application/pdf" = browser;
  };

  # For terminal tools that open URLs
  home.sessionVariables.BROWSER = "zen-beta";
}