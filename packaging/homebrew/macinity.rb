# Draft cask for a personal tap (for example thangldw/homebrew-tap/Casks/macinity.rb).
# Not published: the tap repository does not exist yet, and the release is ad-hoc signed and
# not notarized, so Homebrew's official cask repository would reject it.
# `version` and `sha256` are written from release.json by scripts/sync_cask.py; do not edit them by hand.
cask "macinity" do
  version "3.2.0"
  sha256 "77f691dc585ae52108ca11fad722a8c8225a418f1e65abbf9fae104b3408f819"

  url "https://github.com/thangldw/macinity/releases/download/v#{version}/Macinity-#{version}.dmg"
  name "Macinity"
  desc "Native macOS monitoring and utilities workspace"
  homepage "https://thangldw.github.io/macinity/"

  depends_on macos: ">= :ventura"

  app "Macinity.app"

  zap trash: [
    "~/Library/Application Support/Toolbox",
    "~/Library/Preferences/com.thang.toolbox.plist",
  ]

  caveats <<~EOS
    Macinity is ad-hoc signed and not notarized. After the first blocked launch, open
    System Settings → Privacy & Security → Open Anyway. Do not disable Gatekeeper.
  EOS
end
