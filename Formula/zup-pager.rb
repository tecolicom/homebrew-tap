class ZupPager < Formula
  desc "Display files in columns and pages, and render Markdown"
  homepage "https://github.com/tecolicom/zup-pager"
  license "MIT"

  bottle do
    root_url "https://github.com/tecolicom/homebrew-tap/releases/download/zup-pager-0.2.0"
    sha256 arm64_sequoia: "84cae6034702643676181e6e7d7b028b7bda9ee4b503a996684438f2ecf10dd9"
    sha256 sequoia:       "57f56099cd483063fdd1966d1aea74433a33b0baa3d3f0d986d36f4b8436b1e5"
    sha256 arm64_linux:   "e42f4b8f7ae954a55e8d6518a4088b1bcbc1c3de50405fb1c76f3076dd5eff0c"
    sha256 x86_64_linux:  "e8ca63cdbfaa69c7c1012ac9853cbc68d333cac13f69df4b7958da2bc9e1403a"
  end

  depends_on "autoconf" => :build
  uses_from_macos "ncurses"

  # The version and the sums are written by bin/update-zup.
  on_macos do
    on_arm do
      url "https://github.com/tecolicom/zup-pager/releases/download/zup-v0.2.0/zup-0.2.0-aarch64-apple-darwin.tar.gz"
      sha256 "1e547e70ebc7ff3ea243ce4dc865a3f939101a565ee0d64120939d1a8b7b5572"
    end
    on_intel do
      url "https://github.com/tecolicom/zup-pager/releases/download/zup-v0.2.0/zup-0.2.0-x86_64-apple-darwin.tar.gz"
      sha256 "9d8a103411fe08f0cb015cc2a70058214bb49fc1232fadfaedde8ff54bd1e485"
    end
  end
  on_linux do
    on_arm do
      url "https://github.com/tecolicom/zup-pager/releases/download/zup-v0.2.0/zup-0.2.0-aarch64-unknown-linux-musl.tar.gz"
      sha256 "e09cc154c03b04cc77db811266569b24c99668fb9cbc6ce820dd4788e9111e38"
    end
    on_intel do
      url "https://github.com/tecolicom/zup-pager/releases/download/zup-v0.2.0/zup-0.2.0-x86_64-unknown-linux-musl.tar.gz"
      sha256 "76af8529e9ae97fa441b01173fbf43f1d595696e0845e9ac7d2fd37f1ff4d7f1"
    end
  end

  # The less of this tap, for zup alone: it is put in libexec/less, not
  # linked, so it does not conflict with the less of Homebrew.  Keep it
  # the same as Formula/less.rb.
  resource "less" do
    url "https://github.com/kaz-utashiro/less/archive/01707bb73882e5d7833be0a2d7ac8731e908a1f8.tar.gz"
    version "718.1"
    sha256 "28a5f96ff79af16e2442eca84df4b1ad21619c970545e3b0b56ac83cacee6ae0"
  end

  def install
    # Prevent superenv from injecting -mbranch-protection=standard
    # which causes "Illegal instruction" in Docker on arm64
    ENV["HOMEBREW_CCCFG"] = ENV.fetch("HOMEBREW_CCCFG", "").delete("b")

    # Built as in Formula/less.rb
    resource("less").stage do
      with_env(SOURCE_DATE_EPOCH: nil) do
        system "make", "-f", "Makefile.aut", "funcs.h", "help.c", "lessmsg.inc",
               "less.nro", "lesskey.nro", "lessecho.nro"
      end
      system "autoheader"
      system "autoconf"
      system "./configure", "--prefix=#{libexec}/less"
      system "make"
      system "make", "install"
    end

    (libexec/"bin").install "zup"
    (bin/"zup").write <<~SH
      #!/bin/bash
      export PATH="#{libexec}/less/bin:$PATH"
      exec "#{libexec}/bin/zup" "$@"
    SH
    (bin/"zup").chmod 0755

    man1.install "zup.1"
    doc.install "LICENSE", "THIRD-PARTY-LICENSES", "README.md"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/zup --version")
    (testpath/"a.md").write "# Heading\n\ntext\n"
    assert_match "Heading", shell_output("#{bin}/zup --pager= a.md")
    # another less shows the version too, with a message of the option
    output = shell_output("#{libexec}/less/bin/less --align-record=10 --align-shift -V 2>&1")
    refute_match(/no .* option/, output)
    # zup runs the less of libexec/less, and not the first one
    # in PATH
    (testpath/"bin/less").write "#!/bin/sh\necho another less\n"
    (testpath/"bin/less").chmod 0755
    ENV.prepend_path "PATH", testpath/"bin"
    output = shell_output("#{bin}/zup --pager='less --align-shift --version' a.md")
    assert_match(/^less \d/, output)
  end
end
