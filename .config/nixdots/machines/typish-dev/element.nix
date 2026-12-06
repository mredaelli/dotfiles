{
  config,
  pkgs,
  lib,
  ...
}:
let
  hs = "maotrix.typish.dev";
in
{
  services.nginx = {
    enable = true;
    virtualHosts."elemao.typish.dev" = {
      # bind to the tailnet only
      enableACME = true;
      forceSSL = true;
      extraConfig = lib.mkBefore ''
        if ($ts_deny) { return 403; }
      '';
      root = pkgs.element-web.override {
        conf = {
          default_server_config."m.homeserver" = {
            base_url = "https://${hs}";
            server_name = hs;
          };
          disable_custom_urls = true; # lock it to your server
          brand = "typish";
          default_theme = "dark";
        };
      };
    };
  };
}
