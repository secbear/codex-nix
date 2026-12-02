{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.173.0";
  repo = "openai/codex";

  platformMap = {
    "x86_64-linux" = "x86_64-unknown-linux-musl";
    "aarch64-linux" = "aarch64-unknown-linux-musl";
    "x86_64-darwin" = "x86_64-apple-darwin";
    "aarch64-darwin" = "aarch64-apple-darwin";
  };

  hashes = {
    "x86_64-unknown-linux-musl" = "06a6sb648mcm0ayfg505933x6h0ikkdh5dxacb1797cpq4y6wblz";
    "aarch64-unknown-linux-musl" = "1k1rgk8bd27xllmg9pyxa29nv6h9hr74ghi830g1jgbq2fy2qp58";
    "x86_64-apple-darwin" = "1nzk6g8c9kbi1mkhgy7m2nh21wyngzf2fnwqy6xgmbczkvdg64iy";
    "aarch64-apple-darwin" = "17llmmiv8f6lw9c3xyyfr669h8pghi219dms2yyvpyr1x9c5avxq";
  };

  codeModeHostHashes = {
    "x86_64-unknown-linux-musl" = "07d6z88bp5fjajvn5xs7sbwki9plxr6gpji1byyc47xdcks7yz33";
    "aarch64-unknown-linux-musl" = "0nrhc3dvmhf4h7rxpy2wmy54cwrcq7pv9cbck2h3j1nqlmd7myvw";
    "x86_64-apple-darwin" = "1l67kifa1lydz2xkgyg5m7nd4zqs6ryaak84xkz2zgsr1k1jj922";
    "aarch64-apple-darwin" = "1q1gz8v52hzbkkmzi16nlqh5c25admh4sgsnr7s2hdz7jg7874pf";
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
