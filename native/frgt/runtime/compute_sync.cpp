#include "compute_sync.hpp"

#include <stdexcept>

namespace nova::frgt {

void record_compute_write_to_read_barrier(
    VkCommandBuffer command_buffer,
    VkBuffer buffer,
    VkDeviceSize buffer_size,
    VkImage image) {
  if (command_buffer == VK_NULL_HANDLE || buffer == VK_NULL_HANDLE ||
      image == VK_NULL_HANDLE || buffer_size == 0) {
    throw std::invalid_argument(
        "NOVA FRGT compute barrier requires valid command/resource handles "
        "and a non-zero buffer size");
  }

  VkBufferMemoryBarrier buffer_barrier{
      VK_STRUCTURE_TYPE_BUFFER_MEMORY_BARRIER};
  buffer_barrier.srcAccessMask = VK_ACCESS_SHADER_WRITE_BIT;
  buffer_barrier.dstAccessMask = VK_ACCESS_SHADER_READ_BIT;
  buffer_barrier.srcQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
  buffer_barrier.dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
  buffer_barrier.buffer = buffer;
  buffer_barrier.offset = 0;
  buffer_barrier.size = buffer_size;

  VkImageMemoryBarrier image_barrier{
      VK_STRUCTURE_TYPE_IMAGE_MEMORY_BARRIER};
  image_barrier.srcAccessMask = VK_ACCESS_SHADER_WRITE_BIT;
  image_barrier.dstAccessMask = VK_ACCESS_SHADER_READ_BIT;
  image_barrier.oldLayout = VK_IMAGE_LAYOUT_GENERAL;
  image_barrier.newLayout = VK_IMAGE_LAYOUT_GENERAL;
  image_barrier.srcQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
  image_barrier.dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED;
  image_barrier.image = image;
  image_barrier.subresourceRange.aspectMask = VK_IMAGE_ASPECT_COLOR_BIT;
  image_barrier.subresourceRange.baseMipLevel = 0;
  image_barrier.subresourceRange.levelCount = 1;
  image_barrier.subresourceRange.baseArrayLayer = 0;
  image_barrier.subresourceRange.layerCount = 1;

  vkCmdPipelineBarrier(
      command_buffer,
      VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT,
      VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT,
      0,
      0, nullptr,
      1, &buffer_barrier,
      1, &image_barrier);
}

}  // namespace nova::frgt
