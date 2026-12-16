{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.178.0";
  repo = "openai/codex";

  platformMap = {
    "x86_64-linux" = "x86_64-unknown-linux-musl";
    "aarch64-linux" = "aarch64-unknown-linux-musl";
    "x86_64-darwin" = "x86_64-apple-darwin";
    "aarch64-darwin" = "aarch64-apple-darwin";
  };

  hashes = {
    "x86_64-unknown-linux-musl" = "0pvhp0skbz7n91kyhjrjkf4phb4jwgbzvdivdgcnsp56s87n6285";
    "aarch64-unknown-linux-musl" = "1slxhq5pckxmj0a4macmy8dyjmr6l209jy9662ddzpgv1jvw44mv";
    "x86_64-apple-darwin" = "0jdcx3mhwqs7n6bcwz8yz5j4ml2w756m81qj9wl8dazcfnzgwrns";
    "aarch64-apple-darwin" = "1xxvpkh9mdc2incwnm92qzmm9xi0611my14zfqa3mzan5fk9x3d2";
  };

  codeModeHostHashes = {
    "x86_64-unknown-linux-musl" = "04l122c22p6l0g3ryj3w7qzdsra8mjhz0pbrb2a03fvpwwsmqs36";
    "aarch64-unknown-linux-musl" = "060mdv92ybywpbpf71bm98crk15knrknrqpwyxgn0wrdbba99l24";
    "x86_64-apple-darwin" = "04pv8s252mfvch93vsn6ii7yza06wsyx2k93jw3ry2kj4krwz10z";
    "aarch64-apple-darwin" = "0wrnq9dc2575jr0waikv9p1xz07b63h53wqz2zv7cbhgj5ir1cck";
  };

  platform = platformMap.${stdenv.hostPlatform.system}
    or (throw "Unsupported system: ${stdenv.hostPlatform.system}");
in

stdenv.mkDerivation {
  pname = "codex";
  inherit version;

  src = fetchurl {
    url = "https://github.com/${repo}/releases/download/rust-v${version}/codex-${platform}.tar.gz";
    sha256 = hashes.${platform};
  };

  # codex spawns codex-code-mode-host from its own directory to run code mode
  # out of process. Upstream ships it as a separate release asset, so without
  # this every code-mode tool call fails with "failed to spawn code-mode host".
  codeModeHostSrc = fetchurl {
    url = "https://github.com/${repo}/releases/download/rust-v${version}/codex-code-mode-host-${platform}.tar.gz";
    sha256 = codeModeHostHashes.${platform};
  };

  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin
    cp codex-${platform} $out/bin/codex
    chmod +x $out/bin/codex

    tar xzf $codeModeHostSrc
    cp codex-code-mode-host-${platform} $out/bin/codex-code-mode-host
    chmod +x $out/bin/codex-code-mode-host

    runHook postInstall
  '';

  # Upstream ships statically linked musl binaries on Linux and Mach-O
  # executables on Darwin: nothing to patch, strip, or link against.
  dontFixup = true;

  meta = {
    description = "OpenAI Codex CLI — an AI coding agent for your terminal";
    homepage = "https://github.com/openai/codex";
    changelog = "https://github.com/${repo}/releases/tag/rust-v${version}";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames platformMap;
    mainProgram = "codex";
  };
}
