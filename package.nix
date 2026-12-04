{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.174.0";
  repo = "openai/codex";

  platformMap = {
    "x86_64-linux" = "x86_64-unknown-linux-musl";
    "aarch64-linux" = "aarch64-unknown-linux-musl";
    "x86_64-darwin" = "x86_64-apple-darwin";
    "aarch64-darwin" = "aarch64-apple-darwin";
  };

  hashes = {
    "x86_64-unknown-linux-musl" = "18dcakdfdmpqw63dvl3w4vdsmmxi2pga7m7pskj2ri790hr4097p";
    "aarch64-unknown-linux-musl" = "0pr7f7ircvxdmpqyf18q92kspvzs8ini4y6vmkq7zgmsv9r1d78f";
    "x86_64-apple-darwin" = "0z4msm2xll9arj0vnm7v6fikcfhrvasz52pcc7ynn7npb4n92lma";
    "aarch64-apple-darwin" = "1l12na5hblqynf1jnmnbn63slga1k9ylpjig573zzjig38hyr6hj";
  };

  codeModeHostHashes = {
    "x86_64-unknown-linux-musl" = "0x0ys4ikdxvcz2qyl8qrsidj64h5h8hrwsl5c6mpqbpp6q7k3pcw";
    "aarch64-unknown-linux-musl" = "162in84i2jgyw2xkyxr3ji0k9yv909kcv8krm2v6kg84azpkd81s";
    "x86_64-apple-darwin" = "1mnpr40rmgbp6bw2y3smv5a1f1v4y71a61s26nazkh7wbl3788bq";
    "aarch64-apple-darwin" = "0n7h15afmjcgprrx9mi3rqqj22k4w38g9bw6z1lm2ckry9s9rl6l";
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
