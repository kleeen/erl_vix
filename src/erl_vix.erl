-module(erl_vix).

%% Image I/O
-export([
    new_from_file/1,
    new_from_buffer/1,
    write_to_file/2,
    write_to_buffer/2,
    new_from_binary/5,
    write_to_binary/1,
    copy_memory/1
]).

%% Image metadata
-export([
    width/1,
    height/1,
    bands/1,
    has_alpha/1,
    get_header/2,
    get_fields/1,
    format/1,
    interpretation/1
]).

%% Generic operation call
-export([
    call/2,
    call/3
]).

%% Convenience operations
-export([
    resize/2,
    resize/3,
    thumbnail/2,
    thumbnail/3,
    thumbnail_buffer/2,
    thumbnail_buffer/3,
    crop/5,
    rotate/2,
    flip/2,
    invert/1,
    gaussblur/2,
    sharpen/1,
    composite2/4,
    extract_band/2,
    extract_band/3,
    colourspace/2,
    flatten/1,
    flatten/2
]).

%% Introspection & config
-export([
    operation_list/0,
    operation_args/1,
    enum_list/0,
    flag_list/0,
    version/0,
    cache_set_max/1,
    concurrency_set/1,
    concurrency_get/0
]).

%% Format conversion
-export([
    to_heic/1,
    to_heic/2,
    to_jpeg/1,
    to_jpeg/2,
    to_webp/1,
    to_webp/2,
    to_png/1,
    to_png/2
]).

%% Validation
-export([
    is_image/1
]).

%% Enum helpers
-export([
    enum_value/2,
    init_enums/0
]).

%% Janitor process
-export([
    start_janitor/0,
    janitor_loop/0
]).

%%====================================================================
%% Image I/O
%%====================================================================

-spec new_from_file(binary()) -> {ok, reference()} | {error, term()}.
new_from_file(Path) when is_binary(Path) ->
    ensure_janitor(),
    erl_vix_nif:nif_image_new_from_file(null_terminate(Path)).

%% @doc Load an image from an encoded binary (JPEG, PNG, WebP, HEIC, etc.).
%% Auto-detects the format.
-spec new_from_buffer(binary()) -> {ok, reference()} | {error, term()}.
new_from_buffer(Buffer) when is_binary(Buffer) ->
    ensure_janitor(),
    case erl_vix_nif:nif_foreign_find_load_buffer(Buffer) of
        {ok, LoaderName} ->
            BlobRef = erl_vix_nif:nif_vips_blob(Buffer),
            case erl_vix_nif:nif_vips_operation_call(LoaderName, [{<<"buffer">>, BlobRef}]) of
                {ok, OutputList} ->
                    case proplists:get_value(<<"out">>, OutputList) of
                        undefined -> {error, no_output};
                        ImgRef -> {ok, ImgRef}
                    end;
                {error, _} = Err -> Err
            end;
        {error, _} = Err -> Err
    end.

-spec write_to_file(reference(), binary()) -> ok | {error, term()}.
write_to_file(Image, Path) when is_binary(Path) ->
    erl_vix_nif:nif_image_write_to_file(Image, null_terminate(Path)).

-spec write_to_buffer(reference(), binary()) -> {ok, binary()} | {error, term()}.
write_to_buffer(Image, Suffix) when is_binary(Suffix) ->
    case erl_vix_nif:nif_image_write_to_buffer(Image, null_terminate(Suffix)) of
        {ok, BlobRef} when is_reference(BlobRef) ->
            erl_vix_nif:nif_vips_blob_to_erl_binary(BlobRef);
        {ok, Bin} when is_binary(Bin) ->
            {ok, Bin};
        {error, _} = Err ->
            Err
    end.

-spec new_from_binary(binary(), pos_integer(), pos_integer(), pos_integer(), atom()) ->
    {ok, reference()} | {error, term()}.
