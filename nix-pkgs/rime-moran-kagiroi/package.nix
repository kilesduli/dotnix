{
  pkgs,
  stdenvNoCC,
  lib,
  rime-prelude ? pkgs.rime-prelude,
  rime-moran ? pkgs.rime-moran,
  rime-kagiroi ? pkgs.rime-kagiroi,
  ...
}:

stdenvNoCC.mkDerivation {
  pname = "rime-moran-kagiroi";
  version = rime-moran.version;

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    out_dir="$out/share/rime-data"
    mkdir -p "$out_dir"

    # Merge the 3 atomic packages and fail loudly on any unexpected filename collision.
    for pkg in "${rime-prelude}" "${rime-moran}" "${rime-kagiroi}"; do
      src_dir="$pkg/share/rime-data"
      while IFS= read -r -d "" file; do
        rel="''${file#"$src_dir/"}"
        dest="$out_dir/$rel"
        if [ -e "$dest" ] || [ -L "$dest" ]; then
          echo "ERROR: Unexpected filename collision in rime-moran-kagiroi: $rel (from $pkg)" >&2
          exit 1
        fi
        mkdir -p "$(dirname "$dest")"
        ln -s "$file" "$dest"
      done < <(find "$src_dir" \( -type f -o -type l \) -print0)
    done

    runHook postInstall
  '';

  meta = {
    description = "Merged Rime data bundle (prelude + Moran trad + Kagiroi)";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.all;
  };
}
