cmake_minimum_required(VERSION 3.16)
project(nova_frgt_vulkan_probe LANGUAGES CXX)

find_package(Vulkan REQUIRED)

add_library(nova_frgt_vulkan_probe STATIC
  vulkan_capabilities.cpp
  compute_dispatch.cpp
)
target_include_directories(nova_frgt_vulkan_probe PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})
target_compile_features(nova_frgt_vulkan_probe PUBLIC cxx_std_17)
target_link_libraries(nova_frgt_vulkan_probe PUBLIC Vulkan::Vulkan)