new_from_binary(Binary, Width, Height, Bands, BandFormat) ->
    ensure_janitor(),
    erl_vix_nif:nif_image_new_from_binary(Binary, Width, Height, Bands, BandFormat).

-spec write_to_binary(reference()) -> {ok, binary()} | {error, term()}.
write_to_binary(Image) ->
    erl_vix_nif:nif_image_write_to_binary(Image).

-spec copy_memory(reference()) -> {ok, reference()} | {error, term()}.
copy_memory(Image) ->
    erl_vix_nif:nif_image_copy_memory(Image).

%%====================================================================
%% Image metadata
%%====================================================================

-spec width(reference()) -> integer().
width(Image) ->
    unwrap_header(erl_vix_nif:nif_image_get_header(Image, <<"width">>)).

-spec height(reference()) -> integer().
height(Image) ->
    unwrap_header(erl_vix_nif:nif_image_get_header(Image, <<"height">>)).

-spec bands(reference()) -> integer().
bands(Image) ->
    unwrap_header(erl_vix_nif:nif_image_get_header(Image, <<"bands">>)).

-spec format(reference()) -> term().
format(Image) ->
    unwrap_header(erl_vix_nif:nif_image_get_header(Image, <<"format">>)).

-spec interpretation(reference()) -> term().
interpretation(Image) ->
    unwrap_header(erl_vix_nif:nif_image_get_header(Image, <<"interpretation">>)).

-spec has_alpha(reference()) -> boolean().
has_alpha(Image) ->
    case erl_vix_nif:nif_image_hasalpha(Image) of
        {ok, Val} -> Val;
        Val -> Val
    end.

-spec get_header(reference(), binary()) -> {ok, term()} | {error, term()}.
get_header(Image, Name) when is_binary(Name) ->
    erl_vix_nif:nif_image_get_header(Image, Name).

-spec get_fields(reference()) -> [binary()].
get_fields(Image) ->
    erl_vix_nif:nif_image_get_fields(Image).

%%====================================================================
%% Generic operation call
%%====================================================================

%% @doc Call any vips operation by name (raw).
%% Args is a list of {<<"param_name">>, Value} tuples.
%% Returns raw output: {ok, [{<<"out">>, Ref}, ...]} or {error, Reason}.
%%
%% Strings must be null-terminated. Use null_terminate/1 helper.
%% Enums must be passed as integers. Use enum_value/2 to convert.
%%
%% Example:
%%   erl_vix:call(<<"resize">>, [{<<"in">>, Image}, {<<"scale">>, 0.5}])
-spec call(binary(), [{binary(), term()}]) -> {ok, term()} | {error, term()}.
call(OpName, Args) when is_binary(OpName), is_list(Args) ->
    case erl_vix_nif:nif_vips_operation_call(OpName, Args) of
        {ok, OutputList} ->
            extract_output(OutputList);
        {error, _} = Err ->
            Err
    end.

%% @doc Call operation with optional args merged in.
-spec call(binary(), [{binary(), term()}], [{binary(), term()}]) ->
    {ok, term()} | {error, term()}.
call(OpName, Args, Opts) when is_binary(OpName), is_list(Args), is_list(Opts) ->
    call(OpName, Args ++ Opts).

%%====================================================================
%% Convenience operations
%%====================================================================

-spec resize(reference(), float()) -> {ok, reference()} | {error, term()}.
resize(Image, Scale) ->
    resize(Image, Scale, []).

-spec resize(reference(), float(), [{binary(), term()}]) ->
    {ok, reference()} | {error, term()}.
resize(Image, Scale, Opts) when is_float(Scale) ->
    call(<<"resize">>, [{<<"in">>, Image}, {<<"scale">>, Scale}], Opts).

-spec thumbnail(binary(), integer()) -> {ok, reference()} | {error, term()}.
thumbnail(Filename, Width) ->
    thumbnail(Filename, Width, []).

-spec thumbnail(binary(), integer(), [{binary(), term()}]) ->
    {ok, reference()} | {error, term()}.
