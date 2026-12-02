{
  source-rime-kagiroi,
  stdenvNoCC,
  lib,
  ...
}:

stdenvNoCC.mkDerivation {
  pname = "rime-kagiroi";
  version = "0-unstable-${source-rime-kagiroi.date}";
  inherit (source-rime-kagiroi) src;

  dontConfigure = true;
  dontBuild = true;

  # Keep strictly disjoint from rime-prelude and exclude lua/kagiroi/dic build inputs.
  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/rime-data/lua/kagiroi $out/share/rime-data/opencc
    install -Dm644 -t $out/share/rime-data \
      kagiroi*.yaml \
      kagiroi.ico \
      kagiroi_custom_phrases.txt
    install -Dm644 -t $out/share/rime-data/lua/kagiroi lua/kagiroi/*.lua
    install -Dm644 -t $out/share/rime-data/opencc opencc/*

    runHook postInstall
  '';

  meta = {
    description = "Rime Kagiroi Japanese input schema";
    homepage = "https://github.com/rimeinn/rime-kagiroi";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.all;
  };
}
