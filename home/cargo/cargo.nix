{ config, ... }: {
  programs.cargo = {
    enable = true;
    package = null;
    settings = {
      cargo-new = {
        vcs = "none";
      };
      # Keep build artifacts on a nested btrfs subvolume, outside /home snapshots and btrbk backups.
      build = {
        target-dir = "${config.home.homeDirectory}/.cargo-target";
        # Keep compile jobs below the logical CPU count so the desktop stays responsive.
        jobs = 8;
      };
      # Cap libtest parallelism for the same reason.
      env.RUST_TEST_THREADS = "4";
      target."x86_64-unknown-linux-gnu" = {
        linker = "clang";
        rustflags = [
          "-C"
          "link-arg=-fuse-ld=mold"
        ];
      };
      term = {
        color = "auto";
      };
      net = {
        retry = 2;
      };
    };
  };
}
