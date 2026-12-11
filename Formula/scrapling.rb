class Scrapling < Formula
  desc "Adaptive web scraping framework and CLI — installed with a private, vendored Python runtime"
  homepage "https://github.com/D4Vinci/Scrapling"
  url "https://files.pythonhosted.org/packages/b0/a2/c1be86397e8347f4e19dbfa112448aa3b8276161b3284feadcb57bf8990d/scrapling-0.5.3.tar.gz"
  sha256 "55f5b152a364a767fea16d53499cb3e951d6fa44559f9182b11904ab2ac5cffb"
  license "BSD-3-Clause"

  livecheck do
    url :stable
    strategy :pypi
  end

  # Vendored Python and uv. This formula intentionally does NOT `depends_on "python"` —
  # scrapling is installed and run only against this private copy, never against any
  # Python the user has on PATH (system, pyenv, brew, etc).
  resource "python" do
    on_macos do
      on_arm do
        url "https://github.com/astral-sh/python-build-standalone/releases/download/20261210/cpython-3.13.18%2B20261210-aarch64-apple-darwin-install_only_stripped.tar.gz"
        sha256 "8c4a13c2e1f8cd5baad0c25c9a0d8a68b916805d0aa1078a62861d32ec0058f1"
      end
      on_intel do
        url "https://github.com/astral-sh/python-build-standalone/releases/download/20261210/cpython-3.13.18%2B20261210-x86_64-apple-darwin-install_only_stripped.tar.gz"
        sha256 "9186bdf8d0e4e64f21e878f65c9a2275787c3be4d1024307a0ca6d180ec578ac"
      end
    end
  end

  resource "uv" do
    on_macos do
      on_arm do
        url "https://github.com/astral-sh/uv/releases/download/0.13.14/uv-aarch64-apple-darwin.tar.gz"
        sha256 "698daab0890891db80485b6f400c1952b322c651f0a2a0213ce933da91e6a368"
      end
      on_intel do
        url "https://github.com/astral-sh/uv/releases/download/0.13.14/uv-x86_64-apple-darwin.tar.gz"
        sha256 "6d070845aa31c6733cc1e6e1900ffbbbfbaad6069a5a52a6ce5f745f179c9c3b"
      end
    end
  end

  def install
    resource("python").stage libexec/"python"
    resource("uv").stage libexec/"uv"
    pkgshare.mkpath
    cp Pathname(__dir__)/"scrapling-requirements.lock", pkgshare

    (bin/"scrapling").write <<~SH
      #!/bin/bash
      export PLAYWRIGHT_BROWSERS_PATH="${PLAYWRIGHT_BROWSERS_PATH:-#{var}/scrapling/browsers}"
      exec "#{libexec}/venv/bin/scrapling" "$@"
    SH
  end

  # The venv is built here, not in `install`: Homebrew relinks every Mach-O file that `install`
  # leaves behind, and it cannot rewrite the dylib ID of orjson's wheel binary (header too small).
  def post_install
    ENV["DO_NOT_TRACK"] = "1"
    ENV["UV_NO_CONFIG"] = "1"
    ENV["UV_PYTHON_DOWNLOADS"] = "never"

    (var/"scrapling/browsers").mkpath

    uv = (libexec/"uv").glob("**/uv").first
    venv = libexec/"venv"
    system uv, "venv", "--allow-existing", "--python", libexec/"python/bin/python3", venv
    system uv, "pip", "sync", "--no-cache", "--python", venv/"bin/python",
           "--require-hashes", "--only-binary", ":all:",
           pkgshare/"scrapling-requirements.lock"
  end

  def caveats
    <<~EOS
      Browser fetchers need their browsers once:
        scrapling install
      The browsers are stored in #{var}/scrapling/browsers.
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/scrapling --version")
    assert_match "extract", shell_output("#{bin}/scrapling --help")

    (testpath/"page.html").write "<html><body><h1>Hello Scrapling</h1></body></html>"
    system bin/"scrapling", "extract", "get", "file://#{testpath}/page.html", testpath/"out.md"
    assert_match "Hello Scrapling", (testpath/"out.md").read
  end
end
