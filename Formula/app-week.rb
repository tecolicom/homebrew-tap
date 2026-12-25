class AppWeek < Formula
  desc "Colorful calendar command with ANSI color support"
  homepage "https://github.com/kaz-utashiro/App-week"
  url "https://cpan.metacpan.org/authors/id/U/UT/UTASHIRO/App-week-1.09.tar.gz"
  sha256 "14ecfc850b33983d255800f62e20ee7871e98614dd8ceb28d7f1356daae6f6e2"
  license any_of: ["Artistic-1.0-Perl", "GPL-1.0-or-later"]
  # 1.09 is older than 1.0701 to Homebrew, which compares 9 and 701
  version_scheme 1

  depends_on "cpm"

  def install
    # Prevent superenv from injecting -mbranch-protection=standard
    # which causes "Illegal instruction" in Docker on arm64
    ENV["HOMEBREW_CCCFG"] = ENV.fetch("HOMEBREW_CCCFG", "").delete("b")

    # Bit::Vector 7.4, pulled in by Date::Calc, declares "enum { false,
    # true }", which C23 rejects since those became keywords.  GCC 15 and
    # later default to C23.  MakeMaker builds XS with $Config{optimize},
    # not CFLAGS, so override it here.  The backslash keeps MakeMaker
    # from splitting the value on the space.
    ENV["PERL_MM_OPT"] = "OPTIMIZE=-O2\\ -std=gnu17"

    ENV.prepend_create_path "PERL5LIB", libexec/"lib/perl5"
    system "cpm", "install", "--resolver", "metacpan", "--no-default-resolvers", "--show-build-log-on-failure", "--home", buildpath.parent/".cpm", "--man-pages", "-L", libexec, "."

    (bin/"week").write <<~SH
      #!/bin/bash
      export PERL5LIB="#{libexec}/lib/perl5${PERL5LIB:+:$PERL5LIB}"
      export PATH="#{libexec}/bin:$PATH"
      exec "#{libexec}/bin/week" "$@"
    SH
    (bin/"week").chmod 0755

    man1.install Dir[libexec/"man/man1/week.1"]
  end

  test do
    system bin/"week", "--version"
  end
end
