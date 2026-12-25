import sys, cv2, numpy as np
# usage: vframes.py <mp4> <out.png> <t0> <t1> <cols> <rows> [width]
mp4, out, t0, t1, cols, rows = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4]), int(sys.argv[5]), int(sys.argv[6])
W = int(sys.argv[7]) if len(sys.argv) > 7 else 480
cap = cv2.VideoCapture(mp4)
fps = cap.get(cv2.CAP_PROP_FPS); n = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
print('fps', fps, 'frames', n, 'dur', n / fps)
cells = cols * rows
tiles = []
for i in range(cells):
    t = t0 + (t1 - t0) * i / max(cells - 1, 1)
    cap.set(cv2.CAP_PROP_POS_FRAMES, int(t * fps))
    ok, fr = cap.read()
    if not ok:
        fr = np.zeros((270, 480, 3), np.uint8)
    h, w = fr.shape[:2]
    fr = cv2.resize(fr, (W, int(h * W / w)))
    cv2.putText(fr, '%.2f' % t, (6, 22), cv2.FONT_HERSHEY_SIMPLEX, .7, (255, 255, 255), 2)
    tiles.append(fr)
rowsimg = [np.hstack(tiles[r * cols:(r + 1) * cols]) for r in range(rows)]
cv2.imwrite(out, np.vstack(rowsimg))
