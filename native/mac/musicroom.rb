class Musicroom < Formula
  desc "Wallpaper that becomes an illustrated listening room while music plays"
  homepage "https://github.com/seb-06/musicRoom"
  url "https://github.com/seb-06/musicRoom/archive/refs/tags/v1.3.0.tar.gz"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"
  license "MIT"
  head "https://github.com/seb-06/musicRoom.git", branch: "main"

  depends_on "cmake" => :build
  depends_on "ninja" => :build
  depends_on "qtshadertools" => :build
  depends_on macos: :sonoma
  depends_on "media-control"
  depends_on "qtbase"
  depends_on "qtdeclarative"
  depends_on "qtimageformats"
  depends_on "qtsvg"

  resource "lua" do
    url "https://www.lua.org/ftp/lua-5.4.8.tar.gz"
    sha256 "4f18ddae154e793e46eeab727c59ef1c0c0c2b744e7b94219710d76f530629ae"
  end

  resource "inter" do
    url "https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip"
    sha256 "9883fdd4a49d4fb66bd8177ba6625ef9a64aa45899767dde3d36aa425756b11e"
  end

  def install
    resource("lua").stage buildpath/"lua"
    resource("inter").stage buildpath/"inter"
    args = %W[
      -DFETCHCONTENT_SOURCE_DIR_LUA=#{buildpath}/lua
      -DFETCHCONTENT_SOURCE_DIR_INTER=#{buildpath}/inter
    ]
    system "cmake", "-G", "Ninja", "-S", "native", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    prefix.install "build/stage/Music Room.app"
    bin.write_exec_script prefix/"Music Room.app/Contents/MacOS/musicroom"
  end

  def caveats
    <<~EOS
      Open the settings with:
        musicroom
      To have Music Room in your Applications folder as well:
        ln -sfn "#{opt_prefix}/Music Room.app" /Applications/
    EOS
  end

  test do
    assert_match "musicroom run", shell_output("#{bin}/musicroom --help")
  end
end
