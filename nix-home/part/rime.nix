{ config, lib, pkgs, ... }:

let
  rimeData = "${pkgs.rime-moran-kagiroi}/share/rime-data";
  rimeDotnixDir = "${config.home.homeDirectory}/dotnix/nix-home/part/rime";

  yamlFormat = pkgs.formats.yaml { };

  # custom phrase files
  outOfStoreFiles = [
    "moran_custom_phrases.txt"
    "kagiroi_custom_phrases.txt"
  ];

  # Custom Lua processor: in Moran's temporary Kagiroi mode (prefix "ojp"),
  # pressing Return commits the converted kana without keeping the leading "ojp".
  # Typing bare "ojp" + Return falls through to commit "ojp" as raw input.
  duliKagiroiReturnLua = pkgs.writeText "duli_kagiroi_return.lua" ''
    local kAccepted = 1
    local kNoop = 2
    local XK_Return = 0xff0d
    local XK_KP_Enter = 0xff8d

    local M = {}

    function M.init(env)
        env.prefix = env.engine.schema.config:get_string("kagiroi/prefix") or "ojp"
    end

    function M.func(key_event, env)
        if key_event:release() or key_event:ctrl() or key_event:alt() or key_event:super() or key_event:shift() then
            return kNoop
        end
        local kc = key_event.keycode
        if kc ~= XK_Return and kc ~= XK_KP_Enter then
            return kNoop
        end

        local ctx = env.engine.context
        if not ctx:is_composing() then
            return kNoop
        end

        local seg = ctx.composition:back()
        if not seg or not seg:has_tag("kagiroi") then
            return kNoop
        end

        local input = ctx.input
        local prefix = env.prefix
        if prefix == "" or input:sub(1, #prefix) ~= prefix or #input <= #prefix then
            return kNoop
        end

        local text = input:sub(#prefix + 1)
        -- Match kagiroi/translator/input_mapping: trailing single 'n' -> 'ん'
        text = text:gsub("n$", "ん")

        env.engine:commit_text(text)
        ctx:clear()
        return kAccepted
    end

    return M
  '';

  # Declarative Rime patches: "<target>.custom.yaml".patch = { ... };
  # Applied to both fcitx5 and emacs-rime.
  commonPatches = {
    "default.custom.yaml".patch = {
      schema_list = [
        { schema = "moran"; }
        { schema = "kagiroi"; }
      ];
      "switcher/save_options" = [
        "full_shape"
        "ascii_punct"
        "simplification"
        "extended_charset"
        "zh_hant"
        "zh_hans"
        "zh_hant_tw"
        "std_t"
        "std_t2s"
        "std_t2tw"
        "std_t2hk"
        "std_t2jp"
        "std_t2dzing"
        "emoji"
        "inflexible"
        "chaifen"
        "pinyinhint"
        "unicode_comment"
      ];
    };

    # Temporary Kagiroi Japanese input inside Moran via "ojp" prefix
    # (replaces Moran's built-in japanese_o segmentor/pattern to avoid conflict),
    # with Return committing kana without keeping the "ojp" prefix.
    "moran.custom.yaml".patch = {
      "schema/dependencies/+" = [ "kagiroi" ];
      "engine/segmentors/@4" = "affix_segmentor@kagiroi";
      "engine/processors/@before 3" = "lua_processor@*kagiroi/kagiroi_kana_speller";
      "engine/processors/@before last" = "lua_processor@*duli_kagiroi_return";
      "engine/translators/+" = [ "lua_translator@*kagiroi/kagiroi_translator" ];
      kagiroi = {
        prefix = "ojp";
        tips = "〔カギロイ〕";
        tag = "kagiroi";
        layout = "romaji";
        speller.__include = "kagiroi:/alphabet/3_dan";
      };
      "recognizer/patterns/japanese_o" = null;
      "recognizer/patterns/kagiroi" = "^(?:ojp|\\xE3\\x81[\\x81-\\xBF]|\\xE3\\x82[\\x80-\\x9F]|\\xE3\\x83\\xBC)(?:\\xE3\\x81[\\x81-\\xBF]|\\xE3\\x82[\\x80-\\x9F]|\\xE3\\x83\\xBC|[a-z\\-;])*$";
    };

    # Enable "C" Moran reverse-lookup in Kagiroi and drop upstream dormant mungyeong keys.
    "kagiroi.custom.yaml".patch = {
      "engine/translators/@before 2" = "reverse_lookup_translator@moran";
      "recognizer/patterns/mungyeong" = null;
      mungyeong = null;
    };
  };

  # Per-frontend overrides merged on top of commonPatches ("/+" lists concatenate).
  frontendPatches = {
    fcitx5 = {
      # Example: "default.custom.yaml".patch = { "menu/page_size" = 7; };
    };

    emacs = {
      "moran.custom.yaml".patch = {
        # Preserve default charset switch (index 1 -> std_t2s simplified).
        "switches/@4/reset" = 1;
      };
    };
  };

  mergePatchBody = common: override:
    let
      allKeys = lib.unique ((builtins.attrNames common) ++ (builtins.attrNames override));
    in
    lib.genAttrs allKeys (k:
      if
        (builtins.hasAttr k common)
        && (builtins.hasAttr k override)
        && (lib.hasSuffix "/+" k)
        && (builtins.isList common.${k})
        && (builtins.isList override.${k})
      then
        common.${k} ++ override.${k}
      else if builtins.hasAttr k override then
        override.${k}
      else
        common.${k}
    );

  mergePatches = common: override:
    let
      allFiles = lib.unique ((builtins.attrNames common) ++ (builtins.attrNames override));
      merged = lib.genAttrs allFiles (file: {
        patch = mergePatchBody ((common.${file} or { }).patch or { }) ((override.${file} or { }).patch or { });
      });
    in
    lib.filterAttrs (_: v: v.patch != { }) merged;

  mkRimeStatic = frontend: overridePatches:
    let
      renderedPatches = lib.mapAttrs
        (filename: doc: yamlFormat.generate "rime-${frontend}-${filename}" doc)
        (mergePatches commonPatches overridePatches);

      installPatchCmds = lib.concatStringsSep "\n" (lib.mapAttrsToList
        (filename: drv: ''
          if [ -e "$out/${filename}" ] || [ -L "$out/${filename}" ]; then
            echo "ERROR: unexpected collision with ${filename} in $out" >&2
            exit 1
          fi
          mkdir -p "$(dirname "$out/${filename}")"
          ln -s "${drv}" "$out/${filename}"
        '')
        renderedPatches);

      stripOutOfStoreCmds = lib.concatMapStringsSep "\n"
        (filename: ''rm -f "$out/${filename}"'')
        outOfStoreFiles;
    in
    pkgs.runCommand "rime-${frontend}-static" { } ''
      mkdir -p "$out"

      # Mirror shared rime-data as real subdirectories with symlinked leaf files
      # so Home Manager recursive linking keeps user dirs writable.
      cp -rs --no-preserve=mode "${rimeData}/." "$out/"

      # Remove files managed directly as editable out-of-store symlinks into dotnix.
      ${stripOutOfStoreCmds}

      # Install custom Lua helpers.
      mkdir -p "$out/lua"
      ln -s "${duliKagiroiReturnLua}" "$out/lua/duli_kagiroi_return.lua"

      # Link Nix-generated *.custom.yaml patch files.
      ${installPatchCmds}

      # Guard: never ship mutable runtime state in static Nix trees.
      for forbidden in installation.yaml user.yaml build; do
        if [ -e "$out/$forbidden" ] || [ -L "$out/$forbidden" ]; then
          echo "ERROR: forbidden runtime path '$forbidden' found in $out" >&2
          exit 1
        fi
      done
      if compgen -G "$out/*.userdb" >/dev/null; then
        echo "ERROR: forbidden *.userdb found in $out" >&2
        exit 1
      fi
    '';

  fcitx5RimeStatic = mkRimeStatic "fcitx5" frontendPatches.fcitx5;
  emacsRimeStatic = mkRimeStatic "emacs" frontendPatches.emacs;

  mkOutOfStoreEntries = prefix:
    lib.listToAttrs (map
      (filename: {
        name = "${prefix}/${filename}";
        value.source = config.lib.file.mkOutOfStoreSymlink "${rimeDotnixDir}/${filename}";
      })
      outOfStoreFiles);
in
{
  xdg.dataFile =
    {
      "rime-data".source = rimeData;

      "fcitx5/rime" = {
        source = fcitx5RimeStatic;
        recursive = true;
      };

      "emacs-rime" = {
        source = emacsRimeStatic;
        recursive = true;
      };
    }
    // (mkOutOfStoreEntries "fcitx5/rime")
    // (mkOutOfStoreEntries "emacs-rime");

  home.activation.rimeSyncAndDeploy = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    SHARED_DIR="${config.xdg.dataHome}/rime-data"

    ensure_installation_yaml() {
      local dir="$1"
      local install_id="$2"

      run mkdir -p "$dir"

      # Never symlink or overwrite existing installation.yaml; only seed a writable default if missing.
      if [ ! -e "$dir/installation.yaml" ] && [ ! -L "$dir/installation.yaml" ]; then
        if [[ -v DRY_RUN ]]; then
          echo "Would create default $dir/installation.yaml (installation_id: $install_id)"
        else
          cat > "$dir/installation.yaml" <<EOF
    installation_id: "$install_id"
    sync_dir: "${config.home.homeDirectory}/.config/rimesync"
    EOF
          chmod 644 "$dir/installation.yaml"
        fi
      fi
    }

    deploy_if_changed() {
      local dir="$1"
      local rev="$2"
      local frontend="$3"
      shift 3
      local rev_file="$dir/.nix-rime-rev"

      if [ "$(cat "$rev_file" 2>/dev/null || true)" = "$rev" ]; then
        return 0
      fi

      if [[ -v DRY_RUN ]]; then
        echo "[rime] Would rebuild $frontend ($dir)"
        return 0
      fi

      echo "[rime] $frontend config changed; rebuilding via rime_deployer..."
      rm -rf "$dir/build"
      "${pkgs.librime-with-plugins}/bin/rime_deployer" --build "$dir" "$SHARED_DIR" "$dir/build"

      # Non-fatal live reload so running fcitx5/emacs drops old mmap cache and picks up the new build/.
      "$@" >/dev/null 2>&1 || true

      printf '%s\n' "$rev" > "$rev_file"
    }

    ensure_installation_yaml "${config.xdg.dataHome}/fcitx5/rime" "rime-moran@fctix"
    deploy_if_changed "${config.xdg.dataHome}/fcitx5/rime" "${fcitx5RimeStatic}" "fcitx5" \
      /usr/bin/busctl --user call org.fcitx.Fcitx5 /controller org.fcitx.Fcitx.Controller1 \
      SetConfig sv fcitx://config/addon/rime/deploy s ""

    ensure_installation_yaml "${config.xdg.dataHome}/emacs-rime" "rime-moran@emacs"
    deploy_if_changed "${config.xdg.dataHome}/emacs-rime" "${emacsRimeStatic}" "emacs" \
      "${config.home.profileDirectory}/bin/emacsclient" --eval "(when (fboundp 'rime-deploy) (rime-deploy))"
  '';
}
