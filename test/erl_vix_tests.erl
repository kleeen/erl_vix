-module(erl_vix_tests).

-include_lib("eunit/include/eunit.hrl").

%%====================================================================
%% Test fixture: create a 100x100 RGB test image
%%====================================================================

make_test_image() ->
    erl_vix:start_janitor(),
    {ok, Img} = erl_vix:call(<<"black">>,
        [{<<"width">>, 100}, {<<"height">>, 100}, {<<"bands">>, 3}]),
    Img.

%% Create an sRGB test image by roundtripping through JPEG.
%% The "black" op creates MULTIBAND images which some ops (sharpen, has_alpha) don't handle.
make_srgb_test_image() ->
    Img = make_test_image(),
    {ok, Buf} = erl_vix:to_jpeg(Img),
    {ok, Srgb} = erl_vix:new_from_buffer(Buf),
    Srgb.

%% Add an alpha channel to an image using nif_double_array
add_alpha(Img) ->
    CArr = erl_vix_nif:nif_double_array([255.0]),
    {ok, WithAlpha} = erl_vix:call(<<"bandjoin_const">>,
        [{<<"in">>, Img}, {<<"c">>, CArr}]),
    WithAlpha.

%%====================================================================
%% Format roundtrip tests
%%====================================================================

jpeg_roundtrip_test() ->
    Img = make_test_image(),
    {ok, Buf} = erl_vix:to_jpeg(Img),
    ?assert(is_binary(Buf)),
    ?assert(byte_size(Buf) > 0),
    {ok, Img2} = erl_vix:new_from_buffer(Buf),
    ?assertEqual(100, erl_vix:width(Img2)),
    ?assertEqual(100, erl_vix:height(Img2)).

jpeg_quality_test() ->
    Img = make_test_image(),
    {ok, BufHigh} = erl_vix:to_jpeg(Img, [{<<"Q">>, 95}]),
    {ok, BufLow} = erl_vix:to_jpeg(Img, [{<<"Q">>, 10}]),
    ?assert(byte_size(BufHigh) > byte_size(BufLow)).

png_roundtrip_test() ->
    Img = make_test_image(),
    {ok, Buf} = erl_vix:to_png(Img),
    ?assert(is_binary(Buf)),
    ?assert(byte_size(Buf) > 0),
    {ok, Img2} = erl_vix:new_from_buffer(Buf),
    ?assertEqual(100, erl_vix:width(Img2)),
    ?assertEqual(100, erl_vix:height(Img2)),
    ?assertEqual(3, erl_vix:bands(Img2)).

webp_roundtrip_test() ->
    Img = make_test_image(),
    {ok, Buf} = erl_vix:to_webp(Img),
    ?assert(is_binary(Buf)),
    {ok, Img2} = erl_vix:new_from_buffer(Buf),
    ?assertEqual(100, erl_vix:width(Img2)),
    ?assertEqual(100, erl_vix:height(Img2)).

heic_roundtrip_test() ->
    Img = make_test_image(),
    case erl_vix:to_heic(Img) of
        {ok, Buf} ->
            ?assert(is_binary(Buf)),
            {ok, Img2} = erl_vix:new_from_buffer(Buf),
            ?assertEqual(100, erl_vix:width(Img2)),
            ?assertEqual(100, erl_vix:height(Img2));
        {error, _} ->
            %% HEIC support may not be available
            ok
    end.

tiff_roundtrip_test() ->
    Img = make_test_image(),
    {ok, Buf} = erl_vix:write_to_buffer(Img, <<".tiff">>),
    ?assert(is_binary(Buf)),
    ?assert(byte_size(Buf) > 0),
    {ok, Img2} = erl_vix:new_from_buffer(Buf),
    ?assertEqual(100, erl_vix:width(Img2)),
    ?assertEqual(100, erl_vix:height(Img2)).

