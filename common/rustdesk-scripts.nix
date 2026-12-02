# Shell snippets that write RustDesk's config files. Shared by the system
# daemon (common/nixos/rustdesk.nix) and the user client
# (common/home/rustdesk.nix); both import this file directly.
{
  # Enforces the server settings in RustDesk2.toml, with server address and
  # key both read from files at runtime.
  #
  # The file is rewritten whenever it is missing OR does not contain the
  # expected custom-rendezvous-server value (must be rewrite-if-wrong, not
  # write-once: RustDesk creates a default config pointing at the public
  # rs-ny.rustdesk.com server if it starts first). When the server value is
  # already correct the file is left alone so RustDesk keeps ownership of its
  # other runtime settings.
  mkConfigScript = {
    configFile,
    serverFile,
    keyFile,
  }: ''
    config_file="${configFile}"
    server=$(tr -d '\n' < ${serverFile})
    key=$(tr -d '\n' < ${keyFile})
    if [ ! -f "$config_file" ] || ! grep -qF "custom-rendezvous-server = \"$server\"" "$config_file"; then
      mkdir -p "$(dirname "$config_file")"
      cat > "$config_file" <<EOF
    rendezvous_server = "$server"
    relay_server = "$server"
    api_server = ""
    key = "$key"

    [options]
    custom-rendezvous-server = "$server"
    relay-server = "$server"
    key = "$key"
    EOF
    fi
  '';

  # Seeds the RustDesk permanent password into RustDesk.toml, read at runtime
  # from a sops-managed file.
  #
  # The password is written as plaintext into the `password` field: RustDesk's
  # config loader has decrypt-or-original semantics, so it accepts the value
  # and re-encrypts it on its next save. This is the only reliable headless
  # mechanism: `rustdesk --password` requires root AND an "installed" layout
  # and silently exits 0 without doing anything otherwise.
  #
  # Only the `password` line is touched; the rest of RustDesk.toml (client
  # identity keypair, salt, ...) is preserved. Runs before each service start
  # so secret rotations propagate on restart.
  #
  # Uses only bash builtins + coreutils/grep (no awk): it runs as an
  # ExecStartPre where PATH is minimal, and a missing tool used to leave an
  # empty $tmp that was then mv'd over the config, wiping the device ID and
  # keypair. With `set -eu` any failure aborts before the mv.
  mkPasswordScript = {
    configFile,
    passwordFile,
  }: ''
    set -eu
    config_file="${configFile}"
    pw=$(tr -d '\n' < ${passwordFile})
    # TOML basic-string escaping (backslash, double quote)
    pw=''${pw//\\/\\\\}
    pw=''${pw//\"/\\\"}
    mkdir -p "$(dirname "$config_file")"
    tmp="$config_file.tmp"
    if [ -f "$config_file" ] && grep -q '^password = ' "$config_file"; then
      while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
          "password = "*) printf 'password = "%s"\n' "$pw" ;;
          *) printf '%s\n' "$line" ;;
        esac
      done < "$config_file" > "$tmp"
    else
      # password belongs to the TOML root table: prepend, never append
      # (appending would land inside a [section]).
      { printf 'password = "%s"\n' "$pw"; cat "$config_file" 2>/dev/null || true; } > "$tmp"
    fi
    chmod 600 "$tmp"
    mv "$tmp" "$config_file"
  '';
}
