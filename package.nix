{
  lib,
  stdenv,
  fetchurl,
}:

let
  version = "0.180.0";
  repo = "openai/codex";

  platformMap = {
    "x86_64-linux" = "x86_64-unknown-linux-musl";
    "aarch64-linux" = "aarch64-unknown-linux-musl";
    "x86_64-darwin" = "x86_64-apple-darwin";
    "aarch64-darwin" = "aarch64-apple-darwin";
  };

  hashes = {
    "x86_64-unknown-linux-musl" = "0250isxwjivrijzas7wqqgfhcr8bb0xpp7snpzq59wcqlwad0way";
    "aarch64-unknown-linux-musl" = "1720nz4xbqr4di7z130xrwasal7cycwzf0skd5fzp41zaj6yin2f";
    "x86_64-apple-darwin" = "16zbifd25wy54d752j4bkslr47p3v11vss6vap9ai9hfi1ldam2j";
    "aarch64-apple-darwin" = "12nybamhdr91skx4k4ac3xdx51n34pf7da4fdw672wg9r9xmc7c3";
  };

  codeModeHostHashes = {
    "x86_64-unknown-linux-musl" = "163ccflydf87mq806lx4jndqap2rvkdcn32fw00n5540l5nc9s1d";
    "aarch64-unknown-linux-musl" = "1s4h4nwq6p536b29z3d3zgn53zf5qaqx7pvxh23z6rypi4j8dgz8";
    "x86_64-apple-darwin" = "1dp6l1sy18y9rpkmrwrd5lhs9wh3jcz8v47bbs8kq2ysscwjzrgr";
    "aarch64-apple-darwin" = "00p6gjwj5daimqbpx0jc6k0aidqzlzyxlbr897krirzybdkj1p5q";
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
