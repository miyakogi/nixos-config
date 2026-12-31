{ config, ... }: {
  programs.cargo = {
    enable = true;
    package = null;
    settings = {
      cargo-new = {
        vcs = "none";
      };
      # Keep build artifacts on a nested btrfs subvolume, outside /home snapshots and btrbk backups.
      # The extra target/ level keeps `cargo clean` from deleting the subvolume root itself.
      build = {
        target-dir = "${config.home.homeDirectory}/.cargo-target/target";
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
          # Keep each mold invocation from spawning one thread per CPU.
          "-C"
          "link-arg=-Wl,--threads=1"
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
