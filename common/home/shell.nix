# fish + starship. Used by purps on every host (via users/purps.nix) and by
# inori on ciela.
{
  lib,
  config,
  pkgs,
  ...
}: let
  # Collect all individually persisted files across all persistence mounts.
  # These are bind-mounted onto tmpfs files so fd --one-file-system sees them;
  # they must be excluded explicitly by basename.
  # Each entry in .files is an attrset with a .file field (relative path from $HOME).
  persistedFiles =
    lib.concatMap
    (mount: map (f: f.file) (mount.files or []))
    (lib.attrValues config.home.persistence);

  persistedFileExcludes =
    lib.concatMapStrings
    (f: "--exclude \"${baseNameOf f}\" \\\n            ")
    persistedFiles;
in {
  programs.fish = {
    enable = true;
    shellAliases = {
      cp = "cp -i";
      mv = "mv -i";
      mkdir = "mkdir -p";
    };
    interactiveShellInit = ''
      set fish_greeting

      if command -q nix-your-shell
        nix-your-shell fish | source
      end
    '';

    functions = {
      unpersisted = ''
        # List files in $HOME that are NOT in any persisted directory.
        # Persisted directories are bind-mount points that fd --one-file-system
        # won't cross. Persisted individual files are excluded via --exclude
        # flags generated automatically from home.persistence at build time.
        fd \
          --one-file-system \
          --base-directory ~ \
          --type f \
          --hidden \
          --exclude ".cache" \
          --exclude ".npm" \
          ${persistedFileExcludes}$argv \
          .
      '';

      run = ''
        if string match -q "*.AppImage" $argv[1]
          NIXPKGS_ALLOW_UNFREE=1 nix-shell -p appimage-run --run "appimage-run $argv"
        else if string match -q "*.deb" $argv[1]
          set deb_file $argv[1]
          set run_args $argv[2..]
          set tmp_dir (mktemp -d)
          nix-shell -p dpkg --run "dpkg -x \"$deb_file\" \"$tmp_dir\""
          set exe_path (find $tmp_dir/opt $tmp_dir/usr/bin $tmp_dir/usr/share -type f -executable 2>/dev/null | head -n 1)
          if test -n "$exe_path"
            NIXPKGS_ALLOW_UNFREE=1 nix-shell -p steam-run --run "steam-run \"$exe_path\" $run_args"
          else
            echo "Could not find an executable in $deb_file"
          end
          rm -rf $tmp_dir
        else if string match -r -q '\.(tar\.gz|tgz)$' $argv[1]
          set archive_file $argv[1]
          set run_args $argv[2..]
          set tmp_dir (mktemp -d)
          tar -xzf "$archive_file" -C "$tmp_dir"
          # Find the largest executable file to avoid accidentally picking up minor scripts/libraries
          set exe_path (find $tmp_dir -type f -executable -not -name "*.so*" -print0 2>/dev/null | xargs -0 -r ls -S | head -n 1)
          if test -n "$exe_path"
            NIXPKGS_ALLOW_UNFREE=1 nix-shell -p steam-run --run "steam-run \"$exe_path\" $run_args"
          else
            echo "Could not find an executable in $archive_file"
          end
          rm -rf $tmp_dir
        else
          NIXPKGS_ALLOW_UNFREE=1 nix-shell -p steam-run --run "steam-run $argv"
        end
      '';
    };
  };

  programs.starship = {
    enable = true;

    enableFishIntegration = true;
    enableZshIntegration = true;
    enableBashIntegration = true;

    settings = {
      "$schema" = "https://starship.rs/config-schema.json";

      format = pkgs.lib.concatStrings [
        "$hostname"
        "$os"
        "$shell"
        "$username"
        "$git_branch"
        "$directory"
        "$nix_shell"
        "$line_break"
        "$character"
      ];

      hostname = {
        ssh_only = false;
        format = "[$hostname]($style) ";
        style = "fg:240";
      };

      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
      };

      git_branch = {
        disabled = false;
        format = "[$symbol$branch(:$remote_branch)]($style) ";
        style = "white";
        symbol = "";
      };

      os = {
        disabled = false;
        format = "$symbol ";
        symbols = {
          Unknown = "[unknown](dimmed black)";
          Debian = "[debian](fg:#A80030)";
          Ubuntu = "[ubuntu](fg:#E95420)";
          Windows = "[windows](fg:#00A4EF)";
          NixOS = "[nix](fg:#8AE9ff)";
          Kali = "[kali](fg:#25867B)";
        };
      };

      nix_shell = {
        disabled = false;
        format = "[$symbol $name]($style) ";
        symbol = "❄";
        style = "fg:#8AE9ff bold";
        impure_msg = "[impure](fg:#CF3030 bold)";
        pure_msg = "pure";
      };

      shell = {
        disabled = false;
        format = "[$indicator]($style) ";
        style = "dimmed black";
        unknown_indicator = "[unknown](dimmed black)";
        bash_indicator = "[bsh](fg:#F9F1A5)";
        pwsh_indicator = "[psh](fg:#F9F1A5)";
        nu_indicator = "[nu](fg:#F9F1A5)";
        fish_indicator = "[fsh](fg:#F9F1A5)";
      };

      username = {
        disabled = false;
        format = "[$user]($style) ";
        style_user = "fg:#A385FF";
        show_always = true;
      };

      directory = {
        disabled = false;
        format = "[$path]($style)[$read_only]($read_only_style) ";
        style = "dimmed white";
        truncation_length = 1;
        fish_style_pwd_dir_length = 1;
      };
    };
  };
}
