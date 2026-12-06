{
  lib,
  config,
  pkgs,
  ...
}:
{
  security.acme = {
    defaults.email = "massimo.acme@typish.io";
    acceptTerms = true;
    # P-256 deprecated (Chrome/Edge distrust P-256 CAs from 2027-03-15; LE recommends P-384).
    defaults.keyType = "ec384";
  };

  my.wireguardRestrict.enable = true;

  services.nginx = {
    enable = true;

    recommendedProxySettings = true;
    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedTlsSettings = true;

    appendHttpConfig = ''
      # Overrides recommendedTlsSettings' Groups (last one wins): PQ hybrids first, no P-256.
      ssl_conf_command Groups "SecP384r1MLKEM1024:X25519MLKEM768:P-384:X25519";
      limit_conn_zone $binary_remote_addr zone=addr_poetry:10m;
    '';
  };

}
