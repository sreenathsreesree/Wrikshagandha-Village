"""Writes the bind pose of the game's animation skeleton for build_people.py:
    python read_skeleton.py ../../../assets/organic/character/KinemIQ_Mannequin.glb OUT.json"""
import json, struct, sys
import numpy as np
b = open(sys.argv[1], "rb").read(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); data = 20 + n + 8
parent = {c: i for i, q in enumerate(j["nodes"]) for c in q.get("children", [])}; s = j["skins"][0]; a = j["accessors"][s["inverseBindMatrices"]]; v = j["bufferViews"][a["bufferView"]]
M = np.frombuffer(b, "<f4", a["count"] * 16, data + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, 4, 4).transpose(0, 2, 1); name = lambda i: j["nodes"][i]["name"]
json.dump(dict(joints=[name(i) for i in s["joints"]], bind={name(i): np.linalg.inv(m).tolist() for i, m in zip(s["joints"], M)}, parent={name(i): name(parent[i]) for i in s["joints"] if i in parent and parent[i] in s["joints"]}), open(sys.argv[2], "w"))
