#!/usr/bin/env python3
"""Train the NOVA FRGT 2x residual CNN from paired LR/HR image folders.

Expected pairs have identical filenames: --lr-dir/frame.png and
--hr-dir/frame.png, with HR exactly 2x LR. Requires torch and Pillow.
Exports exactly 1075 little-endian float32 parameters compatible with
ai_uhd_upscale.comp. This script does not provide a trained model by itself;
the user must supply a licensed, representative paired dataset.
"""
import argparse
import struct
from pathlib import Path
import random

import torch
from PIL import Image
from torch import nn
from torch.nn import functional as F
from torch.utils.data import Dataset, DataLoader


class PairedImages(Dataset):
    def __init__(self, lr_dir: Path, hr_dir: Path, patch_size: int):
        self.lr_dir, self.hr_dir = lr_dir, hr_dir
        self.patch_size = patch_size
        self.files = sorted(p.name for p in lr_dir.iterdir()
                            if p.suffix.lower() in {".png", ".jpg", ".jpeg", ".bmp"}
                            and (hr_dir / p.name).is_file())
        if not self.files:
            raise ValueError("No matching LR/HR image filenames found")

    def __len__(self):
        return len(self.files)

    def __getitem__(self, index):
        name = self.files[index]
        with Image.open(self.lr_dir / name) as im:
            lr = torch.from_numpy(__import__("numpy").array(im.convert("RGB")).copy())
        with Image.open(self.hr_dir / name) as im:
            hr = torch.from_numpy(__import__("numpy").array(im.convert("RGB")).copy())
        lr = lr.permute(2, 0, 1).float() / 255.0
        hr = hr.permute(2, 0, 1).float() / 255.0
        if hr.shape[-2:] != (lr.shape[-2] * 2, lr.shape[-1] * 2):
            raise ValueError(f"{name}: HR image must be exactly 2x LR")
        if lr.shape[-2] < self.patch_size or lr.shape[-1] < self.patch_size:
            raise ValueError(f"{name}: LR image is smaller than patch size {self.patch_size}")
        top = random.randint(0, lr.shape[-2] - self.patch_size)
        left = random.randint(0, lr.shape[-1] - self.patch_size)
        lr = lr[:, top:top+self.patch_size, left:left+self.patch_size]
        hr = hr[:, top*2:(top+self.patch_size)*2, left*2:(left+self.patch_size)*2]
        return lr, hr


def make_features(x):
    y = (x[:, 0:1] * 0.2126 + x[:, 1:2] * 0.7152 +
         x[:, 2:3] * 0.0722)
    padded = F.pad(y, (1, 1, 1, 1), mode="replicate")
    left, right = padded[:, :, 1:-1, :-2], padded[:, :, 1:-1, 2:]
    up, down = padded[:, :, :-2, 1:-1], padded[:, :, 2:, 1:-1]
    gx, gy = (right - left) * 0.5, (down - up) * 0.5
    contrast = (left-y).abs() + (right-y).abs() + (up-y).abs() + (down-y).abs()
    return torch.cat((x, gx, gy, contrast, torch.ones_like(y)), dim=1)


class NovaUHD2x(nn.Module):
    def __init__(self):
        super().__init__()
        self.conv1 = nn.Conv2d(7, 16, 3, padding=1, padding_mode="replicate")
        self.conv2 = nn.Conv2d(16, 3, 1)

    def forward(self, x):
        features = make_features(x)
        hidden = F.relu(self.conv1(features))
        residual = self.conv2(hidden)
        residual = F.interpolate(residual, scale_factor=2, mode="nearest")
        base = F.interpolate(x, scale_factor=2, mode="bilinear",
                             align_corners=False)
        return (base + residual.clamp(-0.20, 0.20)).clamp(0.0, 1.0)


def export_weights(model, output: Path):
    tensors = (model.conv1.weight.detach().cpu().contiguous().view(-1),
               model.conv1.bias.detach().cpu().contiguous().view(-1),
               model.conv2.weight.detach().cpu().contiguous().view(-1),
               model.conv2.bias.detach().cpu().contiguous().view(-1))
    values = torch.cat(tensors).to(torch.float32)
    if values.numel() != 1075 or not torch.isfinite(values).all():
        raise ValueError("Export rejected: expected 1075 finite float32 parameters")
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(struct.pack("<1075f", *values.tolist()))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--lr-dir", type=Path, required=True)
    parser.add_argument("--hr-dir", type=Path, required=True)
    parser.add_argument("--output", type=Path, default=Path("nova_uhd_2x.f32"))
    parser.add_argument("--epochs", type=int, default=30)
    parser.add_argument("--batch-size", type=int, default=4)
    parser.add_argument("--patch-size", type=int, default=64)
    parser.add_argument("--learning-rate", type=float, default=1e-3)
    parser.add_argument("--seed", type=int, default=42)
    args = parser.parse_args()
    if args.epochs < 1 or args.batch_size < 1 or args.patch_size < 8 or args.learning_rate <= 0:
        parser.error("epochs, batch-size and learning-rate must be positive")
    torch.manual_seed(args.seed)
    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    dataset = PairedImages(args.lr_dir, args.hr_dir, args.patch_size)
    loader = DataLoader(dataset, batch_size=args.batch_size, shuffle=True,
                        num_workers=0)
    model = NovaUHD2x().to(device)
    optimizer = torch.optim.Adam(model.parameters(), lr=args.learning_rate)
    for epoch in range(args.epochs):
        model.train()
        total = 0.0
        for lr, hr in loader:
            lr, hr = lr.to(device), hr.to(device)
            prediction = model(lr)
            loss = F.l1_loss(prediction, hr)
            optimizer.zero_grad(set_to_none=True)
            loss.backward()
            optimizer.step()
            total += loss.item()
        print(f"epoch {epoch+1}/{args.epochs}: L1={total/len(loader):.6f}")
    model.eval()
    export_weights(model, args.output)
    print(f"Exported shader-compatible weights: {args.output} (4300 bytes)")
    print("Next: review dataset license/provenance, compute SHA-256, and validate the artifact.")


if __name__ == "__main__":
    main()
