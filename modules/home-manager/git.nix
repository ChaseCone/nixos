{ ... }:

{
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Chase";
        email = "102162466+ChaseCone@users.noreply.github.com";   # see note below
      };
      init.defaultBranch = "main";
      pull.rebase = true;
    };
  };

  # GitHub CLI: browser login, and acts as git's credential helper for GitHub
  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
    settings.git_protocol = "https";
  };
}