class Lighthouse < Formula
  desc "Google Lighthouse web page auditor — installed with a private, vendored Node.js runtime"
  homepage "https://github.com/GoogleChrome/lighthouse"
  url "https://registry.npmjs.org/lighthouse/-/lighthouse-13.8.0.tgz"
  sha256 "cdafcff0a049e6290e814fc0cd01a60d2457300b9b1b5837b38d5cff16b2f5ab"
  license "Apache-2.0"

  livecheck do
    url "https://registry.npmjs.org/lighthouse"
    strategy :npm
  end

  # homebrew-core's `lighthouse` (the Ethereum client) also installs `bin/lighthouse`.
  conflicts_with "lighthouse", because: "both install a `lighthouse` binary"

  # Vendored Node.js runtime. This formula intentionally does NOT `depends_on "node"` —
  # lighthouse is installed and run only against this private copy, never against any
  # Node.js the user has on PATH (system, nvm, volta, etc).
  resource "node" do
    on_macos do
      on_arm do
        url "https://nodejs.org/dist/v26.15.0/node-v26.15.0-darwin-arm64.tar.gz"
        sha256 "6de622de10ad1bd66a25d6d5d9cef09aafc9b9985a79e83dfa0d52f0c93be406"
      end
      on_intel do
        url "https://nodejs.org/dist/v26.15.0/node-v26.15.0-darwin-x64.tar.gz"
        sha256 "4cb7bb2d4757f21159359588d340a77df31c6055af4948e0891de910474f7f06"
      end
    end
  end

  def install
    node_dir = libexec/"node"
    resource("node").stage node_dir

    node = node_dir/"bin/node"
    npm_cli = node_dir/"lib/node_modules/npm/bin/npm-cli.js"

    ENV.prepend_path "PATH", node_dir/"bin"
    system node, npm_cli, "install", "--omit=dev", "--ignore-scripts", "--no-audit", "--no-fund"

    libexec.install buildpath.children

    (bin/"lighthouse").write <<~SH
      #!/bin/bash
      exec "#{node}" "#{libexec}/cli/index.js" "$@"
    SH
  end

  test do
    assert_equal version.to_s, shell_output("#{bin}/lighthouse --version").strip
    assert_match "lighthouse <url>", shell_output("#{bin}/lighthouse --help")
  end
end
