{
  lib,
  rustPlatform,
  fetchCrate,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "glry";
  version = "0.1.1";

  src = fetchCrate {
    pname = finalAttrs.pname;
    inherit (finalAttrs) version;
    hash = "sha256-KHalkYeHPd17bTi99y+BvcCZP+X0oFgprD/tGb67f/Y=";
  };

  # Cargo dependencies are vendored from the Cargo.lock in the crate.
  # To bump the version, update `version` and then paste the `got:` value
  # from each hash mismatch error into `src.hash` and `cargoHash` here.
  cargoHash = "sha256-V2pLONK6Y4l9JNSVAfB5vxK3ZIU5j6iLW81FM/v+mKM=";

  meta = {
    description = "A terminal image gallery with thumbnails rendered as real pixels via Kitty, iTerm2, or Sixel";
    homepage = "https://github.com/uherman/glry";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "glry";
  };
})