thumbnail(Filename, Width, Opts) when is_binary(Filename), is_integer(Width) ->
    call(<<"thumbnail">>,
         [{<<"filename">>, null_terminate(Filename)}, {<<"width">>, Width}],
         Opts).

%% @doc Generate thumbnail from an encoded binary buffer.
%% Width is the target size for the longest side (respects aspect ratio).
%% Use [{<<"height">>, H}] in Opts to constrain height too.
-spec thumbnail_buffer(binary(), integer()) -> {ok, reference()} | {error, term()}.
thumbnail_buffer(Buffer, Width) ->
    thumbnail_buffer(Buffer, Width, []).

-spec thumbnail_buffer(binary(), integer(), [{binary(), term()}]) ->
    {ok, reference()} | {error, term()}.
thumbnail_buffer(Buffer, Width, Opts) when is_binary(Buffer), is_integer(Width) ->
    ensure_janitor(),
    BlobRef = erl_vix_nif:nif_vips_blob(Buffer),
    case erl_vix_nif:nif_vips_operation_call(<<"thumbnail_buffer">>,
            [{<<"buffer">>, BlobRef}, {<<"width">>, Width} | Opts]) of
        {ok, OutputList} ->
            case proplists:get_value(<<"out">>, OutputList) of
                undefined -> {error, no_output};
                ImgRef -> {ok, ImgRef}
            end;
        {error, _} = Err -> Err
    end.

-spec crop(reference(), integer(), integer(), integer(), integer()) ->
    {ok, reference()} | {error, term()}.
crop(Image, Left, Top, Width, Height) ->
    call(<<"crop">>, [
        {<<"input">>, Image},
        {<<"left">>, Left},
        {<<"top">>, Top},
        {<<"width">>, Width},
        {<<"height">>, Height}
    ]).

-spec rotate(reference(), float()) -> {ok, reference()} | {error, term()}.
rotate(Image, Angle) when is_float(Angle) ->
    call(<<"rotate">>, [{<<"in">>, Image}, {<<"angle">>, Angle}]).

-spec flip(reference(), atom()) -> {ok, reference()} | {error, term()}.
flip(Image, Direction) when is_atom(Direction) ->
    DirVal = enum_value('VIPS_DIRECTION', Direction),
    call(<<"flip">>, [{<<"in">>, Image}, {<<"direction">>, DirVal}]).

-spec invert(reference()) -> {ok, reference()} | {error, term()}.
invert(Image) ->
    call(<<"invert">>, [{<<"in">>, Image}]).

-spec gaussblur(reference(), float()) -> {ok, reference()} | {error, term()}.
gaussblur(Image, Sigma) when is_number(Sigma) ->
    call(<<"gaussblur">>, [
        {<<"in">>, Image},
        {<<"sigma">>, float(Sigma)}
    ]).

-spec sharpen(reference()) -> {ok, reference()} | {error, term()}.
sharpen(Image) ->
    call(<<"sharpen">>, [{<<"in">>, Image}]).

-spec composite2(reference(), reference(), atom(), [{binary(), term()}]) ->
    {ok, reference()} | {error, term()}.
composite2(Base, Overlay, Mode, Opts) when is_atom(Mode) ->
    ModeVal = enum_value('VipsBlendMode', Mode),
    call(<<"composite2">>, [
        {<<"base">>, Base},
        {<<"overlay">>, Overlay},
        {<<"mode">>, ModeVal}
    ], Opts).

-spec extract_band(reference(), integer()) -> {ok, reference()} | {error, term()}.
extract_band(Image, Band) ->
    extract_band(Image, Band, []).

-spec extract_band(reference(), integer(), [{binary(), term()}]) ->
    {ok, reference()} | {error, term()}.
extract_band(Image, Band, Opts) when is_integer(Band) ->
    call(<<"extract_band">>, [{<<"in">>, Image}, {<<"band">>, Band}], Opts).