gif_roundtrip_test() ->
    Img = make_test_image(),
    case erl_vix:write_to_buffer(Img, <<".gif">>) of
        {ok, Buf} ->
            ?assert(is_binary(Buf)),
            {ok, Img2} = erl_vix:new_from_buffer(Buf),
            ?assertEqual(100, erl_vix:width(Img2)),
            ?assertEqual(100, erl_vix:height(Img2));
        {error, _} ->
            %% GIF save may not be available in all builds
            ok
    end.

%%====================================================================
%% File I/O tests
%%====================================================================

file_png_roundtrip_test() ->
    Img = make_test_image(),
    TmpFile = <<"/tmp/erl_vix_test_roundtrip.png">>,
    ok = erl_vix:write_to_file(Img, TmpFile),
    {ok, Img2} = erl_vix:new_from_file(TmpFile),
    ?assertEqual(100, erl_vix:width(Img2)),
    ?assertEqual(100, erl_vix:height(Img2)),
    file:delete(TmpFile).

file_jpeg_roundtrip_test() ->
    Img = make_test_image(),
    TmpFile = <<"/tmp/erl_vix_test_roundtrip.jpg">>,
    ok = erl_vix:write_to_file(Img, TmpFile),
    {ok, Img2} = erl_vix:new_from_file(TmpFile),
    ?assertEqual(100, erl_vix:width(Img2)),
    ?assertEqual(100, erl_vix:height(Img2)),
    file:delete(TmpFile).

file_webp_roundtrip_test() ->
    Img = make_test_image(),
    TmpFile = <<"/tmp/erl_vix_test_roundtrip.webp">>,
    ok = erl_vix:write_to_file(Img, TmpFile),
    {ok, Img2} = erl_vix:new_from_file(TmpFile),
    ?assertEqual(100, erl_vix:width(Img2)),
    ?assertEqual(100, erl_vix:height(Img2)),
    file:delete(TmpFile).

file_tiff_roundtrip_test() ->
    Img = make_test_image(),
    TmpFile = <<"/tmp/erl_vix_test_roundtrip.tiff">>,
    ok = erl_vix:write_to_file(Img, TmpFile),
    {ok, Img2} = erl_vix:new_from_file(TmpFile),
    ?assertEqual(100, erl_vix:width(Img2)),
    ?assertEqual(100, erl_vix:height(Img2)),
    file:delete(TmpFile).

file_not_found_test() ->
    erl_vix:start_janitor(),
    Result = erl_vix:new_from_file(<<"/tmp/nonexistent_erl_vix_test_image.jpg">>),
    ?assertMatch({error, _}, Result).

%%====================================================================
%% Metadata tests
%%====================================================================

metadata_basic_test() ->
    Img = make_test_image(),
    ?assertEqual(100, erl_vix:width(Img)),
    ?assertEqual(100, erl_vix:height(Img)),
    ?assertEqual(3, erl_vix:bands(Img)).

metadata_has_alpha_test() ->
    %% Use an sRGB image so libvips recognizes alpha bands
    Img = make_srgb_test_image(),
    ?assertEqual(false, erl_vix:has_alpha(Img)),
    WithAlpha = add_alpha(Img),
    ?assertEqual(4, erl_vix:bands(WithAlpha)),
    ?assertEqual(true, erl_vix:has_alpha(WithAlpha)).

metadata_get_fields_test() ->
    Img = make_test_image(),
    {ok, Fields} = erl_vix:get_fields(Img),
    ?assert(is_list(Fields)),
    ?assert(length(Fields) > 0),
    %% Should contain standard fields
    ?assert(lists:member(<<"width">>, Fields)),
    ?assert(lists:member(<<"height">>, Fields)),
    ?assert(lists:member(<<"bands">>, Fields)).

metadata_get_header_test() ->
    Img = make_test_image(),
    {ok, {_, W}} = erl_vix:get_header(Img, <<"width">>),
    ?assertEqual(100, W),
    {ok, {_, H}} = erl_vix:get_header(Img, <<"height">>),
    ?assertEqual(100, H).

metadata_format_test() ->
    Img = make_test_image(),
    Format = erl_vix:format(Img),
    ?assert(is_atom(Format)).

