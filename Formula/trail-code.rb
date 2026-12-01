class TrailCode < Formula
  desc "Context layer for coding agents — installed with a private, vendored Node.js runtime"
  homepage "https://github.com/trailhq/Trail-Code"
  url "https://registry.npmjs.org/@trailhq/trail-code/-/trail-code-0.30.5.tgz"
  sha256 "59494d4273c5829dd3f20e0be7a4de4083f3181ffef2c7c8d82856fe0b944841"
  license "MIT"

  livecheck do
    url "https://registry.npmjs.org/@trailhq%2ftrail-code"
    strategy :npm
  end

  # Vendored Node.js runtime. This formula intentionally does NOT `depends_on "node"` —
  # trail is installed and run only against this private copy, never against any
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

    # Install scripts of dependencies run a bare `node`, so the vendored runtime must be first on PATH.
    ENV.prepend_path "PATH", node_dir/"bin"
    # `brew install` must not send the install event that `npm i -g` sends.
    ENV["DO_NOT_TRACK"] = "1"

    # Install the packed tarball, not the directory: a directory install is a symlink into buildpath.
    system node, npm_cli, "pack", "--ignore-scripts"
    system node, npm_cli, "install", "--global", "--prefix=#{libexec}", "--no-audit", "--no-fund",
           buildpath.glob("*.tgz").first

    package = libexec/"lib/node_modules/@trailhq/trail-code"
    inreplace package/"dist/bin/trail.js", "#!/usr/bin/env node", "#!#{node}"

    # A symlink, not a wrapper: the agent hook shims find the package by following `trail` on PATH.
    bin.install_symlink libexec/"bin/trail"
  end

  test do
    ENV["DO_NOT_TRACK"] = "1"

    assert_equal version.to_s, shell_output("#{bin}/trail --version").strip

    (testpath/"src").mkpath
    (testpath/"src/Greeter.php").write "<?php\nclass Greeter { public function hi() { return 'hi'; } }\n"
    (testpath/"src/Main.kt").write "fun main() { println(\"hi\") }\n"
    system "git", "init", "--quiet", testpath
    system "git", "-C", testpath, "add", "."
    assert_match "parsed: 2 of 2 files", shell_output("#{bin}/trail build #{testpath}")
  end
end
