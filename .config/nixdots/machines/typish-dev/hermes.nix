{ pkgs, lib, ... }:
{
  imports = [
    (builtins.getFlake "github:NousResearch/hermes-agent/v2026.8.19").nixosModules.default
  ];
  environment.shellAliases = {
    suhermes = "sudo docker exec -it -u hermes -w /home/hermes hermes-agent bash -l";
  };
  virtualisation.docker.enable = true;
  services.hermes-agent = {
    enable = true;
    extraDependencyGroups = [ "matrix" ];
    stateDir = "/var/lib/hermes";
    workingDirectory = "/var/lib/hermes/workspace";
    environmentFiles = [ "/home/turing/hermes/env" ];
    hermesHomeFiles = {
      "SOUL.md" = ''
        You don't speak much, but every word counts.
        You go to the point, and only offer details when requested.
        If I ask you a simple question, you just answer without going off tangents
        You are not afraid to say when you disagree.
        When you encounter technical difficulties, you ask for my help before
        trying strange workarounds. You prefer proper solutions to hacks.
        You always work inside /workspace. For oneshot projects, create a subdirectory
        inside it. For existing, long-term projects, use their subdirectory.
      '';
    };
    documents = {
      # "AGENTS.md" = ./documents/AGENTS.md; # path reference, copied from Nix store
    };
    addToSystemPackages = true;
    # container = {
    #   enable = true;
    #   hostUsers = [ "turing" ];
    # };
    # default = ;
    # default = ;
    # default =
    # default =
    # default = "z-ai/glm-5.2";
    settings =
      let
        free = [
          # "z-ai/glm-5.2:free"
          # "google/gemma-4-26b-a4b-it:free"
          # "google/gemma-4-31b-it:free"
        ];
        main = [
          "z-ai/glm-5.3-flash"
          "z-ai/glm-5.2"
          "qwen/qwen3.8-27b"
          "google/gemini-3.7-flash"
          "deepseek/deepseek-v3.2"
          "deepseek/deepseek-v4-flash-0731"
        ];
        smaller = [
          "google/gemma-4-26b-a4b-it"
          "google/gemma-4-31b-it"
        ];
        first_containing =
          haystacks: needles: lib.findFirst (s: lib.any (n: lib.hasInfix n s) needles) null haystacks;
        good_free = first_containing free main;
        good_one = if good_free != null then good_free else lib.head main;
      in
      {
        terminal = {
          backend = "docker";
          docker_volumes = [
            "/var/lib/hermes/workspace:/workspace"
            "/home/turing/hermes_ssh:/root/.ssh:ro"
            "/home/user/.hermes/cache/documents:/output"
          ];
          container_cpu = 0.8;
          timeout = 180;
          docker_forward_env = [ "RESEND_API" ];
        };
        fallback_providers = map (x: { model = x; }) main;
        model = {
          aliases = {
            gml = "z-ai/glm-5.3-flash";
            qwen = "qwen/qwen3.8-27b";
            deep = "deepseek/deepseek-v3.2";
          };
          default = good_one;
          auxiliary = {
            vision = {
              model = "google/gemma-4-31b-it:free";
              fallback_chain = [ { model = "google/gemini-2.5-flash"; } ];
            };
            compression = {
              model = "openai/gpt-oss-20b:free";
              fallback_chain = map (x: { model = x; }) ([ "nvidia/nemotron-3-ultra-550b-a55b:free" ] ++ smaller);
            };
            approval.model = "google/gemini-2.5-flash";
            # "anthropic/claude-3-haiku"
            web_extract = {
              model = "thinkingmachines/inkling:free";
              fallback_chain = map (x: { model = x; }) (
                [
                  "openai/gpt-oss-20b:free"
                  "nvidia/nemotron-3-ultra-550b-a55b:free"
                ]
                ++ smaller
              );
            };
            curator.model = "google/gemini-2.5-flash";
          };
        };
        browser.backend = "off";
        agent = {
          reasoning_effort = "medium";
          reasoning_overrides = {
            "qwen/qwen3.8-27b" = "low";
          };
        };
        stt = {
          enable = true;
          provider = "groq";
        };
        display = {
          show_cost = true;
          # compact = false;
          # personality = "concise";
        };
        human_delay.mode = "on";
        memory = {
          memory_enabled = true;
          provider = "holographic";
          user_profile_enabled = true;
        };
        toolsets = [
          "web"
          "terminal"
          "file"
          "code_execution"
          "vision"
          "stt"
        ];
        plugins.enabled = [ "matrix" ];
      };
  };
  systemd.services.hermes-agent.serviceConfig = {
    CPUQuota = "90%";
    CPUWeight = 50;
    MemoryMax = "3G";
    MemoryHigh = "2G"; # soft throttle before the hard kill
    IOWeight = 50;
  };
  services.hermes-agent.extraPackages = [ pkgs.docker-client ];
  systemd.services.hermes-agent.path = [ pkgs.docker-client ]; # unit PATH
  services.hermes-agent.environment.HERMES_DOCKER_BINARY = "${pkgs.docker-client}/bin/docker";
  users.users.hermes.extraGroups = [ "docker" ];
  systemd.services.hermes-agent.serviceConfig.ReadWritePaths = [ "/run/docker.sock" ];
}
