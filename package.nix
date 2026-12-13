{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.177.4";
  repo = "openai/codex";

  platformMap = {
    "x86_64-linux" = "x86_64-unknown-linux-musl";
    "aarch64-linux" = "aarch64-unknown-linux-musl";
    "x86_64-darwin" = "x86_64-apple-darwin";
    "aarch64-darwin" = "aarch64-apple-darwin";
  };

  hashes = {
    "x86_64-unknown-linux-musl" = "0b6jcdz0gnv6v2mx4x6iipwd36z90lvs6b86g7jqaby4axfr6zyf";
    "aarch64-unknown-linux-musl" = "1zzy3gqamihh3bcliivaf9mmcf444pkvl6h50ih9s6j258r464hr";
    "x86_64-apple-darwin" = "178k3ajvkv52pln293bamp3qfnn5lwlrmsmlndwlqa8b085l07ly";
    "aarch64-apple-darwin" = "1w9q0fpxsczx6anfb64892pansc5psixss4wccrgcvrhpxjyqhry";
  };

  codeModeHostHashes = {
    "x86_64-unknown-linux-musl" = "1blhh6dcmp61rmprr4brj1cfmj25rq5gps44fp7yavjk15y5vwnf";
    "aarch64-unknown-linux-musl" = "1i2dmhniy0jxj7gy82mfsir9cgk3fikvf7lnqqdinvsx8d6c4dsi";
    "x86_64-apple-darwin" = "1axrjq0nihh6c5pfsrvxml9nqiqwck03na7b9iq05yd15kxp755q";
    "aarch64-apple-darwin" = "15cp06zyzbi0gf1m0s5mr2p5bsyll016szxs15m7xfcp04j11vpr";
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
