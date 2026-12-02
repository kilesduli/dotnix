{
  source-rime-prelude,
  stdenvNoCC,
  lib,
  ...
}:

stdenvNoCC.mkDerivation {
  pname = "rime-prelude";
  version = "0-unstable-${source-rime-prelude.date}";
  inherit (source-rime-prelude) src;

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/rime-data
    install -Dm644 -t $out/share/rime-data \
      default.yaml \
      key_bindings.yaml \
      punctuation.yaml \
      symbols.yaml

    runHook postInstall
  '';

  meta = {
    description = "Rime prelude basic configuration files";
    homepage = "https://github.com/rime/rime-prelude";
    license = lib.licenses.lgpl3Only;
    platforms = lib.platforms.all;
  };
}
