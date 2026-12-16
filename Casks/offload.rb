cask "offload" do
  arch arm: "aarch64", intel: "x86_64"

  version "0.8.30"
  sha256 arm:   "71e06dd6f3405a2bf2990ef3bc6336290dc20e17019dc8f96bf8458ef5849ec9",
         intel: "9600e93b4d7163a8fd67719d2f432283780e2abb96a9482020f0fef5a7dd714b"

  url "https://download.docker.com/mac/static/stable/#{arch}/offload/docker-offload-plugin_#{version}.tgz"
  name "Docker Offload"
  desc "Docker CLI plugin to build and run containers in the cloud"
  homepage "https://docs.docker.com/offload/"

  # Docker looks for CLI plugins in ~/.docker/cli-plugins, not on PATH.
  binary "cli-plugins/docker-offload", target: "~/.docker/cli-plugins/docker-offload"

  # Docker Desktop or a manual install may have put a plugin there. Refuse to replace a newer
  # one, and remove an older one, which Homebrew would otherwise refuse to link over.
  # Steps cannot name the home directory, so .user-home in the staged path links to it.
  preflight_steps do
    on_macos do
      if_path_exists ".docker/cli-plugins/docker-offload", base: :home do
        symlink ".", ".user-home", source_base: :home, overwrite: true
        run "/bin/sh",
            args:           ["-c", <<~'SH', "docker-offload-preflight", "{{staged_path}}/.user-home", "{{version}}"],
              plugin="$(readlink "$1")/.docker/cli-plugins/docker-offload"
              case "$(readlink "$plugin")" in */Caskroom/offload/*) exit 0 ;; esac
              # True if dotted version $1 is greater than $2.
              newer() {
                set -- "$1." "$2."
                while [ -n "$1" ] || [ -n "$2" ]; do
                  a=${1%%.*} b=${2%%.*}
                  [ "${a:-0}" -gt "${b:-0}" ] && return 0
                  [ "${a:-0}" -lt "${b:-0}" ] && return 1
                  set -- "${1#*.}" "${2#*.}"
                done
                return 1
              }
              old=$("$plugin" docker-cli-plugin-metadata 2>/dev/null |
                sed -n 's/.*"Version": *"v\{0,1\}\([0-9][0-9.]*\).*/\1/p')
              if [ -n "$old" ] && newer "$old" "$2"; then
                echo "Error: $plugin is version $old, which is newer than $2." >&2
                echo "Remove it, then install offload again." >&2
                exit 1
              fi
              echo "Warning: replacing $plugin${old:+, version $old}." >&2
              rm -f "$plugin"
            SH
            writable_paths: [".docker/cli-plugins"],
            writable_base:  :home
      end
    end
  end

  # Homebrew does not pass DOCKER_CONFIG to the cask, so the target cannot follow it.
  caveats <<~EOS
    The plugin is linked into ~/.docker/cli-plugins. If DOCKER_CONFIG is set,
    Docker looks in $DOCKER_CONFIG/cli-plugins instead. Link it there:
      mkdir -p "$DOCKER_CONFIG/cli-plugins"
      ln -sf "$HOME/.docker/cli-plugins/docker-offload" "$DOCKER_CONFIG/cli-plugins/"
  EOS
end
