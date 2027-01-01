"""Convert the exact ChickenRice v0.2-st safetensors checkpoint to whisper.cpp F16.
Requires Python 3.10+ and numpy, never imports model code or pickle.
"""
from pathlib import Path
import argparse, hashlib, struct, subprocess, json
import numpy as np

REPO = 'chickenrice0721/whisper-large-v2-translate-zh-v0.2-st'
REF = 'cc6f01704d188c6ed2d1ab84b83734f964c9a45a'
HASHES = {'model.safetensors':'0abdde18518f3902913e4e2124145fb7d4635ebba88fd5c035b71819ec328ad0',
          'vocab.json':'50d6a919f0a0601d56a04eb583c780d18553aa388254ba3158eb6a00f13e2c1a',
          'mel_filters.npz':'7450ae70723a5ef9d341e3cee628c7cb0177f36ce42c44b7ed2bf3325f0f6d4c'}
def asset(folder,name):
    path=folder/name
    if not path.exists():
        url=(f'https://huggingface.co/{REPO}/resolve/{REF}/{name}' if name!='mel_filters.npz'
             else 'https://raw.githubusercontent.com/openai/whisper/main/whisper/assets/mel_filters.npz')
        subprocess.run(['curl','--fail','--location','--retry','4','-o',str(path)+'.part',url],check=True)
        Path(str(path)+'.part').replace(path)
    h=hashlib.sha256()
    with path.open('rb') as f:
        while chunk:=f.read(1<<22): h.update(chunk)
    if h.hexdigest()!=HASHES[name]: raise ValueError(f'File mismatch: {path}')
    return path

def tensor_name(key):
    n=key.removeprefix("model.")
    for a,b in [('encoder.layer_norm.', 'encoder.ln_post.'),('decoder.layer_norm.', 'decoder.ln.'),
                ('embed_positions.weight','positional_embedding'),('embed_tokens.weight','token_embedding.weight'),
                ('.layers.','.blocks.'),('self_attn_layer_norm','attn_ln'),('encoder_attn_layer_norm','cross_attn_ln'),
                ('self_attn.', 'attn.'),('encoder_attn.', 'cross_attn.'),('q_proj.', 'query.'),
                ('k_proj.', 'key.'),('v_proj.', 'value.'),('out_proj.', 'out.'),('final_layer_norm.', 'mlp_ln.'),
                ('fc1.', 'mlp.0.'),('fc2.', 'mlp.2.')]: n=n.replace(a,b)
    return n

def convert(work,out):
    work.mkdir(exist_ok=True,parents=True)
    vocab=json.loads(asset(work,'vocab.json').read_text('utf8'))
    filters=np.load(asset(work,'mel_filters.npz'),allow_pickle=False)['mel_80']
    src=asset(work,'model.safetensors')
    with src.open('rb') as f:
        size,=struct.unpack('<Q',f.read(8)); meta=json.loads(f.read(size))
    meta.pop('__metadata__',None)
    def array(k):
        t=meta[k]
        if t['dtype']!='BF16': raise ValueError(t)
        return np.memmap(src,mode='r',dtype='<u2',offset=8+size+t['data_offsets'][0],shape=tuple(t['shape']))
    if not np.array_equal(array('proj_out.weight'),array('model.decoder.embed_tokens.weight')):
        raise ValueError('Untied token weights are not supported.')
    meta.pop('proj_out.weight')
    # Inverse byte-level BPE encoding.
    plain=[i for i in range(256) if 33<=i<=126 or 161<=i<=172 or i>=174]
    rev={chr(i):i for i in plain}
    rev.update({chr(256+i):b for i,b in enumerate(x for x in range(256) if x not in plain)})
    with out.open('wb') as fp:
        def ints(*a): fp.write(struct.pack('<'+'i'*len(a),*a))
        ints(0x67676d6c,51865,1500,1280,20,32,448,1280,20,32,80,1)
        ints(*filters.shape); filters.astype('<f4').tofile(fp)
        ints(len(vocab))
        for token in sorted(vocab,key=vocab.get):
            b=bytes(rev[c] for c in token); ints(len(b)); fp.write(b)
        for key in meta:
            name=tensor_name(key)
            weights=(array(key).astype('<u4')<<16).view('<f4')
            if name in ('encoder.conv1.bias','encoder.conv2.bias'): weights=weights[:,None]
            half=weights.ndim>1 and not (name.endswith('bias') or name.endswith('positional_embedding'))
            ints(weights.ndim,len(name),int(half),*weights.shape[::-1])
            fp.write(name.encode('ascii')); weights.astype('<f2' if half else '<f4').tofile(fp)
    print(len(meta),'tensors written to',out)

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('cache',type=Path);p.add_argument('output',type=Path)
    a=p.parse_args();convert(a.cache,a.output)
