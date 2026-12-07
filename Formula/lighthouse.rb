class Lighthouse < Formula
  desc "Google Lighthouse web page auditor — installed with a private, vendored Node.js runtime"
  homepage "https://github.com/GoogleChrome/lighthouse"
  url "https://registry.npmjs.org/lighthouse/-/lighthouse-13.7.0.tgz"
  sha256 "32e12a632bf70e1232d17993f42a29e5292493b3e82233e8cf6aec22fbb96037"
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
        url "https://nodejs.org/dist/v26.14.0/node-v26.14.0-darwin-arm64.tar.gz"
        sha256 "1c65aaa7d4f1a86e3448f09c536ea45f6e23e2ef472390eee080e9a8deb9a1fe"
      end
      on_intel do
        url "https://nodejs.org/dist/v26.14.0/node-v26.14.0-darwin-x64.tar.gz"
        sha256 "beb83702da2b17cef03a9b714ece776ccdc4cc424c21d6403e4f5d12d9a74ce8"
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
