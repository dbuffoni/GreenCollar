"""Fills the black background between the cut-outs of a texture with the nearest colour, so mipmaps do not bleed black. Usage: bleed.py file.png…"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
for p in sys.argv[1:]:
    a = np.asarray(Image.open(p).convert("RGB")).copy()
    empty = nd.binary_dilation(a.max(2) < 6, iterations=1)      # the edge too, already darkened by the reduction
    i = nd.distance_transform_edt(empty, return_distances=False, return_indices=True)
    Image.fromarray(a[i[0], i[1]]).save(p)
