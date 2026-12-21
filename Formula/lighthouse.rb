class Lighthouse < Formula
  desc "Google Lighthouse web page auditor — installed with a private, vendored Node.js runtime"
  homepage "https://github.com/GoogleChrome/lighthouse"
  url "https://registry.npmjs.org/lighthouse/-/lighthouse-13.9.1.tgz"
  sha256 "1d3762485e839cc5dea835db5a0b49bb1c1f8e031ea9987f235f1bffdf6af7a3"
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
        url "https://nodejs.org/dist/v26.15.1/node-v26.15.1-darwin-arm64.tar.gz"
        sha256 "61736b6519adcc3142aba5a7cffe0763cd750f96b58a27ea4c95f109d9fe6515"
      end
      on_intel do
        url "https://nodejs.org/dist/v26.15.1/node-v26.15.1-darwin-x64.tar.gz"
        sha256 "e03baed9ebdf74d98987bff133984d3546458ace517fe6669c6e995ff0c61a32"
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
