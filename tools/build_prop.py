"""Build MR01 into a NEW offline directory. Never open the game directory for writing."""
from pathlib import Path
import argparse
import hashlib
import struct
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
PALETTE = 'Ice=2,4 Pad=0,0 Rim=0,2 Grip=4,1 Alloy=1,1 Cobalt=3,2 Light=3,4 Stop=4,4'.split()


def verify(data, expected):
    actual = hashlib.sha256(data).hexdigest()
    if actual != expected:
        raise ValueError(f'Unexpected input or incompatible writer: {actual} (expected {expected})')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('sdk', type=Path, help='VISE source tree containing scripts/stream-prop')
    parser.add_argument('donors', type=Path, help='Folder of privately extracted input files')
    parser.add_argument('out', type=Path, help='New, empty staging location (must not exist)')
    args = parser.parse_args()
    tools = args.sdk.resolve() / 'scripts/stream-prop'
    dr = args.donors.resolve() / 'Prop_Am_Camera_Action_01a.#dr'
    typ = args.donors.resolve() / 'am_electronics.#typ'
    verify(dr.read_bytes(), '8889e8337ccc65ce6a00e4323aebbffafe09c01989eda6349f3153627502b7de')
    verify(typ.read_bytes(), '526138731e9a0b957205a81d0009cf285dbbeaa093d238bb3b25009bb1e38cdb')
    if args.out.exists():
        raise FileExistsError(args.out)
    sys.path.insert(0, str(tools))
    import map_types as mt
    with tempfile.TemporaryDirectory() as stage:
        subprocess.run([sys.executable, '-I', str(tools / 'stream_prop.py'),
                        '--obj', str(ROOT / 'model/mr01.obj'), '--name', 'v3_mr01', '--out', stage,
                        '--donor-dr', str(dr), '--donor-typ', str(typ), '--stock-typ',
                        '--palette', *PALETTE], check=True)
        raw = (Path(stage) / 'addon/v3_mr01.zdr').read_bytes()
        original = (Path(stage) / 'am_electronics.ztyp').read_bytes()
    verify(raw, 'f1fd33ad4e777fa5b66f98f70bb96c6115f7afd9c059baa061b52e0326b060d1')
    verify(original, 'b39741d85877d8d36c33b3290d94f586c263b385901c2d2ad83ed1ac95cb26fc')
    # Only the locally generated MR01 model and its own catalogue entry.
    drawable = bytearray(raw)
    lo, hi = (-.38, -.43, -.25), (.38, .43, .86)
    struct.pack_into('<7f', drawable, 48, 0, 0, .305, .81, *lo)
    struct.pack_into('<3f', drawable, 80, *hi)
    for pos in (14736,14768,14864,14896,14992,15024,15120,15152):
        if raw[pos:pos+32] != raw[64:76]+raw[64:68]+raw[80:92]+raw[80:84]:
            raise ValueError('Unexpected LOD layout')
        struct.pack_into('<8f', drawable, pos, *lo, lo[0], *hi, hi[0])
    meta = mt.Meta(original[16:])
    address = mt._find(meta, mt._archetypes(meta)[1], 'v3_mr01')
    fields = meta.structs[meta.blocks[(address & mt.BLOCK_MASK)-1][0]][1]
    if [fields[mt.meta_hash(k)][0] for k in ('bbMin','bbMax','bsCentre','bsRadius')] != [64,76,88,100]:
        raise ValueError('Unexpected archetype layout')
    catalogue = bytearray(original)
    struct.pack_into('<10f', catalogue, 16+meta.where(address)+64, -.24,-.28,-.06,.24,.28,.54,0,0,.24,.49)
    verify(drawable, '621863e359bac0faea439b1260dbef25cdf3cf22a796a9488ad52b48b26a8d8a')
    verify(catalogue, 'f76836c54ace2bfc3c0260a4e30e532840927e008eb7173283b51f600558e4d4')
    args.out.mkdir(parents=True, exist_ok=False)
    (args.out / 'addon').mkdir()
    for name, data in [('addon/v3_mr01.zdr', drawable), ('am_electronics.ztyp', catalogue)]:
        output = args.out / name
        with output.open('xb') as f:
            f.write(data)
        if output.read_bytes() != data:
            raise IOError(output)
        print(output, hashlib.sha256(data).hexdigest())


if __name__ == '__main__':
    main()
