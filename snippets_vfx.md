#### VFX Image sequence to ProRes
## -start_number = first frame; profile 3 = ProRes 422 HQ
ffmpeg -framerate 24 -start_number 1001 -i shot.%04d.png -c:v prores_ks -profile:v 3 -pix_fmt yuv422p10le shot.mov


#### VFX Movie to image sequence
ffmpeg -i in.mov -start_number 1001 out.%04d.png


#### VFX Trim a movie without re-encoding
ffmpeg -ss 00:00:10 -to 00:00:20 -i in.mov -c copy out.mov


#### VFX Count frames of a movie
ffprobe -v error -count_frames -select_streams v:0 -show_entries stream=nb_read_frames -of csv=p=0 in.mov


#### VFX EXR header and channels
iinfo -v shot.1001.exr
exrheader shot.1001.exr


#### VFX EXR sequence to sRGB JPG
## linear to sRGB with OIIO's built-in names; use your OCIO names otherwise
oiiotool shot.1001-1100#.exr --colorconvert linear sRGB -o shot.1001-1100#.jpg


#### VFX Resize an EXR by half
oiiotool in.exr --resize 50% -o out.exr


#### VFX Change EXR compression
## zip, piz, dwaa, dwab...
oiiotool in.exr --compression zip -o out.exr


#### VFX Find missing frames
## edit the name, range and padding
for f in $(seq 1001 1100); do [[ -f shot.$(printf %04d $f).exr ]] || echo "missing $f"; done


#### VFX Count frames in a folder
ls *.exr | wc -l


