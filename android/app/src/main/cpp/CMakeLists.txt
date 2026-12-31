cmake_minimum_required(VERSION 3.22)
project(voice C)

add_library(tinyasr STATIC IMPORTED)
set_target_properties(tinyasr PROPERTIES
    IMPORTED_LOCATION ${CMAKE_SOURCE_DIR}/lib/${ANDROID_ABI}/libtinyasr.a)

add_library(voice SHARED voice_jni.c)
target_compile_options(voice PRIVATE -Wall -Wextra -Werror)
target_link_libraries(voice tinyasr m dl)
target_link_options(voice PRIVATE -Wl,-z,max-page-size=16384 -Wl,--exclude-libs,ALL)
