"""Repack the pinned ASMR Segmenter ONNX tensors for Voice.hpp. Requires numpy + onnx."""
import hashlib, sys
from pathlib import Path
import numpy as np
import onnx

file = Path(sys.argv[1])
if hashlib.sha256(file.read_bytes()).hexdigest() != '620a53d79391c410d896f3598423725d3a63adc280e0f7b68d42c1eb36e69246':
    raise ValueError("Expected asmr_tiny_crnn_v3_r18_final.onnx")
w = {a.name: onnx.numpy_helper.to_array(a) for a in onnx.load(file).graph.initializer}
params = []
for i, j in enumerate([207,210,213]):
    params.extend([w[f'model.encoder.{i}.0.weight'], w[f'onnx::Conv_{j}'], w[f'onnx::Conv_{j+1}']])
params.extend([w['onnx::MatMul_215'].T, w['model.project.0.bias']])
for i in (233,253):
    params.extend(w[f'onnx::GRU_{i+j}'] for j in range(3))
params.extend([w['onnx::MatMul_256'].T, w['model.head.bias']])
assert sum(a.size for a in params) == 194636
# Filter bank and periodic Hann window as in ASMR Segmenter features.py.
edges = 700 * (10 ** np.linspace(*np.log10(1+np.array([50,7800])/700),66)-1)
f = np.fft.rfftfreq(512,1/16000)
mel = np.maximum(0, np.minimum((f-edges[:-2,None])/np.diff(edges)[:-1,None],
                               (edges[2:,None]-f)/np.diff(edges)[1:,None]))
angle = np.arange(256)*(-2*np.pi/512)
with open(Path(__file__).resolve().parents[1]/'ios'/'Runner'/'Rice'/'Speech.dat','wb') as out:
    out.write(b'TWKVAD01')
    for a in [np.hanning(513)[:-1]/256, np.cos(angle), np.sin(angle), mel, *params]:
        out.write(a.astype('<f4').tobytes())
