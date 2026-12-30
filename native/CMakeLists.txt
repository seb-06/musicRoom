cmake_minimum_required(VERSION 3.24)
project(musicroom LANGUAGES C CXX)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_AUTOMOC ON)
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release)
endif()

find_package(Qt6 6.8 REQUIRED COMPONENTS Core DBus Gui Network Qml Quick ShaderTools WaylandClient)
find_package(LayerShellQt 6 REQUIRED)
find_package(PkgConfig REQUIRED)
pkg_check_modules(WAYLAND REQUIRED IMPORTED_TARGET wayland-client)

include(FetchContent)
FetchContent_Declare(lua
    URL https://www.lua.org/ftp/lua-5.4.8.tar.gz
    URL_HASH SHA256=4f18ddae154e793e46eeab727c59ef1c0c0c2b744e7b94219710d76f530629ae)
FetchContent_Declare(inter
    URL https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip
    URL_HASH SHA256=9883fdd4a49d4fb66bd8177ba6625ef9a64aa45899767dde3d36aa425756b11e)
FetchContent_MakeAvailable(lua inter)
file(GLOB LUA ${lua_SOURCE_DIR}/src/*.c)
list(REMOVE_ITEM LUA ${lua_SOURCE_DIR}/src/lua.c ${lua_SOURCE_DIR}/src/luac.c)
add_library(lua STATIC ${LUA})
target_include_directories(lua PUBLIC ${lua_SOURCE_DIR}/src)
target_compile_definitions(lua PRIVATE LUA_USE_POSIX)
target_link_libraries(lua PRIVATE m)

qt_add_executable(musicroom main.cpp shell.cpp io.cpp windows.cpp mpris.cpp tools.cpp)
qt_generate_wayland_protocol_client_sources(musicroom FILES ${CMAKE_CURRENT_SOURCE_DIR}/protocols/wlr-foreign-toplevel-management-unstable-v1.xml)
target_link_libraries(musicroom PRIVATE Qt6::Core Qt6::DBus Qt6::Gui Qt6::Network Qt6::Qml Qt6::Quick LayerShellQt::Interface PkgConfig::WAYLAND lua)
set_target_properties(musicroom PROPERTIES RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/stage/bin)

# the same files the plugin uses, next to the program
set(ROOT ${CMAKE_CURRENT_SOURCE_DIR}/..)
set(SHARE ${CMAKE_BINARY_DIR}/stage/share/musicroom)
foreach(weight Regular Medium SemiBold Bold)
    list(APPEND FONTS ${inter_SOURCE_DIR}/extras/ttf/InterDisplay-${weight}.ttf)
endforeach()
list(APPEND FONTS ${inter_SOURCE_DIR}/LICENSE.txt)
add_custom_target(share ALL
    COMMAND ${CMAKE_COMMAND} -E rm -rf ${SHARE}
    COMMAND ${CMAKE_COMMAND} -E make_directory ${SHARE}/native ${SHARE}/fonts
    COMMAND ${CMAKE_COMMAND} -E copy ${ROOT}/Room.qml ${ROOT}/alone.qml ${ROOT}/shell.qml ${ROOT}/LICENSE ${CMAKE_CURRENT_SOURCE_DIR}/THIRD-PARTY.md ${SHARE}
    COMMAND ${CMAKE_COMMAND} -E copy ${FONTS} ${SHARE}/fonts
    COMMAND ${CMAKE_COMMAND} -E copy_directory ${ROOT}/app ${SHARE}/app
    COMMAND ${CMAKE_COMMAND} -E copy_directory ${ROOT}/assets ${SHARE}/assets
    COMMAND ${CMAKE_COMMAND} -E copy_directory ${ROOT}/config ${SHARE}/config
    COMMAND ${CMAKE_COMMAND} -E copy_directory ${ROOT}/core ${SHARE}/core
    COMMAND ${CMAKE_COMMAND} -E copy_directory ${ROOT}/hosts ${SHARE}/hosts
    COMMAND ${CMAKE_COMMAND} -E copy_directory ${ROOT}/scene ${SHARE}/scene
    COMMAND ${CMAKE_COMMAND} -E copy_directory ${ROOT}/shaders ${SHARE}/shaders
    COMMAND ${CMAKE_COMMAND} -E copy_directory ${CMAKE_CURRENT_SOURCE_DIR}/qml ${SHARE}/native
    COMMAND ${CMAKE_COMMAND} -E copy ${CMAKE_CURRENT_SOURCE_DIR}/app.qmldir ${SHARE}/app/qmldir
    COMMAND ${CMAKE_COMMAND} -E rm -f ${SHARE}/hosts/Dms.qml ${SHARE}/core/covers.sh ${SHARE}/core/hue.sh ${SHARE}/core/radar.py
    COMMAND Qt6::qsb --glsl "300 es,330" --hlsl 50 --msl 12 -o ${SHARE}/native/clip.frag.qsb ${CMAKE_CURRENT_SOURCE_DIR}/qml/clip.frag
    VERBATIM)