metadata_interpretation_test() ->
    Img = make_test_image(),
    Interp = erl_vix:interpretation(Img),
    ?assert(is_atom(Interp)).

metadata_no_such_field_test() ->
    Img = make_test_image(),
    Result = erl_vix:get_header(Img, <<"nonexistent_field_xyz">>),
    ?assertMatch({error, _}, Result).

%%====================================================================
%% Operation tests
%%====================================================================

resize_test() ->
    Img = make_test_image(),
    {ok, Resized} = erl_vix:resize(Img, 0.5),
    ?assertEqual(50, erl_vix:width(Resized)),
    ?assertEqual(50, erl_vix:height(Resized)).

resize_upscale_test() ->
    Img = make_test_image(),
    {ok, Resized} = erl_vix:resize(Img, 2.0),
    ?assertEqual(200, erl_vix:width(Resized)),
    ?assertEqual(200, erl_vix:height(Resized)).

crop_test() ->
    Img = make_test_image(),
    {ok, Cropped} = erl_vix:crop(Img, 10, 10, 50, 60),
    ?assertEqual(50, erl_vix:width(Cropped)),
    ?assertEqual(60, erl_vix:height(Cropped)).

crop_full_test() ->
    Img = make_test_image(),
    {ok, Cropped} = erl_vix:crop(Img, 0, 0, 100, 100),
    ?assertEqual(100, erl_vix:width(Cropped)),
    ?assertEqual(100, erl_vix:height(Cropped)).

flip_horizontal_test() ->
    Img = make_test_image(),
    {ok, Flipped} = erl_vix:flip(Img, 'VIPS_DIRECTION_HORIZONTAL'),
    ?assertEqual(100, erl_vix:width(Flipped)),
    ?assertEqual(100, erl_vix:height(Flipped)).

flip_vertical_test() ->
    Img = make_test_image(),
    {ok, Flipped} = erl_vix:flip(Img, 'VIPS_DIRECTION_VERTICAL'),
    ?assertEqual(100, erl_vix:width(Flipped)),
    ?assertEqual(100, erl_vix:height(Flipped)).

invert_test() ->
    Img = make_test_image(),
    {ok, Inverted} = erl_vix:invert(Img),
    ?assertEqual(100, erl_vix:width(Inverted)),
    ?assertEqual(3, erl_vix:bands(Inverted)).

gaussblur_test() ->
    Img = make_test_image(),
    {ok, Blurred} = erl_vix:gaussblur(Img, 1.5),
    ?assertEqual(100, erl_vix:width(Blurred)),
    ?assertEqual(100, erl_vix:height(Blurred)).

sharpen_test() ->
    %% sharpen requires an sRGB-compatible image
    Img = make_srgb_test_image(),
    {ok, Sharpened} = erl_vix:sharpen(Img),
    ?assertEqual(100, erl_vix:width(Sharpened)),
    ?assertEqual(100, erl_vix:height(Sharpened)).

rotate_test() ->
    Img = make_test_image(),
    {ok, Rotated} = erl_vix:rotate(Img, 45.0),
    %% Rotated image is larger due to rotation
    ?assert(erl_vix:width(Rotated) > 100),
    ?assert(erl_vix:height(Rotated) > 100).

extract_band_test() ->
    Img = make_test_image(),
    {ok, Band0} = erl_vix:extract_band(Img, 0),
    ?assertEqual(1, erl_vix:bands(Band0)),
    ?assertEqual(100, erl_vix:width(Band0)).

extract_band_range_test() ->
    Img = make_test_image(),
    {ok, Bands} = erl_vix:extract_band(Img, 0, [{<<"n">>, 2}]),
    ?assertEqual(2, erl_vix:bands(Bands)).

colourspace_test() ->
    Img = make_test_image(),
    {ok, Grey} = erl_vix:colourspace(Img, 'VIPS_INTERPRETATION_B_W'),
    ?assertEqual(1, erl_vix:bands(Grey)).

