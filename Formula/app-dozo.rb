class AppDozo < Formula
  desc "Dozo, Docker with Zero Overhead"
  homepage "https://github.com/tecolicom/App-dozo"
  url "https://cpan.metacpan.org/authors/id/U/UT/UTASHIRO/App-dozo-1.04.tar.gz"
  sha256 "f4403a9e0d3076f9703c23c0a7231f35a078d50b72519c598d915706de6c251b"
  license "MIT"

  depends_on "tecolicom/tap/getoptlong-bash"

  def install
    bin.install "script/dozo"
    if which("pod2man")
      system "pod2man", "--name=dozo", "--section=1",
             "lib/App/dozo.pm", "dozo.1"
      man1.install "dozo.1"
    end
  end

  test do
    system bin/"dozo", "--version"
  end
end
