cmake_minimum_required(VERSION 3.16)
project(nova_frgt_vulkan_probe LANGUAGES CXX)

find_package(Vulkan REQUIRED)

add_library(nova_frgt_hybrid_scheduler STATIC hybrid_scheduler.cpp)
target_include_directories(nova_frgt_hybrid_scheduler PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})
target_compile_features(nova_frgt_hybrid_scheduler PUBLIC cxx_std_17)

add_library(nova_frgt_vulkan_probe STATIC
  vulkan_capabilities.cpp
  compute_dispatch.cpp
  compute_pipeline.cpp
  compute_descriptors.cpp
  compute_sync.cpp
  gpu_resources.cpp
  ray_tracing_device.cpp
  gpu_timestamp_profiler.cpp
  vulkan_frame_contract.cpp
)
target_include_directories(nova_frgt_vulkan_probe PUBLIC ${CMAKE_CURRENT_SOURCE_DIR})
target_compile_features(nova_frgt_vulkan_probe PUBLIC cxx_std_17)
target_link_libraries(nova_frgt_vulkan_probe PUBLIC Vulkan::Vulkan)

add_library(nova_frgt_sdk SHARED sdk_runtime.cpp)
target_include_directories(nova_frgt_sdk PUBLIC
  ${CMAKE_CURRENT_SOURCE_DIR}/../sdk
  ${CMAKE_CURRENT_SOURCE_DIR}
)
target_compile_features(nova_frgt_sdk PUBLIC cxx_std_17)
target_compile_definitions(nova_frgt_sdk PRIVATE NOVA_FRGT_SDK_BUILD)

include(CTest)
if(BUILD_TESTING)
  add_executable(nova_frgt_hybrid_scheduler_test hybrid_scheduler_test.cpp)
  target_link_libraries(nova_frgt_hybrid_scheduler_test PRIVATE nova_frgt_hybrid_scheduler)
  add_test(NAME nova_frgt_hybrid_scheduler_test COMMAND nova_frgt_hybrid_scheduler_test)

  add_executable(nova_frgt_sdk_runtime_test sdk_runtime_test.cpp)
  target_link_libraries(nova_frgt_sdk_runtime_test PRIVATE nova_frgt_sdk)
  add_test(NAME nova_frgt_sdk_runtime_test COMMAND nova_frgt_sdk_runtime_test)

  add_executable(nova_frgt_vulkan_capabilities_test
    vulkan_capabilities_test.cpp
  )
  target_link_libraries(nova_frgt_vulkan_capabilities_test
    PRIVATE nova_frgt_vulkan_probe
  )
  add_test(NAME nova_frgt_vulkan_capabilities_test
    COMMAND nova_frgt_vulkan_capabilities_test
  )

  add_executable(nova_frgt_gpu_resources_test gpu_resources_test.cpp)
  target_link_libraries(nova_frgt_gpu_resources_test PRIVATE nova_frgt_vulkan_probe)
  add_test(NAME nova_frgt_gpu_resources_test COMMAND nova_frgt_gpu_resources_test)

  add_executable(nova_frgt_compute_descriptors_test compute_descriptors_test.cpp)
  target_link_libraries(nova_frgt_compute_descriptors_test PRIVATE nova_frgt_vulkan_probe)
  add_test(NAME nova_frgt_compute_descriptors_test COMMAND nova_frgt_compute_descriptors_test)

  add_executable(nova_frgt_compute_sync_test compute_sync_test.cpp)
  target_link_libraries(nova_frgt_compute_sync_test PRIVATE nova_frgt_vulkan_probe)
  add_test(NAME nova_frgt_compute_sync_test COMMAND nova_frgt_compute_sync_test)

  add_executable(nova_frgt_vulkan_frame_contract_test vulkan_frame_contract_test.cpp)
  target_link_libraries(nova_frgt_vulkan_frame_contract_test PRIVATE nova_frgt_vulkan_probe)
  add_test(NAME nova_frgt_vulkan_frame_contract_test COMMAND nova_frgt_vulkan_frame_contract_test)

  add_executable(nova_frgt_gpu_smoke_test gpu_compute_smoke_test.cpp)
  target_link_libraries(nova_frgt_gpu_smoke_test PRIVATE nova_frgt_vulkan_probe)
  add_test(NAME nova_frgt_gpu_smoke_test
    COMMAND nova_frgt_gpu_smoke_test ${CMAKE_BINARY_DIR}/../frgt-shaders/frame_generation.spv)
endif()
