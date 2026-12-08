cask "docker-offload" do
  arch arm: "aarch64", intel: "x86_64"

  version "0.8.0"
  sha256 arm:   "e22ef4c27cac4cce1640459db69243484b6adcd9139866e33c9bd3f877c3b131",
         intel: "05bf416893e3b0af86bf3d87d422395f3e9f64f1f0308f41f0f3be4ac64e0bd4"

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
              case "$(readlink "$plugin")" in */Caskroom/docker-offload/*) exit 0 ;; esac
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
                echo "Remove it, then install docker-offload again." >&2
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