-spec colourspace(reference(), atom()) -> {ok, reference()} | {error, term()}.
colourspace(Image, Space) when is_atom(Space) ->
    SpaceVal = enum_value('VipsInterpretation', Space),
    call(<<"colourspace">>, [
        {<<"in">>, Image},
        {<<"space">>, SpaceVal}
    ]).

-spec flatten(reference()) -> {ok, reference()} | {error, term()}.
flatten(Image) ->
    flatten(Image, []).

-spec flatten(reference(), [{binary(), term()}]) -> {ok, reference()} | {error, term()}.
flatten(Image, Opts) ->
    call(<<"flatten">>, [{<<"in">>, Image}], Opts).

%%====================================================================
%% Format conversion (to buffer)
%%====================================================================

%% @doc Convert image to HEIC binary buffer.
-spec to_heic(reference()) -> {ok, binary()} | {error, term()}.
to_heic(Image) ->
    to_heic(Image, []).

%% @doc Convert image to HEIC binary buffer with options.
%% Opts: [{<<"Q">>, 1..100}] for quality (default 50).
-spec to_heic(reference(), [{binary(), term()}]) -> {ok, binary()} | {error, term()}.
to_heic(Image, Opts) ->
    save_to_buffer(<<"heifsave_buffer">>, Image, Opts).

%% @doc Convert image to JPEG binary buffer.
-spec to_jpeg(reference()) -> {ok, binary()} | {error, term()}.
to_jpeg(Image) ->
    to_jpeg(Image, []).

%% @doc Convert image to JPEG binary buffer with options.
%% Opts: [{<<"Q">>, 1..100}] for quality (default 75).
-spec to_jpeg(reference(), [{binary(), term()}]) -> {ok, binary()} | {error, term()}.
to_jpeg(Image, Opts) ->
    save_to_buffer(<<"jpegsave_buffer">>, Image, Opts).

%% @doc Convert image to WebP binary buffer.
-spec to_webp(reference()) -> {ok, binary()} | {error, term()}.
to_webp(Image) ->
    to_webp(Image, []).

%% @doc Convert image to WebP binary buffer with options.
%% Opts: [{<<"Q">>, 1..100}] for quality (default 75).
-spec to_webp(reference(), [{binary(), term()}]) -> {ok, binary()} | {error, term()}.
to_webp(Image, Opts) ->
    save_to_buffer(<<"webpsave_buffer">>, Image, Opts).

%% @doc Convert image to PNG binary buffer.
-spec to_png(reference()) -> {ok, binary()} | {error, term()}.
to_png(Image) ->
    to_png(Image, []).

%% @doc Convert image to PNG binary buffer with options.
-spec to_png(reference(), [{binary(), term()}]) -> {ok, binary()} | {error, term()}.
to_png(Image, Opts) ->
    save_to_buffer(<<"pngsave_buffer">>, Image, Opts).

%%====================================================================
%% Validation
%%====================================================================

%% @doc Returns true if the binary contains a recognizable image format.
%% Uses libvips magic-byte detection (same as new_from_buffer/thumbnail_buffer).
-spec is_image(binary()) -> boolean().
is_image(Buffer) when is_binary(Buffer) ->
    case erl_vix_nif:nif_foreign_find_load_buffer(Buffer) of
        {ok, _} -> true;
        {error, _} -> false
    end.

%%====================================================================
%% Introspection & config
%%====================================================================

-spec operation_list() -> [binary()].
operation_list() ->
    erl_vix_nif:nif_vips_operation_list().

-spec operation_args(binary()) -> {binary(), list()}.
operation_args(OpName) when is_binary(OpName) ->
    erl_vix_nif:nif_vips_operation_get_arguments(OpName).

-spec enum_list() -> list().
enum_list() ->
    erl_vix_nif:nif_vips_enum_list().

