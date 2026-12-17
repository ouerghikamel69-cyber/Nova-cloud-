#!/usr/bin/env python3
"""Validate the NOVA FRGT UHD model contract without claiming a trained model."""
import json
from pathlib import Path

contract = json.loads(Path(__file__).with_name("uhd_sr_model_contract.json").read_text())
layout = contract["weight_layout"]
expected = (
    layout["conv1_weights"]
    + layout["conv1_bias"]
    + layout["conv2_weights"]
    + layout["conv2_bias"]
)
assert expected == 1075, f"unexpected model parameter count: {expected}"
assert layout["total_float32_values"] == expected
assert layout["minimum_bytes"] == expected * 4
assert contract["supported_scale_factors"] == [2]
assert 4 not in contract["supported_scale_factors"]
assert contract["trained_weights_included"] is False
assert contract["runtime_enabled"] is False
assert contract["artifact"]["sha256"] is None
print("NOVA FRGT UHD contract valid (2x prototype; no trained artifact).")
