cask "openchamber-linux" do
  version "2.11.2"

  on_linux do
    arch arm: "aarch64", intel: "x86_64"

    sha256 arm64_linux:  "19a41cc870d4a8f1d79f7d5507a41b824b894763a86d1531e737ef193f1b90f4",
           x86_64_linux: "f7ea0558c5496964c2f12d8b6dc15cba0e480fb411da3a32df55523af79e8a0a"
  end

  url "https://github.com/openchamber/openchamber/releases/download/v#{version}/OpenChamber-#{version}-linux-#{arch}.rpm"
  name "OpenChamber"
  desc "Desktop and web interface for OpenCode AI agent"
  homepage "https://openchamber.dev/"

  livecheck do
    url :url
    strategy :github_latest
  end

  conflicts_with cask: "openchamber"
  depends_on formula: "libarchive"
  depends_on :linux

  binary "openchamber-launcher", target: "openchamber"
  artifact "usr/share/applications/openchamber.desktop",
           target: "#{Dir.home}/.local/share/applications/openchamber.desktop"
  artifact "usr/share/icons/hicolor/512x512/apps/openchamber.png",
           target: "#{Dir.home}/.local/share/icons/hicolor/512x512/apps/openchamber.png"

  preflight_steps do
    run "{{HOMEBREW_PREFIX}}/opt/libarchive/bin/bsdtar",
        args: ["-xf", "{{staged_path}}/OpenChamber-{{version}}-linux-{{arch}}.rpm", "-C", "{{staged_path}}"]
    remove "OpenChamber-{{version}}-linux-{{arch}}.rpm"
    if_path_exists "opt/OpenChamber/resources/app-update.yml" do
      remove "opt/OpenChamber/resources/app-update.yml"
    end
  end
  preflight_steps do
    # The inreplace targets must exist before this sandbox prepares write permissions.
    mkdir_p ".local/share/applications", base: :home
    mkdir_p ".local/share/icons/hicolor/512x512/apps", base: :home
    symlink ".local/share/applications", "applications", source_base: :home

    write_file "openchamber-launcher", <<~SH
      #!/bin/sh
      export PATH="{{HOMEBREW_PREFIX}}/bin:{{HOMEBREW_PREFIX}}/sbin:$PATH"

      ozone_platform_set=false
      for argument in "$@"; do
        case "$argument" in
          --ozone-platform|--ozone-platform=*|--ozone-platform-hint|--ozone-platform-hint=*)
            ozone_platform_set=true
            break
            ;;
        esac
      done

      if [ "$ozone_platform_set" = false ]; then
        set -- --ozone-platform-hint=auto "$@"
      fi

      exec "{{staged_path}}/opt/OpenChamber/openchamber" "$@"
    SH
    set_permissions "openchamber-launcher", "755"

    inreplace "usr/share/applications/openchamber.desktop", /^Exec=.*/,
              "Exec={{HOMEBREW_PREFIX}}/bin/openchamber %U"
    inreplace "usr/share/applications/openchamber.desktop", /^Icon=.*/,
              "Icon={{staged_path}}/opt/OpenChamber/resources/icons/icon.png"
  end

  postflight_steps do
    if_path_exists "/usr/bin/update-desktop-database" do
      run "/usr/bin/update-desktop-database",
          args:           ["{{staged_path}}/applications"],
          writable_paths: [".local/share/applications"],
          writable_base:  :home
    end
  end

  uninstall_postflight_steps do
    if_path_exists "/usr/bin/update-desktop-database" do
      run "/usr/bin/update-desktop-database",
          args:           ["{{staged_path}}/applications"],
          writable_paths: [".local/share/applications"],
          writable_base:  :home
    end
  end

  zap trash: [
    "~/.cache/openchamber",
    "~/.config/OpenChamber",
    "~/.config/openchamber",
  ]
end
