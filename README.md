# erl_vix

Erlang NIF wrapper for [libvips](https://www.libvips.org/) image processing library.
Based on the C NIF code from [akash-akya/vix](https://github.com/akash-akya/vix) (Elixir), repackaged as a standalone Erlang/OTP application.

## Requirements

- Erlang/OTP 26+
- libvips 8.13+ (with development headers)
- pkg-config
- C compiler (gcc or clang)

### Install libvips

```bash
# macOS
brew install vips

# Ubuntu/Debian
sudo apt install libvips-dev

# Fedora
sudo dnf install vips-devel
```

## Build

```bash
make            # compile C NIF + Erlang
make check      # verify libvips found and NIF loads
make test       # run smoke test
make shell      # open rebar3 shell
make clean      # clean build artifacts
make distclean  # remove _build/ and rebar.lock
```

## Usage

### Load and save

```erlang
%% from file
{ok, Img} = erl_vix:new_from_file(<<"photo.jpg">>).

%% from binary (any format — auto-detected)
{ok, Img} = erl_vix:new_from_buffer(JpegBinary).

%% save to file
ok = erl_vix:write_to_file(Img, <<"/tmp/out.webp">>).

%% save to binary buffer
{ok, Bin} = erl_vix:write_to_buffer(Img, <<".jpg">>).
```

### Image metadata

```erlang
W = erl_vix:width(Img).           %% 4000
H = erl_vix:height(Img).          %% 3000
B = erl_vix:bands(Img).           %% 3
A = erl_vix:has_alpha(Img).       %% false
F = erl_vix:format(Img).          %% 'VIPS_FORMAT_UCHAR'
I = erl_vix:interpretation(Img).  %% 'VIPS_INTERPRETATION_sRGB'
```

### Resize

```erlang
%% scale factor
{ok, Half} = erl_vix:resize(Img, 0.5).

%% resize to 1200px on longest side
Scale = 1200.0 / max(erl_vix:width(Img), erl_vix:height(Img)),
{ok, Resized} = erl_vix:resize(Img, Scale).
```

### Thumbnail (resize on load — faster, less memory)

```erlang
%% from file
{ok, Thumb} = erl_vix:thumbnail(<<"photo.jpg">>, 1200).

%% from binary buffer (e.g. after httpc download)
{ok, Thumb} = erl_vix:thumbnail_buffer(JpegBinary, 1200).
```

### Format conversion

```erlang
{ok, WebpBin} = erl_vix:to_webp(Img).
{ok, JpegBin} = erl_vix:to_jpeg(Img, [{<<"Q">>, 85}]).
{ok, PngBin}  = erl_vix:to_png(Img).
{ok, HeicBin} = erl_vix:to_heic(Img, [{<<"Q">>, 90}]).
```

### Other operations

```erlang
{ok, Cropped}  = erl_vix:crop(Img, 100, 100, 500, 500).
{ok, Rotated}  = erl_vix:rotate(Img, 45.0).
{ok, Flipped}  = erl_vix:flip(Img, 'VIPS_DIRECTION_HORIZONTAL').
{ok, Inverted} = erl_vix:invert(Img).
{ok, Blurred}  = erl_vix:gaussblur(Img, 3.0).
{ok, Sharp}    = erl_vix:sharpen(Img).
{ok, Grey}     = erl_vix:colourspace(Img, 'VIPS_INTERPRETATION_B_W').
{ok, Flat}     = erl_vix:flatten(Img).
{ok, Band}     = erl_vix:extract_band(Img, 0).
```

### Generic operation call

Access any of the 331+ libvips operations directly:

```erlang
%% list all available operations
Ops = erl_vix:operation_list().

%% inspect operation arguments
{Desc, Args} = erl_vix:operation_args(<<"smartcrop">>).

%% call any operation by name
{ok, Result} = erl_vix:call(<<"smartcrop">>, [
    {<<"input">>, Img},
    {<<"width">>, 200},
    {<<"height">>, 200}
]).
```

### Typical workflow: download, resize, convert to webp

```erlang
%% download
inets:start(), ssl:start(),
{ok, {{_, 200, _}, _, Body}} =
    httpc:request(get, {Url, []}, [], [{body_format, binary}]),

%% resize to 1200px max side + convert to webp (one-step)
{ok, Thumb} = erl_vix:thumbnail_buffer(Body, 1200),
{ok, WebpBin} = erl_vix:to_webp(Thumb, [{<<"Q">>, 80}]).
```

## Use as dependency

```erlang
%% rebar.config
{deps, [
    {erl_vix, {git, "https://your-repo/erl_vix.git", {branch, "master"}}}
]}.
```

## API reference

### Image I/O

| Function | Description |
|---|---|
| `new_from_file(Path)` | Load image from file path |
| `new_from_buffer(Bin)` | Load image from encoded binary (auto-detects format) |
| `write_to_file(Img, Path)` | Save image to file (format from extension) |
| `write_to_buffer(Img, Suffix)` | Encode image to binary (e.g. `<<".jpg">>`) |
| `new_from_binary(Bin, W, H, Bands, Fmt)` | Create image from raw pixel data |
| `write_to_binary(Img)` | Export raw pixel data |
| `copy_memory(Img)` | Copy image to memory |

### Format conversion (to binary buffer)

| Function | Description |
|---|---|
| `to_webp(Img)` / `to_webp(Img, Opts)` | Convert to WebP |
| `to_jpeg(Img)` / `to_jpeg(Img, Opts)` | Convert to JPEG |
| `to_png(Img)` / `to_png(Img, Opts)` | Convert to PNG |
| `to_heic(Img)` / `to_heic(Img, Opts)` | Convert to HEIC |

Options: `[{<<"Q">>, 1..100}]` for quality.

### Image operations

| Function | Description |
|---|---|
| `resize(Img, Scale)` | Resize by scale factor |
| `thumbnail(Path, Width)` | Smart resize from file |
| `thumbnail_buffer(Bin, Width)` | Smart resize from buffer |
| `crop(Img, Left, Top, W, H)` | Extract region |
| `rotate(Img, Angle)` | Rotate by angle in degrees |
| `flip(Img, Direction)` | Mirror image |
| `invert(Img)` | Invert colours |
| `gaussblur(Img, Sigma)` | Gaussian blur |
| `sharpen(Img)` | Sharpen |
| `colourspace(Img, Space)` | Convert colour space |
| `flatten(Img)` | Remove alpha channel |
| `extract_band(Img, Band)` | Extract single band |
| `composite2(Base, Overlay, Mode, Opts)` | Composite two images |
| `call(OpName, Args)` | Call any vips operation |

### Metadata

| Function | Returns |
|---|---|
| `width(Img)` | Integer |
| `height(Img)` | Integer |
| `bands(Img)` | Integer |
| `has_alpha(Img)` | Boolean |
| `format(Img)` | Atom (e.g. `'VIPS_FORMAT_UCHAR'`) |
| `interpretation(Img)` | Atom (e.g. `'VIPS_INTERPRETATION_sRGB'`) |
| `get_header(Img, Name)` | Raw header value |
| `get_fields(Img)` | List of field names |

## License

C NIF code from [vix](https://github.com/akash-akya/vix) — MIT License.
