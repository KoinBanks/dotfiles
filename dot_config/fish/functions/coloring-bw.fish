function coloring-bw --description 'Convert coloring images to pure black-and-white PNGs'
    set -l source_dir /mnt/c/Users/patri/Desktop/Coloring
    set -l threshold 70

    if test (count $argv) -gt 2
        echo 'Usage: coloring-bw [directory] [threshold-percent]' >&2
        return 2
    end
    if test (count $argv) -ge 1
        set source_dir $argv[1]
    end
    if test (count $argv) -ge 2
        set threshold $argv[2]
    end

    if not string match -rq '^[0-9]{1,3}$' -- "$threshold"; or test "$threshold" -gt 100
        echo 'Threshold must be an integer from 0 to 100.' >&2
        return 2
    end
    if not command -q magick
        echo 'ImageMagick (magick) is required.' >&2
        return 1
    end
    if not test -d "$source_dir"
        echo "Directory not found: $source_dir" >&2
        return 1
    end

    set -l files (find "$source_dir" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \) -print0 | string split0)
    if test (count $files) -eq 0
        echo "No PNG or JPG images found in: $source_dir" >&2
        return 1
    end

    set -l output_dir "$source_dir/black-and-white"
    mkdir -p "$output_dir"; or return 1
    set -l threshold_arg "$threshold%"
    set -l count 0

    for file in $files
        set -l name (path basename -- "$file")
        set -l stem (string replace -r '\.[^.]+$' '' -- "$name")
        magick "$file" -background white -alpha remove -alpha off -colorspace Gray -threshold "$threshold_arg" -colorspace sRGB -type TrueColor -define png:color-type=2 "$output_dir/$stem.png"; or return 1
        set count (math $count + 1)
    end

    echo "Processed $count images into $output_dir (threshold: $threshold%)."
end
