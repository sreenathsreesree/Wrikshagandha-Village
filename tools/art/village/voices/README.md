# The voices, for now

Computer voices the founder chose (27 December 2026: "Indian keeper 2 and Indian malli 1"), until real people are recorded. Kokoro-82M by hexgrad and
contributors, Apache License 2.0 (models `kokoro-v1.0.onnx` and `voices-v1.0.bin` from github.com/thewh1teagle/kokoro-onnx, not kept here); the voices
`hm_psi` and `hf_alpha`, made for Hindi, speak English written in Indian sounds, and are then made older (`make_voices.py`).

`malli.txt` and `keeper.txt` hold every line as the game says it, each phrase with its feeling: plain, amused, wonder, tender, sad, firm, call, low.
If a line changes in the game, change it here and make it again; without a recording a line is only read. A real recording takes the place of a
computer one under the same file name (the first twelve letters of the MD5 of the words).
