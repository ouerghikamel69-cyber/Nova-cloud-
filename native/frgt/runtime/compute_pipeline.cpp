#include "compute_pipeline.hpp"

#include <array>
#include <stdexcept>
#include <string>

namespace nova::frgt {
namespace {

void check(VkResult result, const char* operation) {
  if (result != VK_SUCCESS) {
    throw std::runtime_error(std::string("NOVA FRGT ") + operation +
                             " failed: " +
                             std::to_string(static_cast<int>(result)));
  }
}

std::vector<VkDescriptorSetLayoutBinding> bindings_for(
    ComputePipelineKind kind) {
  const auto binding = [](uint32_t index, VkDescriptorType type) {
    VkDescriptorSetLayoutBinding value{};
    value.binding = index;
    value.descriptorType = type;
    value.descriptorCount = 1;
    value.stageFlags = VK_SHADER_STAGE_COMPUTE_BIT;
    return value;
  };
  const auto image = VK_DESCRIPTOR_TYPE_STORAGE_IMAGE;
  const auto buffer = VK_DESCRIPTOR_TYPE_STORAGE_BUFFER;
  switch (kind) {
    case ComputePipelineKind::motion_estimation:
      return {binding(0, image), binding(1, image), binding(2, buffer)};
    case ComputePipelineKind::frame_generation:
      return {binding(0, image), binding(1, image), binding(2, buffer),
              binding(3, image)};
    case ComputePipelineKind::ai_uhd_upscale:
      return {binding(0, image), binding(1, image), binding(2, buffer)};
  }
  throw std::invalid_argument("NOVA FRGT compute pipeline kind is invalid");
}

}  // namespace

VulkanComputePipeline create_compute_pipeline(
    VkDevice device, ComputePipelineKind kind,
    const std::vector<uint32_t>& spirv_words) {
  if (device == VK_NULL_HANDLE) {
    throw std::invalid_argument("NOVA FRGT logical device is required");
  }
  if (spirv_words.size() < 5 ||
      spirv_words.front() != 0x07230203u) {
    throw std::invalid_argument("NOVA FRGT SPIR-V module is invalid");
  }

  const auto bindings = bindings_for(kind);
  VulkanComputePipeline runtime;
  runtime.device = device;
  VkShaderModule shader_module = VK_NULL_HANDLE;

  try {
    VkDescriptorSetLayoutCreateInfo descriptor_info{
        VK_STRUCTURE_TYPE_DESCRIPTOR_SET_LAYOUT_CREATE_INFO};
    descriptor_info.bindingCount = static_cast<uint32_t>(bindings.size());
    descriptor_info.pBindings = bindings.data();
    check(vkCreateDescriptorSetLayout(device, &descriptor_info, nullptr,
                                      &runtime.descriptor_set_layout),
          "vkCreateDescriptorSetLayout");

    VkPipelineLayoutCreateInfo layout_info{
        VK_STRUCTURE_TYPE_PIPELINE_LAYOUT_CREATE_INFO};
    layout_info.setLayoutCount = 1;
    layout_info.pSetLayouts = &runtime.descriptor_set_layout;
    check(vkCreatePipelineLayout(device, &layout_info, nullptr,
                                 &runtime.pipeline_layout),
          "vkCreatePipelineLayout");

    VkShaderModuleCreateInfo shader_info{
        VK_STRUCTURE_TYPE_SHADER_MODULE_CREATE_INFO};
    shader_info.codeSize = spirv_words.size() * sizeof(uint32_t);
    shader_info.pCode = spirv_words.data();
    check(vkCreateShaderModule(device, &shader_info, nullptr, &shader_module),
          "vkCreateShaderModule");

    VkPipelineShaderStageCreateInfo stage{
        VK_STRUCTURE_TYPE_PIPELINE_SHADER_STAGE_CREATE_INFO};
    stage.stage = VK_SHADER_STAGE_COMPUTE_BIT;
    stage.module = shader_module;
    stage.pName = "main";

    VkComputePipelineCreateInfo pipeline_info{
        VK_STRUCTURE_TYPE_COMPUTE_PIPELINE_CREATE_INFO};
    pipeline_info.stage = stage;
    pipeline_info.layout = runtime.pipeline_layout;
    check(vkCreateComputePipelines(device, VK_NULL_HANDLE, 1, &pipeline_info,
                                   nullptr, &runtime.pipeline),
          "vkCreateComputePipelines");
    vkDestroyShaderModule(device, shader_module, nullptr);
    return runtime;
  } catch (...) {
    if (shader_module != VK_NULL_HANDLE)
      vkDestroyShaderModule(device, shader_module, nullptr);
    destroy_compute_pipeline(runtime);
    throw;
  }
}

void destroy_compute_pipeline(VulkanComputePipeline& runtime) noexcept {
  if (runtime.device != VK_NULL_HANDLE) {
    if (runtime.pipeline != VK_NULL_HANDLE)
      vkDestroyPipeline(runtime.device, runtime.pipeline, nullptr);
    if (runtime.pipeline_layout != VK_NULL_HANDLE)
      vkDestroyPipelineLayout(runtime.device, runtime.pipeline_layout, nullptr);
    if (runtime.descriptor_set_layout != VK_NULL_HANDLE)
      vkDestroyDescriptorSetLayout(runtime.device,
                                   runtime.descriptor_set_layout, nullptr);
  }
  runtime.pipeline = VK_NULL_HANDLE;
  runtime.pipeline_layout = VK_NULL_HANDLE;
  runtime.descriptor_set_layout = VK_NULL_HANDLE;
  runtime.device = VK_NULL_HANDLE;
}

}  // namespace nova::frgt
