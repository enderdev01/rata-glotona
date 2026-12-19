"""Two-pass loudness normalisation of the rendered trailers to -14 LUFS, true peak -2 dBTP (video stream copied)."""
import json, re, subprocess, sys
for v in sys.argv[1:] or ["16x9", "9x16"]:
    src, dst = f"renders/raw-{v}.mp4", f"renders/rata-glotona-trailer-{v}.mp4"
    out = subprocess.run(["ffmpeg", "-hide_banner", "-i", src, "-af", "loudnorm=I=-14:TP=-2.6:LRA=11:print_format=json", "-f", "null", "-"], capture_output=True, text=True).stderr
    m = json.loads(out[out.rindex("{"): out.rindex("}") + 1])
    af = f"loudnorm=I=-14:TP=-2.6:LRA=11:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true,alimiter=limit=0.7:level=false:attack=1:release=60,aresample=48000"
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", src, "-c:v", "copy", "-af", af, "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", dst], check=True)
    r = subprocess.run(["ffmpeg", "-hide_banner", "-i", dst, "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True).stderr
    i = re.findall(r"I:\s+(-?[\d.]+) LUFS", r)[-1]; p = re.findall(r"Peak:\s+(-?[\d.]+) dBFS", r)[-1]
    fz = subprocess.run(["ffmpeg", "-hide_banner", "-i", dst, "-vf", "freezedetect=n=-60dB:d=0.5", "-map", "0:v:0", "-f", "null", "-"], capture_output=True, text=True).stderr
    print(f"{v}: {i} LUFS, true peak {p} dBTP, frozen stretches {fz.count('freeze_start')}")
