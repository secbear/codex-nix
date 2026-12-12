{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.177.3";
  repo = "openai/codex";

  platformMap = {
    "x86_64-linux" = "x86_64-unknown-linux-musl";
    "aarch64-linux" = "aarch64-unknown-linux-musl";
    "x86_64-darwin" = "x86_64-apple-darwin";
    "aarch64-darwin" = "aarch64-apple-darwin";
  };

  hashes = {
    "x86_64-unknown-linux-musl" = "06hr7v4dcylnqbn93a7fa9r8cl8vfk6fr1ky50vggki50lm3z65x";
    "aarch64-unknown-linux-musl" = "1030fh1lix3shhk7wbw63lfd2sfr6zh7i6dcx5x67yccbilmknw8";
    "x86_64-apple-darwin" = "1x5yvi5bfgjz4mxhx5ssf9g5brgpz5l0mqcxg44fjakvi2afr981";
    "aarch64-apple-darwin" = "0d5sf15yw99dnlsb3nc6i4p88w2hbp3pnghhc30m2gksajdamc7n";
  };

  codeModeHostHashes = {
    "x86_64-unknown-linux-musl" = "1khj4l9ijsixpxq17bf1yzsg8c4qyidzvr05pfkrcdq9pdn6v87k";
    "aarch64-unknown-linux-musl" = "1gjd076k601pfwbi913cxjbrazfgsxn6mmmhgd9c8j1d1apav41f";
    "x86_64-apple-darwin" = "0313232yd19nh91rnjlhdgrjdrs2ghs6bnp610nydkgpqpic6lcw";
    "aarch64-apple-darwin" = "1mjcfighml1bqwy85mv0wavckiiibz0lwvlpxvhw6z188vxhd1h8";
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
