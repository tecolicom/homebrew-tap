class PandocEmbedz < Formula
  desc "Pandoc filter for embedding data-driven content using Jinja2 templates"
  homepage "https://github.com/tecolicom/pandoc-embedz"
  url "https://files.pythonhosted.org/packages/source/p/pandoc-embedz/pandoc_embedz-1.0.0.tar.gz"
  sha256 "0406183ae688998eba220481a7abe5c7f492d17270ed5f5d160c810da2bec04d"
  license "MIT"

  depends_on "pandoc"
  depends_on "python"

  def install
    python = Formula["python"]
    venv = libexec/"venv"
    system python.opt_bin/"python3", "-m", "venv", venv
    system venv/"bin/pip", "install", "."

    (bin/"pandoc-embedz").write_env_script(
      venv/"bin/pandoc-embedz",
      PATH: "#{venv}/bin:${PATH}"
    )

    # Generate and install man page
    if (buildpath/"man/pandoc-embedz.md").exist?
      system "pandoc", "man/pandoc-embedz.md", "-s", "-t", "man",
             "-o", "man/pandoc-embedz.1"
      man1.install "man/pandoc-embedz.1"
    elsif (buildpath/"man/pandoc-embedz.1").exist?
      man1.install "man/pandoc-embedz.1"
    end
  end

  test do
    system bin/"pandoc-embedz", "--version"
  end
end
