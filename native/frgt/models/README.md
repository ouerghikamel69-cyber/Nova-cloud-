# NOVA FRGT AI UHD 2x

This directory contains a **trainable 2x residual CNN pipeline**, not pretrained
weights. No trained model is included or enabled by default.

## 1. Prepare paired data

Provide a licensed dataset with matching filenames:

- `dataset/lr/frame_001.png`: low-resolution RGB image
- `dataset/hr/frame_001.png`: corresponding image at exactly 2x width and height

Use representative game-like content and hold out separate validation images.
Do not train and report quality on the same image pairs.

## 2. Train and export

Install the optional training dependencies:

```bash
python -m pip install -r native/frgt/models/requirements-train.txt
python native/frgt/models/train_uhd_sr.py \
  --lr-dir dataset/lr \
  --hr-dir dataset/hr \
  --epochs 30 \
  --output artifacts/nova_uhd_2x.f32
```

The export is exactly 1075 little-endian float32 values (4300 bytes), in the
tensor order declared by `uhd_sr_model_contract.json`. The training script
uses CUDA when available and CPU otherwise.

## 3. Validate before packaging

Review dataset and model licensing/provenance, then pin the artifact digest:

```bash
sha256sum artifacts/nova_uhd_2x.f32
python native/frgt/models/validate_uhd_sr_contract.py \
  --weights artifacts/nova_uhd_2x.f32 \
  --sha256 YOUR_REVIEWED_SHA256
```

The validator rejects wrong size, digest mismatch, NaN, and infinity. The
manifest must also contain reviewed license/provenance before artifact
validation is allowed.

## 4. Runtime boundary

The Vulkan shader consumes weights through storage-buffer descriptor binding 2.
The host must upload the validated file to a Vulkan storage buffer, bind it
alongside the low/high-resolution images, establish image/buffer barriers,
dispatch the compiled compute pipeline, and wait/synchronize before presenting.

**That host-side Vulkan resource and presentation integration is not yet
implemented.** The shader's bilinear fallback is not AI. Do not enable the AI
label or claim model inference until a trained artifact and GPU integration
have passed image-quality, latency, and stability tests.

Only 2x is supported by this model. 4x requires a separately trained and
validated architecture.
