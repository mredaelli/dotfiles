{ pkgs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/common_settings.nix
    ../../modules/server.nix
    ../../modules/user.nix
    ../../modules/nginx_http2.nix

    ./nginx.nix
    ./dedications.nix
    ./poetry.nix
    ./releasewatch.nix
    ./hermes.nix
    ./element.nix
    ./wireguard.nix
  ];

  boot.tmp.cleanOnBoot = true;
  boot.blacklistedKernelModules = [ "algif_aead" ];
  services.tailscale = {
    enable = true;
    useRoutingFeatures = "server";
    extraSetFlags = [ "--advertise-exit-node" ];
  };

  networking = {
    hostName = "typish-dev";
    domain = "subnet12182020.vcn12182020.oraclevcn.com";
    firewall.allowedTCPPorts = [
      22
      80
      443
    ];
  };
  nix.settings.allowed-users = [ "@wheel" ];
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  system.autoUpgrade.enable = true;

  services.openssh.enable = true;
  users.users.turing = {
    openssh.authorizedKeys.keys = [
      "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAlkTONIzW6f0DHUhp1izsTrhKVuC42JSDddNxtPzx6mZe1ok6Yry1sjw4M921toJDlsnkIWZilqdIsAV52ZQkiPNM1s4kQ+1miuUhEoyNptC3T6ANJlre+x4wcnxtZxvKriu0rQhrCGIQkcmQWmFoKSuMvPqcyn/zcmu55ZuKhaeiB3FKW+pUOfB7X4SMy2MYEyPAnJYY3ipC9No9DkgSgaIzB5j3QUgE2e8YtUhjljVwyimtfyNGBzG4l86+P0LgGfja9lMfolVMqfFQmu0bfWiMAn1PCKoKqa90nbvSrQZ9O0RwGr+4VpsrOnLdbf4C4utrBa9f3S9t2Foch3fr5rca7y/PX80jNbGUlxRMMWiN6vshCIc5PgU0NspAS7dWxZcBTihSpKfVjasUsAjT10lhIXlq723xe8Ki6IihDUzHcihrhLNira1A1iXmj6J/7UQZnU3H+UNjJYnbJ+JG73sH7p4CxcO434HsXwj/gmmWKnG6xWDTzEvss2eirIV3dMRez1F4+nHUWmWcAbwo2ZfwKo/JUGQRwP7WqGqrhVVSsXgJsrAssLkrxWyEtfJuxF4y6+ytKOklIZncXp0VUn2MKb7FNVZ8htYrMbK35lH+srb8/pfh1Mvywc+LfWW0u4lXsOXsB6MW2jsQIfHodUBB1IVt+IhhpQltlvQbFhblj8WLtTq6ZsLRetMR7uxEkTMaC9Q0OPRHNFLzNOl2vrjX/ZNDS9sXfRuS9uYm3NTDLttKKYIfr88gqySrWf8iyFVpfwl3GW+VSWqijn4QR4pjG3XYUfqQ3oPGXU0Jb4MOx95F+qZXXKOOJSfWTDGXqggL17GKeBWheuF/fIaI7QkLw5Hkmhc9ZdOpFND/mnI2NTvMnsfFBTGk8iibrJnqO+J9+K4BnAmdUlkfe3rOtZA7c4WDar3NbptfkITmzzY/gN0eQuZ5jZuTOf0uttsZXSSMph9sQg5nweEndtOKJVNBTZHwRrpLrXXVaQ0Ltv+tiSTGt6MQKCLRVRC7W3kANuISd0ekMO+b3dh1HRQKRWcSZLZIyx0oWE8Xy+b3yjOuAmKHeGB/poRygK4/FroINMsX7kIdI1SVt583folGScyx//FFq1nAWZ+p1Q9e/9yd8Ct7tlpHW0a1XXJw1cqMcehM/ozO/o9oGemC9Il2N6AHiYNy6kcsGcigVVp9VzSlrzhH+tDqtVHLeHFGHISsYgJxaAolEyGag1sdx10q4GzxrlQp8wcipcSluexXepBLw7SSCKoE+9XIzNtn/acR1iMhUW9D08vArI/qObuJU0eYGKlA06TOrMG3mimGN6WdekLlZRJ+g00t+7Ox8FMp1N+3euK1LCOV3Gt6YYO7Otj+KZnlgF39tBsblRiGrBg/nxdUq/i4G9P2cAxhMtUzBwz177jGp7CYVUVJENYrkkUbApfvZjvbvGUsmAoFR0Wy94zWUm92iSOBGWpvyky7Xe61puzanUisZH/xzV5vPsCF8ky8mB+t7nm9jPfOjyIzZeGxiAV+XkyYhzbSMRPZcoPRbX//f98EyLIxmtyI4sBMHsjXs7ivHKMxNRyemt/IimrWks5S9whSWxDppBeUo3YVLUCQUJ2NfWXz9sAnEI88IneeHrp3zHMuGQYKNqkdhBzhfFSHWeXFNiQpm8X12i7bUUGIYq7QK56veAeuq6danjL/cNAWAtZfXkAfEefbzn6+vH4RnT4wgOfBfYUPQo50KcOhG5a3mN8/GkmcCcmDUEgGr+j69+AAaIcJUoV5kR0tWgYBWVIUETYeoYdk turing@gimli"
    ];
  };

  system.stateVersion = "23.11";
}
