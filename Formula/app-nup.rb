class AppNup < Formula
  desc "n-up, multi-column paged output for commands and files"
  homepage "https://github.com/tecolicom/App-nup"
  url "https://cpan.metacpan.org/authors/id/U/UT/UTASHIRO/App-nup-2.04.tar.gz"
  sha256 "5566327c1a5513f0f9613d1d8552eec567fa61dd05983d3b48072673f1f0713d"
  license any_of: ["Artistic-1.0-Perl", "GPL-1.0-or-later"]
  revision 1

  depends_on "autoconf" => :build
  depends_on "cpm"
  # The highlighter of files, by default since 1.20, and that of the
  # code blocks of mdee.  It has no bottle on Intel macOS and on Sonoma
  # or older, where it is built with GHC: nup works without it, with no
  # colors (--without-pandoc).
  depends_on "pandoc" => :recommended
  uses_from_macos "ncurses"

  # The less of this tap, for nup alone: it is put in libexec/less, not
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

    ENV.prepend_create_path "PERL5LIB", libexec/"lib/perl5"

    system "cpm", "install", "--resolver", "metacpan", "--no-default-resolvers", "--show-build-log-on-failure", "--home", buildpath.parent/".cpm", "--man-pages", "-L", libexec, "."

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

    (bin/"nup").write <<~SH
      #!/bin/bash
      export PERL5LIB="#{libexec}/lib/perl5${PERL5LIB:+:$PERL5LIB}"
      export PATH="#{libexec}/less/bin:#{libexec}/bin:$PATH"
      exec "#{libexec}/bin/nup" "$@"
    SH
    (bin/"nup").chmod 0755

    man1.install libexec/"man/man1/nup.1"
  end

  test do
    system bin/"nup", "--version"
    # nup finds the less of libexec/less, which has --align-shift
    system libexec/"less/bin/less", "--align-shift", "-V"
  end
end
