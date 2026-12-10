{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.176.0";
  repo = "openai/codex";

  platformMap = {
    "x86_64-linux" = "x86_64-unknown-linux-musl";
    "aarch64-linux" = "aarch64-unknown-linux-musl";
    "x86_64-darwin" = "x86_64-apple-darwin";
    "aarch64-darwin" = "aarch64-apple-darwin";
  };

  hashes = {
    "x86_64-unknown-linux-musl" = "0xxcr62yma35svs67ihp5y4gkawsl2q2syjb4zbgqnpisc6321hv";
    "aarch64-unknown-linux-musl" = "0l56b4wg3mvrn98mh7gkc46skax0dm1szbh13bzz8d93di96mjaa";
    "x86_64-apple-darwin" = "0vkhxlgl070l5rjgwvz6a4km8n5fgpphpb28vs6knpva9mp4bs6k";
    "aarch64-apple-darwin" = "0lr4kza0izxsdp3jrhhdkc0hh6lxi5df7lv5fqda7gnnlzkvjfl4";
  };

  codeModeHostHashes = {
    "x86_64-unknown-linux-musl" = "1l0g0yw2gfyz6v5h3h5jwda8pcbdlcpxnryf4iiiy3a0l4pczws6";
    "aarch64-unknown-linux-musl" = "0zvyxsccgljd8awgnjl169wb2sgannhn52n530zs337gqrwalw42";
    "x86_64-apple-darwin" = "1rvhzigw0b3sbi7jw36c8f2csgimv0h5ycx1dx2fddfy5zvzyyvh";
    "aarch64-apple-darwin" = "0082qdkvzip2nv7yn0s3r605qzqar767b5zhhsa6lz5r2pwp792n";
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
