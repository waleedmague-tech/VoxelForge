import sys, os, glob
from PIL import Image, ImageDraw
ID = sys.argv[1]; out = sys.argv[2]; names = sys.argv[3:]
d = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out_' + ID, 'render')
ims = []
for n in names:
    p = os.path.join(d, n if n.endswith('.png') else '%s_%s.png' % (ID, n))
    if os.path.exists(p):
        im = Image.open(p).convert('RGB').resize((600, 600)); ImageDraw.Draw(im).text((8, 8), n, fill=(255, 0, 0)); ims.append(im)
cols = 3; rows = (len(ims) + cols - 1) // cols
S = Image.new('RGB', (600 * cols, 600 * rows), (40, 40, 40))
for i, im in enumerate(ims): S.paste(im, (600 * (i % cols), 600 * (i // cols)))
S.save(out)
