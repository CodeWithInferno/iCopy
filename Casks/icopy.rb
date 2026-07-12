# Homebrew cask for iCopy.
#
# Not yet published to a tap. After the first signed + notarized release:
#   1. Update `version` and paste the sha256 printed by the release workflow.
#   2. Either submit to homebrew/cask or serve from a personal tap:
#        brew tap <owner>/tap && brew install --cask icopy
cask "icopy" do
  version "1.0.0"
  sha256 "REPLACE_WITH_RELEASE_ZIP_SHA256"

  url "https://github.com/CodeWithInferno/iCopy/releases/download/v#{version}/iCopy.zip"
  name "iCopy"
  desc "Liquid Glass clipboard manager for the macOS menu bar"
  homepage "https://github.com/CodeWithInferno/iCopy"

  depends_on macos: ">= :tahoe"

  app "iCopy.app"

  zap trash: [
    "~/Library/Containers/com.pratham.iCopy",
  ]
end
