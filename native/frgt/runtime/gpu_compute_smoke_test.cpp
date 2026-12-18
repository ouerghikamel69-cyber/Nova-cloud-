#include "compute_descriptors.hpp"
#include "compute_dispatch.hpp"
#include "compute_pipeline.hpp"
#include "gpu_resources.hpp"

#include <vulkan/vulkan.h>

#include <array>
#include <cstdint>
#include <cstring>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

namespace {

void check(VkResult result, const char* operation) {
  if (result != VK_SUCCESS) {
    throw std::runtime_error(std::string(operation) + " failed: " +
                             std::to_string(static_cast<int>(result)));
  }
}

struct Image {
  nova::frgt::VulkanImageResource resource{};
  VkImageView view = VK_NULL_HANDLE;
};

Image make_image(VkPhysicalDevice physical, VkDevice device, uint32_t width,
                 uint32_t height, VkImageUsageFlags usage) {
  VkImageCreateInfo info{VK_STRUCTURE_TYPE_IMAGE_CREATE_INFO};
  info.imageType = VK_IMAGE_TYPE_2D;
  info.format = VK_FORMAT_R8G8B8A8_UNORM;
  info.extent = {width, height, 1};
  info.mipLevels = 1;
  info.arrayLayers = 1;
  info.samples = VK_SAMPLE_COUNT_1_BIT;
  info.tiling = VK_IMAGE_TILING_OPTIMAL;
  info.usage = usage;
  info.sharingMode = VK_SHARING_MODE_EXCLUSIVE;
  info.initialLayout = VK_IMAGE_LAYOUT_UNDEFINED;

  Image image{};
  image.resource = nova::frgt::create_image_resource(
      physical, device, info, VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT);
  VkImageViewCreateInfo view{VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO};
  view.image = image.resource.image;
  view.viewType = VK_IMAGE_VIEW_TYPE_2D;
  view.format = VK_FORMAT_R8G8B8A8_UNORM;
  view.subresourceRange = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1};
  check(vkCreateImageView(device, &view, nullptr, &image.view),
        "vkCreateImageView");
  return image;
}

void upload_image(VkCommandBuffer command, VkImage image, VkBuffer staging,
                  uint32_t width, uint32_t height) {
  VkImageMemoryBarrier to_transfer{VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER};
  to_transfer.srcAccessMask = 0;
  to_transfer.dstAccessMask = VK_ACCESS_TRANSFER_WRITE_BIT;
  to_transfer.oldLayout = VK_IMAGE_LAYOUT_UNDEFINED;
  to_transfer.newLayout = VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL;
  to_transfer.srcQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
  to_transfer.dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
  to_transfer.image = image;
  to_transfer.subresourceRange = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1};
  vkCmdPipelineBarrier(command, VK_PIPELINE_STAGE_TOP_OF_PIPE_BIT,
                       VK_PIPELINE_STAGE_TRANSFER_BIT, 0, 0, nullptr, 0,
                       nullptr, 1, &to_transfer);

  VkBufferImageCopy copy{};
  copy.imageSubresource = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 0, 1};
  copy.imageExtent = {width, height, 1};
  vkCmdCopyBufferToImage(command, staging, image,
                         VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL, 1, &copy);

  VkImageMemoryBarrier to_compute{VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER};
  to_compute.srcAccessMask = VK_ACCESS_TRANSFER_WRITE_BIT;
  to_compute.dstAccessMask = VK_ACCESS_SHADER_READ_BIT;
  to_compute.oldLayout = VK_IMAGE_LAYOUT_TRANSFER_DST_OPTIMAL;
  to_compute.newLayout = VK_IMAGE_LAYOUT_GENERAL;
  to_compute.srcQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
  to_compute.dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
  to_compute.image = image;
  to_compute.subresourceRange = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1};
  vkCmdPipelineBarrier(command, VK_PIPELINE_STAGE_TRANSFER_BIT,
                       VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT, 0, 0, nullptr, 0,
                       nullptr, 1, &to_compute);
}

