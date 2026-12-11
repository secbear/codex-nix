{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.177.1";
  repo = "openai/codex";

  platformMap = {
    "x86_64-linux" = "x86_64-unknown-linux-musl";
    "aarch64-linux" = "aarch64-unknown-linux-musl";
    "x86_64-darwin" = "x86_64-apple-darwin";
    "aarch64-darwin" = "aarch64-apple-darwin";
  };

  hashes = {
    "x86_64-unknown-linux-musl" = "1malw404kdhhzad15ihrvr5bkjszkjdpjr5slqm7md43zz1ya103";
    "aarch64-unknown-linux-musl" = "11l1spmvjdfydx7z9nylvja7zmzr89q8zs45g3nqmnfn20b2sbp6";
    "x86_64-apple-darwin" = "1zzkg0l1s4h1m4k53s2ra6c56v8d1d5lsn40lrbh332pv4l7ybij";
    "aarch64-apple-darwin" = "0z5wkmxsjjv0sk1x9vi2m6wn4kb4q4hyawy7cn8nvbv0qbll01ps";
  };

  codeModeHostHashes = {
    "x86_64-unknown-linux-musl" = "0ddinqg22z8k6vrgv3kapyxj2k1dnhidap14hnlq7fss74n76yxv";
    "aarch64-unknown-linux-musl" = "019vcyv976s6i2ygdw8ggjydykh2xwn9w1nrb7r6h15y3pfybw01";
    "x86_64-apple-darwin" = "18278rijy3lr1bjjcrnnp4s7kpi6fwdjm49gimbrakhzp7jdk5d4";
    "aarch64-apple-darwin" = "1s6sxxpa8vb2pjklk6v5jq907vn8dlwyppw0arsbxh6kqmmgvqy9";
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
