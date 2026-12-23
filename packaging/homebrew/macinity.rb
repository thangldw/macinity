# Draft cask for a personal tap (for example thangldw/homebrew-tap/Casks/macinity.rb).
# Not published: the tap repository does not exist yet, and the release is ad-hoc signed and
# not notarized, so Homebrew's official cask repository would reject it.
# `version` and `sha256` are written from release.json by scripts/sync_cask.py; do not edit them by hand.
cask "macinity" do
  version "3.6.4"
  sha256 "dced0b96b9c8a8f0f7eda87cccf1620ea64b2c3b239060c520e0ffb1c208f7a7"

  url "https://github.com/thangldw/macinity/releases/download/v#{version}/Macinity-#{version}.dmg"
  name "Macinity"
  desc "Native macOS monitoring and utilities workspace"
  homepage "https://github.com/thangldw/macinity"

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
