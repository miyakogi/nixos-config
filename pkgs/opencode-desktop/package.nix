{
  alsa-lib,
  at-spi2-core,
  cairo,
  cacert,
  cctools,
  copyDesktopItems,
  cups,
  darwin,
  dbus,
  fetchurl,
  fontconfig,
  git,
  lib,
  libGL,
  libdrm,
  libgbm,
  libx11,
  libxcb,
  libxcomposite,
  libxcursor,
  libxdamage,
  libxext,
  libxfixes,
  libxi,
  libxkbcommon,
  libxrandr,
  makeBinaryWrapper,
  makeDesktopItem,
  nasm,
  nspr,
  nss,
  opencode,
  openssl,
  pango,
  patchelf,
  pkg-config,
  rustPlatform,
  sqlite,
  stdenv,
  stdenvNoCC,
  vulkan-loader,
  wayland,
  xcbuild,
  xz,
  zstd,
}:
let
  # These values are pinned in packages/desktop/crates/terminal/build_support.rs and build.rs.
  # They are duplicated here because the upstream source is fetched as a fixed-output derivation.
  ghosttyVersion = "1.4.0-main+83fb956";
  zigVersion = "0.17.0";
  aroccGithub = "git+https://github.com/Vexu/arocc#d0c8c4d9c55daa7ef6e40cf0f630a5b5e900989b";

  ghosttyVtTarball = fetchurl {
    url = "https://tip.files.ghostty.org/83fb95624b0439ee660c2679b43b38c8b63769cd/libghostty-vt-source.tar.gz";
    hash = "sha256-7Veum5VYHIjyYU6XbB0/FGwC1EOjwmE5IA653m5kXrQ=";
  };

  zigArchiveNames = {
    x86_64-linux = "zig-x86_64-linux-${zigVersion}.tar.xz";
    aarch64-linux = "zig-aarch64-linux-${zigVersion}.tar.xz";
    aarch64-darwin = "zig-aarch64-macos-${zigVersion}.tar.xz";
  };

  zigHashes = {
    x86_64-linux = "sha256-HL6d+fJ+a3jRTMvKQ7ZwOkBO957xxGPekB1/CI1OICY=";
    aarch64-linux = "sha256-no0RZh1K471XcCo4MngeI60VHd5XmOFqXM1QP2UjT/g=";
    aarch64-darwin = "sha256-tgfpuSNHkKAIEWrlvbccYkO4S5+0KlOp5w/eQcBsU2o=";
  };

  zigMirrors = name: [
    "https://ziglang.org/download/${zigVersion}/${name}"
    "https://ziglang.freetls.fastly.net/${name}"
    "https://pkg.hexops.org/zig/${name}"
    "https://zigmirror.hryx.net/zig/${name}"
    "https://zig.linus.dev/zig/${name}"
  ];

  mkZigArchive =
    system:
    let
      name =
        zigArchiveNames.${system} or (throw "Unsupported build platform for zig ${zigVersion}: ${system}");
    in
    fetchurl {
      urls = zigMirrors name;
      hash = zigHashes.${system};
    };

  zigArchive = mkZigArchive stdenv.buildPlatform.system;

  zigToolchain = stdenvNoCC.mkDerivation {
    pname = "zig";
    version = zigVersion;
    src = zigArchive;
    nativeBuildInputs = [ xz ];
    dontConfigure = true;
    dontBuild = true;
    dontFixup = true;
    installPhase = ''
      mkdir -p "$out"
      cp -R ./* "$out/"
    '';
  };

  # Pre-fetched Zig global package cache (`p/*.tar.gz`) for libghostty-vt.
  # Zig 0.17+ writes deterministic tar+gzip archives (mtime=0, mode=0664, sorted POSIX paths).
  ghosttyVtZigCache = stdenvNoCC.mkDerivation {
    pname = "ghostty-vt-zig-cache";
    version = ghosttyVersion;
    src = ghosttyVtTarball;

    nativeBuildInputs = [
      git
      cacert
    ];

    impureEnvVars = lib.fetchers.proxyImpureEnvVars ++ [
      "GIT_PROXY_COMMAND"
      "SOCKS_SERVER"
    ];

    dontConfigure = true;
    dontFixup = true;

    buildPhase = ''
      export HOME="$TMPDIR"
      export SSL_CERT_FILE="${cacert}/etc/ssl/certs/ca-bundle.crt"
      export ZIG_GLOBAL_CACHE_DIR="$TMPDIR/zig-cache"
      mkdir -p "$ZIG_GLOBAL_CACHE_DIR"

      # Mirror fallback matching crates/terminal/build.rs prefetch_arocc.
      ${zigToolchain}/zig fetch "${aroccGithub}" || true

      # `--help` runs full `configure` (resolving all eager + lazy dependencies for these flags)
      # and exits cleanly without compiling object files.
      ${zigToolchain}/zig build \
        -Demit-lib-vt=true \
        -Doptimize=ReleaseFast \
        -Dsimd=true \
        -Dtarget=x86_64-linux-gnu.2.31 \
        -Dcpu=baseline \
        -Dversion-string=${ghosttyVersion} \
        -Dapp-runtime=none \
        -Demit-xcframework=false \
        -Demit-themes=false \
        --cache-dir "$TMPDIR/local-cache" \
        --prefix "$TMPDIR/prefix" \
        --help >/dev/null
    '';

    installPhase = ''
      mkdir -p "$out/p"
      cp "$TMPDIR/zig-cache"/p/*.tar.gz "$out/p/"
    '';

    outputHashAlgo = "sha256";
    outputHashMode = "recursive";
    outputHash = "sha256-uLbaDoikmVKYaTaRSqTss2QFd58h1TyeLYO51twy9AE=";
  };

  linuxRuntimeLibs = [
    alsa-lib
    dbus
    fontconfig
    libGL
    libx11
    libxcb
    libxcursor
    libxext
    libxi
    libxkbcommon
    libxrandr
    openssl
    vulkan-loader
    wayland
  ];

  # Extra shared libraries required by the optional runtime-downloaded CEF browser engine and
  # Office preview engine. Because both engines are downloaded at runtime as FHS glibc executables,
  # stock NixOS needs `programs.nix-ld` with
  # `programs.nix-ld.libraries = pkgs.opencode-desktop.passthru.nixLdLibraries;` to launch them.
  linuxEngineLibs = [
    stdenv.cc.cc.lib
    at-spi2-core
    cairo
    cups
    libdrm
    libgbm
    libxcomposite
    libxdamage
    libxfixes
    nspr
    nss
    pango
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "opencode-desktop";
  inherit (opencode) version;

  __structuredAttrs = true;
  strictDeps = true;

  src = opencode.src;
  sourceRoot = "${opencode.src.name}/packages/desktop";

  cargoHash = "sha256-Db+K0atzEXezJo1zW/Qyc8E3TyCa8p6CORnY+Ackog8=";

  cargoBuildFlags = [
    "-p"
    "opencode-desktop"
  ];

  # packages/desktop has no unit/integration tests by repo policy.
  doCheck = false;

  nativeBuildInputs = [
    pkg-config
    makeBinaryWrapper
  ]
  ++ lib.optional stdenv.hostPlatform.isx86_64 nasm
  ++ lib.optionals stdenv.hostPlatform.isLinux [
    copyDesktopItems
    patchelf
  ]
  ++ lib.optionals stdenv.hostPlatform.isDarwin [
    darwin.autoSignDarwinBinariesHook
    # zig's ghostty-vt step shells out to libtool and xcrun/nmedit.
    cctools
    cctools.libtool
    xcbuild
  ];

  buildInputs = [
    sqlite
    zstd
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux linuxRuntimeLibs;

  desktopItems = lib.optional stdenv.hostPlatform.isLinux (makeDesktopItem {
    name = "ai.opencode.desktop";
    desktopName = "OpenCode";
    exec = "opencode-desktop %u";
    icon = "ai.opencode.desktop";
    startupWMClass = "ai.opencode.desktop";
    categories = [ "Development" ];
    mimeTypes = [ "x-scheme-handler/opencode" ];
  });

  env = {
    OPENCODE_RUNE_VERSION = finalAttrs.version;
    OPENCODE_RUNE_BUILD_CHANNEL = "stable";
    # nixpkgs' opencode is built with OPENCODE_CHANNEL = "latest", which registers
    # the background service as service.json rather than service-prod.json.
    OPENCODE_RUNE_SERVICE_FILE = "service.json";
    # Use thin LTO + 16 CGUs so local Nix builds don't require fat-LTO's ~10+ GB single-rustc RAM.
    CARGO_PROFILE_RELEASE_LTO = "thin";
    CARGO_PROFILE_RELEASE_CODEGEN_UNITS = "16";
    ZIG = "${zigToolchain}/zig";
  };

  postPatch = ''
    patchShebangs apps/desktop/scripts scripts
    # nixpkgs' importCargoLock only vendors [[package]] entries, omitting [[patch.unused]].
    # Strip unused [patch.crates-io] git patches listed in Cargo.lock so offline Cargo succeeds.
    awk '
      /^\[\[patch\.unused\]\]/ { in_unused = 1; next }
      /^\[\[/ { in_unused = 0 }
      in_unused && /^name = "/ {
        sub(/^name = "/, ""); sub(/"$/, "");
        print
      }
    ' Cargo.lock | while IFS= read -r pkg; do
      sed -i "/^$pkg = { git = /d" Cargo.toml
    done
  '';

  preBuild = ''
    # vendored git workspace crates are flattened to <name>-<version>, so rune-paint/build.rs
    # cannot resolve ../rune-render/src/shaders. Stage the WGSL files inside rune-paint's
    # built-in shaders/ fallback (matching Rune's published .crate layout).
    vendor_dir="$NIX_BUILD_TOP/$(basename "$cargoDeps")"
    for paint_dir in "$vendor_dir"/source-*/rune-paint-* "$vendor_dir"/rune-paint-*; do
      [ -d "$paint_dir" ] || continue
      if [ ! -f "$paint_dir/shaders/clip.wgsl" ]; then
        tmp_paint="$TMPDIR/$(basename "$paint_dir")"
        cp -RL "$paint_dir" "$tmp_paint"
        chmod -R u+w "$tmp_paint"
        mkdir -p "$tmp_paint/shaders"
        for render_dir in "$(dirname "$paint_dir")"/rune-render-*; do
          cp "$render_dir"/src/shaders/*.wgsl "$tmp_paint/shaders/"
        done
        rm -rf "$paint_dir"
        mv "$tmp_paint" "$paint_dir"
      fi
    done

    mkdir -p "$TMPDIR/ghostty-src" "$TMPDIR/ghostty-vt-cache/zig-pkg-cache/p"
    tar -xzf ${ghosttyVtTarball} --strip-components=1 -C "$TMPDIR/ghostty-src"
    ${lib.optionalString stdenv.hostPlatform.isDarwin ''
      # The Nix Darwin sandbox does not permit the absolute system paths used by Ghostty's build steps.
      substituteInPlace "$TMPDIR/ghostty-src/src/build/LibtoolStep.zig" \
        --replace-fail '/bin/cp ' 'cp ' \
        --replace-fail '/usr/bin/ranlib ' 'ranlib '
      substituteInPlace "$TMPDIR/ghostty-src/src/build/GhosttyLibVt.zig" \
        --replace-fail '"/bin/ln"' '"ln"'
      substituteInPlace "$TMPDIR/ghostty-src/pkg/apple-sdk/native_link.zig" \
        --replace-fail '/usr/bin/xcrun' 'xcrun'
    ''}
    cp ${ghosttyVtZigCache}/p/*.tar.gz "$TMPDIR/ghostty-vt-cache/zig-pkg-cache/p/"
    chmod -R u+w "$TMPDIR/ghostty-src" "$TMPDIR/ghostty-vt-cache"
    export GHOSTTY_SOURCE_DIR="$TMPDIR/ghostty-src"
    export GHOSTTY_VT_CACHE_DIR="$TMPDIR/ghostty-vt-cache"
  '';

  postInstall =
    lib.optionalString stdenv.hostPlatform.isLinux ''
      for size in 16 22 24 32 48 64 128 256; do
        install -Dm644 "apps/desktop/assets/icon-prod/linux/$size.png" \
          "$out/share/icons/hicolor/''${size}x''${size}/apps/ai.opencode.desktop.png"
      done
      install -Dm644 apps/desktop/assets/icon-prod/art-512.png \
        "$out/share/icons/hicolor/512x512/apps/ai.opencode.desktop.png"

      # Bundled CLI discovered by apps/desktop/src/workspace/servers/sidecar/cli.rs (`find_bundled_cli`).
      install -Dm755 ${lib.getExe opencode} "$out/share/opencode/opencode-cli"
      printf '%s\n' "${opencode.version}" > "$out/share/opencode/opencode-cli.version"

      install -Dm644 LICENSE "$out/share/doc/opencode-desktop/LICENSE"
      install -Dm644 THIRD_PARTY_NOTICES.md "$out/share/doc/opencode-desktop/THIRD_PARTY_NOTICES.md"
    ''
    + lib.optionalString stdenv.hostPlatform.isDarwin ''
      app="$out/Applications/OpenCode.app/Contents"
      mkdir -p "$app/MacOS" "$app/Resources"
      mv "$out/bin/opencode-desktop" "$app/MacOS/opencode-desktop"
      makeWrapper "$app/MacOS/opencode-desktop" "$out/bin/opencode-desktop"

      install -Dm644 apps/desktop/assets/icon-prod/icon.icns "$app/Resources/icon.icns"
      install -Dm755 ${lib.getExe opencode} "$app/Resources/opencode-cli"
      printf '%s\n' "${opencode.version}" > "$app/Resources/opencode-cli.version"
      install -Dm644 LICENSE "$app/Resources/LICENSE"
      install -Dm644 THIRD_PARTY_NOTICES.md "$app/Resources/THIRD_PARTY_NOTICES.md"

      cat > "$app/Info.plist" <<EOF
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0"><dict>
        <key>CFBundleName</key><string>OpenCode</string>
        <key>CFBundleDisplayName</key><string>OpenCode</string>
        <key>CFBundleIdentifier</key><string>ai.opencode.desktop.nix</string>
        <key>CFBundleExecutable</key><string>opencode-desktop</string>
        <key>CFBundleIconFile</key><string>icon</string>
        <key>CFBundlePackageType</key><string>APPL</string>
        <key>CFBundleShortVersionString</key><string>${finalAttrs.version}</string>
        <key>CFBundleVersion</key><string>1</string>
        <key>LSMinimumSystemVersion</key><string>13.0</string>
        <key>NSHighResolutionCapable</key><true/>
        <key>NSSupportsAutomaticGraphicsSwitching</key><true/>
        <key>LSApplicationCategoryType</key><string>public.app-category.developer-tools</string>
        <key>CFBundleURLTypes</key><array><dict>
          <key>CFBundleURLName</key><string>ai.opencode.desktop</string>
          <key>CFBundleURLSchemes</key><array><string>opencode</string></array>
        </dict></array>
        <key>NSLocalNetworkUsageDescription</key><string>OpenCode connects to devices on your local network for SSH servers you add, commands you run in its terminals, and sites you open in the browser pane.</string>
        <key>NSMicrophoneUsageDescription</key><string>OpenCode uses the microphone when you dictate prompts or join voice sessions.</string>
      </dict></plist>
      EOF
    '';

  # Add dlopen runtime libraries (Wayland, libxkbcommon, Vulkan, EGL, X11, fontconfig, D-Bus)
  # directly to DT_RUNPATH after fixupPhase's shrink-rpath so child terminals don't inherit LD_LIBRARY_PATH.
  postFixup = lib.optionalString stdenv.hostPlatform.isLinux ''
    patchelf --add-rpath "${lib.makeLibraryPath linuxRuntimeLibs}" "$out/bin/opencode-desktop"
  '';

  passthru = lib.optionalAttrs stdenv.hostPlatform.isLinux {
    # Libraries for NixOS `programs.nix-ld.libraries` to support the optional runtime-downloaded
    # browser (CEF) and Office preview sidecar engines.
    nixLdLibraries = linuxRuntimeLibs ++ linuxEngineLibs;
  };

  meta = {
    description = "OpenCode Desktop App";
    longDescription = ''
      Native Rust/Rune OpenCode Desktop application with bundled OpenCode CLI sidecar and
      embedded Ghostty VT terminal. On stock NixOS, the optional runtime-downloaded Chromium/CEF
      browser pane and Office preview engines require `programs.nix-ld.enable = true` with
      `programs.nix-ld.libraries = pkgs.opencode-desktop.passthru.nixLdLibraries`.
    '';
    mainProgram = "opencode-desktop";
    inherit (opencode.meta)
      changelog
      homepage
      license
      maintainers
      platforms
      ;
  };
})
