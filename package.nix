{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.179.0";
  repo = "openai/codex";

  platformMap = {
    "x86_64-linux" = "x86_64-unknown-linux-musl";
    "aarch64-linux" = "aarch64-unknown-linux-musl";
    "x86_64-darwin" = "x86_64-apple-darwin";
    "aarch64-darwin" = "aarch64-apple-darwin";
  };

  hashes = {
    "x86_64-unknown-linux-musl" = "0x1yr5w1qj35bd2ngkgprxpp8nq70mf9yy2c5cz9hismr0hmsilb";
    "aarch64-unknown-linux-musl" = "013s1615alynf177hj63684sdn5vjmgnyjp3lrhwp5n1r3fplbc2";
    "x86_64-apple-darwin" = "1zqi02mnmdz5d8x2nzvci8lgbhlq3zyvk3pkncy9cm419xcikz7m";
    "aarch64-apple-darwin" = "0q7vkdn67bygn8wwd14zhq7v3wz0zr7wdgnc08aw4dbhqp4jnkr8";
  };

  codeModeHostHashes = {
    "x86_64-unknown-linux-musl" = "0fknnc8yzar38zn3llmrd7vfsdmd7ff9m303knnplz5xm78fxmiq";
    "aarch64-unknown-linux-musl" = "0d8dn9i8akdx5ppm5nckhhnhblska4m1nng0lxgb98404kw49mkx";
    "x86_64-apple-darwin" = "0gbnnsjxiivc7v8rs6pmlscvk0kfc86np4zd5m9ymzavdblzrzry";
    "aarch64-apple-darwin" = "0fbq7fb1y6vzlrjkd4x7hrwhzjbj9v0lzdfrl65f0brnqad0gbj6";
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