flatten_test() ->
    Img = make_test_image(),
    WithAlpha = add_alpha(Img),
    ?assertEqual(4, erl_vix:bands(WithAlpha)),
    {ok, Flat} = erl_vix:flatten(WithAlpha),
    ?assertEqual(3, erl_vix:bands(Flat)).

composite2_test() ->
    Img = make_test_image(),
    {ok, Result} = erl_vix:composite2(Img, Img, 'VIPS_BLEND_MODE_OVER', []),
    ?assertEqual(100, erl_vix:width(Result)),
    ?assertEqual(100, erl_vix:height(Result)).

thumbnail_buffer_test() ->
    Img = make_test_image(),
    {ok, PngBuf} = erl_vix:to_png(Img),
    {ok, Thumb} = erl_vix:thumbnail_buffer(PngBuf, 50),
    ?assertEqual(50, erl_vix:width(Thumb)).

copy_memory_test() ->
    Img = make_test_image(),
    {ok, Copy} = erl_vix:copy_memory(Img),
    ?assertEqual(100, erl_vix:width(Copy)),
    ?assertEqual(100, erl_vix:height(Copy)),
    ?assertEqual(3, erl_vix:bands(Copy)).

write_to_binary_test() ->
    Img = make_test_image(),
    {ok, Bin} = erl_vix:write_to_binary(Img),
    ?assert(is_binary(Bin)),
    %% 100x100 pixels, 3 bands, 1 byte each (uchar) = 30000 bytes
    ?assertEqual(100 * 100 * 3, byte_size(Bin)).

%%====================================================================
%% Error handling tests
%%====================================================================

invalid_operation_test() ->
    erl_vix:start_janitor(),
    Result = erl_vix:call(<<"nonexistent_operation_xyz">>, []),
    ?assertMatch({error, _}, Result).

invalid_operation_args_test() ->
    Img = make_test_image(),
    %% resize with missing scale
    Result = erl_vix:call(<<"resize">>, [{<<"in">>, Img}]),
    ?assertMatch({error, _}, Result).

invalid_buffer_test() ->
    erl_vix:start_janitor(),
    %% new_from_buffer with a truncated PNG header should fail fast
    Result = erl_vix:new_from_buffer(<<137, 80, 78, 71, 0, 0, 0>>),
    ?assertMatch({error, _}, Result).

%%====================================================================
%% Introspection tests
%%====================================================================

version_test() ->
    {Major, Minor, Micro} = erl_vix:version(),
    ?assert(is_integer(Major)),
    ?assert(is_integer(Minor)),
    ?assert(is_integer(Micro)),
    ?assert(Major >= 8).

operation_list_test() ->
    Ops = erl_vix:operation_list(),
    ?assert(is_list(Ops)),
    ?assert(length(Ops) > 100),
    %% Verify some known operations exist
    ?assert(lists:member(<<"resize">>, Ops)),
    ?assert(lists:member(<<"flip">>, Ops)),
    ?assert(lists:member(<<"sharpen">>, Ops)).

operation_args_test() ->
    {Desc, Args} = erl_vix:operation_args(<<"resize">>),
    ?assert(is_binary(Desc)),
    ?assert(is_list(Args)),
    ?assert(length(Args) > 0).

enum_list_test() ->
    Enums = erl_vix:enum_list(),
    ?assert(is_list(Enums)),
    ?assert(length(Enums) > 0).

flag_list_test() ->
    Flags = erl_vix:flag_list(),
    ?assert(is_list(Flags)),
    ?assert(length(Flags) > 0).

enum_value_test() ->
    Val = erl_vix:enum_value('VIPS_DIRECTION', 'VIPS_DIRECTION_HORIZONTAL'),
    ?assert(is_integer(Val)).

cache_config_test() ->
    erl_vix:cache_set_max(200),
    ok.

concurrency_config_test() ->
    N = erl_vix:concurrency_get(),
    ?assert(is_integer(N)),
    ?assert(N > 0),
    erl_vix:concurrency_set(2),
    ?assertEqual(2, erl_vix:concurrency_get()),
    %% Restore
    erl_vix:concurrency_set(N).
