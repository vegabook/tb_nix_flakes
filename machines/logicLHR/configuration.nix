# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).


{ config, pkgs, ... }:

# all unused for now
let 
  username = builtins.getEnv "USER"; #
  hostname = builtins.getEnv "HOSTNAME";
  homeDirectory = builtins.getEnv "HOME";
in
  

{

  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];

  # Bootloader.
  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/vda";
  boot.loader.grub.useOSProber = true;


  networking.hostName = "logicLHR"; # Define your hostname. ## NOTE change for other systems
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  # time.timeZone = "America/New_York"; ## NOTE change for other systems
  services.automatic-timezoned.enable = true;

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  # enable nix flakes
  nix.settings.experimental-features = ["nix-command" "flakes"];

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  services.postgresql = {
    enable = true;
    package = pkgs.postgresql_17;
  };

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.tbrowne = {
    isNormalUser = true;
    description = "Thomas Browne";
    extraGroups = [ "networkmanager" "wheel" ];
    packages = with pkgs; [];
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;


  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    neovim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    tmux
    home-manager
    htop
    git
    gcc
    gnumake
    gcc
    libiconv
    autoconf
    automake
    libtool
    zoxide
    weechat
    nostr-rs-relay
    awscli2
    ssm-session-manager-plugin
  ];

  programs.bash.promptInit =  ''

    PS1="\[\033[1;31m\][\[\e]0;\u@\h: \w\a\]\u@\h:\w] \[\033[0m\]💂 "

  '';

  programs.bash.shellAliases = {
    sudo="sudo ";
    l="ls -alh";
    ll="ls -l";
    ls="ls --color=tty";
    vim="nvim";
  };


  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # Key-only logins (root included, via the default prohibit-password), and
  # post-quantum hybrid key exchange only. Keyboard-interactive is PAM password auth.
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      KexAlgorithms = [
        "mlkem768x25519-sha256"
        "sntrup761x25519-sha512"
        "sntrup761x25519-sha512@openssh.com"
      ];
    };
  };

  services.fail2ban = {
    enable = true;
    maxretry = 5; # Observe 5 violations before banning an IP
    bantime = "12h"; # Set bantime to one day
  };

  services.caddy = {
    enable = true;
    # Secrets kept out of this (public) repo, as {$VAR} placeholders below:
    # DEV_AUTH_HASH, the dev and viz sites' password hash, in single quotes
    environmentFile = "/home/tbrowne/.config/acyclic_research/caddy.env";

    virtualHosts = {

      # /markets, the analyses, is suprabonds_prod's too, behind the
      # dev.acyclicresearch.org password
      "suprabonds.org" = {
        hostName = "suprabonds.org";
        extraConfig = ''
          redir /markets /markets/
          handle /markets/* {
            basic_auth {
              tbrowne {$DEV_AUTH_HASH}
            }
            reverse_proxy http://127.0.0.1:4001
          }
          handle {
            reverse_proxy http://127.0.0.1:4001
          }
        '';
      };

      "suprabonds.com" = {
        hostName = "suprabonds.com";
        serverAliases = [ "www.suprabonds.com" "www.suprabonds.org" ];
        extraConfig = ''
          redir https://suprabonds.org{uri} permanent
        '';
      };

      # supraviz's old home
      "viz.suprabonds.org" = {
        hostName = "viz.suprabonds.org";
        extraConfig = ''
          redir https://suprabonds.org/markets{uri} permanent
        '';
      };

      # The public site: the production build (acyclic_research_prod)
      "acyclicresearch.org" = {
        hostName = "acyclicresearch.org";
        extraConfig = ''
          reverse_proxy http://127.0.0.1:4003
        '';
      };

      # The dev preview, with live reload (acyclic_research), behind a
      # password. Make the hash with: caddy hash-password
      "dev.acyclicresearch.org" = {
        hostName = "dev.acyclicresearch.org";
        extraConfig = ''
          basic_auth {
            tbrowne {$DEV_AUTH_HASH}
          }
          reverse_proxy http://127.0.0.1:4002
        '';
      };

      "acyclicresearch.com" = {
        hostName = "acyclicresearch.com";
        serverAliases = [ "www.acyclicresearch.com" "www.acyclicresearch.org" ];
        extraConfig = ''
          redir https://acyclicresearch.org{uri} permanent
        '';
      };

      "var.macrocaddie.com" = {
        hostName = "var.macrocaddie.com";
        extraConfig = ''
          reverse_proxy http://127.0.0.1:8080
        '';
      };
    };
  };

  services.haproxy = {
    enable = true;
    config = ''
      global
        daemon
        maxconn 10000

      defaults
        timeout connect 500s
        timeout client 5000s
        timeout server 1h

      frontend grpc_in
        bind *:50051
        mode tcp
        default_backend grpc_out
        timeout client 1h

      frontend grpckey_in
        bind *:50052
        mode tcp
        default_backend grpckey_out
        timeout client 1h

      backend grpc_out
        mode tcp
        server grpc_target 45.92.36.214:50051 

      backend grpckey_out
        mode tcp
        server grpckey_target 45.92.36.214:50052
    '';
  };

  # Open ports in the firewall: web (Caddy) and the gBLP relay (haproxy)
  networking.firewall.allowedTCPPorts = [ 80 443 50051 50052 ];

  #systemd.timers."example_python_script" = {
  #wantedBy = [ "timers.target" ];
  #  timerConfig = {
  #    OnBootSec = "1m";
  #    OnUnitActiveSec = "1m";
  #    Unit = "example_python_script.service";
  #  };
  #};

  ## example python script
  #systemd.services."example_python_script" = 
  #let
  #  script = /home/tbrowne/scratch/outnum.py;
  #in {
  #  path = with pkgs; [
  #    git
  #    (python311.withPackages (ps: with ps; [
  #      numpy 
  #      pandas 
  #      scipy 
  #      scikit-learn 
  #      matplotlib
  #      ipython
  #      requests
  #      aiohttp
  #      gql
  #      pathlib2
  #      psycopg2
  #      sqlalchemy
  #      selenium
  #      webdriver-manager
  #    ]))
  #  ];
  #  script = "python3 ${script}";
  #  serviceConfig = {
  #    Type = "oneshot";
  #    User = "root";
  #  };
  #};

  # ===== BEGIN: added by Claude (Claude Code) =====
  # The public suprabonds.org: MIX_ENV=prod on 127.0.0.1:4001, from a
  # separate checkout of main that only scripts/deploy (in the repo) updates
  # and builds. Secrets are in prod.env, outside the nix store; it alone runs
  # syncs and the live feed (SUPRABONDS_WORKERS=1).
  # Deploy:  ~/code/suprabonds/scripts/deploy
  # Logs:    journalctl -u suprabonds_prod -f
  systemd.services.suprabonds_prod = {
    description = "Suprabonds Phoenix server (production)";
    wantedBy = [ "multi-user.target" ];
    after    = [ "network-online.target" "postgresql.service" ];
    wants    = [ "network-online.target" ];
    requires = [ "postgresql.service" ];

    path = [ pkgs.nix pkgs.git pkgs.bash ];
    environment.MIX_ENV = "prod";

    serviceConfig = {
      User = "tbrowne";
      WorkingDirectory = "/home/tbrowne/deploy/suprabonds";
      EnvironmentFile = "/home/tbrowne/.config/suprabonds/prod.env";
      ExecStart = "${pkgs.nix}/bin/nix develop --command mix phx.server";
      Restart = "always";
      RestartSec = 5;
    };
  };

  # suprabonds' compute node: the same build in its compute role, serving
  # nothing, running only the calc DAG's heavy nodes (Oban queue analyses, in
  # EXLA), capped and deprioritised so that they never starve the site.
  # Logs:    journalctl -u suprabonds_compute -f
  systemd.services.suprabonds_compute = {
    description = "Suprabonds compute node (heavy analyses)";
    wantedBy = [ "multi-user.target" ];
    after    = [ "network-online.target" "postgresql.service" ];
    wants    = [ "network-online.target" ];
    requires = [ "postgresql.service" ];

    path = [ pkgs.nix pkgs.git pkgs.bash ];
    environment = {
      MIX_ENV = "prod";
      SUPRABONDS_ROLE = "compute";
      POOL_SIZE = "3";
    };

    serviceConfig = {
      User = "tbrowne";
      WorkingDirectory = "/home/tbrowne/deploy/suprabonds";
      EnvironmentFile = "/home/tbrowne/.config/suprabonds/prod.env";
      ExecStart = "${pkgs.nix}/bin/nix develop --command mix run --no-halt";
      Restart = "always";
      RestartSec = 5;
      MemoryMax = "1800M";
      # a little swap for spikes, not gigabytes of thrashing before the OOM kill
      MemorySwapMax = "256M";
      CPUWeight = 20;
      Nice = 10;
    };
  };

  # The Acyclic Research dev preview: MIX_ENV=dev with live reload, from the
  # working copy, on 127.0.0.1:4002, which Caddy serves as
  # dev.acyclicresearch.org behind a password.
  systemd.services.acyclic_research = {
    description = "Acyclic Research Phoenix server";
    wantedBy = [ "multi-user.target" ];  # start at boot
    after    = [ "network-online.target" "postgresql.service" ];
    wants    = [ "network-online.target" ];
    requires = [ "postgresql.service" ];  # app uses Ecto/Postgres on localhost

    path = [ pkgs.nix pkgs.git pkgs.bash ];  # services get a near-empty PATH

    serviceConfig = {
      User = "tbrowne";
      WorkingDirectory = "/home/tbrowne/code/acyclic_research";
      ExecStart = "${pkgs.nix}/bin/nix develop --command mix phx.server";
      Restart = "always";
      RestartSec = 5;
    };
  };

  # The public acyclicresearch.org: MIX_ENV=prod on 127.0.0.1:4003, from a
  # separate checkout of main that only scripts/deploy (in the repo) updates
  # and builds. Secrets are in prod.env, outside the nix store.
  # Deploy:  ~/code/acyclic_research/scripts/deploy
  # Logs:    journalctl -u acyclic_research_prod -f
  systemd.services.acyclic_research_prod = {
    description = "Acyclic Research Phoenix server (production)";
    wantedBy = [ "multi-user.target" ];
    after    = [ "network-online.target" "postgresql.service" ];
    wants    = [ "network-online.target" ];
    requires = [ "postgresql.service" ];

    path = [ pkgs.nix pkgs.git pkgs.bash ];
    environment.MIX_ENV = "prod";

    serviceConfig = {
      User = "tbrowne";
      WorkingDirectory = "/home/tbrowne/deploy/acyclic_research";
      EnvironmentFile = "/home/tbrowne/.config/acyclic_research/prod.env";
      ExecStart = "${pkgs.nix}/bin/nix develop --command mix phx.server";
      Restart = "always";
      RestartSec = 5;
    };
  };

  # Lets scripts/deploy restart the production servers without a password
  security.sudo.extraRules = [{
    users = [ "tbrowne" ];
    commands = [
      {
        command = "/run/current-system/sw/bin/systemctl restart acyclic_research_prod";
        options = [ "NOPASSWD" ];
      }
      {
        command = "/run/current-system/sw/bin/systemctl restart suprabonds_prod";
        options = [ "NOPASSWD" ];
      }
      {
        command = "/run/current-system/sw/bin/systemctl restart suprabonds_compute";
        options = [ "NOPASSWD" ];
      }
    ];
  }];
  # ===== END: added by Claude (Claude Code) =====


  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;


  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "23.05"; # Did you read the comment?

}
