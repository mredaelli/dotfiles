{
  config,
  pkgs,
  lib,
  ...
}:
let
  headscalePrefix = "100.96.0.0/16";
in
{
  networking.hosts = {
    "100.96.0.1" = [ "maotrix.typish.dev" ];
  };

  services.nginx = {
    commonHttpConfig = ''
      geo $ts_client {
        default 0;
        ${headscalePrefix} 1;
        127.0.0.1/32 1;
      }
      map "$ts_client:$host:$request_uri" $ts_deny {
        default 0;
        "~^0:[^:]+:/\.well-known/acme-challenge/[A-Za-z0-9_-]+$" 0;
        "~^0:elemao\.typish\.dev:/" 1;
      }
    '';
  };
}
