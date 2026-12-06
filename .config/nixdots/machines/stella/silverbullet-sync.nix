    { config, pkgs, ... }:
let
  space = config.services.silverbullet.spaceDir;
  key = "/data/silverbullet/id_ed25519";
in {
  systemd.tmpfiles.rules = [
    "d /data/silverbullet/ 0700 silverbullet silverbullet -"
  ];
  programs.ssh.knownHosts.stella = {
    hostNames = [ "stella" ];
    publicKey = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAdpmyMOmp2ezNhHrqCzh/yZJDFmt+tAS6fJlCJSOjlhxRQaZB6YfkMhJhIkJKGykgXTkvOcAFQcW+BShaA45MSO+KDYdyo3ODkHLjtRCPQffWHMzvhMgsUFxwv3t5awHgwPcAr9bLJ+SIuu0H+n040Mhfb/3dtoNuZw2+skn2Vz0vRwrOje/BoPjStoFbrQweM1SJKfU5WaDFOU02yVWU2jpP++RJdq4sTlDDsjvl01AZ+X4Wx5VAYaEdF0qf5BqvkvJVaqqgMa8QGX3e+f4QUxdu97tB3GUGOpOrQQ48CDK9n9gMQAWFgSKb5ksgPKzuOFbHuW7E2jsSNI4q+4sxi9JxsPRXjY/2pjOVMAECIVvvxI9lPOQQfATopRgvi6WwMsdnVzov4Rpfo6xC4u7hS4syPK9fYSnI1Yy+2boA3zSgwDx6O3CeuAmY8KUKMxpDM8IhO+ErFotLbI3Pp8Gq1AfBfPWEGU9uhh2SomVSNBoIBgeX7JLX0Ddrbk5T2qqUmA3eEcF4StrukrHN88EnU89VHTMqwYHXjbjryYqsOBbnVmB0zSngQqoLtl3XETP1ZN0A1oT9/6q2NgZ3/ztkxuqfFYzbPo7jhlpVm5NfhKVQ4Ro4sON+8dO+hFUBMt5LoZxRwt1HWKeoP89G3BTzF3Ywcay1fZANIcAcHZyDqpCMZRQOdIvTxIutSFI+Lk0ONXlEncayZ+JPheHzaEvUctaznazAYYHh+5Y03vJgOv+lC4ctHQBWxGJbBWkmhiZsbCthwL2UA0MwsDB8LAnD85bUeOA7xW4/whl3N6oR8SKuT8V+ymrIKXnR9X0Nqmni///pl1+NxKTsv8pnhp5/YHQljxlMyK0D531QM/C6Lqiw1nXxbo/D/1YPRjyQOxJTtlfYaIQg0NSVyce3oNRZQDwqjye2WNee7yNQ+BCSVS3EDQ2Tzbm9bHz7Y9YpFfsVriI6D14MGeRJaCEiEWLzgbxA9JXKQTRQTMgpS/bcx3Vf48kIOjYyyyaXxEh4SOPcORUAN68oT/S4JZD/aL50RXuUQmYlBX8SqiAhWYKyE2C8EbV5hVG/+zIR788lYKtzwoxZhzuwyWG/87zf+TAPqniNdjHW/kXAXz3yjb//cHBwNITUNcB7dVlp5osqz03DeaUFtDdxHvZppyc3t4pHKgJfH2/ldjBAAkShltwOajNOXIzyeXanfL4JAl2/MsXMxWuSNtd8bfyUp9ZOx9ABAQkUMxYPeV15KAvKaaMpQeY4Wki1Q4B9jd/TaOej8GHVngnwWYPnK1Jk+ysD3O0A/AvzK/te7Sj3WDPx60YZWYgacrWQBqExZRHIhtV34anfne/s1cGtT6nFwgOOudSQ4wgOBlS8WBp4rNuQ17zEwgoeiq4uskHSbu2MKPXqQASST2BDFgw2isIFSg5YttLWXs4Xv4+M5hnGQ+GGlKwcZHl3LGwaEdoJes4KvTFqzt/+DJ1ElbdwC9DlvLEYh3RLnEKgKW2q+imIs5qwvW7GZAhZfjivtEH/VTfBjTPIILVFUpHjKzViVEoBYQJaT/KyN0Vp4WNeOZeDMEnHCotKbxkFMXuhuDO3CQb+QADqy/g7B2KcaWn/kLZSgptc7ZCMNBAXSffPXgevQvKZJcCUkmNe+no1Y8TpQ/aNFqBwrgP9U1crOEPmfR6TwjX+jmqDZEwKa63ZwNRvBCndP9DdPFC4apBYF1+/JMm8euThP4gz70QrGDMQdSLSLnHuXKQIQws8r9v1uQR4t796qAn1NY4w/HkNV3VMvcvTc0wHRfI6 root@stella";
  };

  systemd.services.silverbullet-git-sync = {
    path = [ pkgs.git pkgs.openssh ];
    serviceConfig = {
      Type = "oneshot";
      User = "silverbullet";
      Group = "silverbullet";
      WorkingDirectory = space;
      Environment = [
        "HOME=/data/silverbullet"
        "GIT_SSH_COMMAND='ssh -i ${key} -o IdentitiesOnly=yes'"
        "GIT_AUTHOR_NAME=silverbullet" "GIT_AUTHOR_EMAIL=silverbullet@stella"
        "GIT_COMMITTER_NAME=silverbullet" "GIT_COMMITTER_EMAIL=silverbullet@stella"
      ];
      ExecStart = pkgs.writeShellScript "sb-git-sync" ''
        set -euo pipefail
        git add -A
        git diff --cached --quiet || git commit -m "snapshot $(date -Is)"
        git pull --rebase --autostash
        git push
      '';
    };
  };

  systemd.timers.silverbullet-git-sync = {
    wantedBy = [ "timers.target" ];
    timerConfig = { OnBootSec = "2m"; OnUnitActiveSec = "5m"; Persistent = true; };
  };
}

