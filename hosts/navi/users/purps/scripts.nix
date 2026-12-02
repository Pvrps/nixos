# Personal command-line tools. Each is a shell script in scripts/, wrapped so
# the commands it calls are always on its PATH and shellcheck runs at build
# time. The capture tools are bound to keys in niri.nix.
{pkgs, ...}: let
  script = name: runtimeInputs:
    pkgs.writeShellApplication {
      inherit name runtimeInputs;
      text = builtins.readFile ./scripts/${name}.sh;
    };
in {
  home.packages = with pkgs; [
    # Screen capture. On this machine screenshot-tool and the image half of
    # editing-tool hand off to Noctalia (see noctalia.nix).
    (script "screenshot-tool" [grim slurp wl-clipboard libnotify coreutils])
    (script "recording-tool" [gpu-screen-recorder slurp procps pulseaudio wl-clipboard libnotify gawk gnugrep coreutils jq niri])
    (script "editing-tool" [satty wl-clipboard libnotify losslesscut-bin coreutils])
    (script "ocr-tool" [slurp grim tesseract wl-clipboard libnotify coreutils])

    # Audiobooks: abd downloads and converts with 2m4b.
    (script "2m4b" [ffmpeg-full python3 gnugrep coreutils])
    (pkgs.writeShellApplication {
      name = "abd";
      runtimeInputs = [curl python3 ffmpeg coreutils gnugrep gnused];
      text =
        ''
          EXTRACTOR="${pkgs.writeText "abd-extractor.py" (builtins.readFile ./scripts/abd-extractor.py)}"
        ''
        + builtins.readFile ./scripts/abd.sh;
    })

    (script "dir2clip" [jq libnotify wl-clipboard file tree gnugrep coreutils findutils])
    (script "gitingest" [jq curl libnotify wl-clipboard gnugrep gum])
    (script "hist-clean" [coreutils gawk gnugrep fzf])
    (script "ports-summary" [lsof coreutils gawk gnugrep fzf])
  ];

  # Config for satty, the annotation tool editing-tool falls back to.
  xdg.configFile."satty/config.toml".text = ''
    [general]
    early-exit = true
    copy-command = "wl-copy --type image/png"
    initial-tool = "brush"
    disable-notifications = true
  '';

  # Fish wrapper: run hist-clean, then drop the invocation itself from
  # history.
  programs.fish.functions.hist-clean = {
    description = "Interactive shell history cleaner";
    body = ''
      command hist-clean $argv
      # Fish writes the invocation to disk before executing, so we must
      # scrub the file directly, then reload into memory.
      set -l histfile ~/.local/share/fish/fish_history
      if test -f "$histfile"
        sed -i -e '/^- cmd: hist-clean/,+1d' "$histfile"
        builtin history merge
      end
    '';
  };
}
