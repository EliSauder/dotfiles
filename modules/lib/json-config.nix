# Merging declared values into JSON config files that an application owns.
#
# Apps like Claude Code, the Claude desktop app, Copilot CLI and Obsidian
# rewrite their own config files whenever a setting changes, so those files
# can't be a read-only symlink into the store. `mkConfigScript` builds the
# activation script that merges declared values in instead: each update either
# replaces one path outright or merges its keys, leaving everything else in the
# file - other settings, keys the app added itself - untouched.
{ lib, pkgs }:
{
  # targets :: [ {
  #   name;         # used for the staged file in the store
  #   file;         # expanded by the shell, so $HOME and ${VAR:-default} work
  #   requirePath;  # optional: skip this target unless this directory exists
  #   updates :: [ { path; value; replace ? false; } ];
  #                 # path [] is the document root; replace writes `value` as
  #                 # is (needed for arrays), otherwise its keys are merged
  # } ]
  mkConfigScript =
    {
      name ? "json-config",
      targets,
    }:
    let
      merge = ''
        reduce ($updates[0][]) as $update (
          .;
          if $update.replace then
            setpath($update.path; $update.value)
          else
            setpath($update.path; (getpath($update.path) // {}) + $update.value)
          end
        )
      '';

      stage =
        target:
        let
          updates = pkgs.writeText "${name}-${target.name}.json" (
            builtins.toJSON (
              map (
                update:
                {
                  replace = false;
                }
                // update
              ) target.updates
            )
          );
        in
        ''
          stage "${target.file}" ${updates} "${target.requirePath or ""}"
        '';
    in
    pkgs.writeShellApplication {
      inherit name;
      runtimeInputs = [ pkgs.jq ];
      text = ''
        # Config files hold tokens and local paths; keep anything we create private.
        umask 077

        # shellcheck disable=SC2016  # a jq program, not shell
        merge=${lib.escapeShellArg merge}

        files=()
        staged=()
        cleanup() {
          if [ ''${#staged[@]} -gt 0 ]; then
            rm -f -- "''${staged[@]}"
          fi
        }
        trap cleanup EXIT

        stage() {
          local file="$1" updates="$2" require="$3" dir tmp
          if [ -n "$require" ] && [ ! -d "$require" ]; then
            echo "${name}: skipping $file, $require does not exist"
            return
          fi
          dir="$(dirname -- "$file")"
          mkdir -p -- "$dir"
          tmp="$(mktemp -- "$dir/.${name}.XXXXXXXX")"
          files+=("$file")
          staged+=("$tmp")
          if [ -e "$file" ]; then
            if [ ! -f "$file" ]; then
              echo "${name}: $file is not a regular file" >&2
              exit 1
            fi
            # Clone the mode the app picked, then overwrite the contents.
            cp -p -- "$file" "$tmp"
            jq --slurpfile updates "$updates" "$merge" -- "$file" >"$tmp"
          else
            printf '{}' | jq --slurpfile updates "$updates" "$merge" >"$tmp"
          fi
        }

        ${lib.concatMapStrings stage targets}
        # Every config parsed, so nothing is half-written if one of them is broken.
        for i in "''${!files[@]}"; do
          if cmp -s -- "''${staged[$i]}" "''${files[$i]}"; then
            continue
          fi
          mv -f -- "''${staged[$i]}" "''${files[$i]}"
          echo "${name}: updated ''${files[$i]}"
        done
      '';
    };
}
