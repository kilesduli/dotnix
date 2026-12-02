{
  source-rime-moran,
  stdenvNoCC,
  lib,
  ...
}:

stdenvNoCC.mkDerivation {
  pname = "rime-moran";
  version = "0-unstable-${source-rime-moran.date}";
  inherit (source-rime-moran) src;

  patches = [
    ./0001-open-rime-file-check-shared-data-dir.patch
  ];

  dontConfigure = true;
  dontBuild = true;

  # Keep strictly disjoint from rime-prelude (do not install default.yaml,
  # key_bindings.yaml, punctuation.yaml, or symbols.yaml).
  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/rime-data/lua $out/share/rime-data/opencc
    install -Dm644 -t $out/share/rime-data \
      moran*.yaml \
      tiger*.yaml \
      zrlf* \
      *.gram \
      moran_custom_phrases.txt
    install -Dm644 -t $out/share/rime-data/lua lua/*
    install -Dm644 -t $out/share/rime-data/opencc opencc/*

    runHook postInstall
  '';

  meta = {
    description = "Rime Moran (trad) input schema with ZRM auxcode and octagram data";
    homepage = "https://github.com/rimeinn/rime-moran";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.all;
  };
}