-spec flag_list() -> list().
flag_list() ->
    erl_vix_nif:nif_vips_flag_list().

-spec version() -> {integer(), integer(), integer()}.
version() ->
    erl_vix_nif:nif_vips_version().

-spec cache_set_max(integer()) -> ok.
cache_set_max(Max) when is_integer(Max) ->
    erl_vix_nif:nif_vips_cache_set_max(Max).

-spec concurrency_set(integer()) -> ok.
concurrency_set(N) when is_integer(N) ->
    erl_vix_nif:nif_vips_concurrency_set(N).

-spec concurrency_get() -> integer().
concurrency_get() ->
    erl_vix_nif:nif_vips_concurrency_get().

%%====================================================================
%% Enum helpers
%%====================================================================

%% @doc Initialize enum mappings into persistent_term for fast lookup.
%% Called automatically on first enum_value/2 call.
-spec init_enums() -> ok.
init_enums() ->
    case persistent_term:get({erl_vix, enums_loaded}, false) of
        true ->
            ok;
        false ->
            EnumList = erl_vix_nif:nif_vips_enum_list(),
            lists:foreach(fun({TypeName, Values}) ->
                %% Build atom -> int map
                Map = maps:from_list([{Atom, Int} || {Atom, Int} <- Values]),
                %% Also build int -> atom reverse map
                RevMap = maps:from_list([{Int, Atom} || {Atom, Int} <- Values]),
                %% Store both under the type name binary
                persistent_term:put({erl_vix_enum, TypeName}, Map),
                persistent_term:put({erl_vix_enum_rev, TypeName}, RevMap)
            end, EnumList),
            persistent_term:put({erl_vix, enums_loaded}, true),
            ok
    end.

%% @doc Convert an enum atom to its integer value.
%% TypeName is the enum type as a binary, e.g. <<"VipsDirection">>
%% or as an atom convenience name like 'VIPS_DIRECTION'.
%%
%% Value is the enum atom, e.g. 'VIPS_DIRECTION_HORIZONTAL'.
-spec enum_value(atom() | binary(), atom()) -> integer().
enum_value(TypeName, Value) when is_atom(TypeName), is_atom(Value) ->
    init_enums(),
    %% Try to find the enum type
    TypeBin = enum_type_name(TypeName),
    case persistent_term:get({erl_vix_enum, TypeBin}, undefined) of
        undefined ->
            error({unknown_enum_type, TypeName});
        Map ->
            case maps:get(Value, Map, undefined) of
                undefined ->
                    error({unknown_enum_value, TypeName, Value});
                Int ->
                    Int
            end
    end;
enum_value(TypeName, Value) when is_binary(TypeName), is_atom(Value) ->
    init_enums(),
    case persistent_term:get({erl_vix_enum, TypeName}, undefined) of
        undefined ->
            error({unknown_enum_type, TypeName});
        Map ->
            case maps:get(Value, Map, undefined) of
                undefined ->
                    error({unknown_enum_value, TypeName, Value});
                Int ->
                    Int
            end
    end.

%%====================================================================
%% Janitor process (for NIF resource cleanup)
%%====================================================================

%% @doc Start the janitor process that handles GObject/GBoxed cleanup.
%% The NIF code sends {unref_gobject, Ref} and {unref_gboxed, Ref}
%% messages to a registered process named erl_vix_janitor.
-spec start_janitor() -> pid().
start_janitor() ->
    case whereis(erl_vix_janitor) of
        undefined ->
            Pid = spawn(fun() -> janitor_loop() end),
            try
                register(erl_vix_janitor, Pid),
                Pid
            catch
                error:badarg ->
                    %% Another process registered first; kill ours
                    Pid ! stop,
                    whereis(erl_vix_janitor)
            end;
        Pid ->
            Pid
    end.

