{ config, lib, ... }:
let
  # PQ-hybrid SSH host keys pinned in the repo: keys/hosts/<hostname>.pub
  # (fetch over an already-trusted connection:
  #   ssh <host> cat /etc/ssh/ssh_host_mldsa44_ed25519_key.pub > keys/hosts/<host>.pub)
  hostKeyDir = ../keys/hosts;
  # Names each machine is reached by, besides <name> and <name>.ts.typish.io.
  hostAliases = {
    stella = [
      "stella.typish.io"
      "100.96.0.1"
    ];
    salsiccia = [ "typish.io" ];
    orual = [ "192.168.0.75" ];
  };
  pinnedHosts = lib.mapAttrs' (
    file: _: lib.nameValuePair (lib.removeSuffix ".pub" file) (hostKeyDir + "/${file}")
  ) (
    lib.filterAttrs (f: t: t == "regular" && lib.hasSuffix ".pub" f) (
      # Missing on a host whose checkout lacks keys/: pin nothing rather than fail.
      if builtins.pathExists hostKeyDir then builtins.readDir hostKeyDir else { }
    )
  );
  namesFor = h: [
    h
    "${h}.ts.typish.io"
  ] ++ (hostAliases.${h} or [ ]);
  pinnedNames = lib.concatMap namesFor (lib.attrNames pinnedHosts);
  pqOnly = config.my.ssh.pqOnly;
  baseConfig = {
    allowUnfree = true;
  };
  micasa-flake = builtins.getFlake "github:micasa-dev/micasa";
  llm-agents-flake = builtins.getFlake "github:numtide/llm-agents.nix";
in
{
  nix = {
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 10d";
    };
    settings = {
      auto-optimise-store = true;
      experimental-features = [
        "nix-command"
        "flakes"
        "configurable-impure-env"
      ];
      trusted-users = [
        "root"
        "turing"
      ];
      extra-substituters = [ "https://cache.numtide.com" ];
      extra-trusted-public-keys = [
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      ];
    };
  };

  documentation = {
    doc.enable = false;
    info.enable = false;
  };

  i18n.supportedLocales = [
    "en_US.UTF-8/UTF-8"
    "it_IT.UTF-8/UTF-8"
  ];

  imports = [
    ../cachix.nix
    {
      # Flip to true (per host or here) if a practical Ed25519 break is announced.
      # Before doing so on stella: move gitolite keydir/ and the silverbullet-sync key to mldsa.
      options.my.ssh.pqOnly = lib.mkEnableOption "PQ-hybrid (ML-DSA) only SSH host key and user authentication";
    }
  ];

  nixpkgs.overlays = [
    (
      self: super: with super; {
        # spotifyd = super.spotifyd.override { withMpris = true; };
      }
    )
    # Steam's 32-bit support pulls a 32-bit pipewire whose scons-based audio
    # backends (ffado/roc/spandsp) transitively build numpy -> openblas for
    # i686-linux. That openblas build hangs forever in its check phase on
    # i686 (zblat3 deadlock), which is upstream issue NixOS/nixpkgs#534670,
    # fixed by NixOS/nixpkgs#534770 (merged 2026-06-24). Our channel snapshot
    # predates that merge, so apply the same fix until the channel catches up:
    # skip the broken test suite on the i686 openblas build.
    (self: super: {
      pkgsi686Linux = super.pkgsi686Linux.extend (
        s: o: {
          openblas = o.openblas.overrideAttrs (_: {
            doCheck = false;
          });
        }
      );
    })
  ];
  nixpkgs.config = baseConfig // {
    allowUnfree = true;
    android_sdk.accept_license = true;
    permittedInsecurePackages = [
      "firefox-esr-140-bin-unwrapped-140.17.0esr"
    ];
    packageOverrides =
      let
        unstable = import <nixos-unstable> { config = baseConfig; };
      in
      pkgs: {
        inherit unstable;
        jre = pkgs.jdk11;
        fenix = import (fetchTarball "https://github.com/nix-community/fenix/archive/main.tar.gz") { };
        micasa = micasa-flake.packages.${pkgs.stdenv.hostPlatform.system}.default;
        llm-agents = llm-agents-flake.packages.${pkgs.stdenv.hostPlatform.system};
        yazi = unstable.yazi;
      };
  };

  console.useXkbConfig = true;

  time.timeZone = "Europe/Rome";

  # Client: trust only the pinned PQ-hybrid key for our own machines (a forged
  # ed25519 signature can't impersonate them); prefer it everywhere else.
  programs.ssh.knownHosts = lib.mapAttrs' (
    h: f:
    lib.nameValuePair "${h}-mldsa" {
      hostNames = namesFor h;
      publicKeyFile = f;
    }
  ) pinnedHosts;
  programs.ssh.extraConfig =
    lib.optionalString (pinnedNames != [ ]) ''
      Match host ${lib.concatStringsSep "," pinnedNames}
        HostKeyAlgorithms ssh-mldsa44-ed25519
      Match all
    ''
    + ''
      HostKeyAlgorithms ^ssh-mldsa44-ed25519
    '';

  security.sudo.wheelNeedsPassword = false;

  services = {
    openssh = {
      enable = true;
      # No RSA host key: assume RSA signatures are forgeable.
      hostKeys = [
        {
          type = "mldsa44-ed25519";
          path = "/etc/ssh/ssh_host_mldsa44_ed25519_key";
        }
      ]
      ++ lib.optional (!pqOnly) {
        type = "ed25519";
        path = "/etc/ssh/ssh_host_ed25519_key";
      };
      settings = {
        PasswordAuthentication = false;
        PermitRootLogin = "no";
        # Post-quantum hybrid key exchange only (harvest-now-decrypt-later).
        KexAlgorithms = [
          "mlkem768x25519-sha256"
          "sntrup761x25519-sha512"
          "sntrup761x25519-sha512@openssh.com"
        ];
        # 256-bit symmetric only (CIRG: use the highest security level available).
        Ciphers = [
          "aes256-gcm@openssh.com"
          "chacha20-poly1305@openssh.com"
        ];
        Macs = [ "hmac-sha2-512-etm@openssh.com" ];
        # No RSA signatures. ed25519 still allowed alongside ML-DSA unless my.ssh.pqOnly.
        # (Strings, not lists: the NixOS module only comma-joins a few keys.)
        HostKeyAlgorithms = if pqOnly then "ssh-mldsa44-ed25519" else "ssh-mldsa44-ed25519,ssh-ed25519";
        PubkeyAcceptedAlgorithms =
          if pqOnly then
            "ssh-mldsa44-ed25519"
          else
            "ssh-mldsa44-ed25519,ssh-ed25519,sk-ssh-ed25519@openssh.com";
        AcceptEnv = [
          "VTE_VERSION"
          "TERM"
          "COLORTERM"
          "TERMPROGRAM"
        ];
      };
    };
    sanoid = {
      templates.safe = {
        hourly = 12;
        daily = 10;
        monthly = 2;
        autoprune = true;
        autosnap = true;
      };
    };
  };
}
