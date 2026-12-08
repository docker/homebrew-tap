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

  # Homebrew does not pass DOCKER_CONFIG to the cask, so the target cannot follow it.
  caveats <<~EOS
    The plugin is linked into ~/.docker/cli-plugins. If DOCKER_CONFIG is set,
    Docker looks in $DOCKER_CONFIG/cli-plugins instead. Link it there:
      mkdir -p "$DOCKER_CONFIG/cli-plugins"
      ln -sf "$HOME/.docker/cli-plugins/docker-offload" "$DOCKER_CONFIG/cli-plugins/"
  EOS
end
