#!/usr/bin/env python3
"""Validate NOVA FRGT UHD SR metadata and optional trained float32 artifact.

The repository intentionally contains no trained model. Pass a model file only
after its provenance, license, and expected SHA-256 have been independently
verified. The binary format is exactly 1075 little-endian float32 values.
"""
import argparse
import hashlib
import json
import math
import struct
from pathlib import Path


def validate_contract(path: Path) -> dict:
    contract = json.loads(path.read_text(encoding="utf-8"))
    layout = contract["weight_layout"]
    expected = sum(
        layout[key]
        for key in ("conv1_weights", "conv1_bias", "conv2_weights", "conv2_bias")
    )
    assert expected == 1075, f"unexpected model parameter count: {expected}"
    assert layout["total_float32_values"] == expected
    assert layout["minimum_bytes"] == expected * 4
    assert contract["supported_scale_factors"] == [2]
    assert 4 not in contract["supported_scale_factors"]
    return contract


def validate_artifact(path: Path, expected_sha256: str) -> None:
    blob = path.read_bytes()
    if len(blob) != 1075 * 4:
        raise ValueError(f"expected exactly 4300 bytes, got {len(blob)}")
    actual = hashlib.sha256(blob).hexdigest()
    if actual.lower() != expected_sha256.lower():
        raise ValueError("model SHA-256 does not match the pinned digest")
    values = struct.unpack("<1075f", blob)
    if not all(math.isfinite(value) for value in values):
        raise ValueError("model contains NaN or infinity")
    print(f"Validated finite float32 model artifact: sha256={actual}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--weights", type=Path)
    parser.add_argument("--sha256")
    args = parser.parse_args()
    contract_path = Path(__file__).with_name("uhd_sr_model_contract.json")
    contract = validate_contract(contract_path)
    if args.weights is None:
        if args.sha256 is not None:
            parser.error("--sha256 requires --weights")
        if contract["trained_weights_included"]:
            raise ValueError("manifest claims trained weights but no artifact was supplied")
        print("NOVA FRGT UHD contract valid (2x prototype; no trained artifact).")
        return
    if not args.sha256:
        parser.error("--weights requires a pinned --sha256")
    if not contract["artifact"].get("license"):
        raise ValueError("model license/provenance must be reviewed before loading")
    validate_artifact(args.weights, args.sha256)


if __name__ == "__main__":
    main()