janitor_loop() ->
    receive
        {unref_gobject, Ref} ->
            erl_vix_nif:nif_g_object_unref(Ref),
            janitor_loop();
        {unref_gboxed, Ref} ->
            erl_vix_nif:nif_g_boxed_unref(Ref),
            janitor_loop();
        stop ->
            ok;
        _Other ->
            janitor_loop()
    end.

%%====================================================================
%% Internal helpers
%%====================================================================

null_terminate(Bin) when is_binary(Bin) ->
    <<Bin/binary, 0>>.

%% Call a *save_buffer operation and convert the blob ref to binary.
save_to_buffer(OpName, Image, Opts) ->
    case erl_vix_nif:nif_vips_operation_call(OpName, [{<<"in">>, Image} | Opts]) of
        {ok, [{<<"buffer">>, BlobRef}]} ->
            erl_vix_nif:nif_vips_blob_to_erl_binary(BlobRef);
        {ok, Other} ->
            {ok, Other};
        {error, _} = Err ->
            Err
    end.

ensure_janitor() ->
    case whereis(erl_vix_janitor) of
        undefined -> start_janitor();
        _Pid -> ok
    end.

%% Unwrap get_header result: {ok, {TypeBin, Value}} -> Value
unwrap_header({ok, {_Type, Value}}) -> Value;
unwrap_header({ok, Value}) -> Value;
unwrap_header({error, Reason}) -> error({header_error, Reason}).

%% Extract output from operation result list.
%% Single output: return {ok, Value}
%% Multiple outputs: return {ok, #{name => value, ...}}
extract_output([]) ->
    ok;
extract_output([{<<"out">>, Val}]) ->
    {ok, Val};
extract_output([{_Name, Val}]) ->
    {ok, Val};
extract_output(List) when is_list(List) ->
    Map = maps:from_list(List),
    case maps:get(<<"out">>, Map, undefined) of
        undefined -> {ok, Map};
        _Out -> {ok, Map}
    end.

%% Map common atom type names to the actual vips enum type binary names.
enum_type_name('VIPS_DIRECTION') -> <<"VipsDirection">>;
enum_type_name('VipsDirection') -> <<"VipsDirection">>;
enum_type_name('VipsInterpretation') -> <<"VipsInterpretation">>;
enum_type_name('VIPS_INTERPRETATION') -> <<"VipsInterpretation">>;
enum_type_name('VipsBlendMode') -> <<"VipsBlendMode">>;
enum_type_name('VIPS_BLEND_MODE') -> <<"VipsBlendMode">>;
enum_type_name('VipsBandFormat') -> <<"VipsBandFormat">>;
enum_type_name('VIPS_BAND_FORMAT') -> <<"VipsBandFormat">>;
enum_type_name('VipsAngle') -> <<"VipsAngle">>;
enum_type_name('VIPS_ANGLE') -> <<"VipsAngle">>;
enum_type_name('VipsSize') -> <<"VipsSize">>;
enum_type_name('VIPS_SIZE') -> <<"VipsSize">>;
enum_type_name('VipsInteresting') -> <<"VipsInteresting">>;
enum_type_name('VIPS_INTERESTING') -> <<"VipsInteresting">>;
enum_type_name('VipsKernel') -> <<"VipsKernel">>;
enum_type_name('VIPS_KERNEL') -> <<"VipsKernel">>;
enum_type_name('VipsIntent') -> <<"VipsIntent">>;
enum_type_name('VIPS_INTENT') -> <<"VipsIntent">>;
enum_type_name('VipsExtend') -> <<"VipsExtend">>;
enum_type_name('VIPS_EXTEND') -> <<"VipsExtend">>;
enum_type_name('VipsAccess') -> <<"VipsAccess">>;
enum_type_name('VIPS_ACCESS') -> <<"VipsAccess">>;
enum_type_name('VipsCoding') -> <<"VipsCoding">>;
enum_type_name('VIPS_CODING') -> <<"VipsCoding">>;
enum_type_name(Other) when is_atom(Other) ->
    atom_to_binary(Other, utf8).
