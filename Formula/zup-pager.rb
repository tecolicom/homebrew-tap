class ZupPager < Formula
  desc "Display files in columns and pages, and render Markdown"
  homepage "https://github.com/tecolicom/zup-pager"
  license "MIT"

  depends_on "autoconf" => :build
  uses_from_macos "ncurses"

  # The version and the sums are written by bin/update-zup.
  on_macos do
    on_arm do
      url "https://github.com/tecolicom/zup-pager/releases/download/zup-v0.1.0/zup-0.1.0-aarch64-apple-darwin.tar.gz"
      sha256 "9ad36baa4a243bc9cea55cd0e34356d0701e92beaa58da3eff57365649ff20df"
    end
    on_intel do
      url "https://github.com/tecolicom/zup-pager/releases/download/zup-v0.1.0/zup-0.1.0-x86_64-apple-darwin.tar.gz"
      sha256 "2f7d9e73dfe8e3a4365af5becd350887839d1dbc5a5eff5c78388470c9324a91"
    end
  end
  on_linux do
    on_arm do
      url "https://github.com/tecolicom/zup-pager/releases/download/zup-v0.1.0/zup-0.1.0-aarch64-unknown-linux-musl.tar.gz"
      sha256 "4cae6ed9726264f123bee633db906e43fcd54a7599f9c4c9b5b65acb20c1e3d2"
    end
    on_intel do
      url "https://github.com/tecolicom/zup-pager/releases/download/zup-v0.1.0/zup-0.1.0-x86_64-unknown-linux-musl.tar.gz"
      sha256 "9f7ebec7d175720bc19fea8f3b56102ab4e8361cc30459de1520c83f3e450517"
    end
  end

  # The less of this tap, for zup alone: it is put in libexec/less, not
  # linked, so it does not conflict with the less of Homebrew.  Keep it
  # the same as Formula/less.rb.
  resource "less" do
    url "https://github.com/kaz-utashiro/less/archive/cd66813cd52340332372dcb3c4d79c804762f797.tar.gz"
    version "716.1"
    sha256 "97e0d99a14d7b3730cbdbf4d1e30c972aeceba456520de14c4e4133fceab01c8"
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

  def caveats
    <<~EOS
      Source files and the code in Markdown are colored when skylighting is
      installed:
        brew install skylighting
    EOS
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