std::vector<uint32_t> read_spirv(const char* path) {
  FILE* file = std::fopen(path, "rb");
  if (!file) throw std::runtime_error("cannot open compiled frame-generation SPIR-V");
  std::fseek(file, 0, SEEK_END);
  const long bytes = std::ftell(file);
  std::rewind(file);
  if (bytes < 20 || bytes % 4 != 0) {
    std::fclose(file);
    throw std::runtime_error("SPIR-V file has an invalid size");
  }
  std::vector<uint32_t> words(static_cast<size_t>(bytes) / 4);
  const size_t read = std::fread(words.data(), 1, static_cast<size_t>(bytes), file);
  std::fclose(file);
  if (read != static_cast<size_t>(bytes) || words.front() != 0x07230203u)
    throw std::runtime_error("SPIR-V file is incomplete or has an invalid magic");
  return words;
}

}  // namespace

int main(int argc, char** argv) {
  if (argc != 2) {
    std::cerr << "usage: nova_frgt_gpu_smoke_test <frame_generation.spv>\n";
    return 2;
  }

  VkInstance instance = VK_NULL_HANDLE;
  VkDevice device = VK_NULL_HANDLE;
  VkCommandPool command_pool = VK_NULL_HANDLE;
  VkDescriptorPool descriptor_pool = VK_NULL_HANDLE;
  VkImageView previous_view = VK_NULL_HANDLE;
  VkImageView current_view = VK_NULL_HANDLE;
  VkImageView output_view = VK_NULL_HANDLE;
  nova::frgt::VulkanBufferResource previous_upload{}, current_upload{};
  nova::frgt::VulkanBufferResource motion_buffer{}, readback{};
  nova::frgt::VulkanImageResource previous_image{}, current_image{}, output_image{};
  nova::frgt::VulkanComputePipeline pipeline{};

  try {
    constexpr uint32_t width = 16;
    constexpr uint32_t height = 16;
    constexpr VkDeviceSize image_bytes = width * height * 4;
    VkApplicationInfo app{VK_STRUCTURE_TYPE_APPLICATION_INFO};
    app.pApplicationName = "NOVA FRGT Vulkan GPU smoke test";
    app.apiVersion = VK_API_VERSION_1_1;
    VkInstanceCreateInfo instance_info{VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO};
    instance_info.pApplicationInfo = &app;
    check(vkCreateInstance(&instance_info, nullptr, &instance), "vkCreateInstance");

    uint32_t physical_count = 0;
    check(vkEnumeratePhysicalDevices(instance, &physical_count, nullptr),
          "vkEnumeratePhysicalDevices(count)");
    if (physical_count == 0) throw std::runtime_error("no Vulkan physical device found");
    std::vector<VkPhysicalDevice> physical_devices(physical_count);
    check(vkEnumeratePhysicalDevices(instance, &physical_count,
                                     physical_devices.data()),
          "vkEnumeratePhysicalDevices(list)");

    VkPhysicalDevice physical = VK_NULL_HANDLE;
    uint32_t queue_family = UINT32_MAX;
    for (const auto candidate : physical_devices) {
      uint32_t count = 0;
      vkGetPhysicalDeviceQueueFamilyProperties(candidate, &count, nullptr);
      std::vector<VkQueueFamilyProperties> families(count);
      vkGetPhysicalDeviceQueueFamilyProperties(candidate, &count, families.data());
      for (uint32_t i = 0; i < count; ++i) {
        const auto needed = VK_QUEUE_GRAPHICS_BIT | VK_QUEUE_COMPUTE_BIT;
        if ((families[i].queueFlags & needed) == needed) {
          physical = candidate;
          queue_family = i;
          break;
        }
      }
      if (physical != VK_NULL_HANDLE) break;
    }
    if (physical == VK_NULL_HANDLE)
      throw std::runtime_error("no graphics+compute Vulkan queue family found");

    const float priority = 1.0f;
    VkDeviceQueueCreateInfo queue_info{VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO};
    queue_info.queueFamilyIndex = queue_family;
    queue_info.queueCount = 1;
    queue_info.pQueuePriorities = &priority;
    VkDeviceCreateInfo device_info{VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO};
    device_info.queueCreateInfoCount = 1;
    device_info.pQueueCreateInfos = &queue_info;
    check(vkCreateDevice(physical, &device_info, nullptr, &device),
          "vkCreateDevice");
    VkQueue queue = VK_NULL_HANDLE;
    vkGetDeviceQueue(device, queue_family, 0, &queue);
    if (queue == VK_NULL_HANDLE) throw std::runtime_error("Vulkan queue is null");

    previous_upload = nova::frgt::create_buffer_resource(
        physical, device, image_bytes, VK_BUFFER_USAGE_TRANSFER_SRC_BIT,
        VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT,
        VK_MEMORY_PROPERTY_HOST_COHERENT_BIT);
    current_upload = nova::frgt::create_buffer_resource(
        physical, device, image_bytes, VK_BUFFER_USAGE_TRANSFER_SRC_BIT,
        VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT,
        VK_MEMORY_PROPERTY_HOST_COHERENT_BIT);
    readback = nova::frgt::create_buffer_resource(
        physical, device, image_bytes, VK_BUFFER_USAGE_TRANSFER_DST_BIT,
        VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT,
        VK_MEMORY_PROPERTY_HOST_COHERENT_BIT);
    motion_buffer = nova::frgt::create_buffer_resource(
        physical, device, width * height * sizeof(float) * 4,
        VK_BUFFER_USAGE_STORAGE_BUFFER_BIT,
        VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT,
        VK_MEMORY_PROPERTY_HOST_COHERENT_BIT);

    void* mapped = nullptr;
    check(vkMapMemory(device, previous_upload.memory, 0, image_bytes, 0, &mapped),
          "map previous upload");
    std::memset(mapped, 0, static_cast<size_t>(image_bytes));
    vkUnmapMemory(device, previous_upload.memory);
    check(vkMapMemory(device, current_upload.memory, 0, image_bytes, 0, &mapped),
          "map current upload");
    std::memset(mapped, 255, static_cast<size_t>(image_bytes));
    vkUnmapMemory(device, current_upload.memory);
    check(vkMapMemory(device, motion_buffer.memory, 0,
                      width * height * sizeof(float) * 4, 0, &mapped),
          "map motion buffer");
    std::memset(mapped, 0, static_cast<size_t>(width * height * sizeof(float) * 4));
    vkUnmapMemory(device, motion_buffer.memory);

    const auto image_usage = VK_IMAGE_USAGE_STORAGE_BIT |
                             VK_IMAGE_USAGE_TRANSFER_DST_BIT;
    previous_image = make_image(physical, device, width, height, image_usage).resource;
    current_image = make_image(physical, device, width, height, image_usage).resource;
    // Re-create views for the owned images; the temporary view handles are
    // captured separately below to keep destruction explicit.
    VkImageViewCreateInfo view{VK_STRUCTURE_TYPE_IMAGE_VIEW_CREATE_INFO};
    view.viewType = VK_IMAGE_VIEW_TYPE_2D;
    view.format = VK_FORMAT_R8G8B8A8_UNORM;
    view.subresourceRange = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1};
    view.image = previous_image.image;
    check(vkCreateImageView(device, &view, nullptr, &previous_view), "previous image view");
    view.image = current_image.image;
    check(vkCreateImageView(device, &view, nullptr, &current_view), "current image view");

    VkImageCreateInfo output_info{VK_STRUCTURE_TYPE_IMAGE_CREATE_INFO};
    output_info.imageType = VK_IMAGE_TYPE_2D;
    output_info.format = VK_FORMAT_R8G8B8A8_UNORM;
    output_info.extent = {width, height, 1};
    output_info.mipLevels = 1;
    output_info.arrayLayers = 1;
    output_info.samples = VK_SAMPLE_COUNT_1_BIT;
    output_info.tiling = VK_IMAGE_TILING_OPTIMAL;
    output_info.usage = VK_IMAGE_USAGE_STORAGE_BIT | VK_IMAGE_USAGE_TRANSFER_SRC_BIT;
    output_info.sharingMode = VK_SHARING_MODE_EXCLUSIVE;
    output_info.initialLayout = VK_IMAGE_LAYOUT_UNDEFINED;
    output_image = nova::frgt::create_image_resource(
        physical, device, output_info, VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT);
    view.image = output_image.image;
    check(vkCreateImageView(device, &view, nullptr, &output_view), "output image view");

    pipeline = nova::frgt::create_compute_pipeline(
        device, nova::frgt::ComputePipelineKind::frame_generation,
        read_spirv(argv[1]));
    auto descriptors = nova::frgt::create_compute_descriptor_pool(
        device, {nova::frgt::ComputePipelineKind::frame_generation});
    descriptor_pool = descriptors.pool;
    const VkDescriptorSet set = nova::frgt::allocate_compute_descriptor_set(
        descriptors, pipeline.descriptor_set_layout);
    nova::frgt::write_storage_image_descriptor(device, set, 0, previous_view);
    nova::frgt::write_storage_image_descriptor(device, set, 1, current_view);
    nova::frgt::write_storage_buffer_descriptor(
        device, set, 2, motion_buffer.buffer, 0,
        width * height * sizeof(float) * 4);
    nova::frgt::write_storage_image_descriptor(device, set, 3, output_view);

    VkCommandPoolCreateInfo pool_info{VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO};
    pool_info.queueFamilyIndex = queue_family;
    check(vkCreateCommandPool(device, &pool_info, nullptr, &command_pool),
          "vkCreateCommandPool");
    VkCommandBufferAllocateInfo alloc{VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO};
    alloc.commandPool = command_pool;
    alloc.level = VK_COMMAND_BUFFER_LEVEL_PRIMARY;
    alloc.commandBufferCount = 1;
    VkCommandBuffer command = VK_NULL_HANDLE;
    check(vkAllocateCommandBuffers(device, &alloc, &command),
          "vkAllocateCommandBuffers");
    VkCommandBufferBeginInfo begin{VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO};
    begin.flags = VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT;
    check(vkBeginCommandBuffer(command, &begin), "vkBeginCommandBuffer");

    upload_image(command, previous_image.image, previous_upload.buffer, width, height);
    upload_image(command, current_image.image, current_upload.buffer, width, height);

    VkImageMemoryBarrier output_ready{VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER};
    output_ready.dstAccessMask = VK_ACCESS_SHADER_WRITE_BIT;
    output_ready.oldLayout = VK_IMAGE_LAYOUT_UNDEFINED;
    output_ready.newLayout = VK_IMAGE_LAYOUT_GENERAL;
    output_ready.srcQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
    output_ready.dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
    output_ready.image = output_image.image;
    output_ready.subresourceRange = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1};
    vkCmdPipelineBarrier(command, VK_PIPELINE_STAGE_TOP_OF_PIPE_BIT,
                         VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT, 0, 0, nullptr,
                         0, nullptr, 1, &output_ready);

    VkBufferMemoryBarrier motion_ready{VK_STRUCTURE_TYPE_BUFFER_MEMORY_BARRIER};
    motion_ready.srcAccessMask = VK_ACCESS_HOST_WRITE_BIT;
    motion_ready.dstAccessMask = VK_ACCESS_SHADER_READ_BIT;
    motion_ready.srcQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
    motion_ready.dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
    motion_ready.buffer = motion_buffer.buffer;
    motion_ready.offset = 0;
    motion_ready.size = VK_WHOLE_SIZE;
    vkCmdPipelineBarrier(command, VK_PIPELINE_STAGE_HOST_BIT,
                         VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT, 0, 0, nullptr,
                         1, &motion_ready, 0, nullptr);

    nova::frgt::ComputeDispatch dispatch{};
    dispatch.physical_device = physical;
    dispatch.command_buffer = command;
    dispatch.pipeline = pipeline.pipeline;
    dispatch.pipeline_layout = pipeline.pipeline_layout;
    dispatch.descriptor_set = set;
    dispatch.width = width;
    dispatch.height = height;
    nova::frgt::record_frame_generation(dispatch);

    VkImageMemoryBarrier output_to_copy{VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER};
    output_to_copy.srcAccessMask = VK_ACCESS_SHADER_WRITE_BIT;
    output_to_copy.dstAccessMask = VK_ACCESS_TRANSFER_READ_BIT;
    output_to_copy.oldLayout = VK_IMAGE_LAYOUT_GENERAL;
    output_to_copy.newLayout = VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL;
    output_to_copy.srcQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
    output_to_copy.dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
    output_to_copy.image = output_image.image;
    output_to_copy.subresourceRange = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 1, 0, 1};
    vkCmdPipelineBarrier(command, VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT,
                         VK_PIPELINE_STAGE_TRANSFER_BIT, 0, 0, nullptr, 0,
                         nullptr, 1, &output_to_copy);

    VkBufferImageCopy readback_copy{};
    readback_copy.imageSubresource = {VK_IMAGE_ASPECT_COLOR_BIT, 0, 0, 1};
    readback_copy.imageExtent = {width, height, 1};
    vkCmdCopyImageToBuffer(command, output_image.image,
                           VK_IMAGE_LAYOUT_TRANSFER_SRC_OPTIMAL,
                           readback.buffer, 1, &readback_copy);
    VkBufferMemoryBarrier host_read{VK_STRUCTURE_TYPE_BUFFER_MEMORY_BARRIER};
    host_read.srcAccessMask = VK_ACCESS_TRANSFER_WRITE_BIT;
    host_read.dstAccessMask = VK_ACCESS_HOST_READ_BIT;
    host_read.srcQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
    host_read.dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
    host_read.buffer = readback.buffer;
    host_read.offset = 0;
    host_read.size = VK_WHOLE_SIZE;
    vkCmdPipelineBarrier(command, VK_PIPELINE_STAGE_TRANSFER_BIT,
                         VK_PIPELINE_STAGE_HOST_BIT, 0, 0, nullptr, 1,
                         &host_read, 0, nullptr);

    check(vkEndCommandBuffer(command), "vkEndCommandBuffer");
    VkSubmitInfo submit{VK_STRUCTURE_TYPE_SUBMIT_INFO};
    submit.commandBufferCount = 1;
    submit.pCommandBuffers = &command;
    check(vkQueueSubmit(queue, 1, &submit, VK_NULL_HANDLE), "vkQueueSubmit");
    check(vkQueueWaitIdle(queue), "vkQueueWaitIdle");

    check(vkMapMemory(device, readback.memory, 0, image_bytes, 0, &mapped),
          "map GPU readback");
    const auto* pixels = static_cast<const uint8_t*>(mapped);
    const size_t center = (static_cast<size_t>(height / 2) * width + width / 2) * 4;
    for (int channel = 0; channel < 4; ++channel) {
      if (pixels[center + channel] < 126 || pixels[center + channel] > 129) {
        vkUnmapMemory(device, readback.memory);
        throw std::runtime_error("GPU frame-generation output is not the expected midpoint blend");
      }
    }
    vkUnmapMemory(device, readback.memory);

    check(vkDeviceWaitIdle(device), "vkDeviceWaitIdle");
    if (descriptor_pool != VK_NULL_HANDLE)
      vkDestroyDescriptorPool(device, descriptor_pool, nullptr);
    descriptor_pool = VK_NULL_HANDLE;
    nova::frgt::destroy_compute_pipeline(pipeline);
    if (previous_view) vkDestroyImageView(device, previous_view, nullptr);
    if (current_view) vkDestroyImageView(device, current_view, nullptr);
    if (output_view) vkDestroyImageView(device, output_view, nullptr);
    nova::frgt::destroy_image_resource(previous_image);
    nova::frgt::destroy_image_resource(current_image);
    nova::frgt::destroy_image_resource(output_image);
    nova::frgt::destroy_buffer_resource(previous_upload);
    nova::frgt::destroy_buffer_resource(current_upload);
    nova::frgt::destroy_buffer_resource(motion_buffer);
    nova::frgt::destroy_buffer_resource(readback);
    if (command_pool) vkDestroyCommandPool(device, command_pool, nullptr);
    vkDestroyDevice(device, nullptr);
    vkDestroyInstance(instance, nullptr);
    std::cout << "PASS: Vulkan compute dispatch executed and read back the expected midpoint frame.\n";
    return 0;
  } catch (const std::exception& error) {
    std::cerr << "FAIL: " << error.what() << "\n";
    if (device != VK_NULL_HANDLE) {
      vkDeviceWaitIdle(device);
      if (descriptor_pool) vkDestroyDescriptorPool(device, descriptor_pool, nullptr);
      nova::frgt::destroy_compute_pipeline(pipeline);
      if (previous_view) vkDestroyImageView(device, previous_view, nullptr);
      if (current_view) vkDestroyImageView(device, current_view, nullptr);
      if (output_view) vkDestroyImageView(device, output_view, nullptr);
      nova::frgt::destroy_image_resource(previous_image);
      nova::frgt::destroy_image_resource(current_image);
      nova::frgt::destroy_image_resource(output_image);
      nova::frgt::destroy_buffer_resource(previous_upload);
      nova::frgt::destroy_buffer_resource(current_upload);
      nova::frgt::destroy_buffer_resource(motion_buffer);
      nova::frgt::destroy_buffer_resource(readback);
      if (command_pool) vkDestroyCommandPool(device, command_pool, nullptr);
      vkDestroyDevice(device, nullptr);
    }
    if (instance) vkDestroyInstance(instance, nullptr);
    return 1;
  }
}
