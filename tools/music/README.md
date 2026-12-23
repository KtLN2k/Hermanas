# The music

`score.py` holds the tunes, `band.py` the players. Every sound is a recording of a real instrument from two libraries in the public domain (CC0):
[VSCO 2 CE](https://github.com/sgossner/VSCO-2-CE) and [VCSL](https://github.com/sgossner/VCSL). They are large and are not kept here.

    SOUNDS=/folder/with/both python3 tools/music/score.py             # all ten, into music/soft
    SOUNDS=... python3 score.py theme battle --to /tmp/listen         # two of them, elsewhere

Needs numpy, scipy and ffmpeg. The wav files that it leaves beside the ogg files are for listening and should be deleted before a commit.
The tune is mixed a little above the group in every phrase (`Piece.lead`), what rings over the end is folded into the beginning, so a loop has no seam,
and `check()` names long notes that do not belong to their chord.
