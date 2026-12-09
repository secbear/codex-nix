{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.175.0";
  repo = "openai/codex";

  platformMap = {
    "x86_64-linux" = "x86_64-unknown-linux-musl";
    "aarch64-linux" = "aarch64-unknown-linux-musl";
    "x86_64-darwin" = "x86_64-apple-darwin";
    "aarch64-darwin" = "aarch64-apple-darwin";
  };

  hashes = {
    "x86_64-unknown-linux-musl" = "0hlw562c3i031zpvvzqa8w245han5kn6nnpflzx949qa9w5i3lly";
    "aarch64-unknown-linux-musl" = "1b8vw64dqfayrk0zf1ycrcdwizy0knhqdzh4dqrv8p13msc318n0";
    "x86_64-apple-darwin" = "0mik3q1vh8fglgpdfz2kbpi9vcjjcvs04kfab2s4zc3jqh4l4rrm";
    "aarch64-apple-darwin" = "0g9w4qxjd8afdkypvj3s79130ks9yk8fs0wby85qd3h7wbw70r95";
  };

  codeModeHostHashes = {
    "x86_64-unknown-linux-musl" = "1jibpwiky157mbh2pqf31lwz8pibhlwqjpwlibz75pmbn06kaymy";
    "aarch64-unknown-linux-musl" = "048n17x4nv4n8plnpyr5g8r09z8bsf3j5vkx62yqqrq0zv3n1w84";
    "x86_64-apple-darwin" = "0x0gshzsn451xf83h8p49bhbkq94pphhzabkh9a7n4clnl7x5v81";
    "aarch64-apple-darwin" = "0lslmvd1gw2lkha6h864i1q8s2gbfg4h4fgxhib739ygf4x52aqx";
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
