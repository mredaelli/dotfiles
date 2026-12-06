{
  config,
  pkgs,
  lib,
  ...
}:
let
  appPath = "/data/sailed/backend";
  dbUser = "sailed";
  appUrl = "sailed.typish.dev";
  port = "4838";
  ldlib = lib.makeLibraryPath [
    pkgs.stdenv.cc.cc
  ];
in
{

  services.postgresql = {
    enable = true;
    ensureDatabases = [ dbUser ];
    ensureUsers = [
      {
        name = dbUser;
        ensureDBOwnership = true;
        ensureClauses.login = true;
      }
    ];
  };
  systemd.services.sailed = {
    description = "Sailed - Release watcher";
    wantedBy = [ "multi-user.target" ];
    after = [
      "postgresql.target"
      "network.target"
    ];
    serviceConfig = {
      WorkingDirectory = "/app";
      BindReadOnlyPaths = "${appPath}:/app";
      ExecStartPre = [
        "${pkgs.uv}/bin/uv sync"
        "${pkgs.uv}/bin/uv run alembic upgrade head"
      ];
      ExecStart = "${pkgs.uv}/bin/uv run uvicorn app.main:app --reload --host 0.0.0.0 --port $PORT";
      Restart = "always";
      Type = "simple";
      DynamicUser = "yes";
      EnvironmentFile = "/data/sailed/secrets.env";
      RuntimeDirectory = "sailed";
      # RuntimeDirectoryMode="0775";
      Environment = "PATH=/run/sailed/venv/bin LD_LIBRARY_PATH=${ldlib}";
    };
    environment = {
      PORT = port;
      DEBUG = "False";
      DATABASE_URL = "postgresql+asyncpg://${dbUser}:pippo@localhost/${dbUser}";
      APP_URL = "https://${appUrl}";
      UV_PROJECT_ENVIRONMENT = "/run/sailed/venv";
      UV_CACHE_DIR = "/run/sailed/uv_cache";
      UV_PYTHON = "${pkgs.python314}/bin/python";
      SENTRY_DSN = "https://8a65d000952945cdb5b29b9f06fed633@typish.bugsink.com/1";
      SENTRY_ENVIRONMENT = "production";
      VITE_SENTRY_DSN = "https://8a65d000952945cdb5b29b9f06fed633@typish.bugsink.com/1";

    };
  };
  services.nginx = {
    virtualHosts."${appUrl}" =
      let
        ll = ''~ "/.*\.[0-9a-fA-F]{64}\..*"'';
        headers = ''
          add_header X-Frame-Options "SAMEORIGIN";
          add_header X-XSS-Protection "1; mode=block";

          # in meta tag
          #add_header Content-Security-Policy "default-src 'self'; script-src 'self' https://cloud.umami.is/script.js 'wasm-unsafe-eval' 'unsafe-eval'; img-src 'self'; form-action 'none'; base-uri 'self'; connect-src 'self' https://api-gateway.umami.dev/api/send;";
          add_header Referrer-Policy "same-origin";
          add_header X-Content-Type-Options nosniff;
          add_header Strict-Transport-Security 'max-age=31536000; includeSubDomains; preload';
          add_header Server-Timing "total;dur=$request_time";
        '';
      in
      {
        enableACME = true;
        forceSSL = true;
        root = "/data/sailed/frontend";
        # kTLS = true; # its ssl_conf_command would drop the http-level PQ Groups line
        extraConfig = ''
          # limit_conn addr_poetry 50;

          ##buffer policy
          client_body_buffer_size 1K;
          client_header_buffer_size 1k;
          large_client_header_buffers 2 1k;
          ##end buffer policy

          client_max_body_size 1k;
          client_body_timeout 5s;
          client_header_timeout 5s;
          charset UTF-8;
          ${headers}
          add_header Cache-Control "no-cache, private";

        '';
        locations."/api/" = {
          proxyPass = "http://localhost:${port}/api/";
          extraConfig = ''
              ${headers}
              add_header Cache-Control "no-cache, private";
            if ($request_method !~ ^(GET|HEAD|POST|DELETE)$ )
            {
               return 405;
            }
          '';
        };
        locations."/" = {
          extraConfig = ''
            try_files $uri $uri.html $uri/ =404;
            if ($request_method !~ ^(GET|HEAD)$ )
            {
               return 405;
            }
          '';
        };
        locations.${ll} = {
          extraConfig = ''
            ${headers}
            add_header Cache-Control "public, max-age=31536000";
          '';
        };
      };
  };
}
